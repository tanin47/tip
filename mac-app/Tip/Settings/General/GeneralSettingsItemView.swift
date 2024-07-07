import Foundation
import SwiftUI

struct GeneralSettingsItemView: View {

    @ObservedObject
    private var presenter: GeneralSettingsItemPresenter

    @State
    var tipEditingValue: String = ""

    init(_ presenter: GeneralSettingsItemPresenter) {
        self.presenter = presenter
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("How to use Tips")
                .font(.title)
                .bold()

            HStack(spacing: 8) {
                Text("Set the shortcut to activate Tip at Keyboard Shortcut > Services > Text > Tip")

                Button("Go to Keyboard Shortcuts") {
                    NSWorkspace.shared.open(
                        URL(string: "x-apple.systempreferences:com.apple.Keyboard-Settings.extension?Shortcuts")!
                    )
                }
            }

            Text("Try out your first Tip")
                .font(.title)
                .bold()

            TextField(
                "You can try to write anything here...",
                text: $tipEditingValue
            )
            .lineLimit(1)
            .border(.gray)

            HStack(spacing: 20) {
                Text(tipEditingValue.isEmpty ? " " : tipEditingValue)
                    .font(.system(size: 12, design: .monospaced))
                    .textSelection(.enabled)
                    .padding([.all], 4)
                    .border(.gray)

                if presenter.hasFirstTipEnabled {
                    Label(
                        title: { Text("Congratulations! You have created your first Tip") },
                        icon: { Image(systemName: "checkmark.circle.fill") }
                    )
                    .foregroundColor(.green)
                } else {
                    Label(
                        title: { Text("Highlight text on the left and enable with your shortcut to activate Tip") },
                        icon: { Image(systemName: "questionmark.circle.fill") }
                    )
                    .foregroundColor(.orange)
                }
            }

            Spacer()
                .frame(maxHeight: .infinity)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .onAppear {
            presenter.register()
        }
    }
}
