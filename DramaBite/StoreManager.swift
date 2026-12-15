import Foundation
import StoreKit

/// StoreKit 2 VIP subscriptions.
///
/// Pricing is deliberately transparent and non-predatory (the genre's
/// $20/week traps are the thing this app exists to avoid):
///   monthly $4.99, yearly $39.99, both in one subscription group.
/// Product IDs must match App Store Connect and DramaBite.storekit exactly.
@MainActor
@Observable
final class StoreManager {
    static let monthlyProductID = "com.abdulrahman.dramabite.vip.monthly"
    static let yearlyProductID = "com.abdulrahman.dramabite.vip.yearly"
    static let productIDs = [monthlyProductID, yearlyProductID]

    private(set) var products: [Product] = []
    private(set) var isVIP = false
    private(set) var isLoadingProducts = false
    private(set) var purchasingProductID: String?
    var errorMessage: String?

    private var transactionListener: Task<Void, Never>?

    init() {
        // Listen for renewals, refunds and Ask-to-Buy approvals for the
        // whole app lifetime; started once, never duplicated.
        transactionListener = Task { [weak self] in
            for await result in Transaction.updates {
                guard let self else { return }
                if let transaction = try? self.checkVerified(result) {
                    await self.updateEntitlements()
                    await transaction.finish()
                }
            }
        }
        Task {
            await loadProducts()
            await updateEntitlements()
        }
    }

    var monthlyProduct: Product? { products.first { $0.id == Self.monthlyProductID } }
    var yearlyProduct: Product? { products.first { $0.id == Self.yearlyProductID } }

    func loadProducts() async {
        isLoadingProducts = true
        defer { isLoadingProducts = false }
        do {
            products = try await Product.products(for: Self.productIDs)
                .sorted { $0.price < $1.price }
        } catch {
            errorMessage = "VIP plans couldn't be loaded. Check your connection and try again."
        }
    }

    /// Returns true only when a verified purchase completed.
    func purchase(_ product: Product) async -> Bool {
        purchasingProductID = product.id
        defer { purchasingProductID = nil }
        do {
            switch try await product.purchase() {
            case .success(let verification):
                let transaction = try checkVerified(verification)
                await updateEntitlements()
                await transaction.finish()
                Haptics.success()
                return true
            case .userCancelled:
                return false
            case .pending:
                errorMessage = "Your purchase is pending approval. VIP will unlock automatically once it's approved."
                return false
            @unknown default:
                return false
            }
        } catch {
            errorMessage = "Purchase failed: \(error.localizedDescription)"
            return false
        }
    }

    func restorePurchases() async {
        do {
            try await AppStore.sync()
            await updateEntitlements()
            if !isVIP {
                errorMessage = "No active VIP subscription was found for this Apple ID."
            }
        } catch {
            errorMessage = "Restore failed: \(error.localizedDescription)"
        }
    }

    func updateEntitlements() async {
        var active = false
        for await result in Transaction.currentEntitlements {
            guard let transaction = try? checkVerified(result) else { continue }
            if Self.productIDs.contains(transaction.productID),
               transaction.revocationDate == nil {
                active = true
            }
        }
        isVIP = active
    }

    /// Single source of truth for whether an episode can play, and for the
    /// FREE / UNLOCKED / Ad or VIP labels shown before the viewer taps.
    func access(for episode: Episode, unlockedEpisodeIDs: Set<String>) -> EpisodeAccess {
        if episode.isFree { return .free }
        if isVIP || unlockedEpisodeIDs.contains(episode.id) { return .unlocked }
        return .locked
    }

    func canWatch(_ episode: Episode, unlockedEpisodeIDs: Set<String>) -> Bool {
        access(for: episode, unlockedEpisodeIDs: unlockedEpisodeIDs) != .locked
    }

    private func checkVerified<T>(_ result: VerificationResult<T>) throws -> T {
        switch result {
        case .unverified:
            throw StoreError.failedVerification
        case .verified(let safe):
            return safe
        }
    }

    enum StoreError: Error {
        case failedVerification
    }
}
