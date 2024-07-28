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

    var professionalPrice: String {
        let price: String
        if let product = professional.product {
            price = product.displayPrice
        } else {
            price = ""
        }
        return price
    }

    var personalPrice: String {
        let price: String
        if let product = personal.product {
            price = product.displayPrice
        } else {
            price = "$19.99"
        }
        return price
    }

    private let onDiscountKeyValidatedSuccess: () -> Void
    private let onDiscountKeyValidatedFailure: () -> Void

    init(
        storeHelper: StoreHelper,
        onDiscountKeyValidatedSuccess: @escaping () -> Void,
        onDiscountKeyValidatedFailure: @escaping () -> Void
    ) {
        self.storeHelper = storeHelper
        self.onDiscountKeyValidatedSuccess = onDiscountKeyValidatedSuccess
        self.onDiscountKeyValidatedFailure = onDiscountKeyValidatedFailure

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

        await MainActor.run {
            trial = Purchase(product: trialProduct, purchaseState: trialState, purchaseInfo: trialInfo)
            professional = Purchase(
                product: professionalProduct,
                purchaseState: professionalState,
                purchaseInfo: professionalInfo
            )
            personal = Purchase(product: personalProduct, purchaseState: personalState, purchaseInfo: personalInfo)
            self.objectWillChange.send()
        }
    }

    func loadPurchaseInfo(for id: ProductId?) async {
        guard let id else { return }
        let info = await storeHelper.purchaseInfo(for: id)

        await MainActor.run {
            if id == StoreHelper.Products.trial {
                trial = Purchase(product: trial.product, purchaseState: trial.purchaseState, purchaseInfo: info)
            } else if id == StoreHelper.Products.professional {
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
                if id == StoreHelper.Products.trial {
                    trial = Purchase(
                        product: trial.product,
                        purchaseState: result.purchaseState,
                        purchaseInfo: trial.purchaseInfo
                    )
                } else if id == StoreHelper.Products.professional {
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

    func resetEditing() {
        emailEditing.wrappedValue = ""
        discountKeyEditing.wrappedValue = ""
    }

    func validate() {
        let validateFailureAndReport = {
            self.isPersonalProductEnabled = false
            self.onDiscountKeyValidatedFailure()
        }

        let messageDigest = SHA256.hash(data: email.data(using: .utf8)!)
        guard let discountKeyInBase64 = Data(base64Encoded: discountKey, options: .ignoreUnknownCharacters) else {
            validateFailureAndReport()
            return
        }
        guard let signature = try? P256.Signing.ECDSASignature(derRepresentation: discountKeyInBase64) else {
            validateFailureAndReport()
            return
        }
        if KeyConstants.publicKey.isValidSignature(signature, for: messageDigest) {
            isPersonalProductEnabled = true
            self.onDiscountKeyValidatedSuccess()
        } else {
            validateFailureAndReport()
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
