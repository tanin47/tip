import CryptoKit
import Foundation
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

enum Key {
    static func validate(_ txt: String, with str: String) -> Bool {
        let messageDigest = SHA256.hash(data: str.data(using: .utf8)!)
        guard let txtInBase64 = Data(base64Encoded: txt, options: .ignoreUnknownCharacters) else {
            return false
        }
        guard let signature = try? P256.Signing.ECDSASignature(derRepresentation: txtInBase64) else {
            return false
        }

        if KeyConstants.publicKey.isValidSignature(signature, for: messageDigest) {
            return true
        } else {
            return false
        }
    }
}

class PurchaseSettingsItemPresenter: ObservableObject {

    enum Constants {
        static let PayURL = URL(string: "https://programmabletooltip.com/pay")!
    }

    @Published
    private(set) var trial: Product = Product(
        enabled: true,
        purchased: false,
        link: nil,
        purchasedDate: UserDefaults.standard.object(forKey: Product.trialPurchasedDate) as? Date
    )

    @Published
    private(set) var professional: Product = Product(
        enabled: true,
        purchased: false,
        link: Constants.PayURL,
        purchasedDate: UserDefaults.standard.object(forKey: TipAppDelegate.Constants.ProductPurchasedDate) as? Date
    )

    @Published
    private(set) var personal: Product = Product(
        enabled: true,
        purchased: false,
        link: Constants.PayURL,
        purchasedDate: UserDefaults.standard.object(forKey: TipAppDelegate.Constants.ProductPurchasedDate) as? Date
    )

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

    private var claimKey: String = ""
    var claimKeyEditing: Binding<String> {
        Binding(
            get: {
                self.claimKey
            },
            set: { value in
                self.claimKey = value
            }
        )
    }

    init() {
    }

    func setupProduct() {
        // Check product validity
        // 1. Product purchased validate with (ProductKey, UserEmail)
        // 2. Trial has purchase but not purchased yet (ProductKey, UserEmail) not found or cannot validate
        if let savedKey = UserDefaults.standard.string(forKey: TipAppDelegate.Constants.ProductKey),
            let savedEmail = UserDefaults.standard.string(forKey: TipAppDelegate.Constants.UserEmail)
        {

            let result = Key.validate(savedKey, with: savedEmail)

            personal = personal.copy(purchased: result)
            professional = professional.copy(purchased: result)

            if result {
                trial = trial.copy(enabled: false)
            }
        } else if let trialPurchasedDate = UserDefaults.standard.object(forKey: Product.trialPurchasedDate) as? Date {
            let isTrialValid = Product.isTrialValid(from: trialPurchasedDate)
            trial = trial.copy(enabled: true, purchased: true)

            NotificationCenter.default.post(
                name: TipAppDelegate.Constants.PurchasedStateChangedNotification,
                object: nil,
                userInfo: ["purchase_state": isTrialValid]
            )
        } else {
            // Default case do nothing
        }
    }

    func purchaseTrial() {
        let currentDate = Date()
        UserDefaults.standard.set(currentDate, forKey: Product.trialPurchasedDate)

        NotificationCenter.default.post(
            name: TipAppDelegate.Constants.PurchasedStateChangedNotification,
            object: nil
        )

        trial = trial.copy(purchased: true, purchasedDate: currentDate)
    }

    func resetEditing() {
        emailEditing.wrappedValue = ""
        discountKeyEditing.wrappedValue = ""
        claimKeyEditing.wrappedValue = ""
    }

    func validatePersonalProduct() -> Bool {
        let validateFailureAndReport = { self.isPersonalProductEnabled = false }
        let validateSuccessAndReloadPurchase = { self.isPersonalProductEnabled = true }

        let result = Key.validate(discountKey, with: email)
        if result {
            validateSuccessAndReloadPurchase()
        } else {
            validateFailureAndReport()
        }
        return result
    }

    func validatePurchase() -> Bool {
        if Key.validate(claimKey, with: email) {
            if isPersonalProductEnabled {
                personal = personal.copy(purchased: true, purchasedDate: Date.now)
            } else {
                professional = professional.copy(purchased: true, purchasedDate: Date.now)
            }

            trial = trial.copy(enabled: false)

            NotificationCenter.default.post(
                name: TipAppDelegate.Constants.PurchasedStateChangedNotification,
                object: ["purchase_state": true]
            )

            UserDefaults.standard.set(claimKey, forKey: TipAppDelegate.Constants.ProductKey)
            UserDefaults.standard.set(email, forKey: TipAppDelegate.Constants.UserEmail)
            UserDefaults.standard.set(Date.now, forKey: TipAppDelegate.Constants.ProductPurchasedDate)

            return true
        } else {
            return false
        }
    }
}

struct Product {
    static let trialValidityInDay = 30
    static let trialPurchasedDate: String = "__trial_purchased_date"

    let enabled: Bool
    let purchased: Bool
    let link: URL?
    let purchasedDate: Date?

    func copy(enabled: Bool? = nil, purchased: Bool? = nil, purchasedDate: Date? = nil) -> Product {
        return Product(
            enabled: enabled ?? self.enabled,
            purchased: purchased ?? self.purchased,
            link: self.link,
            purchasedDate: purchasedDate ?? self.purchasedDate
        )
    }

    static func trialEndDate(from date: Date) -> Date {
        return Calendar.current.date(
            byAdding: .day,
            value: trialValidityInDay,
            to: date
        )!
    }

    static func isTrialValid(from date: Date) -> Bool {
        let trialEndDate = Product.trialEndDate(from: date)
        let currentDate = Date()
        return trialEndDate - currentDate > 0
    }
}

extension Date {
    static func - (lhs: Date, rhs: Date) -> TimeInterval {
        return lhs.timeIntervalSinceReferenceDate - rhs.timeIntervalSinceReferenceDate
    }
}
