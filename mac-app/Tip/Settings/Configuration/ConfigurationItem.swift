import Foundation

protocol ConfigurationItem {
    associatedtype T

    var type: Tip.ItemType { get }
    var name: String { get }
    var description: String { get }
    var configValue: T { get }
}

struct ConfigurationItemValue {
    let label: String
    let value: String
    let args: [String]
}

struct Configuration: Equatable, Identifiable {

    let id: String = UUID().uuidString
    let icon: String
    let item: any ConfigurationItem
    let isEnabled: Bool

    var name: String {
        return item.name
    }

    var type: Tip.ItemType {
        return item.type
    }

    var description: String {
        return item.description
    }

    static func == (lhs: Configuration, rhs: Configuration) -> Bool {
        return lhs.name == rhs.name
    }

    static func `default`(for tipType: Tip.ItemType) -> Configuration {
        switch tipType {
        case .info:
            fatalError("Info tip type cannot be created as Configuration")
        case .text:
            return Configuration(
                icon: "doc.on.doc",
                item: TextTipConfigurationItem(
                    name: "Text Tip configuration",
                    description: "Description of the Text Tip configuration",
                    configValue: ConfigurationItemValue(label: "Matching", value: "*", args: ["{input}.length"])
                ),
                isEnabled: false
            )
        case .url:
            return Configuration(
                icon: "rectangle.portrait.and.arrow.forward",
                item: URLTipConfigurationItem(
                    name: "URL Tip configuration",
                    description: "Description of the URL Tip configuration",
                    configValue: [
                        ConfigurationItemValue(label: "Matching", value: "*", args: [""]),
                        ConfigurationItemValue(label: "Open URL", value: "https://foo.com/browse={input}", args: [""]),
                    ]
                ),
                isEnabled: false
            )
        case .execute:
            return Configuration(
                icon: "play.circle",
                item: ExecuteTipConfigurationItem(
                    name: "Execute Tip configuration",
                    description: "Description of the Execute Tip configuration",
                    configValue: ConfigurationItemValue(
                        label: "Execute something",
                        value: "*",
                        args: ["exec ./foo {input}"]
                    )
                ),
                isEnabled: false
            )
        }

    }
}
