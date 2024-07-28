import Foundation
import StoreHelper
import StoreKit

extension StoreHelper {

    enum Products {
        static let trial = "trial"
        static let trialValidityInDay = 30
        static let professional = "professional"
        static let personal = "personal"

        static func trialEndDate(from date: Date) -> Date {
            return Calendar.current.date(
                byAdding: .day,
                value: Products.trialValidityInDay,
                to: date
            )!
        }
    }

    func setupTrialProduct() async -> (Product?, PurchaseState, PurchaseInfo?) {
        return await setupProduct(for: Products.trial)
    }

    func setupProfessionalProduct() async -> (Product?, PurchaseState, PurchaseInfo?) {
        return await setupProduct(for: Products.professional)
    }

    func setupPersonalProduct() async -> (Product?, PurchaseState, PurchaseInfo?) {
        return await setupProduct(for: Products.personal)
    }

    func isProductValid() async -> Bool {
        let trialValid = await trialProductValid()
        let professionalValid = await professionalProductValid()
        return trialValid || professionalValid
    }

    func trialProductValid() async -> Bool {
        guard let info = await getLastestTransaction(for: Products.trial) else { return false }
        let trialEndDate = Products.trialEndDate(from: info.purchaseDate)
        let currentDate = Date()
        return (trialEndDate - currentDate) > 0
    }

    func professionalProductValid() async -> Bool {
        guard (await getLastestTransaction(for: Products.professional)) != nil else { return false }
        let isPurchased = (try? await isPurchased(productId: Products.professional)) ?? false
        return isPurchased
    }

    private func getLastestTransaction(for productId: ProductId) async -> Transaction? {
        guard let info = await purchaseInfo(for: productId), info.latestVerifiedTransaction != nil else {
            return nil
        }
        return info.latestVerifiedTransaction
    }

    private func setupProduct(for productId: ProductId) async -> (Product?, PurchaseState, PurchaseInfo?) {
        let product = product(from: productId)
        let isPurchased = (try? await isPurchased(productId: productId)) ?? false
        let state = isPurchased ? PurchaseState.purchased : PurchaseState.notPurchased
        let info = await purchaseInfo(for: productId)
        return (product, state, info)
    }
}

extension Date {
    static func - (lhs: Date, rhs: Date) -> TimeInterval {
        return lhs.timeIntervalSinceReferenceDate - rhs.timeIntervalSinceReferenceDate
    }
}
