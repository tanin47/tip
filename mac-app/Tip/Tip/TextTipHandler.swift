import AppKit
import Combine

class TextTipHandler: TipHandler {
    func shouldHandle(_ tip: Tip) -> Bool {
        return tip.type == .text
    }

    func handle(for tip: Tip) -> AsyncStream<HandleResult> {
        return AsyncStream { cont in
            guard let value = tip.value, !value.isEmpty else {
                cont.yield(HandleResult(handled: false, iconName: "exclamationmark.triangle"))
                cont.finish()
                return
            }

            let pboard = NSPasteboard.general
            pboard.clearContents()
            pboard.setString(value, forType: .string)
            cont.yield(HandleResult(handled: true, iconName: "checkmark.rectangle.portrait"))
            cont.finish()
        }
    }
}
