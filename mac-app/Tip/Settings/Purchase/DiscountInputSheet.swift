import SwiftUI

struct DiscountInputSheet: View {

    @ObservedObject
    private var presenter: PurchaseSettingsItemPresenter

    @State
    private var shake: Bool = false

    @Binding
    private var shouldDiscountSheetPresented: Bool

    init(_ presenter: PurchaseSettingsItemPresenter, shouldDiscountSheetPresented: Binding<Bool>) {
        self.presenter = presenter
        self._shouldDiscountSheetPresented = shouldDiscountSheetPresented
    }

    var body: some View {
        VStack(spacing: 8) {
            Text(R.string.localizable.settingsPurchaseDiscountTitle())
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
                text: presenter.discountKeyEditing,
                prompt: Text(R.string.localizable.settingsPurchaseDiscountKey()).font(.caption),
                axis: .vertical
            )
            .border(.gray)
            .frame(height: 60)
            .lineLimit(2...4)

            HStack(alignment: .center, spacing: 8) {
                Button(R.string.localizable.settingsPurchaseDiscountValidate()) {
                    if presenter.validatePersonalProduct() {
                        shouldDiscountSheetPresented = false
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
                    shouldDiscountSheetPresented = false
                }
                .controlSize(.large)

            }
        }
        .padding()
    }
}
