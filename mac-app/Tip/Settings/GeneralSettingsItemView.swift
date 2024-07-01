import SwiftUI

struct GeneralSettingsItemView: View {

    @ObservedObject
    private var presenter: GeneralSettingsPresenter

    private let scriptPath = try! FileManager.default.url(
        for: .applicationScriptsDirectory,
        in: .userDomainMask,
        appropriateFor: nil,
        create: true
    )

    @State
    private var shouldShowPermissionAlert: Bool = false

    @State
    private var shouldShowErrorAlert: Bool = false

    @State
    private var hasPermissionGiven: Bool = false

    init(_ persenter: GeneralSettingsPresenter) {
        self.presenter = persenter

        hasPermissionGiven = scriptPath.startAccessingSecurityScopedResource()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            VStack(alignment: .leading) {
                Text("Pre-configured tips")
                    .font(.title)
                    .bold()

                NavigationView {
                    ConfigurationTableView(
                        configurations: presenter.filteredConfigurations,
                        selection: presenter.selection,
                        selectedType: presenter.configurationType,
                        editing: presenter.editing,
                        onCheckChangedListener: { configuration, isEnabled in
                            presenter.update(configuration: configuration, with: isEnabled)
                        },
                        onNewConfigurationCreatedListener: { itemType in
                            presenter.addDefaultConfiguration(for: itemType)
                        },
                        onUpdateConfigurationListener: { configuration in
                            presenter.update(configuration: configuration, with: configuration.name)
                        },
                        onRemoveConfigurationListener: { id in
                            presenter.deleteConfiguration(for: id)
                        }
                    )
                    .frame(minWidth: 370)

                    ConfigurationTableDetailView(
                        configuration: presenter.selectedConfiguration,
                        onUpdateConfigurationListener: { configuration in
                            presenter.update(newConfiguration: configuration)
                        },
                        onConfigurationItemChanged: { newValue in
                            //                        presenter.update(
                            //                            configuration: selectedConfiguration
                            //                        )
                        }
                    )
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
                        Text(scriptPath.path)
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
                                "You must select the corect folder \(scriptPath.path) for execute tip to work correctly"
                            )
                            .font(.body)
                        }
                    )
                }
            }
            .padding()

            Divider()
                .padding([.all], 4)

            VStack(alignment: .leading, spacing: 8) {
                Text("Programmable tips")
                    .font(.title)
                    .bold()

                Text(
                    "Using your favorite programming language, you can write your own custom script that provides tips based on the selected text. Your custom script must locate at the following location:"
                )
                .multilineTextAlignment(.leading)
                .lineSpacing(10)
                .fixedSize(horizontal: false, vertical: true)

                HStack(spacing: 8) {
                    Text(scriptPath.path)
                        .font(.system(size: 12, design: .monospaced))
                        .textSelection(.enabled)

                    Button("Copy to clipboard") {
                        NSPasteboard.general.clearContents()
                        NSPasteboard.general.setString(scriptPath.path, forType: .string)
                    }
                    .controlSize(.small)
                }

                let providerPath = UserDefaults.standard.string(forKey: "provider")!
                if !FileManager.default.fileExists(atPath: providerPath) {
                    Text(
                        "The custom script doesn't exist. Create one if you want to program your tips. Or you can install a provided script as starter by selecting script folder from copy button"
                    )
                    .foregroundColor(.orange)
                } else if !FileManager.default.isExecutableFile(atPath: providerPath) {
                    VStack(alignment: .leading) {
                        Text(
                            "The custom script is not executable. Please add the executable permission using the command below:"
                        )
                        .foregroundColor(.red)

                        HStack {
                            let cmd = "chmod 755 \(UserDefaults.standard.string(forKey: "provider")!)"
                            Text(cmd)
                                .font(.system(size: 12, design: .monospaced))
                                .foregroundColor(.red)
                                .textSelection(.enabled)

                            Button("Copy to clipboard") {
                                NSPasteboard.general.clearContents()
                                NSPasteboard.general.setString(cmd, forType: .string)
                            }
                            .controlSize(.small)
                        }
                    }
                    .padding()
                    .border(.red)
                }

                HStack(spacing: 8) {
                    if FileManager.default.fileExists(atPath: providerPath) {
                        Button("Open the script in an editor") {
                            Process.launchedProcess(
                                launchPath: "/usr/bin/open",
                                arguments: [
                                    "-a",
                                    "TextEdit",
                                    UserDefaults.standard.string(forKey: "provider")!,
                                ]
                            )
                        }
                    } else {
                        Button("Select folder to install a provided script") {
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
                                        let destinationURL = url.appendingPathComponent("provider.script")

                                        try FileManager.default.createFile(
                                            atPath: destinationURL.path,
                                            contents: Data(contentsOf: providerURL),
                                            attributes: [FileAttributeKey.posixPermissions: NSNumber(value: 0o777)]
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
                    }

                    Button("Show logs") {
                    }
                }

                // TODO: Move to the log panel
                //                if let info = presenter.tipperExecutedInfo {
                //                    VStack(alignment: .leading) {
                //                        Text("Last execution")
                //
                //                        HStack {
                //                            Text("Command:")
                //                                .bold()
                //
                //                            Text(
                //                                "\(UserDefaults.standard.string(forKey: "provider")!) \(info.args.joined(separator: " "))"
                //                            )
                //                        }
                //
                //                        HStack {
                //                            Text("Standard Output:")
                //                                .bold()
                //
                //                            Text(String(decoding: info.stdout, as: UTF8.self))
                //                        }
                //
                //                        HStack {
                //                            Text("Standard Error:")
                //                                .bold()
                //
                //                            Text(String(decoding: info.stderr, as: UTF8.self))
                //                        }
                //                    }
                //                }
            }
            .padding()
        }
        .onAppear {
            scriptPath.stopAccessingSecurityScopedResource()
        }
    }

    private func beginOpenPanel(
        onResultOK: @escaping (NSOpenPanel) -> Void,
        onError: @escaping (NSOpenPanel) -> Void,
        onCancel: ((NSOpenPanel) -> Void)? = nil
    ) {
        let openPanel = NSOpenPanel()
        openPanel.directoryURL = scriptPath
        openPanel.allowsMultipleSelection = false
        openPanel.canChooseDirectories = true
        openPanel.canCreateDirectories = false
        openPanel.canChooseFiles = false
        openPanel.begin { result in
            if result == .OK {
                if openPanel.url == scriptPath {
                    handleURLReceivedFromOpenPanel(scriptPath)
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
