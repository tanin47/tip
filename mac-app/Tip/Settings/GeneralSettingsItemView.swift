import SwiftUI

struct GeneralSettingsItemView: View {

    @ObservedObject
    private var presenter: GeneralSettingsPresenter

    init(_ persenter: GeneralSettingsPresenter) {
        self.presenter = persenter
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
            }
            .padding()

            Divider()

            VStack(alignment: .leading, spacing: 16) {
                let providerPath = UserDefaults.standard.string(forKey: "provider")!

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
                    Text(providerPath)
                        .font(.system(size: 12, design: .monospaced))
                        .textSelection(.enabled)

                    Button("Copy to clipboard") {
                        NSPasteboard.general.clearContents()
                        NSPasteboard.general.setString(providerPath, forType: .string)
                    }
                    .controlSize(.small)
                }

                if !FileManager.default.fileExists(atPath: providerPath) {
                    Text(
                        "The custom script doesn't exist. Create one if you want to program your tips."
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
    }
}
