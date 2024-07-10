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
        let tips = makeTip(with: args)
        return tips
    }

    func makeTip(with args: [String]) -> [Tip] {
        fatalError("This method should be overriden by subclass")
    }
}
