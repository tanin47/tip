import AppKit
import Combine

class URLTipHandler: TipHandler {
    func shouldHandle(_ tip: Tip) -> Bool {
        return tip.type == .url || tip.type == .specialNotice
    }

    func handle(for tip: Tip) -> AnyPublisher<HandleResult, Error> {
        var _url: URL?

        if tip.type == .specialNotice {
            switch tip.infoAction {
            case .openConsole:
                _url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: "com.apple.Console")
            case .openProviderInstruction:
                _url = URL(string: "https://github.com/tanin47/tip#installation")
            default:
                break
            }
        } else {
            _url = URL(string: tip.value ?? "")
        }

        guard let url = _url else {
            return Just(HandleResult(handled: false, iconName: nil)).setFailureType(to: Error.self)
                .eraseToAnyPublisher()
        }
        return Just(NSWorkspace.shared.open(url)).map { result in
            HandleResult(handled: result, iconName: nil)
        }.setFailureType(to: Error.self).eraseToAnyPublisher()
    }
}
