import Foundation
import RswiftResources
import SwiftUI

struct GeneralSettingsItemView: View {

    @ObservedObject
    private var presenter: GeneralSettingsItemPresenter

    @State
    var tipEditingValue: String = R.string.localizable.settingsGeneralStartingWords()

    init(_ presenter: GeneralSettingsItemPresenter) {
        self.presenter = presenter
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 32) {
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

                if presenter.hasFirstTipEnabled {
                    Label(
                        title: {
                            Text(R.string.localizable.settingsGeneralTestSuccessMessage())
                                .lineSpacing(5)
                        },
                        icon: { Image(systemName: "checkmark.circle.fill") }
                    )
                    .foregroundColor(.green)
                }
            }

            Spacer()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .onAppear {
            presenter.register()
        }
    }
}
