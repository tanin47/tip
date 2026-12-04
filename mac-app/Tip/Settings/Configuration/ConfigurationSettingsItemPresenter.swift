import Foundation
import OSLog
import SwiftUI

class ConfigurationSettingsItemPresenter: ObservableObject {

    private let database: TipDatabase
    private let logger = Logger(subsystem: "tanin.tip", category: "ConfigurationSettingsPresenter")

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

    @Published
    private(set) var scriptingFileState: ScriptingFileState = .unknown

    enum ScriptingFileState {
        case unknown
        case fileDoesntExist(hasPermission: Bool)
        case fileExistButNotExecutable
        case normal
    }

    init(database: TipDatabase) {
        self.database = database
        reload()
        checkScriptingFileState()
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
            selectedConfiguration = reloadConfiguration(for: selection.wrappedValue)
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
            selectedConfiguration = reloadConfiguration(for: selection.wrappedValue)
        }
    }

    func update(newConfiguration: Configuration) {
        if let row = database.update(
            Configuration.table,
            value: newConfiguration,
            configure: { _ in Configuration.filter(id: newConfiguration.id) }
        ) {
            logger.trace("\(row) row(s) updated")
            selectedConfiguration = reloadConfiguration(for: selection.wrappedValue)
        }
    }

    func addDefaultConfiguration(for type: ConfigurationSelectedType) {
        let defaultConfiguration = Configuration(for: type)
        database.insert(Configuration.table, with: defaultConfiguration)
        selectedConfiguration = defaultConfiguration
        reload()
    }

    func deleteConfiguration(for id: Configuration.ID) {
        database.delete(Configuration.table) { _ in Configuration.filter(id: id) }
        selectedConfiguration = nil
        reload()
    }

    func reloadConfiguration(for id: Configuration.ID?) -> Configuration? {
        reload()
        guard let id else { return nil }
        return configurations.first(where: { $0.id == id })
    }

    func checkScriptingFileState() {
        let providerPath = ExternalTipper.Constants.providerPath
        let providerPathInString = ExternalTipper.Constants.providerPath.path
        if FileManager.default.fileExists(atPath: providerPathInString) {
            if FileManager.default.isExecutableFile(atPath: providerPathInString) {
                scriptingFileState = .normal
            } else {
                scriptingFileState = .fileExistButNotExecutable
            }
        } else {
            let hasPermission = providerPath.startAccessingSecurityScopedResource()
            scriptingFileState = .fileDoesntExist(hasPermission: hasPermission)
            providerPath.stopAccessingSecurityScopedResource()
        }
    }

    private func reload() {
        configurations = database.query(Configuration.table) ?? []
    }

    private func filterConfiguration(for type: ConfigurationSelectedType) {
        filteredConfigurations =
            database.query(Configuration.table) { _ in Configuration.filter(for: type) } ?? []
    }
}
