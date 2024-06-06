import Combine
import Foundation

struct HandleResult {
    let handled: Bool
    let iconName: String?

    static let empty: HandleResult = HandleResult(handled: false, iconName: nil)
}

protocol TipHandler {
    func handle(for tip: Tip) -> AnyPublisher<HandleResult, Error>

    func shouldHandle(_ tip: Tip) -> Bool
}
