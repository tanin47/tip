import AppKit
import Aptabase
import Combine

class URLTipHandler: TipHandler {
    func shouldHandle(_ tip: Tip) -> Bool {
        return tip.type == .url
    }

    func handle(for tip: Tip) -> AsyncStream<HandleResult> {
        Aptabase.shared.trackEvent("tip_url_handler_invoked")
        return AsyncStream { cont in
            guard let url = URL(string: tip.value ?? "") else {
                cont.yield(HandleResult(handled: false, iconName: "exclamationmark.triangle"))
                cont.finish()
                return
            }

            let result = NSWorkspace.shared.open(url)
            cont.yield(HandleResult(handled: result, iconName: "checkmark.rectangle.portrait"))
            cont.finish()
        }
    }
}
