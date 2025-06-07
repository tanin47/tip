import AppKit
import Aptabase
import Combine

class TextTipHandler: TipHandler {
    func shouldHandle(_ tip: Tip) -> Bool {
        return tip.type == .text
    }

    func handle(for tip: Tip) -> AsyncStream<HandleResult> {
        Aptabase.shared.trackEvent("tip_text_handler_invoked")
        return AsyncStream { cont in
            guard let value = tip.value, !value.isEmpty else {
                cont.yield(HandleResult(handled: false, iconName: "exclamationmark.triangle"))
                cont.finish()
                return
            }

            let pboard = NSPasteboard.general
            pboard.clearContents()
            pboard.setString(value, forType: .string)
            cont.yield(HandleResult(handled: false, iconName: "checkmark.rectangle.portrait"))
            cont.finish()
        }
    }
}
