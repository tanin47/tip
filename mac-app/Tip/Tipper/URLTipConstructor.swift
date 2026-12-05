import Foundation

struct URLTipConstructor: TipConstructable {

    internal let input: String
    internal let bundleID: String
    internal let configuration: Configuration

    func createTip() async -> [Tip] {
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
