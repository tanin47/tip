import Combine
import Foundation

protocol Tipper {
    var continuous: Bool { get set }

    func activateTip(with args: [String]) async -> [Tip]
}

class BaseTipper: Tipper {

    var continuous: Bool = false
    private let queue = DispatchQueue(label: "\(Bundle.main.bundleIdentifier!).backgroundQueue", qos: .background)

    func activateTip(with args: [String]) async -> [Tip] {
        do {
            return try await async(timedoutAfter: 15) {
                await self.makeTip(with: args)
            }
        } catch {
            return [Tip.openLog(label: R.string.localizable.tipperExecutionErrorTimedout(), args: args)]
        }
    }

    func makeTip(with args: [String]) async -> [Tip] {
        fatalError("This method should be overriden by subclass")
    }
}
