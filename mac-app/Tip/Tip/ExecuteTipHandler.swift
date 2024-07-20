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

    func handle(for tip: Tip) -> AsyncStream<HandleResult> {
        return AsyncStream { cont in
            cont.yield(HandleResult(handled: false, iconName: "checkmark.circle.fill"))

            tipReceiver.activateTip(with: tip.args ?? [], continuous: true)

            cont.yield(HandleResult(handled: true, iconName: "checkmark.circle.fill"))
            cont.finish()
        }
    }
}
