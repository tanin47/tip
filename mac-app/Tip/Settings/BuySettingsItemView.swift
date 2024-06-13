import Combine
import StoreHelper
import SwiftUI

struct BuySettingsItemView: View {
    @Environment(\.storeHelper) var storeHelper

    @State private var purchaseDate: Date? = nil
    @State private var trialStartDate: Date? = nil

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

                if purchaseDate != nil {
                    Text("The free trial is not applicable since you've purchased the product.")
                        .foregroundStyle(.gray)
                } else if trialStartDate != nil {
                    let trialEndDate = Calendar.current.date(byAdding: .day, value: 30, to: trialStartDate!)!
                    let currentDate = Date()

                    if currentDate < trialEndDate {
                        Text("The 30-day free trial will end on \(trialEndDate.formatted())")
                            .foregroundStyle(.green)
                    } else {
                        Text("The 30-day free trial has previously ended on \(trialEndDate.formatted())")
                            .foregroundStyle(.red)
                    }
                } else {
                    Button("Click here to start the 30-day free trial") {
                        let product = storeHelper.product(from: "trial")!
                        Task.init {
                            try await product.purchase()
                        }
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)
                    .disabled(purchaseDate != nil)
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

                if purchaseDate != nil {
                    Text("Purchased on \(purchaseDate!.formatted()). Thank you for your support!")
                        .bold()
                        .foregroundStyle(.green)
                } else {
                    Button("Click here to buy") {
                        let product = storeHelper.product(from: "professional")!
                        Task.init {
                            try await product.purchase()
                        }
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)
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

            Spacer()
        }
        .padding()
        .task {
            let purchaseInfo = await storeHelper.purchaseInfo(for: "professional")

            purchaseDate = purchaseInfo?.latestVerifiedTransaction?.purchaseDate

            let trialInfo = await storeHelper.purchaseInfo(for: "trial")

            trialStartDate = trialInfo?.latestVerifiedTransaction?.purchaseDate

        }
        .onReceive(storeHelper.$purchasedProducts) { newProducts in
            print("Hello \(newProducts)")
            Task {
                let purchaseInfo = await storeHelper.purchaseInfo(for: "professional")

                purchaseDate = purchaseInfo?.latestVerifiedTransaction?.purchaseDate

                let trialInfo = await storeHelper.purchaseInfo(for: "trial")

                trialStartDate = trialInfo?.latestVerifiedTransaction?.purchaseDate
            }
        }
    }
}
