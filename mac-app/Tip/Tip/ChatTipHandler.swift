import Aptabase
import Foundation

/// Opens a chat window for an `ai_chat` tip and closes the tooltip.
class ChatTipHandler: TipHandler {

    func shouldHandle(_ tip: Tip) -> Bool {
        return tip.type == .aiChat
    }

    func handle(for tip: Tip) -> AsyncStream<HandleResult> {
        Aptabase.shared.trackEvent("tip_chat_handler_invoked", with: ["agent": tip.agent ?? "script"])
        return AsyncStream { cont in
            // Not `handled`: that hides the whole app, which would hide the chat window too.
            DispatchQueue.main.async {
                NotificationCenter.default.post(
                    name: TipAppDelegate.Constants.openChatNotification,
                    object: nil,
                    userInfo: ["tip": tip]
                )
            }
            cont.yield(HandleResult(handled: false, iconName: "checkmark.circle.fill"))
            cont.finish()
        }
    }
}
