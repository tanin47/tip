import RswiftResources
import StoreHelper
import StoreKit
import SwiftUI

struct Purchase {
    let product: Product?
    let purchaseState: PurchaseState
    let purchaseInfo: PurchaseInfo?
}

struct PurchaseSettingsItemView: View {
    private enum Constants {
        static let trial = "trial"
        static let professional = "professional"
    }

    @Environment(\.storeHelper) var storeHelper

    @State private var trial: Purchase = Purchase(product: nil, purchaseState: .unknown, purchaseInfo: nil)
    @State private var professional: Purchase = Purchase(product: nil, purchaseState: .unknown, purchaseInfo: nil)

    var professionalPrice: String {
        let price: String
        if let product = professional.product {
            price = product.displayPrice + " "
        } else {
            price = ""
        }
        return price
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
                    storeHelper: storeHelper,
                    purchase: $trial,
                    title: R.string.localizable.settingsPurchaseTrialPurchaseTitle(),
                    buttonModifier: TrialButtonModifier(),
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
                    purchasedCannotVerifiedSlotBuilder: {
                        createPurchasedCannotVerifiedView(
                            with: R.string.localizable.settingsPurchaseErrorCannotVerified()
                        ) {
                            Task {
                                trial = await setupProduct(with: Constants.trial)
                            }
                        }
                    },
                    cannotMakePaymentsSlotBuilder: {
                        Text(R.string.localizable.settingsPurchaseTrialErrorCannotPayment())
                            .foregroundStyle(.gray)
                    },
                    onPurchaseCannotConfirm: {
                        trial = await setupProduct(with: Constants.trial)
                    }
                )
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding()
            .border(.gray)

            VStack(alignment: .leading, spacing: 12.0) {
                Text(R.string.localizable.settingsPurchaseProName(professionalPrice))
                    .font(.title)
                    .bold()

                Text(R.string.localizable.settingsPurchaseProFeature())
                Text(R.string.localizable.settingsPurchaseProDescription())

                PurchaseView(
                    storeHelper: storeHelper,
                    purchase: $professional,
                    title: R.string.localizable.settingsPurchaseProPurchaseTitle(),
                    buttonModifier: ProfessionalButtonModifier(),
                    purchasedSuccessSlotBuilder: { transaction in
                        Text(R.string.localizable.settingsPurchaseSuccess(transaction.purchaseDate.formatted()))
                            .bold()
                            .foregroundStyle(.green)
                    },
                    purchasedCannotVerifiedSlotBuilder: {
                        createPurchasedCannotVerifiedView(
                            with: R.string.localizable.settingsPurchaseErrorCannotVerified()
                        ) {
                            Task {
                                professional = await setupProduct(with: Constants.professional)
                            }
                        }
                    },
                    cannotMakePaymentsSlotBuilder: {
                        Text(R.string.localizable.settingsPurchaseProErrorCannotPayment())
                            .foregroundStyle(.gray)
                    },
                    onPurchaseCannotConfirm: {
                        professional = await setupProduct(with: Constants.professional)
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
            trial = await setupProduct(with: Constants.trial)
            professional = await setupProduct(with: Constants.professional)
        }
        .onReceive(storeHelper.$purchasedProducts) { newProducts in
            Task {
                if Task.isCancelled { return }
                for newProduct in newProducts {
                    if newProduct == Constants.trial {
                        let info = await loadPurchaseInfo(for: newProduct)
                        trial = Purchase(product: trial.product, purchaseState: trial.purchaseState, purchaseInfo: info)
                    } else if newProduct == Constants.professional {
                        let info = await loadPurchaseInfo(for: newProduct)
                        professional = Purchase(
                            product: professional.product,
                            purchaseState: professional.purchaseState,
                            purchaseInfo: info
                        )
                    }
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
                        .foregroundColor(.orange)
                },
                icon: {
                    Image(systemName: "exclamationmark.circle")
                        .foregroundColor(.orange)
                }
            )

            Button("Retry") {
                onRetryButtonClickListener()
            }
        }
    }

    func setupProduct(with id: String) async -> Purchase {
        let product = storeHelper.product(from: id)
        let isPurchased = (try? await storeHelper.isPurchased(productId: id)) ?? false
        let state = isPurchased ? PurchaseState.purchased : PurchaseState.notPurchased
        let info = await loadPurchaseInfo(for: id)
        return Purchase(product: product, purchaseState: state, purchaseInfo: info)
    }

    func loadPurchaseInfo(for id: String) async -> PurchaseInfo? {
        return await storeHelper.purchaseInfo(for: id)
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
