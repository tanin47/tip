import SwiftUI

struct ClaimPurchaseInputSheet: View {

    @ObservedObject
    private var presenter: PurchaseSettingsItemPresenter

    @State
    private var shake: Bool = false

    @Binding
    private var shouldClaimPurchaseSheetPresented: Bool

    init(_ presenter: PurchaseSettingsItemPresenter, shouldClaimPurchaseSheetPresented: Binding<Bool>) {
        self.presenter = presenter
        self._shouldClaimPurchaseSheetPresented = shouldClaimPurchaseSheetPresented
    }

    var body: some View {
        VStack(spacing: 8) {
            Text(R.string.localizable.settingsPurchaseClaimTitle())
                .font(.title2)
                .bold()

            TextField(
                "",
                text: presenter.emailEditing,
                prompt: Text(R.string.localizable.settingsPurchaseDiscountEmail()).font(
                    .caption
                )
            )
            .border(.gray)

            TextField(
                "",
                text: presenter.claimKeyEditing,
                prompt: Text(R.string.localizable.settingsPurchaseClaimKey()).font(.caption),
                axis: .vertical
            )
            .border(.gray)
            .frame(height: 60)
            .lineLimit(2...4)

            HStack(alignment: .center, spacing: 8) {
                Button(R.string.localizable.settingsPurchaseDiscountValidate()) {
                    if presenter.validatePurchase() {
                        shouldClaimPurchaseSheetPresented = false
                    } else {
                        shake = true
                        withAnimation(
                            Animation.spring(
                                response: 0.2,
                                dampingFraction: 0.2,
                                blendDuration: 0.2
                            )
                        ) {
                            shake = false
                        }
                    }
                }
                .offset(x: shake ? 10 : 0)
                .controlSize(.large)
                .buttonStyle(.borderedProminent)

                Button(R.string.localizable.settingsPurchaseDiscountClose()) {
                    shouldClaimPurchaseSheetPresented = false
                }
                .controlSize(.large)

            }
        }
        .padding()
    }
}
