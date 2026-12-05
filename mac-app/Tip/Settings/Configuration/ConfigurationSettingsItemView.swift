import Settings
import SwiftUI

let configurationSettingsViewController: (TipDatabase) -> SettingsPane = { database in

    let paneView = AppSettings.Pane(
        identifier: .configuration,
        title: R.string.localizable.settingsConfigurationHeading(),
        toolbarIcon: NSImage(systemSymbolName: "info.circle", accessibilityDescription: nil)!
    ) {
        ConfigurationSettingsItemView(database)
    }

    return paneView.asSettingsPane()
}

struct ConfigurationSettingsItemView: View {

    @ObservedObject
    private var presenter: ConfigurationSettingsItemPresenter

    @State
    private var shouldShowPermissionAlert: Bool = false

    @State
    private var shouldShowErrorAlert: Bool = false

    @State
    private var shouldShowCreatedNewConfigurationPopup = false

    init(_ database: TipDatabase) {
        self.presenter = ConfigurationSettingsItemPresenter(database: database)
    }

    var body: some View {
        VStack(alignment: .leading) {
            HStack(alignment: .center, spacing: 8) {
                Text(R.string.localizable.settingsConfigurationPreconfiguredTitle())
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
                            R.string.localizable.settingsConfigurationPreconfiguredAdd()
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

            NavigationView {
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
                .frame(minWidth: 335)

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

            Divider()

            VStack(alignment: .leading, spacing: 8) {
                Text(R.string.localizable.settingsConfigurationProgrammableTitle())
                    .font(.title)
                    .bold()

                Text(R.string.localizable.settingsConfigurationProgrammableExplanation())
                    .multilineTextAlignment(.leading)
                    .lineSpacing(5)
                    .fixedSize(horizontal: false, vertical: true)

                HStack(spacing: 8) {
                    Text(ExternalTipper.Constants.providerPath.path)
                        .font(.system(size: 12, design: .monospaced))
                        .textSelection(.enabled)

                    Button(R.string.localizable.settingsConfigurationProgrammableCopy()) {
                        NSPasteboard.general.clearContents()
                        NSPasteboard.general.setString(
                            ExternalTipper.Constants.providerPath.path,
                            forType: .string
                        )
                    }
                    .controlSize(.small)
                }

                switch presenter.scriptingFileState {
                case .unknown:
                    EmptyView()
                case .fileDoesntExist(let hasPermission):
                    viewForFileDoesntExist(hasPermission)
                case .fileExistButNotExecutable:
                    viewForFileExistButNotExecutable()
                case .normal:
                    viewForNormal()
                }
            }
        }
        .frame(width: 700, height: 500)
        .padding()
    }

    func viewForFileDoesntExist(_ hasPermission: Bool) -> some View {
        VStack(alignment: .leading) {
            Text(R.string.localizable.settingsConfigurationProgrammableDoesntExist())
                .foregroundColor(.orange)
                .multilineTextAlignment(.leading)
                .lineSpacing(5)
                .fixedSize(horizontal: false, vertical: true)

            if hasPermission {
                Button(R.string.localizable.settingsConfigurationProgrammableInstall()) {
                    do {
                        let url = ExternalTipper.Constants.providerPath
                        guard url.startAccessingSecurityScopedResource(),
                            let providerURL = Bundle.main.url(
                                forResource: "provider",
                                withExtension: "script"
                            )
                        else {
                            return
                        }

                        try FileManager.default.createFile(
                            atPath: url.path,
                            contents: Data(contentsOf: providerURL),
                            attributes: [FileAttributeKey.posixPermissions: NSNumber(value: 0o755)]
                        )
                    } catch {
                        print(error)
                    }
                    presenter.checkScriptingFileState()
                }
                .buttonStyle(.borderedProminent)
                .tint(.orange)
            } else {
                Button(R.string.localizable.settingsConfigurationProgrammableOpenFolderAndInstall()) {
                    beginOpenPanel(
                        onResultOK: { openPanel in
                            guard let url = openPanel.url, url.startAccessingSecurityScopedResource(),
                                let providerURL = Bundle.main.url(
                                    forResource: "provider",
                                    withExtension: "script"
                                )
                            else {
                                return
                            }

                            do {
                                try FileManager.default.createFile(
                                    atPath: ExternalTipper.Constants.providerPath.path,
                                    contents: Data(contentsOf: providerURL),
                                    attributes: [FileAttributeKey.posixPermissions: NSNumber(value: 0o755)]
                                )
                                shouldShowPermissionAlert = true
                            } catch {
                                print(error)
                            }

                            url.stopAccessingSecurityScopedResource()
                            presenter.checkScriptingFileState()
                        },
                        onError: { openPanel in
                            shouldShowErrorAlert = true
                            presenter.checkScriptingFileState()
                        }
                    )

                }
                .buttonStyle(.borderedProminent)
                .tint(.orange)
            }
        }
        .padding()
        .border(.orange)
    }

    func viewForFileExistButNotExecutable() -> some View {
        VStack(alignment: .leading) {
            Text(R.string.localizable.settingsConfigurationProgrammableNonExecutable())
                .foregroundColor(.red)
                .multilineTextAlignment(.leading)
                .lineSpacing(5)
                .fixedSize(horizontal: false, vertical: true)

            HStack(spacing: 4) {
                let cmd = "chmod 755 \(ExternalTipper.Constants.providerPath.path)"
                Text(cmd)
                    .font(.system(size: 12, design: .monospaced))
                    .foregroundColor(.red)
                    .textSelection(.enabled)

                Button(R.string.localizable.settingsConfigurationProgrammableCopy()) {
                    NSPasteboard.general.clearContents()
                    NSPasteboard.general.setString(cmd, forType: .string)
                }
                .controlSize(.small)
                .buttonStyle(.borderedProminent)
                .tint(.red)

                Button(action: {
                    presenter.checkScriptingFileState()
                }) {
                    HStack(spacing: 4) {
                        Image(systemName: "arrow.clockwise")
                        Text(R.string.localizable.settingsConfigurationProgrammableRecheck())
                    }
                }
                .controlSize(.small)
                .buttonStyle(.borderedProminent)
                .tint(.red)
            }
        }
        .padding()
        .border(.red)
    }

    func viewForNormal() -> some View {
        HStack(spacing: 8) {
            if FileManager.default.fileExists(atPath: ExternalTipper.Constants.providerPath.path) {
                Button(R.string.localizable.settingsConfigurationProgrammableEdit()) {
                    Process.openTextEditor(
                        URL(fileURLWithPath: ExternalTipper.Constants.providerPath.path)
                    )
                }
            }

            Button(R.string.localizable.settingsConfigurationProgrammableLog()) {
                NotificationCenter.default.post(
                    name: TipAppDelegate.Constants.openLogNotification,
                    object: nil
                )
            }
        }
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
