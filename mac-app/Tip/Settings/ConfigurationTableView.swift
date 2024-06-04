import Combine
import SwiftUI

struct ConfigurationTableView: View {

    private let configurations: [Configuration]
    private let selection: Binding<Configuration.ID?>
    private let onCheckChangedListener: (Configuration, Bool) -> Void
    private let rowBuilder: (Configuration) -> TableRow<Configuration>

    @State private var sortOrders = [KeyPathComparator(\Configuration.name)]

    init(
        configurations: [Configuration],
        selection: Binding<Configuration.ID?>,
        onCheckChangedListener: @escaping (Configuration, Bool) -> Void,
        rowBuilder: @escaping (Configuration) -> TableRow<Configuration>
    ) {
        self.configurations = configurations
        self.selection = selection
        self.onCheckChangedListener = onCheckChangedListener
        self.rowBuilder = rowBuilder
        self.sortOrders = sortOrders
    }

    var body: some View {
        Table(
            of: Configuration.self,
            selection: selection,
            columns: {
                TableColumn("Name") { configuration in
                    HStack(alignment: .center) {
                        Image(systemName: configuration.icon)
                            .frame(width: 20, height: 20)
                            .padding([.horizontal], 4)

                        Text(configuration.name)
                            .font(.body)
                    }
                }
                .width(200)

                TableColumn("Type", value: \.type.name)
                    .width(50)

                TableColumn("Enabled") { configuration in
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

extension Tip.ItemType {
    var name: String {
        switch self {
        case .text:
            return "Text"
        case .url:
            return "URL"
        case .execute:
            return "Execute"
        default:
            return ""
        }
    }
}
