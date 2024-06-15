import Foundation
import SwiftUI

class GeneralSettingsPresenter: ObservableObject {

    private let database: TipDatabase

    @Published
    private(set) var filteredConfigurations: [Configuration] = []
    private var configurations: [Configuration] = [] {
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

    init(database: TipDatabase) {
        self.database = database
        reload()
    }

    func update(configuration: Configuration, with isEnabled: Bool) {
        let id = configuration.id
        let newConfiguration = configuration.copy(isEnabled: isEnabled)
        if database.update(
            Configuration.table,
            value: newConfiguration,
            configure: { _ in Configuration.filter(id: id) }
        ) != nil {
            reload()
        }
    }

    func update(configuration: Configuration) {
        //        if let idx = configurations.firstIndex(where: { $0 == configuration }) {
        //            var newConfigurationItem: (any ConfigurationItem)? = nil
        //            switch configuration.type {
        //            case .text:
        //                newConfigurationItem = TextTipConfigurationItem(
        //                    name: configuration.item.name,
        //                    description: configuration.item.description,
        //                    configValue: configurationItemValue
        //                )
        //            case .url:
        //                var values = configuration.item.configValue as! [ConfigurationItemValue]
        //                if let configValueIdx = values.firstIndex(where: { $0.label == configurationItemValue.label }) {
        //                    values[configValueIdx] = configurationItemValue
        //                    newConfigurationItem = URLTipConfigurationItem(
        //                        name: configuration.item.name,
        //                        description: configuration.item.description,
        //                        configValue: values
        //                    )
        //                }
        //            case .execute:
        //                newConfigurationItem = ExecuteTipConfigurationItem(
        //                    name: configuration.item.name,
        //                    description: configuration.item.description,
        //                    configValue: configurationItemValue
        //                )
        //            case .info:
        //                fatalError("Should not reach here")
        //            }
        //
        //            if let newConfigurationItem = newConfigurationItem {
        //                let newConfiguration = Configuration(
        //                    icon: configuration.icon,
        //                    item: newConfigurationItem,
        //                    isEnabled: configuration.isEnabled
        //                )
        //                configurations[idx] = newConfiguration
        //            }
        //        }
    }

    func addDefaultConfiguration(for type: ConfigurationSelectedType) {
        let defaultConfiguration = Configuration(
            name: "New \(type.name) configuration",
            description: "",
            type: type.rawValue,
            isEnabled: false
        )
        database.insert(Configuration.table, with: defaultConfiguration)
        reload()
    }

    func deleteConfiguration(for id: Configuration.ID) {
        database.delete(Configuration.table) { _ in Configuration.filter(id: id) }
        reload()
    }

    private func reload() {
        configurations = database.query(Configuration.table) ?? []
    }

    private func filterConfiguration(for type: ConfigurationSelectedType) {
        filteredConfigurations =
            database.query(Configuration.table) { _ in Configuration.filter(for: type) } ?? []
    }
}
