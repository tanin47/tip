import Foundation
import StoreHelper
import StoreKit
import SwiftUI

struct PurchaseView<V1: View, V2: View, V3: View, B: ViewModifier>: View {

    let storeHelper: StoreHelper
    @Binding
    var purchase: Purchase

    let title: String
    let buttonModifier: B

    @ViewBuilder let purchasedSuccessSlotBuilder: (StoreKit.Transaction) -> V1
    @ViewBuilder let purchasedCannotVerifiedSlotBuilder: () -> V2
    @ViewBuilder let cannotMakePaymentsSlotBuilder: () -> V3

    let onPurchaseCannotConfirm: () async -> Void

    var body: some View {
        if let product = purchase.product {
            HStack(spacing: 4) {
                switch purchase.purchaseState {
                case .notPurchased, .failed, .cancelled, .failedVerification, .unknown, .notStarted:
                    Button(title) {
                        Task {
                            let result = try? await storeHelper.purchase(product)
                            if let result {
                                purchase = Purchase(
                                    product: product,
                                    purchaseState: result.purchaseState,
                                    purchaseInfo: purchase.purchaseInfo
                                )
                            } else {
                                await onPurchaseCannotConfirm()
                            }
                        }
                    }
                    .modifier(buttonModifier)
                case .pending, .inProgress:
                    ProgressView()
                        .progressViewStyle(CircularProgressViewStyle(tint: Color.gray))
                case .purchased:
                    if let info = purchase.purchaseInfo,
                        let transaction = info.latestVerifiedTransaction
                    {
                        purchasedSuccessSlotBuilder(transaction)
                    } else {
                        purchasedCannotVerifiedSlotBuilder()
                    }
                case .userCannotMakePayments:
                    cannotMakePaymentsSlotBuilder()
                }
            }
        }
    }
}
