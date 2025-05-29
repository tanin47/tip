import Foundation
import SwiftUI

struct PurchaseView<V1: View, V2: View>: View {

    let product: Product

    @ViewBuilder let purchaseSlotBuilder: (Product) -> V1
    @ViewBuilder let purchasedSuccessSlotBuilder: (Product) -> V2

    var body: some View {
        HStack(spacing: 4) {
            if product.purchased {
                purchasedSuccessSlotBuilder(product)
            } else {
                purchaseSlotBuilder(product)
            }
        }
    }
}
