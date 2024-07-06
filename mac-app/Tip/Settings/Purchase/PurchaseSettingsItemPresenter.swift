import Foundation
import StoreHelper
import StoreKit

class PurchaseSettingsItemPresenter: ObservableObject {

    let storeHelper: StoreHelper

    @Published
    private(set) var trial: Purchase = Purchase(product: nil, purchaseState: .unknown, purchaseInfo: nil)
    @Published
    private(set) var professional: Purchase = Purchase(product: nil, purchaseState: .unknown, purchaseInfo: nil)
    @Published
    private(set) var purchasedProducts = [ProductId]()

    var professionalPrice: String {
        let price: String
        if let product = professional.product {
            price = product.displayPrice + " "
        } else {
            price = ""
        }
        return price
    }

    init(storeHelper: StoreHelper) {
        self.storeHelper = storeHelper

        storeHelper.$purchasedProducts
            .assign(to: &$purchasedProducts)

        storeHelper.transactionNotification = { [weak self] notification, productId, transactionId in
            guard let self else { return }

            if notification == .transactionRevoked || notification == .transactionValidationFailure {
                Task {
                    if Task.isCancelled { return }
                    await self.loadPurchaseInfo(for: productId)
                }
            }
        }
    }

    func setupProduct(with id: ProductId) async {
        let product = storeHelper.product(from: id)
        let isPurchased = (try? await storeHelper.isPurchased(productId: id)) ?? false
        let state = isPurchased ? PurchaseState.purchased : PurchaseState.notPurchased
        let info = await storeHelper.purchaseInfo(for: id)

        await MainActor.run {
            if id == PurchaseSettingsItemView.trial {
                trial = Purchase(product: product, purchaseState: state, purchaseInfo: info)
            } else if id == PurchaseSettingsItemView.professional {
                professional = Purchase(product: product, purchaseState: state, purchaseInfo: info)
            }
            self.objectWillChange.send()
        }
    }

    func loadPurchaseInfo(for id: ProductId?) async {
        guard let id else { return }
        let info = await storeHelper.purchaseInfo(for: id)

        await MainActor.run {
            if id == PurchaseSettingsItemView.trial {
                trial = Purchase(product: trial.product, purchaseState: trial.purchaseState, purchaseInfo: info)
            } else if id == PurchaseSettingsItemView.professional {
                professional = Purchase(
                    product: professional.product,
                    purchaseState: professional.purchaseState,
                    purchaseInfo: info
                )
            }
            self.objectWillChange.send()
        }
    }

    func purchase(_ product: Product?) async {
        guard let product else { return }

        let result = try? await storeHelper.purchase(product)
        let id = product.id
        if let result {
            await MainActor.run {
                if id == PurchaseSettingsItemView.trial {
                    trial = Purchase(
                        product: trial.product,
                        purchaseState: result.purchaseState,
                        purchaseInfo: trial.purchaseInfo
                    )
                } else if id == PurchaseSettingsItemView.professional {
                    professional = Purchase(
                        product: professional.product,
                        purchaseState: result.purchaseState,
                        purchaseInfo: professional.purchaseInfo
                    )
                }
                self.objectWillChange.send()
            }
        } else {
            await loadPurchaseInfo(for: product.id)
        }
    }

    deinit {
        storeHelper.transactionNotification = nil
    }
}

struct Purchase {
    let product: Product?
    let purchaseState: PurchaseState
    let purchaseInfo: PurchaseInfo?
}
