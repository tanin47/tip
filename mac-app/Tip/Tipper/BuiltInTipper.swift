import Combine
import Foundation
import OSLog

final class BuiltInTipper: BaseTipper {

    private let database = TipDatabase()
    private var configurations: [Configuration]

    private let logger = Logger(subsystem: "tanin.tip", category: "BuiltInTipper")

    override init() {
        self.configurations = database.query(Configuration.table) ?? []
    }

    override func makeTip(with args: [String]) -> [Tip] {
        // TODO: This hits DB every time we create tip, probably not the best but this will do for now
        configurations = database.query(Configuration.table) ?? []

        guard args.count > 2 else { return [] }

        let _configurations = configurations.filter { $0.isEnabled }
        guard _configurations.count > 0 else { return [] }

        let input = args[0]
        var bundleID: String = ""
        for (idx, arg) in args.enumerated() {
            if arg == "--bundle-identifier" {
                bundleID = args[idx + 1]
            }
        }

        var tips: [Tip] = []
        for configuration in _configurations {
            let constructor: TipConstructable
            switch configuration.type {
            case 1:
                constructor = TextTipConstructor(input: input, bundleID: bundleID, configuration: configuration)
            case 2:
                constructor = URLTipConstructor(input: input, bundleID: bundleID, configuration: configuration)
            default:
                fatalError("Doesn't support current configuration for Built-in Tipper \(configuration.typeName)")
            }

            if constructor.matches() {
                tips.append(contentsOf: constructor.createTip())
            }
        }

        if tips.isEmpty {
            return [
                Tip(
                    type: .specialNotice,
                    label: "No tips. You can add tips through your provider script. Click to see the instruction.",
                    infoAction: .openProviderInstruction
                )
            ]
        }

        return tips
    }

}

extension NSRegularExpression {
    convenience init(_ pattern: String) {
        do {
            try self.init(pattern: pattern)
        } catch {
            preconditionFailure("Illegal regular expression: \(pattern).")
        }
    }

    func matches(_ string: String) -> Bool {
        let range = NSRange(location: 0, length: string.utf16.count)
        return firstMatch(in: string, options: [], range: range) != nil
    }
}
