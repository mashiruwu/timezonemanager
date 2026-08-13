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
                purchaseError = "Purchase was cancelled."
            case .pending:
                purchaseError = "Purchase is pending approval."
            @unknown default:
                purchaseError = "An unknown error occurred during purchase."
            }
        } catch {
            purchaseError = "The purchase could not be completed at this time."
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
            let wasPro = isPro
            await updatePurchasedStatus()
            if isPro {
                restoreMessage = "Purchases restored successfully!"
            } else {
                purchaseError = "No previous Pro purchase found for this Apple ID."
            }
        } catch {
            purchaseError = "Could not connect to the App Store to restore purchases."
        }
    }
}

enum StoreError: Error {
    case failedVerification
}
