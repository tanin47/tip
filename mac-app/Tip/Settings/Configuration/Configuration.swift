import Foundation
import SQLite

struct Configuration: Codable, Equatable, Identifiable {
    static let Empty = Configuration(name: "", description: "", type: 0, isEnabled: false)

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

    struct Detail: Codable, Equatable {
        let matches: Match
        let command: String?
        let label: String
    }

    enum Match: Codable, Equatable {

        struct Value: Codable, Equatable {
            let value: String?
        }

        case regex(RegexMatching)
        case everyText(EveryTextMatching)
        case startWith(StartWithMatching)
        case contains(ContainsMatching)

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
        }

        struct StartWithMatching: Codable, Equatable {
            let value: Value

            enum CodingKeys: String, CodingKey {
                case value = "start_with"
            }

            var val: String {
                return value.value!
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
        if type == 1 {
            return "Text"
        } else if type == 2 {
            return "URL"
        } else if type == 4 {
            return "Execute"
        } else {
            return ""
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
        detailsInJson: String = "[]"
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
}
