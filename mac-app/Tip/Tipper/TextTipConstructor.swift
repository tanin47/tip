import Foundation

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
                type: .text,
                label: convertIntoTipLabel(for: input, and: String(describing: output!)),
                value: String(input.count)
            )
        ]
    }
}

extension Configuration {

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

    fileprivate func createDefault1Tip(for input: String) -> [Tip] {
        guard var timeInDouble = Double(input.replacingOccurrences(of: ",", with: "")) else {
            return []
        }

        if timeInDouble > 1_000_000_000_000 {
            timeInDouble = timeInDouble / 1000
        }

        let date = Date(timeIntervalSince1970: timeInDouble)
        let valueInCurrent = Formatter.current.string(from: date)
        let valueInUTC = Formatter.utc.string(from: date)

        if valueInUTC == "" || valueInCurrent == "" {  // The number is likely too large.
            return []
        }

        return [
            Tip(type: .text, label: valueInUTC, value: input, args: nil),
            Tip(type: .text, label: valueInCurrent, value: input, args: nil),
        ]
    }

}
