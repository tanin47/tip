import Combine
import StoreHelper
import SwiftUI

struct AboutSettingsItemView: View {
    @Environment(\.storeHelper) var storeHelper

    @State private var purchaseState: PurchaseState = .unknown

    var body: some View {
        VStack(alignment: .leading) {
            HStack(alignment: .top) {
                Spacer()
                    .frame(width: 16)

                Image(systemName: "info.circle.fill")
                    .font(.system(size: 48))

                Spacer()
                    .frame(width: 32)

                VStack(alignment: .leading, spacing: 8) {
                    Text("Tip")
                        .font(.largeTitle)
                        .bold()

                    if let versionNumber = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String,
                        let buildVersionNumber = Bundle.main.infoDictionary?["CFBundleVersion"] as? String
                    {
                        let fullVersion = "\(versionNumber) (\(buildVersionNumber))"
                        HStack {
                            Text(fullVersion)
                                .font(.caption)
                                .foregroundStyle(.gray)
                                .onTapGesture {
                                    NSPasteboard.general.clearContents()
                                    NSPasteboard.general.setString(fullVersion, forType: .string)
                                }

                            Button(action: {
                                NSPasteboard.general.clearContents()
                                NSPasteboard.general.setString(fullVersion, forType: .string)
                            }) {
                                Image(systemName: "doc.on.doc")
                                    .font(.caption2)
                            }
                        }
                    }

                    Button(R.string.localizable.settingsAboutTippro()) {
                        let product = storeHelper.product(from: "professional2")!
                        Task.init {
                            try await product.purchase()
                        }

                    }

                    switch purchaseState {
                    case .purchased:
                        Text("You have purchased this product and have full access.")
                            .font(.title)
                            .multilineTextAlignment(.center)
                            .foregroundColor(.green)
                            .padding()

                    case .notPurchased:
                        Text("Sorry, you have not purchased this product and do not have access.")
                            .font(.title)
                            .multilineTextAlignment(.center)
                            .foregroundColor(.red)
                            .padding()

                    default:
                        ProgressView().padding()
                        Text("The purchase state for this product is \(purchaseState.shortDescription().lowercased())")
                            .font(.title)
                            .multilineTextAlignment(.center)
                            .foregroundColor(.orange)
                            .padding()
                    }

                    Text("© Tanin Na Nakorn. All Rights Reserved.")
                        .font(.footnote)
                        .foregroundStyle(.gray)
                }
            }

            Divider()

            VStack(alignment: .leading) {
                Text(R.string.localizable.settingsAboutIssueFeedback())
                    .font(.headline)

                Text(R.string.localizable.settingsAboutIdeaForImprovement())
                    .font(.body)

                HStack {
                    Spacer()

                    Button(R.string.localizable.settingsAboutReport()) {
                        // Go to email?
                    }

                    Button(R.string.localizable.settingsAboutHelp()) {
                        // Go to help and documentation
                        NSWorkspace.shared.open(URL(string: "")!)
                    }
                }
            }
            .padding([.vertical], 8)
        }
        .padding([.horizontal], 32)
        .task {
            print("YOYO \(storeHelper.purchasedProducts)")
            let isPurchased = (try? await storeHelper.isPurchased(productId: "professional")) ?? false
            purchaseState = isPurchased ? .purchased : .notPurchased
        }
        .onReceive(storeHelper.$purchasedProducts) { newProducts in
            print("Hello \(newProducts)")
            Task {
                let isPurchased = (try? await storeHelper.isPurchased(productId: "professional")) ?? false
                purchaseState = isPurchased ? .purchased : .notPurchased
            }
        }
    }
}
