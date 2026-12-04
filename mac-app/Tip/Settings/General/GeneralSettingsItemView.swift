import Foundation
import RswiftResources
import Settings
import SwiftUI

let GeneralSettingsViewController: () -> SettingsPane = {

    let paneView = AppSettings.Pane(
        identifier: .General,
        title: R.string.localizable.settingsGeneralHeading(),
        toolbarIcon: NSImage(systemSymbolName: "gearshape", accessibilityDescription: nil)!
    ) {
        GeneralSettingsItemView()
    }

    return paneView.asSettingsPane()
}

struct GeneralSettingsItemView: View {

    @ObservedObject
    private var presenter: GeneralSettingsItemPresenter

    @State
    var tipEditingValue: String = R.string.localizable.settingsGeneralStartingWords()

    init() {
        self.presenter = GeneralSettingsItemPresenter()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 32) {
            HStack(alignment: .firstTextBaseline) {
                Text(R.string.localizable.appName)
                    .font(.title2)
                    .bold()

                if let versionNumber = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String,
                    let versionBuild = Bundle.main.infoDictionary?["CFBundleVersion"] as? String
                {
                    Text("\(versionNumber) (\(versionBuild))")
                        .font(.title)
                        .onTapGesture {
                            let pboard = NSPasteboard.general
                            pboard.clearContents()
                            pboard.setString("\(versionNumber) (\(versionBuild))", forType: .string)
                        }
                }

                Link("programmabletooltip.com", destination: URL(string: "https://programmabletooltip.com")!)

                Spacer()
            }

            VStack(alignment: .leading, spacing: 8) {
                Text(R.string.localizable.settingsGeneralSetup())
                    .font(.title)
                    .bold()

                HStack {
                    Text(LocalizedStringKey(R.string.localizable.settingsGeneralKeyboardShortcutsTitle()))

                    Button(R.string.localizable.settingsGeneralKeyboardShortcutsOpen()) {
                        NSWorkspace.shared.open(
                            URL(string: "x-apple.systempreferences:com.apple.Keyboard-Settings.extension?Shortcuts")!
                        )
                    }
                }

                Text(LocalizedStringKey(R.string.localizable.settingsGeneralKeyboardShortcutsServices()))
                Text(LocalizedStringKey(R.string.localizable.settingsGeneralKeyboardShortcutsServicesText()))
                Text(LocalizedStringKey(R.string.localizable.settingsGeneralKeyboardShortcutsServicesConfigure()))
            }

            Divider()

            VStack(alignment: .leading, spacing: 16) {
                Text(R.string.localizable.settingsGeneralTestTitle())
                    .font(.title)
                    .bold()

                Text(R.string.localizable.settingsGeneralTestSelectText())

                TextField(
                    R.string.localizable.settingsGeneralTestPlaceholder(),
                    text: $tipEditingValue
                )
                .font(.title)

                Text(R.string.localizable.settingsGeneralTestOpenShortcut())
                Text(LocalizedStringKey(R.string.localizable.settingsGeneralTestOpenExplanation()))
                    .lineSpacing(5.0)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)

                if presenter.hasFirstTipEnabled {
                    Label(
                        title: {
                            Text(R.string.localizable.settingsGeneralTestSuccessMessage())
                                .lineSpacing(5)
                        },
                        icon: { Image(systemName: "checkmark.circle.fill") }
                    )
                    .foregroundColor(.green)
                    .lineSpacing(5.0)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding([.vertical], 8)
                }
            }
        }
        .frame(width: 600)
        .padding()
        .onAppear {
            presenter.register()
        }
    }
}
