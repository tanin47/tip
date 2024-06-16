import Combine
import RswiftResources
import SwiftUI

struct ConfigurationTableView: View {

    private let configurations: [Configuration]
    private let selection: Binding<Configuration.ID?>
    private let selectedType: Binding<ConfigurationSelectedType>
    private let onCheckChangedListener: (Configuration, Bool) -> Void
    private let onNewConfigurationCreatedListener: (ConfigurationSelectedType) -> Void
    private let onUpdateConfigurationListener: (Configuration) -> Void
    private let onRemoveConfigurationListener: (Configuration.ID) -> Void

    @State
    private var shouldShowCreatedNewConfigurationPopup = false
    @State
    private var editing: Configuration.ID?
    @State
    private var editingValue: String = ""
    @FocusState
    private var shouldNameTextFieldFocused: Bool

    init(
        configurations: [Configuration],
        selection: Binding<Configuration.ID?>,
        selectedType: Binding<ConfigurationSelectedType>,
        onCheckChangedListener: @escaping (Configuration, Bool) -> Void,
        onNewConfigurationCreatedListener: @escaping (ConfigurationSelectedType) -> Void,
        onUpdateConfigurationListener: @escaping (Configuration) -> Void,
        onRemoveConfigurationListener: @escaping (Configuration.ID) -> Void
    ) {
        self.configurations = configurations
        self.selection = selection
        self.selectedType = selectedType
        self.onCheckChangedListener = onCheckChangedListener
        self.onNewConfigurationCreatedListener = onNewConfigurationCreatedListener
        self.onUpdateConfigurationListener = onUpdateConfigurationListener
        self.onRemoveConfigurationListener = onRemoveConfigurationListener
    }

    var body: some View {
        VStack {
            HStack(spacing: 4) {
                Picker("", selection: selectedType) {
                    ForEach(ConfigurationSelectedType.allCases) { selectedType in
                        Text(selectedType.name)
                            .font(.callout)
                    }
                }
                .pickerStyle(.segmented)

                Button(action: {
                    shouldShowCreatedNewConfigurationPopup = true
                }) {
                    Image(systemName: "plus")
                        .font(.caption2)
                }
                .padding([.horizontal], 8)
                .popover(
                    isPresented: $shouldShowCreatedNewConfigurationPopup,
                    attachmentAnchor: .point(.bottom),
                    arrowEdge: .bottom,
                    content: {
                        ForEach([
                            ConfigurationSelectedType.text,
                            ConfigurationSelectedType.url,
                            ConfigurationSelectedType.execute,
                        ]) { type in
                            ConfigurationPopoverRow(
                                type: type,
                                onTapListener: {
                                    onNewConfigurationCreatedListener(type)
                                    shouldShowCreatedNewConfigurationPopup = false
                                }
                            )
                        }
                    }
                )
            }

            Table(
                of: Configuration.self,
                selection: selection,
                columns: {
                    TableColumn(R.string.localizable.settingsConfigurationLegendName()) { configuration in
                        let idx = configurations.firstIndex { $0 == configuration }!
                        let configuration = configurations[idx]
                        HStack(alignment: .center) {
                            Image(systemName: configuration.icon)
                                .frame(width: 20, height: 20)
                                .padding([.horizontal], 4)

                            if let editing, editing == configuration.id {
                                TextField(
                                    "",
                                    text: $editingValue,
                                    onCommit: {
                                        self.editing = nil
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
                    .width(220)

                    TableColumn(
                        R.string.localizable.settingsConfigurationLegendType(),
                        value: \.typeName
                    )
                    .width(50)

                    TableColumn(R.string.localizable.settingsConfigurationLegendEnabled()) { configuration in
                        let idx = configurations.firstIndex { $0 == configuration }!
                        let configuration = configurations[idx]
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
                if let selectedId = selection.wrappedValue {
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
                }
            }
        }
    }

    private func toggleEdit(at id: Configuration.ID) {
        editing = id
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

}
