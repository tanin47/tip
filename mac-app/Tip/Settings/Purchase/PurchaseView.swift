import Foundation
import StoreHelper
import StoreKit
import SwiftUI

struct PurchaseView<V1: View, V2: View, V3: View, V4: View>: View {

    let purchase: Purchase

    @ViewBuilder let purchaseSlotBuilder: (Purchase) -> V1
    @ViewBuilder let purchasedSuccessSlotBuilder: (StoreKit.Transaction) -> V2
    @ViewBuilder let purchasedCannotVerifiedSlotBuilder: (Purchase) -> V3
    @ViewBuilder let cannotMakePaymentsSlotBuilder: () -> V4

    var body: some View {
        if purchase.product != nil {
            HStack(spacing: 4) {
                switch purchase.purchaseState {
                case .notPurchased, .failed, .cancelled, .failedVerification, .unknown, .notStarted:
                    purchaseSlotBuilder(purchase)
                case .pending, .inProgress:
                    ProgressView()
                        .progressViewStyle(CircularProgressViewStyle(tint: Color.gray))
                case .purchased:
                    if let info = purchase.purchaseInfo,
                        let transaction = info.latestVerifiedTransaction
                    {
                        purchasedSuccessSlotBuilder(transaction)
                    } else {
                        purchasedCannotVerifiedSlotBuilder(purchase)
                    }
                case .userCannotMakePayments:
                    cannotMakePaymentsSlotBuilder()
                }
            }
        }
    }
}
