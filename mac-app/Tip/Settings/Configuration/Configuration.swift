import Foundation
import SQLite

struct Configuration: Codable, Equatable, Identifiable {
    static let empty = Configuration(
        name: "",
        description: "",
        type: 0,
        isEnabled: false,
        matches: .everyText(Configuration.Match.EveryTextMatching()),
        detailsInJson: "{}"
    )

    enum Constants {
        static let default1 = "default_1"  // Unix timestamp, built-in
        static let default2 = "open_google_url"  // not built-in. It is simply an initial tip to serve as an example.
        static let default3 = "default_3"  // Text length, built-in
        static let default4 = "execute_bash"  // not built-in. It is simply an initial tip to serve as an example.
    }

    let id: String
    let name: String
    let description: String
    let type: Int
    let isEnabled: Bool
    let matches: Match
    private let detailsInJson: String

    struct Detail: Codable, Equatable, Identifiable {
        static func == (lhs: Configuration.Detail, rhs: Configuration.Detail) -> Bool {
            return lhs.id == rhs.id
        }

        @CodableIgnored
        var id: String?
        let command: String?
        let label: String
        /// For an AI chat tip: the `ChatAgent` to chat with.
        let agent: String?
        /// For an AI chat tip: the folder to run the agent in. Nil or empty for Tip's own chat folder.
        let folder: String?
        /// For an AI chat tip: the model to use. Nil or empty for the agent's default.
        let model: String?
        /// For an AI chat tip: whether to ask for the agent's fast mode.
        let fast: Bool?
        /// For an AI chat tip with Claude Code: the `ChatPermissionMode` the chat starts in. Nil for "Ask first".
        let permissionMode: String?

        init(
            id: String,
            command: String? = "{input}",
            label: String,
            agent: String? = nil,
            folder: String? = nil,
            model: String? = nil,
            fast: Bool? = nil,
            permissionMode: String? = nil
        ) {
            self.id = id
            self.command = command
            self.label = label
            self.agent = agent
            self.folder = folder
            self.model = model
            self.fast = fast
            self.permissionMode = permissionMode
        }
    }

    enum Match: Codable, Equatable {

        struct Value: Codable, Equatable {
            let value: String?

            static let empty = Value(value: nil)
        }

        case regex(RegexMatching)
        case everyText(EveryTextMatching)
        case startWith(StartWithMatching)
        case contains(ContainsMatching)

        enum CodingKeys: String, CodingKey {
            case regex = "regex"
            case everyText = "every"
            case startWith = "start_with"
            case contains = "contains"
        }

        init(from decoder: any Decoder) throws {
            let container = try decoder.singleValueContainer()

            if let r = try? container.decode(RegexMatching.self) {
                self = .regex(r)
            } else if let r = try? container.decode(EveryTextMatching.self) {
                self = .everyText(r)
            } else if let r = try? container.decode(StartWithMatching.self) {
                self = .startWith(r)
            } else if let r = try? container.decode(ContainsMatching.self) {
                self = .contains(r)
            } else {
                throw DecodingError.typeMismatch(
                    Match.self,
                    DecodingError.Context(
                        codingPath: decoder.codingPath,
                        debugDescription: "Type for Match is mismatched"
                    )
                )
            }
        }

        func encode(to encoder: any Encoder) throws {
            var container = encoder.singleValueContainer()
            switch self {
            case .regex(let matching):
                try container.encode(matching)
            case .everyText(let matching):
                try container.encode(matching)
            case .startWith(let matching):
                try container.encode(matching)
            case .contains(let matching):
                try container.encode(matching)
            }
        }

        struct RegexMatching: Codable, Equatable {
            let value: Value

            enum CodingKeys: String, CodingKey {
                case value = "regex"
            }

            var val: String {
                return value.value!
            }

            init(_ str: String) {
                self.value = Value(value: str)
            }
        }

        struct EveryTextMatching: Codable, Equatable {
            let value: Value

            enum CodingKeys: String, CodingKey {
                case value = "every"
            }

            var val: String? {
                return value.value
            }

            init() {
                self.value = Value.empty
            }
        }

        struct StartWithMatching: Codable, Equatable {
            let value: Value

            enum CodingKeys: String, CodingKey {
                case value = "start_with"
            }

            var val: String {
                return value.value!
            }

            init(_ text: String) {
                self.value = Value(value: text)
            }
        }

        struct ContainsMatching: Codable, Equatable {
            let value: Value

            enum CodingKeys: String, CodingKey {
                case value = "contains"
            }

            var val: String {
                return value.value!
            }

            init(_ text: String) {
                self.value = Value(value: text)
            }
        }
    }

    var icon: String {
        switch type {
        case 1:  // text
            return "doc.on.doc"
        case 2:  // url
            return "rectangle.portrait.and.arrow.forward"
        case 4:  // execute
            return "play.circle"
        case 8:  // chat
            return TipIcon.robot
        default:
            fatalError("Unsupported type \(type)")
        }
    }

    var details: Configuration.Detail {
        return try! JSONDecoder().decode(Configuration.Detail.self, from: detailsInJson.data(using: .utf8)!)
    }

    var isBuiltInConfig: Bool {
        return [
            Configuration.Constants.default1,
            Configuration.Constants.default3,
        ].contains(id)
    }

    var commandDescription: String? {
        switch type {
        case 1:  // text
            return nil
        case 2:  // url
            return R.string.localizable.configurationCommandDescriptionUrl()
        case 4:  // execute
            return R.string.localizable.configurationCommandDescriptionExecute()
        case 8:  // chat
            return R.string.localizable.configurationCommandDescriptionChat()
        default:
            fatalError("Unsupported type \(type)")
        }
    }

    /// A warning shown under the command, for types where the selected text can do harm.
    var commandWarning: String? {
        switch type {
        case 4:  // execute
            return R.string.localizable.settingsConfigurationDetailCommandWarningExecute()
        case 8:  // chat
            return R.string.localizable.settingsConfigurationDetailCommandWarningChat()
        default:
            return nil
        }
    }

    private enum CodingKeys: String, CodingKey {
        case id
        case name
        case description
        case type
        case isEnabled = "enabled"
        case detailsInJson = "details"
        case matches
    }

    init(
        id: String = UUID().uuidString,
        name: String,
        description: String,
        type: Int,
        isEnabled: Bool,
        matches: Match,
        detailsInJson: String = "{}"
    ) {
        self.id = id
        self.name = name
        self.description = description
        self.type = type
        self.isEnabled = isEnabled
        self.matches = matches
        self.detailsInJson = detailsInJson
    }

    func copy(
        name: String? = nil,
        description: String? = nil,
        isEnabled: Bool? = nil,
        matches: Match? = nil,
        detailsInJson: String? = nil
    ) -> Configuration {
        var newConfiguration = Configuration(
            id: self.id,
            name: name ?? self.name,
            description: description ?? self.description,
            type: self.type,
            isEnabled: isEnabled ?? self.isEnabled,
            matches: matches ?? self.matches,
            detailsInJson: detailsInJson ?? self.detailsInJson
        )

        if let name {
            newConfiguration = newConfiguration.copy(label: name)
        }
        return newConfiguration
    }

    /// `folder` is the new folder for an AI chat tip, where "" means Tip's own chat folder. `model` is its new model,
    /// where "" means the agent's default.
    func copy(
        command: String? = nil,
        label: String? = nil,
        agent: ChatAgent? = nil,
        folder: String? = nil,
        model: String? = nil,
        fast: Bool? = nil,
        permissionMode: ChatPermissionMode? = nil
    ) -> Configuration {
        let detail = details
        let newDetail = Configuration.Detail(
            id: self.id,
            command: command ?? detail.command,
            label: label ?? detail.label,
            agent: agent?.rawValue ?? detail.agent,
            folder: folder ?? detail.folder,
            model: model ?? detail.model,
            fast: fast ?? detail.fast,
            permissionMode: permissionMode?.rawValue ?? detail.permissionMode
        )
        return copy(detail: newDetail)
    }

    func copy(detail: Configuration.Detail) -> Configuration {
        let newDetail = try! JSONEncoder().encode(detail)
        return copy(detailsInJson: String(decoding: newDetail, as: UTF8.self))
    }
}

extension Configuration {
    static let table = SQLite.Table("configuration")

    enum Row {
        static let id = SQLite.Expression<String>("id")
        static let name = SQLite.Expression<String>("name")
        static let description = SQLite.Expression<String>("description")
        static let type = SQLite.Expression<Int>("type")
        static let enabled = SQLite.Expression<Bool>("enabled")
        static let matches = SQLite.Expression<String>("matches")
        static let details = SQLite.Expression<String>("details")
    }

    static func filter(for type: ConfigurationSelectedType) -> Table {
        return Configuration.table.filter((Row.type & type.rawValue) > 0)
    }

    static func filter(id: String) -> Table {
        return Configuration.table.filter(Row.id == id)
    }

    init(for configurationSelectedType: ConfigurationSelectedType) {
        let _id = UUID().uuidString

        id = _id
        name = configurationSelectedType.defaultName
        description = R.string.localizable.settingsConfigurationNewDescription(configurationSelectedType.name)
        type = configurationSelectedType.rawValue
        isEnabled = false
        matches = .everyText(Match.EveryTextMatching())
        let detail = Detail(
            id: _id,
            command: Configuration.defaultCommand(for: configurationSelectedType),
            label: name,
            agent: configurationSelectedType == .chat ? ChatAgent.claude.rawValue : nil
        )
        detailsInJson = String(data: try! JSONEncoder().encode(detail), encoding: .utf8) ?? ""
    }

    private static func defaultCommand(for configurationSelectedType: ConfigurationSelectedType) -> String {
        return if configurationSelectedType == .url {
            "https://www.google.com/search?q={input}"
        } else if configurationSelectedType == .execute {
            "curl -v {input}"
        } else if configurationSelectedType == .chat {
            "Revise the text below so it's clear, concise and grammatically correct. Keep its meaning and tone. Reply with only the revised text.\n\n{input}"
        } else {
            "{input}"
        }
    }
}

extension Configuration {

    var explanation: String? {
        return if self.type == 2 {
            R.string.localizable.configurationExplanationUrl()
        } else if self.id == Configuration.Constants.default1 {
            R.string.localizable.configurationExplanationUnixTimestamp()
        } else if self.id == Configuration.Constants.default3 {
            R.string.localizable.configurationExplanationTextLength()
        } else if self.id == Configuration.Constants.default4 {
            R.string.localizable.configurationExplanationBashScript()
        } else if self.type == 8 {
            R.string.localizable.configurationExplanationChat()
        } else {
            nil
        }
    }
}
