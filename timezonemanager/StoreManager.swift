import Foundation
import StoreKit
import Combine

@MainActor
class StoreManager: ObservableObject {
    @Published private(set) var isPro: Bool = false
    @Published var products: [Product] = []
    
    @Published var isPurchasing: Bool = false
    @Published var purchaseError: String? = nil
    @Published var restoreMessage: String? = nil
    @Published private(set) var isLoadingProducts: Bool = false
    
    private let entitlementID = "pro_lifetime"
    
    func hasAccess(to feature: ProFeature) -> Bool {
        if isPro { return true }
        // For V1, no features are available to free tier
        // If we add intermediate tiers or free features later, handle them here.
        switch feature {
        case .unlimitedCities, .groups, .holidays, .availabilityNotifications, .removeAds, .personalizeCity:
            return false
        }
    }
    
    private let proProductID = "com.timezonemanager.pro"
    private var updateListenerTask: Task<Void, Never>? = nil
    
    init() {
        updateListenerTask = listenForTransactions()
        Task {
            await requestProducts()
            await updatePurchasedStatus()
        }
    }
    
    deinit {
        updateListenerTask?.cancel()
    }
    
    private func listenForTransactions() -> Task<Void, Never> {
        return Task.detached {
            for await result in Transaction.updates {
                do {
                    let transaction = try self.checkVerified(result)
                    await self.updatePurchasedStatus()
                    await transaction.finish()
                } catch {
                    print("Transaction failed verification")
                }
            }
        }
    }
    
    func requestProducts() async {
        isLoadingProducts = true
        defer { isLoadingProducts = false }
        do {
            products = try await Product.products(for: [proProductID])
        } catch {
            print("Failed product request from the App Store server: \(error)")
        }
    }
    
    func purchase(_ product: Product) async {
        isPurchasing = true
        purchaseError = nil
        restoreMessage = nil
        defer { isPurchasing = false }
        
        do {
            let result = try await product.purchase()
            switch result {
            case .success(let verification):
                let transaction = try checkVerified(verification)
                await updatePurchasedStatus()
                await transaction.finish()
            case .userCancelled:
                break
            case .pending:
                restoreMessage = String(localized: "Purchase is waiting for approval.")
            @unknown default:
                purchaseError = String(localized: "The purchase could not be completed. Please try again.")
            }
        } catch {
            purchaseError = String(localized: "The purchase could not be completed. Please try again.")
        }
    }
    
    func updatePurchasedStatus() async {
        for await result in Transaction.currentEntitlements {
            guard case .verified(let transaction) = result else { continue }
            if transaction.productID == proProductID {
                isPro = true
                return
            }
        }
        isPro = false
    }
    
    nonisolated private func checkVerified<T>(_ result: VerificationResult<T>) throws -> T {
        switch result {
        case .unverified:
            throw StoreError.failedVerification
        case .verified(let safe):
            return safe
        }
    }
    
    func restorePurchases() async {
        isPurchasing = true
        purchaseError = nil
        restoreMessage = nil
        defer { isPurchasing = false }
        
        do {
            try await AppStore.sync()
            await updatePurchasedStatus()
            if isPro {
                restoreMessage = String(localized: "Purchase restored.")
            } else {
                purchaseError = String(localized: "No Pro purchase found for this Apple Account.")
            }
        } catch {
            purchaseError = String(localized: "Couldn't reach the App Store. Check your connection and try again.")
        }
    }
}

enum StoreError: Error {
    case failedVerification
}
