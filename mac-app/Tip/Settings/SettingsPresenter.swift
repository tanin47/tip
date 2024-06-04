import Foundation
import SwiftUI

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

struct TextTipConfigurationItem: ConfigurationItem {
    let type: Tip.ItemType = .text
    let name: String
    let description: String
    let configValue: ConfigurationItemValue
}

struct URLTipConfigurationItem: ConfigurationItem {
    let type: Tip.ItemType = .url
    let name: String
    let description: String
    let configValue: [ConfigurationItemValue]
}

struct ExecuteTipConfigurationItem: ConfigurationItem {
    let type: Tip.ItemType = .execute
    let name: String
    let description: String
    let configValue: ConfigurationItemValue
}

struct Configuration: Equatable, Identifiable {
    let icon: String
    let item: any ConfigurationItem
    let isEnabled: Bool

    var name: String {
        return item.name
    }

    var id: String {
        return name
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
}

class SettingsPresenter: ObservableObject {

    @Published
    var configurations: [Configuration]

    @Published
    private(set) var selectedConfiguration: Configuration?

    var selection: Binding<Configuration.ID?> {
        Binding(
            get: { self.selectedConfiguration?.id },
            set: { value in
                self.selectedConfiguration = self.configurations.first(where: { $0.id == value })
            }
        )
    }

    init() {
        self.configurations = [
            Configuration(
                icon: "doc.on.doc",
                item: TextTipConfigurationItem(
                    name: "Text Tip configuration",
                    description: "Description of the Text Tip configuration",
                    configValue: ConfigurationItemValue(label: "Matching", value: "*", args: ["{input}.length"])
                ),
                isEnabled: false
            ),
            Configuration(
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
            ),
            Configuration(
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
            ),
        ]
    }

    func update(configuration: Configuration, with isEnabled: Bool) {
        if let idx = configurations.firstIndex(where: { $0 == configuration }) {
            let newConfiguration = Configuration(
                icon: configuration.icon,
                item: configuration.item,
                isEnabled: isEnabled
            )
            configurations[idx] = newConfiguration
        }
    }

    func update(configuration: Configuration, with configurationItemValue: ConfigurationItemValue) {
        if let idx = configurations.firstIndex(where: { $0 == configuration }) {
            var newConfigurationItem: (any ConfigurationItem)? = nil
            switch configuration.type {
            case .text:
                newConfigurationItem = TextTipConfigurationItem(
                    name: configuration.item.name,
                    description: configuration.item.description,
                    configValue: configurationItemValue
                )
            case .url:
                var values = configuration.item.configValue as! [ConfigurationItemValue]
                if let configValueIdx = values.firstIndex(where: { $0.label == configurationItemValue.label }) {
                    values[configValueIdx] = configurationItemValue
                    newConfigurationItem = URLTipConfigurationItem(
                        name: configuration.item.name,
                        description: configuration.item.description,
                        configValue: values
                    )
                }
            case .execute:
                newConfigurationItem = ExecuteTipConfigurationItem(
                    name: configuration.item.name,
                    description: configuration.item.description,
                    configValue: configurationItemValue
                )
            case .info:
                fatalError("Should not reach here")
            @unknown default:
                fatalError("Should not reach here")
            }

            if let newConfigurationItem = newConfigurationItem {
                let newConfiguration = Configuration(
                    icon: configuration.icon,
                    item: newConfigurationItem,
                    isEnabled: configuration.isEnabled
                )
                configurations[idx] = newConfiguration
            }
        }
    }
}
