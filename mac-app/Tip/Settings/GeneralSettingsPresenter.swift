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
        if let row = database.update(
            Configuration.table,
            value: newConfiguration,
            configure: { _ in Configuration.filter(id: id) }
        ) {
            print("\(row) has updated: \(newConfiguration)")
            reload()
        }
    }

    func update(configuration: Configuration, with name: String) {
        let id = configuration.id
        let newConfiguration = configuration.copy(name: name)
        if let row = database.update(
            Configuration.table,
            value: newConfiguration,
            configure: { _ in Configuration.filter(id: id) }
        ) {
            print("\(row) has updated: \(newConfiguration)")
            reload()
        }
    }

    func addDefaultConfiguration(for type: ConfigurationSelectedType) {
        let defaultConfiguration = Configuration(
            name: "New \(type.name) configuration",
            description: "",
            type: type.rawValue,
            isEnabled: false
        )
        database.insert(Configuration.table, with: defaultConfiguration)
        selectedConfiguration = defaultConfiguration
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
