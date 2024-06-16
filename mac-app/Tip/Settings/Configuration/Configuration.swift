import Foundation
import SQLite

struct ConfigurationDetail: Codable, Identifiable {
    let label: String
    let value: String
    let args: [String]

    var id: String {
        return label
    }
}

struct Configuration: Codable, Equatable, Identifiable {

    let id: String
    let name: String
    let description: String
    let type: Int
    let isEnabled: Bool
    private let detailsInJson: String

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

    var details: [ConfigurationDetail] {
        return []
    }

    static func == (lhs: Configuration, rhs: Configuration) -> Bool {
        return lhs.id == rhs.id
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
