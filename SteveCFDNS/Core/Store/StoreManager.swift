import Foundation
import OSLog
import StoreKit

@Observable
@MainActor
final class StoreManager {

    private static let logger = Logger(subsystem: "SteveCFDNS", category: "Store")

    // MARK: - Product IDs

    static let proMonthlyID  = "pro_monthly_sub"
    static let proYearlyID   = "pro_yearly_sub"
    static let proLifetimeID = "pro_lifetime"

    private static let subscriptionIDs: Set<String> = [proMonthlyID, proYearlyID]
    private static let allProductIDs: Set<String> = [proMonthlyID, proYearlyID, proLifetimeID]

    private static let appGroupID = "group.me.surgeee.SteveCFDNS.shared"
    private static let shouldBootstrapStoreKit: Bool = {
        ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] == nil
            && NSClassFromString("XCTestCase") == nil
    }()

    // MARK: - State

    private(set) var products: [Product] = []
    private(set) var isPro: Bool = false
    private(set) var currentSubscription: Product? = nil
    private(set) var expirationDate: Date? = nil
    private(set) var isLifetime: Bool = false
    private(set) var isLoading: Bool = false
    private(set) var errorMessage: String?
    private(set) var missingProductIDs: [String] = []
    private(set) var introEligibility: [String: Bool] = [:]

    // MARK: - Private

    @ObservationIgnored nonisolated(unsafe) private var transactionListener: Task<Void, Never>?

    // MARK: - Computed

    var monthlyProduct: Product?  { products.first { $0.id == Self.proMonthlyID } }
    var yearlyProduct: Product?   { products.first { $0.id == Self.proYearlyID } }
    var lifetimeProduct: Product? { products.first { $0.id == Self.proLifetimeID } }

    var yearlySavingsPercent: Int {
        guard let monthly = monthlyProduct, let yearly = yearlyProduct else { return 0 }
        let monthlyAnnual = monthly.price * 12
        guard monthlyAnnual > 0 else { return 0 }
        let savings = (monthlyAnnual - yearly.price) / monthlyAnnual * 100
        return NSDecimalNumber(decimal: savings).intValue
    }

    // MARK: - Init

    init(bootstrapStoreKit: Bool? = nil) {
        let shouldBootstrap = bootstrapStoreKit ?? StoreManager.shouldBootstrapStoreKit
        guard shouldBootstrap else { return }

        transactionListener = listenForTransactions()
        Task {
            await loadProducts()
            await updatePurchasedStatus()
            await checkIntroEligibility()
        }
    }

    deinit {
        transactionListener?.cancel()
    }

    // MARK: - Load Products

    func loadProducts() async {
        isLoading = true
        defer { isLoading = false }

        do {
            let storeProducts = try await Product.products(for: Self.allProductIDs)
            products = storeProducts.sorted { lhs, rhs in
                let order: [String: Int] = [
                    Self.proMonthlyID: 0,
                    Self.proYearlyID: 1,
                    Self.proLifetimeID: 2
                ]
                return (order[lhs.id] ?? 99) < (order[rhs.id] ?? 99)
            }
            let loadedIDs = products.map(\.id).joined(separator: ",")
            Self.logger.info("Loaded product IDs: \(loadedIDs, privacy: .public)")

            let missing = Self.allProductIDs.subtracting(Set(products.map(\.id))).sorted()
            missingProductIDs = missing
            if !missing.isEmpty {
                let missingText = missing.joined(separator: ",")
                Self.logger.error("Missing product IDs: \(missingText, privacy: .public)")
            }
        } catch {
            errorMessage = error.localizedDescription
            Self.logger.error("Failed to load products: \(error.localizedDescription, privacy: .public)")
        }
    }

    // MARK: - Purchase

    @discardableResult
    func purchase(_ product: Product) async throws -> Bool {
        errorMessage = nil
        let result = try await product.purchase()

        switch result {
        case .success(let verification):
            let transaction = try checkVerified(verification)
            await transaction.finish()
            await updatePurchasedStatus()
            Self.logger.info("Purchase success: \(product.id, privacy: .public)")
            #if canImport(UIKit)
            HapticFeedback.success()
            #endif
            return true

        case .userCancelled:
            errorMessage = "Purchase cancelled."
            Self.logger.info("Purchase cancelled: \(product.id, privacy: .public)")
            return false

        case .pending:
            errorMessage = "Purchase pending approval."
            Self.logger.info("Purchase pending: \(product.id, privacy: .public)")
            return false

        @unknown default:
            errorMessage = "Unknown purchase state."
            Self.logger.error("Purchase unknown state: \(product.id, privacy: .public)")
            return false
        }
    }

    // MARK: - Restore

    func restore() async {
        do {
            try await AppStore.sync()
            await updatePurchasedStatus()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    // MARK: - Status Check

    func updatePurchasedStatus() async {
        var foundPro = false
        var foundSubscription: Product?
        var foundExpiration: Date?
        var foundLifetime = false

        // Check lifetime (non-consumable)
        if let result = await Transaction.latest(for: Self.proLifetimeID) {
            if let transaction = try? checkVerified(result),
               transaction.revocationDate == nil {
                foundPro = true
                foundLifetime = true
            }
        }

        // Check subscriptions
        if !foundLifetime {
            for await result in Transaction.currentEntitlements {
                guard let transaction = try? checkVerified(result) else { continue }

                if Self.subscriptionIDs.contains(transaction.productID),
                   transaction.revocationDate == nil {
                    foundPro = true
                    foundSubscription = products.first { $0.id == transaction.productID }
                    foundExpiration = transaction.expirationDate
                }
            }
        }

        isPro = foundPro
        currentSubscription = foundSubscription
        expirationDate = foundExpiration
        isLifetime = foundLifetime

        syncProStatusToAppGroup()
    }

    // MARK: - Intro Offer Eligibility

    func checkIntroEligibility() async {
        var eligibility: [String: Bool] = [:]
        for product in products {
            guard product.subscription != nil else { continue }
            let isEligible = await product.subscription?.isEligibleForIntroOffer ?? false
            eligibility[product.id] = isEligible
        }
        introEligibility = eligibility
    }

    func isEligibleForIntroOffer(_ productID: String) -> Bool {
        introEligibility[productID] ?? false
    }

    func introOfferDays(for product: Product) -> Int? {
        guard let intro = product.subscription?.introductoryOffer,
              intro.paymentMode == .freeTrial else { return nil }
        let period = intro.period
        switch period.unit {
        case .day: return period.value
        case .week: return period.value * 7
        case .month: return period.value * 30
        case .year: return period.value * 365
        @unknown default: return nil
        }
    }

    // MARK: - App Group Sync (for Widgets)

    private func syncProStatusToAppGroup() {
        let defaults = UserDefaults(suiteName: Self.appGroupID)
        defaults?.set(isPro, forKey: "isPro")
    }

    // MARK: - Transaction Listener

    private func listenForTransactions() -> Task<Void, Never> {
        Task.detached { [weak self] in
            for await result in Transaction.updates {
                guard let self else { return }
                if let transaction = try? self.checkVerified(result) {
                    await transaction.finish()
                    await self.updatePurchasedStatus()
                    await self.checkIntroEligibility()
                }
            }
        }
    }

    // MARK: - Verification

    private nonisolated func checkVerified<T>(
        _ result: VerificationResult<T>
    ) throws -> T {
        switch result {
        case .unverified(_, let error):
            throw error
        case .verified(let value):
            return value
        }
    }
}
