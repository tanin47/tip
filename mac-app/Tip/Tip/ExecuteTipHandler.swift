import Combine
import Foundation

class ExecuteTipHandler: TipHandler {

    private let tipReceiver: TipReceiver

    private let queue = DispatchQueue(label: "\(Bundle.main.bundleIdentifier!).backgroundQueue", qos: .background)

    init(tipReceiver: TipReceiver) {
        self.tipReceiver = tipReceiver
    }

    func shouldHandle(_ tip: Tip) -> Bool {
        return tip.type == .execute
    }

    func handle(for tip: Tip) -> AnyPublisher<HandleResult, any Error> {
        return Publishers.Concatenate(
            prefix: Just(HandleResult(handled: false, iconName: "checkmark.circle.fill")),
            suffix: Just(
                tipReceiver.activateTip(with: tip.args ?? [], continuous: true)
            ).map {
                HandleResult(handled: false, iconName: "checkmark.circle.fill")
            }
        )
        .setFailureType(to: Error.self)
        .subscribe(on: queue)
        .eraseToAnyPublisher()
    }
}
