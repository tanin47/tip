import Settings
import SwiftUI

let builtInTipsSettingsViewController: (TipDatabase) -> SettingsPane = { database in

    let paneView = AppSettings.Pane(
        identifier: .builtInTips,
        title: R.string.localizable.settingsConfigurationBuiltInTitle(),
        toolbarIcon: NSImage(systemSymbolName: "list.bullet.rectangle", accessibilityDescription: nil)!
    ) {
        BuiltInTipsSettingsItemView(database)
    }

    return paneView.asSettingsPane()
}

struct BuiltInTipsSettingsItemView: View {

    @ObservedObject
    private var presenter: BuiltInTipsSettingsItemPresenter

    @State
    private var shouldShowCreatedNewConfigurationPopup = false

    init(_ database: TipDatabase) {
        self.presenter = BuiltInTipsSettingsItemPresenter(database: database)
    }

    var body: some View {
        VStack(alignment: .leading) {
            HStack(alignment: .center, spacing: 8) {
                Text(R.string.localizable.settingsConfigurationBuiltInTitle())
                    .font(.title)
                    .bold()

                Spacer()

                Button(action: {
                    shouldShowCreatedNewConfigurationPopup = true
                }) {
                    HStack {
                        Image(systemName: "plus")
                            .font(.caption2)

                        Text(
                            R.string.localizable.settingsConfigurationBuiltInAdd()
                        )
                    }
                }
                .popover(
                    isPresented: $shouldShowCreatedNewConfigurationPopup,
                    attachmentAnchor: .point(.bottom),
                    arrowEdge: .bottom,
                    content: {
                        VStack(alignment: .leading, spacing: 0) {
                            ForEach(ConfigurationSelectedType.supportedConfiguration) { type in
                                ConfigurationPopoverRow(
                                    configurationType: type,
                                    onTapListener: {
                                        presenter.addDefaultConfiguration(for: type)
                                        shouldShowCreatedNewConfigurationPopup = false
                                    }
                                )
                            }
                        }
                    }
                )
            }

            HStack(spacing: 0) {
                ConfigurationTableView(
                    configurations: presenter.filteredConfigurations,
                    selection: presenter.selection,
                    selectedType: presenter.configurationType,
                    editing: presenter.editing,
                    onCheckChangedListener: { configuration, isEnabled in
                        presenter.update(configuration: configuration, with: isEnabled)
                    },
                    onUpdateConfigurationListener: { configuration in
                        presenter.update(configuration: configuration, with: configuration.name)
                    },
                    onRemoveConfigurationListener: { id in
                        presenter.deleteConfiguration(for: id)
                    }
                )
                .frame(width: 335)

                Divider()

                if let selectedConfiguration = presenter.selectedConfiguration {
                    ConfigurationTableDetailView(
                        selectedConfiguration,
                        onUpdateConfigurationListener: { configuration in
                            presenter.update(newConfiguration: configuration)
                        },
                        onRemoveConfigurationListener: { id in
                            presenter.deleteConfiguration(for: id)
                        }
                    )
                } else {
                    ZStack(alignment: .center) {
                        Text(R.string.localizable.settingsConfigurationEmptyText())
                            .font(.title2)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            }
            .border(.gray)

            Text(
                LocalizedStringKey(
                    R.string.localizable.settingsConfigurationDocs()
                )
            )
            .font(.callout)
            .padding([.vertical], 4)
        }
        .frame(width: 700, height: 500)
        .padding()
    }
}

extension View {

    func beginOpenPanel(
        onResultOK: @escaping (NSOpenPanel) -> Void,
        onError: @escaping (NSOpenPanel) -> Void,
        onCancel: ((NSOpenPanel) -> Void)? = nil
    ) {
        let openPanel = NSOpenPanel()
        openPanel.directoryURL = ExternalTipper.Constants.scriptDir
        openPanel.allowsMultipleSelection = false
        openPanel.canChooseDirectories = true
        openPanel.canCreateDirectories = false
        openPanel.canChooseFiles = false
        openPanel.begin { result in
            if result == .OK {
                if openPanel.url == ExternalTipper.Constants.scriptDir {
                    handleURLReceivedFromOpenPanel(ExternalTipper.Constants.scriptDir)
                    onResultOK(openPanel)
                } else {
                    onError(openPanel)
                }
            } else {
                onCancel?(openPanel)
            }
        }
    }

    private func handleURLReceivedFromOpenPanel(_ url: URL) {
        let _ = try? url.bookmarkData(options: .withSecurityScope, includingResourceValuesForKeys: nil, relativeTo: nil)
        guard url.startAccessingSecurityScopedResource() else {
            // TODO: Maybe we should not crash ....
            fatalError("Failed starting to access security scoped resource for: \(url.path)")
        }
        url.stopAccessingSecurityScopedResource()
    }
}
