import Foundation
import OSLog
import SwiftUI

class GeneralSettingsPresenter: ObservableObject {

    private let database: TipDatabase
    private let logger = Logger(subsystem: "tanin.tip", category: "GeneralSettingsPresenter")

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
            get: { self._configurationType },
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

    @Published
    private(set) var editingConfiguration: Configuration.ID?
    var editing: Binding<Configuration.ID?> {
        Binding(
            get: { self.editingConfiguration },
            set: { value in
                if value != self.editingConfiguration {
                    self.editingConfiguration = value
                }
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
            logger.trace("\(row) row(s) updated")
            selectedConfiguration = updateSelectedConfiguration(for: selection.wrappedValue)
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
            logger.trace("\(row) row(s) updated")
            selectedConfiguration = updateSelectedConfiguration(for: selection.wrappedValue)
        }
    }

    func update(newConfiguration: Configuration) {
        if let row = database.update(
            Configuration.table,
            value: newConfiguration,
            configure: { _ in Configuration.filter(id: newConfiguration.id) }
        ) {
            logger.trace("\(row) row(s) updated")
            selectedConfiguration = updateSelectedConfiguration(for: selection.wrappedValue)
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
        selectedConfiguration = nil
        reload()
    }

    func updateSelectedConfiguration(for id: Configuration.ID?) -> Configuration? {
        reload()
        guard let id else { return nil }
        return configurations.first(where: { $0.id == id })
    }

    private func reload() {
        configurations = database.query(Configuration.table) ?? []
    }

    private func filterConfiguration(for type: ConfigurationSelectedType) {
        filteredConfigurations =
            database.query(Configuration.table) { _ in Configuration.filter(for: type) } ?? []
    }
}
