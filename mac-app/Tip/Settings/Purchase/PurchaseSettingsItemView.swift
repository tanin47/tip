import RswiftResources
import StoreHelper
import SwiftUI

struct PurchaseSettingsItemView: View {

    static let trial = "trial"
    static let professional = "professional"

    @ObservedObject
    private var presenter: PurchaseSettingsItemPresenter

    init(_ storeHelper: StoreHelper) {
        self.presenter = PurchaseSettingsItemPresenter(storeHelper: storeHelper)
    }

    var body: some View {
        VStack(alignment: .leading) {
            HStack(alignment: .firstTextBaseline) {
                Text("Programmable Tooltip")
                    .font(.title)
                    .bold()

                if let versionNumber = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String {
                    Text(versionNumber)
                        .font(.title)
                }

                Link("programmabletooltip.com", destination: URL(string: "https://programmabletooltip.com")!)

                Spacer()
            }

            VStack(alignment: .leading, spacing: 12.0) {
                Text(R.string.localizable.settingsPurchaseFreeName())
                    .font(.title)
                    .bold()

                Text(R.string.localizable.settingsPurchaseFreeFeature())
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding()
            .border(.gray)

            VStack(alignment: .leading, spacing: 12.0) {
                Text(R.string.localizable.settingsPurchaseTrialName())
                    .font(.title)
                    .bold()

                Text(R.string.localizable.settingsPurchaseTrialFeature())
                Text(LocalizedStringKey(R.string.localizable.settingsPurchaseTrialDescription()))

                PurchaseView(
                    purchase: presenter.trial,
                    purchaseSlotBuilder: { purchase in
                        if presenter.professional.purchaseState == .purchased {
                            Text("You have purchased Professional One-Time Purchase - Enjoy!")
                                .foregroundColor(.green)
                        } else {
                            Button(R.string.localizable.settingsPurchaseTrialPurchaseTitle()) {
                                Task {
                                    if Task.isCancelled { return }
                                    await presenter.purchase(purchase.product)
                                }
                            }
                            .modifier(TrialButtonModifier())
                        }
                    },
                    purchasedSuccessSlotBuilder: { transaction in
                        let trialEndDate = Calendar.current.date(
                            byAdding: .day,
                            value: 30,
                            to: transaction.purchaseDate
                        )!
                        let currentDate = Date()

                        if currentDate < trialEndDate {
                            Text(R.string.localizable.settingsPurchaseTrialValid(trialEndDate.formatted()))
                                .foregroundStyle(.green)
                        } else {
                            Text(R.string.localizable.settingsPurchaseTrialValid(trialEndDate.formatted()))
                                .foregroundStyle(.red)
                        }
                    },
                    purchasedCannotVerifiedSlotBuilder: { purchase in
                        createPurchasedCannotVerifiedView(
                            with: R.string.localizable.settingsPurchaseErrorCannotVerified()
                        ) {
                            Task {
                                if Task.isCancelled { return }
                                await presenter.loadPurchaseInfo(for: purchase.product?.id)
                            }
                        }
                    },
                    cannotMakePaymentsSlotBuilder: {
                        Text(R.string.localizable.settingsPurchaseTrialErrorCannotPayment())
                            .foregroundStyle(.gray)
                    }
                )
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding()
            .border(.gray)

            VStack(alignment: .leading, spacing: 12.0) {
                Text(R.string.localizable.settingsPurchaseProName(presenter.professionalPrice))
                    .font(.title)
                    .bold()

                Text(R.string.localizable.settingsPurchaseProFeature())
                Text(R.string.localizable.settingsPurchaseProDescription())

                PurchaseView(
                    purchase: presenter.professional,
                    purchaseSlotBuilder: { purchase in
                        Button(R.string.localizable.settingsPurchaseProPurchaseTitle()) {
                            Task {
                                if Task.isCancelled { return }
                                await presenter.purchase(purchase.product)
                            }
                        }
                        .modifier(ProfessionalButtonModifier())
                    },
                    purchasedSuccessSlotBuilder: { transaction in
                        Text(R.string.localizable.settingsPurchaseSuccess(transaction.purchaseDate.formatted()))
                            .bold()
                            .foregroundStyle(.green)
                    },
                    purchasedCannotVerifiedSlotBuilder: { purchase in
                        createPurchasedCannotVerifiedView(
                            with: R.string.localizable.settingsPurchaseErrorCannotVerified()
                        ) {
                            Task {
                                if Task.isCancelled { return }
                                await presenter.loadPurchaseInfo(for: purchase.product?.id)
                            }
                        }
                    },
                    cannotMakePaymentsSlotBuilder: {
                        Text(R.string.localizable.settingsPurchaseProErrorCannotPayment())
                            .foregroundStyle(.gray)
                    }
                )
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding()
            .border(.gray)

            Spacer()

            Text(LocalizedStringKey(R.string.localizable.settingsPurchaseFootnote()))
                .lineSpacing(5.0)
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)

            Spacer()
        }
        .padding()
        .task {
            await presenter.setupProduct(with: PurchaseSettingsItemView.trial)
            await presenter.setupProduct(with: PurchaseSettingsItemView.professional)
        }
        .onReceive(presenter.$purchasedProducts) { newProducts in
            Task {
                if Task.isCancelled { return }
                for newProduct in newProducts {
                    await self.presenter.loadPurchaseInfo(for: newProduct)
                }
            }
        }
    }

    @ViewBuilder
    func createPurchasedCannotVerifiedView(with text: String, onRetryButtonClickListener: @escaping () -> Void)
        -> some View
    {
        HStack(spacing: 8) {
            Label(
                title: {
                    Text(LocalizedStringKey(text))
                },
                icon: {
                    Image(systemName: "exclamationmark.circle")
                }
            )
            .foregroundColor(.orange)

            Button("Retry") {
                onRetryButtonClickListener()
            }
        }
    }
}

struct TrialButtonModifier: ViewModifier {
    func body(content: Content) -> some View {
        content
            .controlSize(.large)
    }
}

struct ProfessionalButtonModifier: ViewModifier {
    func body(content: Content) -> some View {
        content
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
    }
}
