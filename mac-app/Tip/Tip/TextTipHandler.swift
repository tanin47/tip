import AppKit
import Combine

class TextTipHandler: TipHandler {
    func shouldHandle(_ tip: Tip) -> Bool {
        return tip.type == .text
    }

    func handle(for tip: Tip) -> AnyPublisher<HandleResult, Error> {
        let pb = NSPasteboard.general
        pb.clearContents()
        pb.setString(tip.value ?? "", forType: .string)
        return Just(HandleResult(handled: true, iconName: "checkmark.rectangle.portrait")).setFailureType(
            to: Error.self
        )
        .eraseToAnyPublisher()
    }
}
