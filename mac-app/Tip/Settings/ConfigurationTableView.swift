import Combine
import SwiftUI

struct ConfigurationTableView: View {

    let configurations: [Configuration]
    let onCheckChangedListener: (Configuration, Bool) -> Void

    @State private var sortOrders = [KeyPathComparator(\Configuration.name)]
    @State private var selection: Configuration.ID?

    var body: some View {
        Table(
            configurations,
            selection: $selection,
            sortOrder: $sortOrders,
            columns: {
                TableColumn("Name") { configuration in
                    HStack(alignment: .center) {
                        Image(systemName: configuration.icon)
                            .frame(width: 20, height: 20)
                            .padding([.horizontal], 4)

                        Text(configuration.name)
                            .bold()
                    }
                }
                .width(200)

                TableColumn("Type") { configuration in
                    Text(configuration.type.name)
                }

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
            }
        )
    }

}

extension TipItemType {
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
