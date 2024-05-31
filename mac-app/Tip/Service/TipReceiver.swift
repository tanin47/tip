import Foundation

class TipReceiver {

    private let tipper: BaseTipper
    private var currentApplication: NSRunningApplication?

    private let logger = Logger(subsystem: "tanin.tip", category: "TipReceiver")

    init(tipper: BaseTipper) {
        self.tipper = tipper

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

        tipper.activateTip(args)
    }

    @objc private func didActivateApplicationNotification(_ notification: NSNotification) {
        let activeApplication = notification.userInfo!["NSWorkspaceApplicationKey"] as? NSRunningApplication
        currentApplication = activeApplication
    }

    deinit {
        NSWorkspace.shared.notificationCenter
            .removeObserver(self, name: NSWorkspace.didActivateApplicationNotification, object: nil)
    }
}
