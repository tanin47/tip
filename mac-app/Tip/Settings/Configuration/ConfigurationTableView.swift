import Foundation
import RswiftResources
import SwiftUI

struct ConfigurationTableView: View {

    private let configurations: [Configuration]
    private let selection: Binding<Configuration.ID?>
    private let selectedType: Binding<ConfigurationSelectedType>
    private let editing: Binding<Configuration.ID?>
    private let onCheckChangedListener: (Configuration, Bool) -> Void
    private let onUpdateConfigurationListener: (Configuration) -> Void
    private let onRemoveConfigurationListener: (Configuration.ID) -> Void

    @State
    private var editingValue: String = ""
    @FocusState
    private var shouldNameTextFieldFocused: Bool

    init(
        configurations: [Configuration],
        selection: Binding<Configuration.ID?>,
        selectedType: Binding<ConfigurationSelectedType>,
        editing: Binding<Configuration.ID?>,
        onCheckChangedListener: @escaping (Configuration, Bool) -> Void,
        onUpdateConfigurationListener: @escaping (Configuration) -> Void,
        onRemoveConfigurationListener: @escaping (Configuration.ID) -> Void
    ) {
        self.configurations = configurations
        self.selection = selection
        self.selectedType = selectedType
        self.editing = editing
        self.onCheckChangedListener = onCheckChangedListener
        self.onUpdateConfigurationListener = onUpdateConfigurationListener
        self.onRemoveConfigurationListener = onRemoveConfigurationListener
    }

    var body: some View {
        VStack {
            Table(
                of: Configuration.self,
                selection: selection,
                columns: {
                    TableColumn(
                        Text(R.string.localizable.settingsConfigurationLegendName())
                            .foregroundColor(.primary)
                    ) { configuration in
                        HStack(alignment: .center) {
                            Image(systemName: configuration.icon)

                            if let editingId = editing.wrappedValue, editingId == configuration.id {
                                TextField(
                                    "",
                                    text: $editingValue,
                                    onCommit: {
                                        editing.wrappedValue = nil
                                        onUpdateConfigurationListener(configuration.copy(name: editingValue))
                                    }
                                )
                                .focused($shouldNameTextFieldFocused)
                            } else {
                                Text(configuration.name)
                                    .font(.body)
                            }
                        }
                    }
                    .width(180)

                    TableColumn(
                        Text(
                            R.string.localizable.settingsConfigurationLegendType()
                        )
                        .foregroundColor(.primary)
                    ) { configuration in
                        HStack(alignment: .center) {
                            Text(configuration.typeName)
                        }
                    }
                    .width(30)

                    TableColumn(
                        Text(R.string.localizable.settingsConfigurationLegendEnabled())
                            .foregroundColor(.primary)
                    ) { configuration in
                        HStack(alignment: .center) {
                            Toggle(
                                "",
                                isOn: Binding(
                                    get: { configuration.isEnabled },
                                    set: { checked in
                                        onCheckChangedListener(configuration, checked)
                                    }
                                )
                            )
                            .toggleStyle(.checkbox)
                            .padding([.bottom], 4)
                        }
                    }
                    .width(50)
                },
                rows: {
                    ForEach(configurations) { configuration in
                        TableRow(configuration)
                    }
                }
            )
            .contextMenu {
                if let selectedId = selection.wrappedValue,
                    let configuration = configurations.first(where: { $0.id == selectedId })
                {
                    Button(action: {
                        toggleEdit(at: selectedId)
                    }) {
                        Text(R.string.localizable.commonEdit())
                        Image(systemName: "pencil")
                    }

                    Button(action: {
                        onRemoveConfigurationListener(selectedId)
                    }) {
                        Text(R.string.localizable.commonDelete())
                        Image(systemName: "trash")
                    }
                    .disabled(configuration.isBuiltInConfig)
                }
            }
        }
    }

    private func toggleEdit(at id: Configuration.ID) {
        editing.wrappedValue = id
        editingValue = configurations.first(where: { $0.id == id })?.name ?? ""
        shouldNameTextFieldFocused.toggle()
    }
}

enum ConfigurationSelectedType: Int, CaseIterable, Identifiable {
    case all = 7  // 111

    case text = 1  // 1 << 0
    case url = 2  // 1 << 1
    case execute = 4  // 1 << 2

    var id: ConfigurationSelectedType {
        return self
    }

    var name: String {
        switch self {
        case .all:
            return "All"
        case .execute:
            return "Execute"
        case .text:
            return "Text"
        case .url:
            return "URL"
        }
    }

    var defaultName: String {
        switch self {
        case .execute:
            return ""
        case .url:
            return R.string.localizable.settingsConfigurationNewURLTitle()
        default:
            fatalError("Do not support creating these types yet")
        }
    }

    // TODO: We decided to launch v1 with URL for creating new configuration
    static var supportedConfiguration: [ConfigurationSelectedType] {
        return [.url]
    }
}
