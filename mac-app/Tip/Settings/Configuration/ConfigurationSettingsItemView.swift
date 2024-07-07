import SwiftUI

struct ConfigurationSettingsItemView: View {

    @ObservedObject
    private var presenter: ConfigurationSettingsItemPresenter

    @State
    private var shouldShowPermissionAlert: Bool = false

    @State
    private var shouldShowErrorAlert: Bool = false

    @State
    private var hasPermissionGiven: Bool = false

    @State
    private var shouldShowCreatedNewConfigurationPopup = false

    init(_ presenter: ConfigurationSettingsItemPresenter) {
        self.presenter = presenter

        hasPermissionGiven = ExternalTipper.Constants.ScriptDir.startAccessingSecurityScopedResource()
    }

    var body: some View {
        VStack(alignment: .leading) {
            HStack(alignment: .center, spacing: 8) {
                Text("Pre-configured tips")
                    .font(.title)
                    .bold()

                Spacer()

                Button(action: {
                    shouldShowCreatedNewConfigurationPopup = true
                }) {
                    HStack {
                        Image(systemName: "plus")
                            .font(.caption2)

                        Text("Add pre-configured tip")
                    }
                }
                .popover(
                    isPresented: $shouldShowCreatedNewConfigurationPopup,
                    attachmentAnchor: .point(.bottom),
                    arrowEdge: .bottom,
                    content: {
                        VStack(alignment: .leading, spacing: 0) {
                            ForEach([
                                ConfigurationSelectedType.text,
                                ConfigurationSelectedType.url,
                                ConfigurationSelectedType.execute,
                            ]) { type in
                                ConfigurationPopoverRow(
                                    type: type,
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
                .frame(minWidth: 370)

                if let selectedConfiguration = presenter.selectedConfiguration {
                    ConfigurationTableDetailView(
                        selectedConfiguration,
                        onUpdateConfigurationListener: { configuration in
                            presenter.update(newConfiguration: configuration)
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

            if !hasPermissionGiven {
                Text(
                    "For execute tip to work properly, you must give the write access to the application script folder by selecting it"
                )
                .multilineTextAlignment(.leading)
                .lineSpacing(10)
                .fixedSize(horizontal: false, vertical: true)
                .padding([.vertical], 8)

                HStack(spacing: 8) {
                    Text(ExternalTipper.Constants.ScriptDir.path)
                        .font(.system(size: 12, design: .monospaced))
                        .textSelection(.enabled)

                    Button("Open folder to give Tip access") {
                        beginOpenPanel(
                            onResultOK: { openPanel in
                                shouldShowPermissionAlert = true
                            },
                            onError: { openPanel in
                                shouldShowErrorAlert = true
                            }
                        )
                    }
                    .controlSize(.small)
                }
                .disabled(hasPermissionGiven)
                .alert(
                    "You are all set!",
                    isPresented: $shouldShowPermissionAlert,
                    actions: {
                        Button("OK") {
                            hasPermissionGiven = true
                        }
                    },
                    message: {
                        Text("Execute Tip should work properly. Try to highlight scriptable text and run tip again")
                            .font(.body)
                    }
                )
                .alert(
                    "Error",
                    isPresented: $shouldShowErrorAlert,
                    actions: {
                        Button("OK") {
                            hasPermissionGiven = false
                        }
                    },
                    message: {
                        Text(
                            "You must select the folder: \(ExternalTipper.Constants.ScriptDir.path)"
                        )
                        .font(.body)
                    }
                )
            }

            Divider()

            VStack(alignment: .leading, spacing: 8) {
                Text("Programmable tips")
                    .font(.title)
                    .bold()

                Text(
                    "Using your favorite programming language, you can write your own custom script that provides tips based on the selected text. Your custom script must locate at the following location:"
                )
                .multilineTextAlignment(.leading)
                .lineSpacing(5)
                .fixedSize(horizontal: false, vertical: true)

                HStack(spacing: 8) {
                    Text(ExternalTipper.Constants.ProviderPath.path)
                        .font(.system(size: 12, design: .monospaced))
                        .textSelection(.enabled)

                    Button("Copy to clipboard") {
                        NSPasteboard.general.clearContents()
                        NSPasteboard.general.setString(
                            ExternalTipper.Constants.ProviderPath.path,
                            forType: .string
                        )
                    }
                    .controlSize(.small)
                }

                if !FileManager.default.fileExists(atPath: ExternalTipper.Constants.ProviderPath.path) {
                    VStack(alignment: .leading) {
                        Text(
                            "The custom script doesn't exist. Create one if you want to program your tips. Or you can install a provided script as starter by selecting script folder from copy button"
                        )
                        .foregroundColor(.orange)
                        .multilineTextAlignment(.leading)
                        .lineSpacing(5)
                        .fixedSize(horizontal: false, vertical: true)

                        Button("Click here to open the script folder to install an example custom script") {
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
                                            atPath: ExternalTipper.Constants.ProviderPath.path,
                                            contents: Data(contentsOf: providerURL),
                                            attributes: [FileAttributeKey.posixPermissions: NSNumber(value: 0o755)]
                                        )
                                        shouldShowPermissionAlert = true
                                    } catch {
                                        print(error)
                                    }

                                    url.stopAccessingSecurityScopedResource()
                                },
                                onError: { openPanel in
                                    shouldShowErrorAlert = true
                                }
                            )
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(.orange)
                    }
                    .padding()
                    .border(.orange)
                } else if !FileManager.default.isExecutableFile(
                    atPath: ExternalTipper.Constants.ProviderPath.path
                ) {
                    VStack(alignment: .leading) {
                        Text(
                            "The custom script is not executable. Please add the executable permission using the command below:"
                        )
                        .foregroundColor(.red)
                        .multilineTextAlignment(.leading)
                        .lineSpacing(5)
                        .fixedSize(horizontal: false, vertical: true)

                        HStack {
                            let cmd = "chmod 755 \(ExternalTipper.Constants.ProviderPath.path)"
                            Text(cmd)
                                .font(.system(size: 12, design: .monospaced))
                                .foregroundColor(.red)
                                .textSelection(.enabled)

                            Button("Copy to clipboard") {
                                NSPasteboard.general.clearContents()
                                NSPasteboard.general.setString(cmd, forType: .string)
                            }
                            .controlSize(.small)
                            .buttonStyle(.borderedProminent)
                            .tint(.red)
                        }

                        Button("Click here to open the script folder and add the executable permission") {
                            beginOpenPanel(
                                onResultOK: { openPanel in
                                    guard let url = openPanel.url, url.startAccessingSecurityScopedResource() else {
                                        return
                                    }

                                    do {
                                        try FileManager.default.setAttributes(
                                            [FileAttributeKey.posixPermissions: NSNumber(value: 0o755)],
                                            ofItemAtPath: ExternalTipper.Constants.ProviderPath.path
                                        )
                                        shouldShowPermissionAlert = true
                                    } catch {
                                        print(error)
                                    }

                                    url.stopAccessingSecurityScopedResource()
                                },
                                onError: { openPanel in
                                    shouldShowErrorAlert = true
                                }
                            )
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(.red)
                    }
                    .padding()
                    .border(.red)
                }

                HStack(spacing: 8) {
                    if FileManager.default.fileExists(atPath: ExternalTipper.Constants.ProviderPath.path) {
                        Button("Open the script in an editor") {
                            Process.openTextEditor(
                                URL(fileURLWithPath: ExternalTipper.Constants.ProviderPath.path)
                            )
                        }
                    }

                    Button("Show log") {
                        NotificationCenter.default.post(
                            name: TipAppDelegate.Constants.OpenLogNotification,
                            object: nil
                        )
                    }
                }
            }
        }
        .padding()
        .onAppear {
            ExternalTipper.Constants.ScriptDir.stopAccessingSecurityScopedResource()
        }
    }

    private func beginOpenPanel(
        onResultOK: @escaping (NSOpenPanel) -> Void,
        onError: @escaping (NSOpenPanel) -> Void,
        onCancel: ((NSOpenPanel) -> Void)? = nil
    ) {
        let openPanel = NSOpenPanel()
        openPanel.directoryURL = ExternalTipper.Constants.ScriptDir
        openPanel.allowsMultipleSelection = false
        openPanel.canChooseDirectories = true
        openPanel.canCreateDirectories = false
        openPanel.canChooseFiles = false
        openPanel.begin { result in
            if result == .OK {
                if openPanel.url == ExternalTipper.Constants.ScriptDir {
                    handleURLReceivedFromOpenPanel(ExternalTipper.Constants.ScriptDir)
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
