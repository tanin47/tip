import Combine

struct TipResult {
    let handled: Bool
    let iconName: String?

    static let empty: TipResult = TipResult(handled: false, iconName: nil)
}

protocol TipService {
    func handle(for tip: TipItem) -> AnyPublisher<TipResult, Error>

    func shouldHandle(_ tip: TipItem) -> Bool
}

enum TipServiceError: Error {
    case notHandled
}

class EmptyTipService: TipService {
    func shouldHandle(_ tip: TipItem) -> Bool {
        return true
    }

    func handle(for tip: TipItem) -> AnyPublisher<TipResult, any Error> {
        return Just(.empty).setFailureType(to: Error.self).eraseToAnyPublisher()
    }
}

class URLTipService: TipService {
    func shouldHandle(_ tip: TipItem) -> Bool {
        return tip.type == .url || (tip.type == .info && tip.infoAction == .openConsole)
    }

    func handle(for tip: TipItem) -> AnyPublisher<TipResult, Error> {
        guard let url = URL(string: tip.value) else {
            return Just(TipResult(handled: false, iconName: nil)).setFailureType(to: Error.self).eraseToAnyPublisher()
        }
        let result = NSWorkspace.shared.open(url)
        return Just(TipResult(handled: result, iconName: nil)).setFailureType(to: Error.self).eraseToAnyPublisher()
    }
}

class TextTipService: TipService {
    func shouldHandle(_ tip: TipItem) -> Bool {
        return tip.type == .text
    }

    func handle(for tip: TipItem) -> AnyPublisher<TipResult, Error> {
        let pb = NSPasteboard.general
        pb.clearContents()
        pb.setString(tip.value, forType: .string)
        return Just(TipResult(handled: true, iconName: "checkmark.rectangle.portrait")).setFailureType(to: Error.self)
            .eraseToAnyPublisher()
    }
}

class ExecuteTipService: TipService {

    private let tipper: Tipper

    private let queue = DispatchQueue(label: "\(Bundle.main.bundleIdentifier!).backgroundQueue", qos: .background)

    init(tipper: Tipper) {
        self.tipper = tipper
    }

    func shouldHandle(_ tip: TipItem) -> Bool {
        return tip.type == .execute
    }

    func handle(for tip: TipItem) -> AnyPublisher<TipResult, any Error> {
        tipper.setContinuous(true)
        return Just(tipper.activateTip(tip.args)).setFailureType(to: Error.self)
            .map { TipResult(handled: false, iconName: "checkmark.circle.fill") }
            .subscribe(on: queue)
            .eraseToAnyPublisher()
    }
}
