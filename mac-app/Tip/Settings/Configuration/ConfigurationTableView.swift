import Combine
import SwiftUI

struct ConfigurationTableView: View {

    private let configurations: [Configuration]
    private let selection: Binding<Configuration.ID?>
    private let selectedType: Binding<ConfigurationSelectedType>
    private let onCheckChangedListener: (Configuration, Bool) -> Void
    private let rowBuilder: (Configuration) -> TableRow<Configuration>
    private let onNewConfigurationCreatedListener: (ConfigurationSelectedType) -> Void
    private let onEditConfigurationListener: (Configuration.ID) -> Void
    private let onRemoveConfigurationListener: (Configuration.ID) -> Void

    @State
    private var shouldShowCreatedNewConfigurationPopup = false

    init(
        configurations: [Configuration],
        selection: Binding<Configuration.ID?>,
        selectedType: Binding<ConfigurationSelectedType>,
        onCheckChangedListener: @escaping (Configuration, Bool) -> Void,
        rowBuilder: @escaping (Configuration) -> TableRow<Configuration>,
        onNewConfigurationCreatedListener: @escaping (ConfigurationSelectedType) -> Void,
        onEditConfigurationListener: @escaping (Configuration.ID) -> Void,
        onRemoveConfigurationListener: @escaping (Configuration.ID) -> Void
    ) {
        self.configurations = configurations
        self.selection = selection
        self.selectedType = selectedType
        self.onCheckChangedListener = onCheckChangedListener
        self.rowBuilder = rowBuilder
        self.onNewConfigurationCreatedListener = onNewConfigurationCreatedListener
        self.onEditConfigurationListener = onEditConfigurationListener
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
                        HStack(alignment: .center) {
                            Image(systemName: configuration.icon)
                                .frame(width: 20, height: 20)
                                .padding([.horizontal], 4)

                            Text(configuration.name)
                                .font(.body)
                        }
                    }
                    .width(200)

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
                        rowBuilder(configuration)
                    }
                }
            )
            .contextMenu {
                Button(action: {
                    if let selectedId = selection.wrappedValue {
                        onEditConfigurationListener(selectedId)
                    }
                }) {
                    Text("Edit")
                    Image(systemName: "pencil")
                }

                Button(action: {
                    if let selectedId = selection.wrappedValue {
                        onRemoveConfigurationListener(selectedId)
                    }
                }) {
                    Text("Delete")
                    Image(systemName: "trash")
                }
            }
        }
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
