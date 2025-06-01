import Aptabase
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
        Aptabase.shared.trackEvent("tip_execute_handler_invoked")
        return AsyncStream { cont in
            tipReceiver.activateTip(with: tip.args ?? [], continuous: true)

            cont.yield(HandleResult(handled: false, iconName: "checkmark.circle.fill"))
            cont.finish()
        }
    }
}
