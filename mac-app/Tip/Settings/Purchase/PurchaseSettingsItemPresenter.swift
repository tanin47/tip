import CryptoKit
import Foundation
import StoreHelper
import StoreKit
import SwiftUI

enum KeyConstants {
    static let publicKey = try! P256.Signing.PublicKey(
        pemRepresentation: """
            -----BEGIN PUBLIC KEY-----
            MFkwEwYHKoZIzj0CAQYIKoZIzj0DAQcDQgAEFOFv3A3EBP7KSoZK5c8Bcxyp3C4g
            ek3gYEG5vafZOAIDRTFTG1RIG+AzbyNIavFL4fTBOrKrRTlPwvBqChPhUA==
            -----END PUBLIC KEY-----
            """
    )
}

class PurchaseSettingsItemPresenter: ObservableObject {

    let storeHelper: StoreHelper

    @Published
    private(set) var trial: Purchase = Purchase(product: nil, purchaseState: .unknown, purchaseInfo: nil)
    @Published
    private(set) var professional: Purchase = Purchase(product: nil, purchaseState: .unknown, purchaseInfo: nil)
    @Published
    private(set) var personal: Purchase = Purchase(product: nil, purchaseState: .unknown, purchaseInfo: nil)
    @Published
    private(set) var purchasedProducts = [ProductId]()
    @Published
    private(set) var isPersonalProductEnabled = false
    @Published
    private(set) var shouldShowDicountButton = false

    private var email: String = ""
    var emailEditing: Binding<String> {
        Binding(
            get: {
                self.email
            },
            set: { value in
                self.email = value
            }
        )
    }

    private var discountKey: String = ""
    var discountKeyEditing: Binding<String> {
        Binding(
            get: {
                self.discountKey
            },
            set: { value in
                self.discountKey = value
            }
        )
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

    func setupProduct() async {
        let (trialProduct, trialState, trialInfo) = await storeHelper.setupTrialProduct()
        let (professionalProduct, professionalState, professionalInfo) = await storeHelper.setupProfessionalProduct()
        let (personalProduct, personalState, personalInfo) = await storeHelper.setupPersonalProduct()
        let boughtProduct = await storeHelper.hasBoughtProduct()

        await MainActor.run {
            trial = Purchase(product: trialProduct, purchaseState: trialState, purchaseInfo: trialInfo)
            professional = Purchase(
                product: professionalProduct,
                purchaseState: professionalState,
                purchaseInfo: professionalInfo
            )
            personal = Purchase(product: personalProduct, purchaseState: personalState, purchaseInfo: personalInfo)
            // Avoid showing the discount button per the latest apple review.
            //            shouldShowDicountButton = !boughtProduct
            self.objectWillChange.send()
        }
    }

    func loadPurchaseInfo(for id: ProductId?) async {
        guard let id else { return }
        let info = await storeHelper.purchaseInfo(for: id)

        await MainActor.run {
            updatePurchase(for: id, purchaseInfo: info)
        }
    }

    func purchase(_ product: Product?) async {
        guard let product else { return }

        let result = try? await storeHelper.purchase(product)
        let id = product.id
        if let result {
            await MainActor.run {
                updatePurchase(for: id, purchaseState: result.purchaseState)
            }
        } else {
            await loadPurchaseInfo(for: id)
        }
    }

    func resetEditing() {
        emailEditing.wrappedValue = ""
        discountKeyEditing.wrappedValue = ""
    }

    func validate() -> Bool {
        let validateFailureAndReport = { self.isPersonalProductEnabled = false }
        let validateSuccessAndReloadPurchase = { self.isPersonalProductEnabled = true }

        let messageDigest = SHA256.hash(data: email.data(using: .utf8)!)
        guard let discountKeyInBase64 = Data(base64Encoded: discountKey, options: .ignoreUnknownCharacters) else {
            validateFailureAndReport()
            return false
        }
        guard let signature = try? P256.Signing.ECDSASignature(derRepresentation: discountKeyInBase64) else {
            validateFailureAndReport()
            return false
        }
        if KeyConstants.publicKey.isValidSignature(signature, for: messageDigest) {
            isPersonalProductEnabled = true
            validateSuccessAndReloadPurchase()
            return true
        } else {
            validateFailureAndReport()
            return false
        }
    }

    func getDisplayPrice(for productId: ProductId) -> String {
        let price: String
        let product = (productId == StoreHelper.Products.professional) ? professional.product : personal.product
        if let product = product {
            price = product.displayPrice
        } else {
            price = ""
        }
        return price
    }

    private func updatePurchase(
        for id: ProductId,
        purchaseState: PurchaseState? = nil,
        purchaseInfo: PurchaseInfo? = nil
    ) {
        switch id {
        case StoreHelper.Products.trial:
            trial = Purchase(
                product: trial.product,
                purchaseState: purchaseState ?? trial.purchaseState,
                purchaseInfo: purchaseInfo ?? trial.purchaseInfo
            )
        case StoreHelper.Products.professional:
            professional = Purchase(
                product: professional.product,
                purchaseState: purchaseState ?? professional.purchaseState,
                purchaseInfo: purchaseInfo ?? professional.purchaseInfo
            )
        case StoreHelper.Products.personal:
            personal = Purchase(
                product: personal.product,
                purchaseState: purchaseState ?? personal.purchaseState,
                purchaseInfo: purchaseInfo ?? personal.purchaseInfo
            )
        default:
            fatalError("Should not reach here \(id)")
        }

        self.objectWillChange.send()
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
