import Combine
import Foundation

protocol Tipper {
    var continuous: Bool { get set }

    func activateTip(with args: [String]) -> any Publisher<[Tip], Error>
}

class BaseTipper: Tipper {

    var continuous: Bool = false
    private let queue = DispatchQueue(label: "\(Bundle.main.bundleIdentifier!).backgroundQueue", qos: .background)

    func activateTip(with args: [String]) -> any Publisher<[Tip], Error> {
        return Just(makeTip(with: args))
            .setFailureType(to: Error.self)
            .subscribe(on: queue)
    }

    func makeTip(with args: [String]) -> [Tip] {
        fatalError("This method should be overriden by subclass")
    }
}
