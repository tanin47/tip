import Foundation
import OSLog

protocol TipConstructable {

    var input: String { get }
    var bundleID: String { get }
    var configuration: Configuration { get }

    func matches() -> Bool
    func createTip() -> [Tip]
}

extension TipConstructable {

    func matches() -> Bool {
        let detail = configuration.details

        switch detail.matches {
        case let .regex(matching):
            let pattern = try! NSRegularExpression(pattern: matching.val)
            return pattern.matches(input)
        case .everyText(_):
            return true
        case let .startWith(matching):
            return input.startsWith(matching.val)
        case let .contains(matching):
            return input.contains(matching.val)
        }
    }

    func convertIntoTipLabel(for input: String, and output: String? = nil) -> String {
        let startingLabel = configuration.details.label

        var str =
            startingLabel
            .replacingOccurrences(of: "{input}", with: input)

        if let output {
            str = str.replacingOccurrences(of: "{output}", with: output)
        }

        return str
    }
}

extension String {

    func startsWith(_ string: String) -> Bool {
        return range(of: string, options: [.anchored, .caseInsensitive]) != nil
    }

}
