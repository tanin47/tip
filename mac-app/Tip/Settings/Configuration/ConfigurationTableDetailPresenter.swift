import AppKit
import Foundation
import OSLog
import SwiftUI

class ConfigurationTableDetailPresenter: ObservableObject {

    @Published
    private(set) var configuration: Configuration

    @Published
    private(set) var shouldAskForScriptDirPermission: Bool

    private var detail: Configuration.Detail {
        return configuration.details
    }
    private let onUpdateConfigurationListener: (Configuration) -> Void

    var titleEditing: Binding<String> {
        Binding(
            get: {
                self.configuration.name
            },
            set: { value in
                if value != self.configuration.name {
                    self.configuration = self.configuration.copy(name: value)
                    self.saveNewConfiguration()
                }
            }
        )
    }

    var descriptionEditing: Binding<String> {
        Binding(
            get: {
                self.configuration.description
            },
            set: { value in
                if value != self.configuration.description {
                    self.configuration = self.configuration.copy(description: value)
                    self.saveNewConfiguration()
                }
            }
        )
    }

    var commandEditing: Binding<String> {
        Binding(
            get: {
                self.detail.command ?? ""
            },
            set: { value in
                if value != self.detail.command {
                    self.configuration = self.configuration.copy(command: value)
                    self.saveNewConfiguration()
                }
            }
        )
    }

    var labelEditing: Binding<String> {
        Binding(
            get: {
                self.detail.label
            },
            set: { value in
                if value != self.detail.label {
                    self.configuration = self.configuration.copy(label: value)
                    self.saveNewConfiguration()
                }
            }
        )
    }

    /// The folder an AI chat tip runs its agent in, or "" for Tip's own chat folder.
    var folder: String {
        return detail.folder ?? ""
    }

    /// Lets you pick the folder for an AI chat tip. Tip only keeps its path: the agent runs outside the sandbox.
    func chooseFolder() {
        let openPanel = NSOpenPanel()
        openPanel.canChooseDirectories = true
        openPanel.canChooseFiles = false
        openPanel.allowsMultipleSelection = false
        openPanel.canCreateDirectories = true
        if !folder.isEmpty {
            openPanel.directoryURL = URL(fileURLWithPath: folder)
        }
        openPanel.begin { result in
            guard result == .OK, let url = openPanel.url else { return }
            self.setFolder(url.path)
        }
    }

    func useDefaultFolder() {
        setFolder("")
    }

    private func setFolder(_ folder: String) {
        guard folder != self.folder else { return }
        configuration = configuration.copy(folder: folder)
        saveNewConfiguration()
    }

    var agentEditing: Binding<ChatAgent> {
        Binding(
            get: {
                self.detail.agent.flatMap(ChatAgent.init(rawValue:)) ?? .claude
            },
            set: { value in
                if value.rawValue != self.detail.agent {
                    // The agents' models have different names, so go back to the new agent's default.
                    self.configuration = self.configuration.copy(agent: value, model: "")
                    self.saveNewConfiguration()
                }
            }
        )
    }

    /// The model of an AI chat tip, or "" for the agent's default.
    var modelEditing: Binding<String> {
        Binding(
            get: {
                self.detail.model ?? ""
            },
            set: { value in
                if value != (self.detail.model ?? "") {
                    self.configuration = self.configuration.copy(model: value)
                    self.saveNewConfiguration()
                }
            }
        )
    }

    var fastEditing: Binding<Bool> {
        Binding(
            get: {
                self.detail.fast ?? false
            },
            set: { value in
                if value != (self.detail.fast ?? false) {
                    self.configuration = self.configuration.copy(fast: value)
                    self.saveNewConfiguration()
                }
            }
        )
    }

    /// The permission mode a Claude Code chat starts in.
    var permissionModeEditing: Binding<ChatPermissionMode> {
        Binding(
            get: {
                self.detail.permissionMode.flatMap(ChatPermissionMode.init(rawValue:)) ?? .ask
            },
            set: { value in
                if value != (self.detail.permissionMode.flatMap(ChatPermissionMode.init(rawValue:)) ?? .ask) {
                    self.configuration = self.configuration.copy(permissionMode: value)
                    self.saveNewConfiguration()
                }
            }
        )
    }

    var matchEditing: Binding<String> {
        Binding(
            get: {
                self.configuration.matchValue.value ?? ""
            },
            set: { value in
                if value != self.configuration.matchValue.value {
                    self.configuration = self.configuration.copy(matches: self.matchStyle.wrappedValue.matches(value))
                    self.saveNewConfiguration()
                }
            }
        )
    }

    var matchStyle: Binding<MatchStyle> {
        Binding(
            get: {
                self.configuration.matchStyle
            },
            set: { value in
                if value != self.configuration.matchStyle {
                    self.configuration = self.configuration.copy(matches: value.matches(self.matchEditing.wrappedValue))
                    self.saveNewConfiguration()
                }
            }
        )
    }

    private let logger = Logger(subsystem: "tanin.tip", category: "ConfigurationTableDetailPresenter")

    init(configuration: Configuration, onUpdateConfigurationListener: @escaping (Configuration) -> Void) {
        self.configuration = configuration
        self.onUpdateConfigurationListener = onUpdateConfigurationListener

        self.shouldAskForScriptDirPermission =
            configuration.type == 4 || configuration.type == 8 ? !ScriptFolderAccess.hasAccess : false
    }

    func saveNewConfiguration() {
        logger.info("Save new Configuration: \(String(describing: self.configuration))")
        onUpdateConfigurationListener(configuration)
    }

    func updateDirPermission() {
        shouldAskForScriptDirPermission = false
    }
}
