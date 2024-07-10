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
        listener.onTipProcessStarted()
        Task {
            if Task.isCancelled { return }
            let tips = await tipper.activateTip(with: args)
            await MainActor.run {
                self.logger.info("Parsed tips: \(tips, privacy: .public)")
                listener.onTipProcessEndedWithSuccess(from: self, tips: tips)
            }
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
