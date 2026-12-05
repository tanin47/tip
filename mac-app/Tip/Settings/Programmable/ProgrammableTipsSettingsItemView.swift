import Settings
import SwiftUI

let programmableTipsSettingsViewController: () -> SettingsPane = {

    let paneView = AppSettings.Pane(
        identifier: .programmableTips,
        title: R.string.localizable.settingsConfigurationProgrammableTitle(),
        toolbarIcon: NSImage(systemSymbolName: "terminal", accessibilityDescription: nil)!
    ) {
        ProgrammableTipsSettingsItemView()
    }

    return paneView.asSettingsPane()
}

struct ProgrammableTipsSettingsItemView: View {

    @ObservedObject
    private var presenter: ProgrammableTipsSettingsItemPresenter

    @State
    private var shouldShowPermissionAlert: Bool = false

    @State
    private var shouldShowErrorAlert: Bool = false

    @State
    private var hasCopiedAiInstruction: Bool = false

    init() {
        self.presenter = ProgrammableTipsSettingsItemPresenter()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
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

            Divider()

            VStack(alignment: .leading, spacing: 8) {
                Text(R.string.localizable.settingsConfigurationProgrammableAiTitle())
                    .font(.title)
                    .bold()

                Text(R.string.localizable.settingsConfigurationProgrammableAiExplanation())
                    .multilineTextAlignment(.leading)
                    .lineSpacing(5)
                    .fixedSize(horizontal: false, vertical: true)

                ScrollView {
                    Text(ProgrammableTipsSettingsItemPresenter.aiInstruction)
                        .font(.system(size: 11, design: .monospaced))
                        .textSelection(.enabled)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(8)
                }
                .frame(height: 130)
                .border(.gray)

                Button(action: {
                    NSPasteboard.general.clearContents()
                    NSPasteboard.general.setString(
                        ProgrammableTipsSettingsItemPresenter.aiInstruction,
                        forType: .string
                    )
                    hasCopiedAiInstruction = true
                    DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
                        hasCopiedAiInstruction = false
                    }
                }) {
                    HStack(spacing: 4) {
                        Image(systemName: hasCopiedAiInstruction ? "checkmark" : "doc.on.doc")
                        Text(
                            hasCopiedAiInstruction
                                ? R.string.localizable.settingsConfigurationProgrammableAiCopied()
                                : R.string.localizable.settingsConfigurationProgrammableAiCopy()
                        )
                    }
                }
            }

            Divider()

            Text(
                LocalizedStringKey(
                    R.string.localizable.settingsConfigurationDocs()
                )
            )
            .font(.callout)
        }
        .frame(width: 700, alignment: .leading)
        .padding()
        .onAppear {
            presenter.checkScriptingFileState()
        }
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
