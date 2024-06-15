import Combine
import StoreHelper
import StoreKit
import SwiftUI

struct BuySettingsItemView: View {
    private enum Constants {
        static let trial = "trial"
        static let professional = "professional"
    }

    @Environment(\.storeHelper) var storeHelper

    @State private var trial: Purchase = Purchase(product: nil, purchaseState: .unknown, purchaseInfo: nil)
    @State private var professional: Purchase = Purchase(product: nil, purchaseState: .unknown, purchaseInfo: nil)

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

            VStack(alignment: .leading, spacing: 15.0) {
                Text("Free Forever")
                    .font(.title)
                    .bold()

                Text(
                    "You are welcome to setup as many tip providers as you'd like. However, only the top 3 tips in the tooltip are enabled."
                )
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding()
            .border(.gray)

            VStack(alignment: .leading, spacing: 15.0) {
                Text("30-day free trial")
                    .font(.title)
                    .bold()

                Text("All tips are enabled for 30 days after you start the free trial.")
                Text("If you would like to extend your trial, please email support@programmabletooltip.com.")

                if let product = trial.product {
                    HStack(spacing: 4) {
                        switch trial.purchaseState {
                        case .notPurchased:
                            PurchaseButton(
                                purchaseState: $trial.purchaseState,
                                productId: product.id,
                                price: "Click button to start the 30-day free trial"
                            )
                            .buttonStyle(.borderedProminent)
                            .environmentObject(storeHelper)
                        case .pending:
                            ProgressView()
                                .progressViewStyle(CircularProgressViewStyle(tint: Color.gray))
                        case .purchased:
                            if let info = trial.purchaseInfo,
                                let purchaseDate = info.latestVerifiedTransaction?.purchaseDate
                            {
                                let trialEndDate = Calendar.current.date(
                                    byAdding: .day,
                                    value: 30,
                                    to: purchaseDate
                                )!
                                let currentDate = Date()

                                if currentDate < trialEndDate {
                                    Text("The 30-day free trial will end on \(trialEndDate.formatted())")
                                        .foregroundStyle(.green)
                                } else {
                                    Text("The 30-day free trial has previously ended on \(trialEndDate.formatted())")
                                        .foregroundStyle(.red)
                                }
                            }
                        default:
                            Text("Trial version's \(trial.purchaseState.shortDescription())")
                            
                            PurchaseButton(
                                purchaseState: $professional.purchaseState,
                                productId: product.id,
                                price: "Retry"
                            )
                            .buttonStyle(.borderedProminent)
                            .environmentObject(storeHelper)
                        }
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding()
            .border(.gray)

            VStack(alignment: .leading, spacing: 15.0) {
                // TODO: Localize the price
                Text("$39.99 Professional One-Time Purchase")
                    .font(.title)
                    .bold()

                Text("All tips are enabled.")
                Text("The purchase is applicable for all your machines under the same Apple account.")

                if let product = professional.product {
                    HStack(spacing: 4) {
                        switch professional.purchaseState {
                        case .notPurchased:
                            PurchaseButton(
                                purchaseState: $professional.purchaseState,
                                productId: product.id,
                                price: "Click here to buy"
                            )
                            .buttonStyle(.borderedProminent)
                            .environmentObject(storeHelper)
                        case .pending:
                            ProgressView()
                                .progressViewStyle(CircularProgressViewStyle(tint: Color.gray))
                        case .purchased:
                            if let info = professional.purchaseInfo,
                                let purchaseDate = info.latestVerifiedTransaction?.purchaseDate
                            {
                                Text("Purchased on \(purchaseDate.formatted()). Thank you for your support!")
                                    .bold()
                                    .foregroundStyle(.green)
                            }
                        default:
                            Text("Professional version's \(professional.purchaseState.shortDescription())")
                            
                            PurchaseButton(
                                purchaseState: $professional.purchaseState,
                                productId: product.id,
                                price: "Retry"
                            )
                            .buttonStyle(.borderedProminent)
                            .environmentObject(storeHelper)
                        }
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding()
            .border(.gray)

            Spacer()

            Text(
                "If you encounter an issue, have a question, or have an idea for improvement, please don't hesitate to email us at support@programmabletooltip.com"
            )
            .lineSpacing(5.0)
            .multilineTextAlignment( /*@START_MENU_TOKEN@*/.leading /*@END_MENU_TOKEN@*/)

            Spacer()
        }
        .padding()
        .task {
            trial = await setupProduct(with: Constants.trial)
            professional = await setupProduct(with: Constants.professional)
        }
        .onReceive(storeHelper.$purchasedProducts) { newProducts in
            Task {
                trial = await setupProduct(with: Constants.trial)
                professional = await setupProduct(with: Constants.professional)
            }
        }
    }

    func setupProduct(with id: String) async -> Purchase {
        let product = storeHelper.product(from: id)
        let isPurchased = (try? await storeHelper.isPurchased(productId: id)) ?? false
        let state = isPurchased ? PurchaseState.purchased : PurchaseState.notPurchased
        var info: PurchaseInfo?
        if isPurchased, let product {
            info = await storeHelper.purchaseInfo(for: product)
        }
        return Purchase(product: product, purchaseState: state, purchaseInfo: info)
    }
}

struct Purchase {
    let product: Product?
    var purchaseState: PurchaseState
    let purchaseInfo: PurchaseInfo?
}
