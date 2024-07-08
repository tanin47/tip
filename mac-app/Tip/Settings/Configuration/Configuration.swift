import Foundation
import SQLite

struct Configuration: Codable, Equatable, Identifiable {
    static let Empty = Configuration(name: "", description: "", type: 0, isEnabled: false, detailsInJson: "{}")

    enum Constants {
        static let default1 = "default_1"
        static let default2 = "default_2"
        static let default3 = "default_3"
        static let default4 = "default_4"
    }

    let id: String
    let name: String
    let description: String
    let type: Int
    let isEnabled: Bool
    private let detailsInJson: String

    struct Detail: Codable, Equatable, Identifiable {
        static func == (lhs: Configuration.Detail, rhs: Configuration.Detail) -> Bool {
            return lhs.id == rhs.id
        }

        @CodableIgnored
        var id: String?
        let matches: Match
        let command: String?
        let label: String
    }

    enum Match: Codable, Equatable {

        struct Value: Codable, Equatable {
            let value: String?

            static let Empty = Value(value: nil)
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
            case let .regex(matching):
                try container.encode(matching)
            case let .everyText(matching):
                try container.encode(matching)
            case let .startWith(matching):
                try container.encode(matching)
            case let .contains(matching):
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
                self.value = Value.Empty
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
        if type == 1 {
            return "doc.on.doc"
        } else if type == 2 {
            return "rectangle.portrait.and.arrow.forward"
        } else if type == 4 {
            return "play.circle"
        } else {
            return ""
        }
    }

    var details: Configuration.Detail {
        return try! JSONDecoder().decode(Configuration.Detail.self, from: detailsInJson.data(using: .utf8)!)
    }

    var typeName: String {
        switch type {
        case 1:  // text
            return "Text"
        case 2:  // url
            return "URL"
        case 4:
            return "Execute"
        default:
            fatalError("Unsupported type \(type)")
        }
    }

    var isBuiltInConfig: Bool {
        return id.contains("default")
    }

    var commandDescription: String? {
        switch type {
        case 1:  // text
            return nil
        case 2:  // url
            return R.string.localizable.configurationCommandDescriptionUrl()
        case 4:
            return R.string.localizable.configurationCommandDescriptionExecute()
        default:
            fatalError("Unsupported type \(type)")
        }
    }

    private enum CodingKeys: String, CodingKey {
        case id
        case name
        case description
        case type
        case isEnabled = "enabled"
        case detailsInJson = "details"
    }

    init(
        id: String = UUID().uuidString,
        name: String,
        description: String,
        type: Int,
        isEnabled: Bool,
        detailsInJson: String = "{}"
    ) {
        self.id = id
        self.name = name
        self.description = description
        self.type = type
        self.isEnabled = isEnabled
        self.detailsInJson = detailsInJson
    }

    func copy(
        name: String? = nil,
        description: String? = nil,
        isEnabled: Bool? = nil,
        detailsInJson: String? = nil
    ) -> Configuration {
        return Configuration(
            id: self.id,
            name: name ?? self.name,
            description: description ?? self.description,
            type: self.type,
            isEnabled: isEnabled ?? self.isEnabled,
            detailsInJson: detailsInJson ?? self.detailsInJson
        )
    }

    func copy(matches: Configuration.Match? = nil, command: String? = nil, label: String? = nil) -> Configuration {
        let detail = details
        let newDetail = Configuration.Detail(
            id: self.id,
            matches: matches ?? detail.matches,
            command: command ?? detail.command,
            label: label ?? detail.label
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
        static let id = Expression<String>("id")
        static let name = Expression<String>("name")
        static let description = Expression<String>("description")
        static let type = Expression<Int>("type")
        static let enabled = Expression<Bool>("enabled")
        static let details = Expression<String>("details")
    }

    static func filter(for type: ConfigurationSelectedType) -> Table {
        return Configuration.table.filter((Row.type & type.rawValue) > 0)
    }

    static func filter(id: String) -> Table {
        return Configuration.table.filter(Row.id == id)
    }

    init(for configurationSelectedType: ConfigurationSelectedType) {
        id = UUID().uuidString
        name = R.string.localizable.settingsConfigurationNewTitle(configurationSelectedType.name)
        description = R.string.localizable.settingsConfigurationNewDescription(configurationSelectedType.name)
        type = configurationSelectedType.rawValue
        isEnabled = false
        detailsInJson = #"""
            {
              "matches": {
                "every": {
                }
              },
              "command": "{input}"
              "label": "{output}"
            }
            """#.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
