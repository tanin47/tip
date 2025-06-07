import Aptabase
import SwiftUI

struct PurchaseReminderDialog: View {

    @Environment(\.openURL)
    var openURL

    @Binding
    private var shouldDialogPresented: Bool

    init(shouldDialogPresented: Binding<Bool>) {
        self._shouldDialogPresented = shouldDialogPresented
    }

    var body: some View {
        VStack(spacing: 8) {
            Text(R.string.localizable.reminderMessage())
                .font(.title3)
                .fixedSize(horizontal: false, vertical: true)
                .padding([.vertical], 8)
                .padding([.horizontal], 16)
                .lineLimit(nil)
                .frame(maxWidth: .infinity, alignment: .leading)

            HStack(alignment: .center, spacing: 8) {
                Button(R.string.localizable.reminderBuy()) {
                    Aptabase.shared.trackEvent("tip_purchase_reminder_dialog_buy")
                    let url = PurchaseSettingsItemPresenter.Constants.PayURL
                    openURL(url)
                }
                .controlSize(.large)
                .buttonStyle(.borderedProminent)

                Button(R.string.localizable.reminderLater()) {
                    Aptabase.shared.trackEvent("tip_purchase_reminder_dialog_later")
                    shouldDialogPresented = false
                }
                .controlSize(.large)

            }
        }
        .padding()
    }
}
