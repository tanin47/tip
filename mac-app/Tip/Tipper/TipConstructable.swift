import Foundation
import OSLog

protocol TipConstructable {

    var input: String { get }
    var bundleID: String { get }
    var configuration: Configuration { get }

    func matches() -> Bool
    func createTip() async -> [Tip]
}

extension TipConstructable {

    func matches() -> Bool {
        let match = configuration.matches

        switch match {
        case .regex(let matching):
            let pattern = try! NSRegularExpression(pattern: matching.val)
            return pattern.matches(input)
        case .everyText(_):
            return true
        case .startWith(let matching):
            return input.startsWith(matching.val)
        case .contains(let matching):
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
