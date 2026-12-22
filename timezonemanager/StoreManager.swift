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
    /// False until the first entitlement check finishes.
    @Published private(set) var entitlementsChecked: Bool = false

    private static let proHintKey = "proHint"

    /// Hides ads (and the ad consent form) for a Pro user during the moment before
    /// StoreKit answers at launch. Never unlocks features: those wait for `isPro`.
    var showsAds: Bool {
        if isPro { return false }
        if !entitlementsChecked && UserDefaults.standard.bool(forKey: Self.proHintKey) { return false }
        return true
    }

    static var launchProHint: Bool { UserDefaults.standard.bool(forKey: proHintKey) }
    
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
    
    #if DEBUG
    /// Debug builds only: lets the owner test Pro on a device before the product exists in App Store Connect.
    static let testUnlockKey = "debugTestUnlock"
    func setTestUnlock(_ on: Bool) {
        UserDefaults.standard.set(on, forKey: Self.testUnlockKey)
        Task { await updatePurchasedStatus() }
    }
    #endif

    func updatePurchasedStatus() async {
        #if DEBUG
        if UserDefaults.standard.bool(forKey: Self.testUnlockKey) { setPro(true); return }
        #endif
        for await result in Transaction.currentEntitlements {
            guard case .verified(let transaction) = result else { continue }
            if transaction.productID == proProductID {
                setPro(true)
                return
            }
        }
        setPro(false)
    }

    private func setPro(_ value: Bool) {
        isPro = value
        entitlementsChecked = true
        UserDefaults.standard.set(value, forKey: Self.proHintKey)
    }

    /// Clears old purchase messages so they don't greet the next paywall.
    func clearMessages() {
        purchaseError = nil
        restoreMessage = nil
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
