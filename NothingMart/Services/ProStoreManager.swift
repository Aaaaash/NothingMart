import Foundation
import Observation
import StoreKit
import os

@Observable
@MainActor
public final class ProStoreManager {
    public static let proProductID = "com.baoxubing.nothingmart.pro.lifetime"

    public private(set) var isProUnlocked: Bool = false
    public private(set) var product: Product?
    public private(set) var isPurchasing: Bool = false
    public private(set) var statusMessage: String?

    private let logger = Logger(subsystem: "com.nothingmart.app", category: "StoreKit")
    private let defaults: UserDefaults
    private var updatesTask: Task<Void, Never>?

    private static let cachedProKey = "nothingmart.pro.unlocked.v1"

    public init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        self.isProUnlocked = defaults.bool(forKey: Self.cachedProKey)
        startListeningForTransactions()
        Task {
            await loadProducts()
            await refreshEntitlements()
        }
    }

    public var displayPrice: String {
        product?.displayPrice ?? "$2.99"
    }

    public func loadProducts() async {
        do {
            let products = try await Product.products(for: [Self.proProductID])
            self.product = products.first
        } catch {
            logger.error("Failed to fetch StoreKit product: \(error.localizedDescription, privacy: .public)")
        }
    }

    public func refreshEntitlements() async {
        var unlocked = false
        for await result in Transaction.currentEntitlements {
            if case .verified(let transaction) = result,
               transaction.productID == Self.proProductID,
               transaction.revocationDate == nil {
                unlocked = true
            }
        }
        setUnlocked(unlocked)
    }

    public func purchasePro() async {
        guard !isPurchasing else { return }
        isPurchasing = true
        statusMessage = nil
        defer { isPurchasing = false }

        if product == nil {
            await loadProducts()
        }

        guard let product else {
            statusMessage = "Store unavailable right now. Try again in a moment."
            return
        }

        do {
            let result = try await product.purchase()
            switch result {
            case .success(let verification):
                if case .verified(let transaction) = verification {
                    await transaction.finish()
                    setUnlocked(true)
                    statusMessage = "Pro unlocked. Enjoy the back room."
                } else {
                    statusMessage = "Could not verify purchase."
                }
            case .userCancelled:
                statusMessage = nil
            case .pending:
                statusMessage = "Purchase pending approval."
            @unknown default:
                statusMessage = nil
            }
        } catch {
            logger.error("StoreKit purchase error: \(error.localizedDescription, privacy: .public)")
            statusMessage = "Purchase did not complete."
        }
    }

    public func restorePurchases() async {
        statusMessage = nil
        do {
            try await AppStore.sync()
            await refreshEntitlements()
            statusMessage = isProUnlocked ? "Restored Nothing Mart Pro." : "No prior Pro pass found."
        } catch {
            logger.error("Restore failed: \(error.localizedDescription, privacy: .public)")
            statusMessage = "Restore failed. Check App Store sign-in."
        }
    }

    private func setUnlocked(_ unlocked: Bool) {
        isProUnlocked = unlocked
        defaults.set(unlocked, forKey: Self.cachedProKey)
    }

    private func startListeningForTransactions() {
        updatesTask = Task { [weak self] in
            for await result in Transaction.updates {
                guard let self else { return }
                if case .verified(let transaction) = result,
                   transaction.productID == Self.proProductID {
                    await transaction.finish()
                    await self.refreshEntitlements()
                }
            }
        }
    }
}
