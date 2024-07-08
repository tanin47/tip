import Foundation
import SwiftUI

struct GeneralSettingsItemView: View {

    @ObservedObject
    private var presenter: GeneralSettingsItemPresenter

    @State
    var tipEditingValue: String = "Phoenix Dragon Garuda"

    init(_ presenter: GeneralSettingsItemPresenter) {
        self.presenter = presenter
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 32) {
            VStack(alignment: .leading, spacing: 8) {
                Text("Set up the shortcut")
                    .font(.title)
                    .bold()

                HStack {
                    Text("1. Go to **Keyboard Shortcuts**:")

                    Button("Click here to go to Keyboard Shortcuts") {
                        NSWorkspace.shared.open(
                            URL(string: "x-apple.systempreferences:com.apple.Keyboard-Settings.extension?Shortcuts")!
                        )
                    }
                }

                Text("2. Click on **Services** on the left menu.")
                Text("3. Expand the **Text** section.")
                Text("4. Configure the shortcut for: **Programmable Tooltip: Open the tooltip**")
            }

            Divider()

            VStack(alignment: .leading, spacing: 16) {
                Text("Test the tooltip")
                    .font(.title)
                    .bold()

                Text("1. Select the text in the below textbox.")

                TextField(
                    "Write any text...",
                    text: $tipEditingValue
                )
                .font(.title)

                Text("2. Open the tooltip by pressing the shortcut that you previously set.")
                Text(
                    "Alternatively, you can use right-click, choose **Services**, and choose: **Programmable Tooltip: Open the tooltip**."
                )

                if presenter.hasFirstTipEnabled {
                    Label(
                        title: {
                            Text(
                                "Congratulations! You have activated your Programmable Tooltip.\nPlease go to the Configuration tab to configure your tips."
                            )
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
