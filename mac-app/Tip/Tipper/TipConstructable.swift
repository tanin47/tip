import Foundation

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
            return input.starts(with: matching.val)
        case let .contains(matching):
            return input.contains(matching.val)
        }
    }

    func convertIntoTipLabel(for input: String, and output: String) -> String {
        let startingLabel = configuration.details.label
        return
            startingLabel
            .replacingOccurrences(of: "{input}", with: input)
            .replacingOccurrences(of: "{output}", with: output)
    }
}

struct TextTipConstructor: TipConstructable {

    internal let input: String
    internal let bundleID: String
    internal let configuration: Configuration

    init(input: String, bundleID: String, configuration: Configuration) {
        self.input = input
        self.bundleID = bundleID
        self.configuration = configuration
    }

    func createTip() -> [Tip] {
        // Special handling for Unix TimeStamp conversion
        if configuration.id == Configuration.Constants.default1 {
            return configuration.createDefault1Tip(for: input)
        }

        let details = configuration.details
        guard let command = details.command else { return [] }
        let inputNSStr = (input as NSString)
        let output = inputNSStr.value(forKey: command)
        return [
            Tip(
                type: .url,
                label: convertIntoTipLabel(for: input, and: String(describing: output!)),
                value: String(input.count)
            )
        ]
    }
}

struct URLTipConstructor: TipConstructable {

    internal let input: String
    internal let bundleID: String
    internal let configuration: Configuration

    init(input: String, bundleID: String, configuration: Configuration) {
        self.input = input
        self.bundleID = bundleID
        self.configuration = configuration
    }

    func createTip() -> [Tip] {
        guard let command = configuration.details.command else { return [] }
        let output = command.replacingOccurrences(
            of: "{input}",
            with: input.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
        )
        return [
            Tip(
                type: .url,
                label: convertIntoTipLabel(for: input, and: output),
                value: output
            )
        ]
    }
}

private enum Formatter {
    static var current: DateFormatter = {
        let formatter = DateFormatter()
        formatter.timeStyle = .long
        formatter.dateStyle = .long
        return formatter
    }()

    static var utc: DateFormatter = {
        let formatter = DateFormatter()
        formatter.timeStyle = .long
        formatter.dateStyle = .long
        formatter.timeZone = TimeZone(abbreviation: "UTC")
        return formatter
    }()
}

extension Configuration {

    func createDefault1Tip(for input: String) -> [Tip] {
        guard let timeInDouble = Double(input) else { return [] }
        let date = Date(timeIntervalSince1970: timeInDouble)
        let valueInCurrent = Formatter.current.string(from: date)
        let valueInUTC = Formatter.utc.string(from: date)
        return [
            Tip(type: .text, label: valueInUTC, value: input, args: nil),
            Tip(type: .text, label: valueInCurrent, value: input, args: nil),
        ]
    }

}
