import Combine
import SwiftUI

struct ConfigurationTableView: View {

    private let configurations: [Configuration]
    private let selection: Binding<Configuration.ID?>
    private let selectedType: Binding<ConfigurationSelectedType>
    private let onCheckChangedListener: (Configuration, Bool) -> Void
    private let rowBuilder: (Configuration) -> TableRow<Configuration>
    private let onNewConfigurationCreatedListener: (Tip.ItemType) -> Void

    @State private var sortOrders = [KeyPathComparator(\Configuration.name)]
    @State private var shouldShowCreatedNewConfigurationPopup = false

    init(
        configurations: [Configuration],
        selection: Binding<Configuration.ID?>,
        selectedType: Binding<ConfigurationSelectedType>,
        onCheckChangedListener: @escaping (Configuration, Bool) -> Void,
        rowBuilder: @escaping (Configuration) -> TableRow<Configuration>,
        onNewConfigurationCreatedListener: @escaping (Tip.ItemType) -> Void
    ) {
        self.configurations = configurations
        self.selection = selection
        self.selectedType = selectedType
        self.onCheckChangedListener = onCheckChangedListener
        self.rowBuilder = rowBuilder
        self.onNewConfigurationCreatedListener = onNewConfigurationCreatedListener
        self.sortOrders = sortOrders
    }

    var body: some View {
        VStack {
            HStack(spacing: 4) {
                Picker("", selection: selectedType) {
                    ForEach(ConfigurationSelectedType.allCases) { selectedType in
                        Text(selectedType.rawValue.capitalized)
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
                        ForEach([Tip.ItemType.text, Tip.ItemType.url, Tip.ItemType.execute], id: \.rawValue) {
                            itemType in
                            ConfigurationPopoverRow(
                                tipType: itemType,
                                onTapListener: {
                                    onNewConfigurationCreatedListener(itemType)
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
                        value: \.type.rawValue.capitalized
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
        }
    }
}

enum ConfigurationSelectedType: String, CaseIterable, Identifiable {
    case all
    case text
    case url
    case execute

    var id: ConfigurationSelectedType {
        return self
    }
}
