import Aptabase
import Foundation
import OSLog

final class BuiltInTipper: BaseTipper {

    private let database = TipDatabase()
    private var configurations: [Configuration]

    private let logger = Logger(subsystem: "tanin.tip", category: "BuiltInTipper")

    override init() {
        self.configurations = database.query(Configuration.table) ?? []
    }

    override func makeTip(with args: [String]) async -> [Tip] {
        // TODO: This hits DB every time we create tip, probably not the best but this will do for now
        configurations = database.query(Configuration.table) ?? []

        // UI tests exercise the provider script only, so a fresh machine's default tips don't get in the way.
        if ProcessInfo.processInfo.isUITesting { return [] }

        guard args.count > 2 else { return [] }

        let _configurations = configurations.filter { $0.isEnabled }
        guard _configurations.count > 0 else { return [] }

        let input = args[0].trimmingCharacters(in: .whitespaces)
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
            case 4:
                constructor = ExecuteTipConstructor(
                    input: input,
                    args: args,
                    bundleID: bundleID,
                    configuration: configuration,
                    continuous: continuous
                )
            case 8:
                constructor = ChatTipConstructor(input: input, bundleID: bundleID, configuration: configuration)
            default:
                fatalError("Doesn't support current configuration for Built-in Tipper \(configuration)")
            }

            if constructor.matches() {
                // continuous is a result from script, we only do the ExecuteTip for script execution
                if continuous {
                    if (constructor as? ExecuteTipConstructor) != nil {
                        tips.append(contentsOf: await constructor.createTip())
                    }
                } else {
                    tips.append(contentsOf: await constructor.createTip())
                }
            }
        }

        Aptabase.shared.trackEvent("tip_builtin_items", with: ["items": tips.count])

        if !tips.isEmpty {
            return tips
        } else if self.continuous && tips.isEmpty {
            return []
        } else {
            return []
        }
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
