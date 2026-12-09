import Foundation
import RswiftResources
import SwiftUI

struct ConfigurationTableView: View {

    private let configurations: [Configuration]
    private let selection: Binding<Configuration.ID?>
    private let selectedType: Binding<ConfigurationSelectedType>
    private let onCheckChangedListener: (Configuration, Bool) -> Void

    init(
        configurations: [Configuration],
        selection: Binding<Configuration.ID?>,
        selectedType: Binding<ConfigurationSelectedType>,
        onCheckChangedListener: @escaping (Configuration, Bool) -> Void
    ) {
        self.configurations = configurations
        self.selection = selection
        self.selectedType = selectedType
        self.onCheckChangedListener = onCheckChangedListener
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
                            TipIcon(name: configuration.icon)

                            Text(configuration.name)
                                .font(.body)
                        }
                    }
                    .width(180)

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
        }
    }
}

enum ConfigurationSelectedType: Int, CaseIterable, Identifiable {
    case all = 15  // 1111

    case text = 1  // 1 << 0
    case url = 2  // 1 << 1
    case execute = 4  // 1 << 2
    case chat = 8  // 1 << 3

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
        case .chat:
            return "AI chat"
        }
    }

    var defaultName: String {
        switch self {
        case .execute:
            return R.string.localizable.settingsConfigurationNewExecuteTitle()
        case .url:
            return R.string.localizable.settingsConfigurationNewURLTitle()
        case .chat:
            return R.string.localizable.settingsConfigurationNewChatTitle()
        default:
            fatalError("Do not support creating these types yet")
        }
    }

    static var supportedConfiguration: [ConfigurationSelectedType] {
        return [.url, .execute, .chat]
    }
}
