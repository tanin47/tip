import AppKit
import Combine
import OSLog

protocol TipReceiverListener {
    func onTipNSServiceReceived()
    func onTipProcessStarted()
    func onTipProcessEndedWithSuccess(from: TipReceiver, tips: [Tip])
    func onTipProcessEndedWithFailure(error: Error)
}

class TipReceiver {

    private var tipper: Tipper
    private var currentApplication: NSRunningApplication?
    private let listener: TipReceiverListener

    private let logger = Logger(subsystem: "tanin.tip", category: "TipReceiver")
    private var cancellable: AnyCancellable?

    init(tipper: Tipper, listener: TipReceiverListener) {
        self.tipper = tipper
        self.listener = listener

        NSWorkspace.shared.notificationCenter
            .addObserver(
                self,
                selector: #selector(didActivateApplicationNotification(_:)),
                name: NSWorkspace.didActivateApplicationNotification,
                object: nil
            )

        currentApplication = NSRunningApplication.current
    }

    @objc
    func openTips(_ pboard: NSPasteboard, userData: String, error: NSErrorPointer) {
        logger.info("Received the NSService activation.")
        listener.onTipNSServiceReceived()

        if !pboard.canReadObject(forClasses: [NSString.self], options: [:]) {
            logger.error("Error: cannot read Pasteboard in other types except for string")
            return
        }

        guard let input = pboard.string(forType: .string) else {
            logger.error("Error: cannot read Pasteboard in other types except for string")
            return
        }

        var args = [input]
        if currentApplication != nil {
            args.append("--bundle-identifier")
            args.append(currentApplication?.bundleIdentifier ?? "")
        }

        activateTip(with: args)
    }

    func activateTip(with args: [String], continuous: Bool = false) {
        if let cancellable {
            cancellable.cancel()
        }

        tipper.continuous = continuous

        let activateTipPublisher = tipper.activateTip(with: args)
        cancellable =
            activateTipPublisher
            .eraseToAnyPublisher()
            .receive(on: DispatchQueue.main)
            .handleEvents(receiveSubscription: { [weak self] _ in
                guard let self else { return }
                self.listener.onTipProcessStarted()
            })
            .sink { [weak self] completion in
                guard let self else { return }

                switch completion {
                case .finished:
                    break
                case let .failure(error):
                    self.logger.error("Error: \(error)")
                    self.listener.onTipProcessEndedWithFailure(error: error)
                }
            } receiveValue: { [weak self] tips in
                guard let self else { return }
                self.logger.info("Parsed tips: \(tips, privacy: .public)")
                self.listener.onTipProcessEndedWithSuccess(from: self, tips: tips)
            }
    }

    @objc
    private func didActivateApplicationNotification(_ notification: NSNotification) {
        let activeApplication = notification.userInfo!["NSWorkspaceApplicationKey"] as? NSRunningApplication
        currentApplication = activeApplication
    }

    deinit {
        NSWorkspace.shared.notificationCenter
            .removeObserver(self, name: NSWorkspace.didActivateApplicationNotification, object: nil)
        cancellable?.cancel()
    }
}
