import Foundation
import SwiftUI

class GeneralSettingsPresenter: ObservableObject {

    @Published
    private(set) var filteredConfigurations: [Configuration] = []
    private var configurations: [Configuration] = [
        Configuration.default(for: .text),
        Configuration.default(for: .url),
        Configuration.default(for: .execute),
    ]
    {
        didSet {
            self.filterConfiguration(for: _configurationType)
        }
    }

    private var _configurationType: ConfigurationSelectedType = .all
    var configurationType: Binding<ConfigurationSelectedType> {
        Binding(
            get: {
                self._configurationType
            },
            set: { value in
                if value != self._configurationType {
                    self.filterConfiguration(for: value)
                }
                self._configurationType = value
            }
        )
    }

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
        filterConfiguration(for: _configurationType)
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

    func addDefaultConfiguration(for type: Tip.ItemType) {
        add(Configuration.default(for: type))
    }

    func add(_ newConfiguration: Configuration) {
        configurations.append(newConfiguration)
        selection.wrappedValue = newConfiguration.id
    }

    private func filterConfiguration(for type: ConfigurationSelectedType) {
        if case .all = type {
            filteredConfigurations = configurations
        } else {
            filteredConfigurations = configurations.filter { configuration in
                configuration.type.rawValue == type.rawValue
            }
        }
    }
}
