import Foundation

protocol Tipper {
    var continuous: Bool { get set }

    func activateTip(with args: [String]) async -> [Tip]
}

class BaseTipper: Tipper {

    var continuous: Bool = false
    private let queue = DispatchQueue(label: "\(Bundle.main.bundleIdentifier!).backgroundQueue", qos: .background)

    /// How long a tip may take to produce its items, in seconds.
    static var timeout: TimeInterval {
        // UI tests can shorten the limit with the launch arguments `-scriptTimeout <seconds>`.
        if ProcessInfo.processInfo.isUITesting {
            let override = UserDefaults.standard.double(forKey: "scriptTimeout")
            if override > 0 {
                return override
            }
        }

        return 15
    }

    func activateTip(with args: [String]) async -> [Tip] {
        do {
            return try await async(timedoutAfter: Self.timeout) {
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
