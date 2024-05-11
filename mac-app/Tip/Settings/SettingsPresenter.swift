import Foundation

protocol ConfigurationItem {
    associatedtype T

    var type: TipItemType { get }
    var name: String { get }
    var description: String { get }
    var value: T { get }
}

struct TextTipConfigurationItem: ConfigurationItem {
    let type: TipItemType = .text
    let name: String
    let description: String
    let value: String
}

struct URLTipConfigurationItem: ConfigurationItem {
    let type: TipItemType = .url
    let name: String
    let description: String
    let value: String
}

struct ExecuteTipConfigurationItem: ConfigurationItem {
    let type: TipItemType = .execute
    let name: String
    let description: String
    let value: String
}

struct Configuration: Equatable, Identifiable {
    let name: String
    let icon: String
    let item: any ConfigurationItem
    let isEnabled: Bool

    var id: String {
        return name
    }

    var type: TipItemType {
        return item.type
    }

    static func == (lhs: Configuration, rhs: Configuration) -> Bool {
        return lhs.name == rhs.name
    }
}

class SettingsPresenter: ObservableObject {

    @Published
    var configurations: [Configuration]

    init() {
        self.configurations = [
            Configuration(
                name: "Text configuration",
                icon: "doc.on.doc",
                item: TextTipConfigurationItem(
                    name: "Text Tip configuration",
                    description: "Description of the configuration",
                    value: ""
                ),
                isEnabled: false
            ),
            Configuration(
                name: "URL configuration",
                icon: "rectangle.portrait.and.arrow.forward",
                item: URLTipConfigurationItem(
                    name: "URL Tip configuration",
                    description: "Description of the configuration",
                    value: ""
                ),
                isEnabled: false
            ),
            Configuration(
                name: "Execute configuration",
                icon: "play.circle",
                item: ExecuteTipConfigurationItem(
                    name: "Execute Tip configuration",
                    description: "Description of the configuration",
                    value: ""
                ),
                isEnabled: false
            ),
            Configuration(
                name: "Text configuration1",
                icon: "doc.on.doc",
                item: TextTipConfigurationItem(
                    name: "NameText configuration",
                    description: "Description of the configuration",
                    value: ""
                ),
                isEnabled: false
            ),
            Configuration(
                name: "URL configuration1",
                icon: "rectangle.portrait.and.arrow.forward",
                item: URLTipConfigurationItem(
                    name: "Name of the URL configuration",
                    description: "Description of the configuration1",
                    value: ""
                ),
                isEnabled: false
            ),
            Configuration(
                name: "Execute configuration1",
                icon: "play.circle",
                item: ExecuteTipConfigurationItem(
                    name: "Name of the Execute configuration1",
                    description: "Description of the configuration1",
                    value: ""
                ),
                isEnabled: false
            ),
        ]
    }

    func update(configuration: Configuration, isEnabled: Bool) {
        if let idx = configurations.firstIndex(where: { $0 == configuration }) {
            let newConfiguration = Configuration(
                name: configuration.name,
                icon: configuration.icon,
                item: configuration.item,
                isEnabled: isEnabled
            )
            configurations[idx] = newConfiguration
        }
    }
}
