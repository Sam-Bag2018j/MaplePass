//
//  SubscriptionManager.swift
//  DiscoverCanadaPrep
//
//  StoreKit 2 subscription state. Loads products, handles purchase/restore,
//  and tracks entitlement via Transaction.currentEntitlements + a live updates
//  listener. `isSubscribed` drives the content gate.
//

import Foundation
import StoreKit
import Observation

@Observable
final class SubscriptionManager {
    enum Plan: String, CaseIterable {
        case weekly  = "com.hackerbank.DiscoverCanadaPrep.weekly"
        case monthly = "com.hackerbank.DiscoverCanadaPrep.monthly"
        case annual  = "com.hackerbank.DiscoverCanadaPrep.annual"
    }
    static let allProductIDs = Plan.allCases.map(\.rawValue)

    private(set) var products: [Product] = []
    private(set) var isSubscribed = false
    private(set) var isLoading = false
    var lastError: String?

    private var updatesTask: Task<Void, Never>?

    init() {
        updatesTask = listenForTransactions()
        Task { await refresh() }
    }

    #if DEBUG
    /// Used by previews and the screenshot harness — fully unlocked, no StoreKit.
    init(previewSubscribed: Bool) {
        isSubscribed = previewSubscribed
    }
    #endif

    deinit { updatesTask?.cancel() }

    var hasProducts: Bool { !products.isEmpty }

    @MainActor
    func refresh() async {
        await loadProducts()
        await updateEntitlements()
    }

    @MainActor
    func loadProducts() async {
        isLoading = true
        defer { isLoading = false }
        do {
            let loaded = try await Product.products(for: Self.allProductIDs)
            products = loaded.sorted { $0.price < $1.price }
        } catch {
            lastError = error.localizedDescription
        }
    }

    @MainActor
    func updateEntitlements() async {
        var active = false
        for await result in Transaction.currentEntitlements {
            guard case .verified(let transaction) = result else { continue }
            if transaction.productType == .autoRenewable {
                let notExpired = (transaction.expirationDate ?? .distantFuture) > Date()
                if notExpired && transaction.revocationDate == nil { active = true }
            }
        }
        isSubscribed = active
    }

    @MainActor
    @discardableResult
    func purchase(_ product: Product) async -> Bool {
        do {
            let result = try await product.purchase()
            switch result {
            case .success(let verification):
                if case .verified(let transaction) = verification {
                    await transaction.finish()
                    await updateEntitlements()
                    return isSubscribed
                }
                return false
            case .userCancelled, .pending:
                return false
            @unknown default:
                return false
            }
        } catch {
            lastError = error.localizedDescription
            return false
        }
    }

    @MainActor
    func restore() async {
        do {
            try await AppStore.sync()
        } catch {
            lastError = error.localizedDescription
        }
        await updateEntitlements()
    }

    private func listenForTransactions() -> Task<Void, Never> {
        Task.detached { [weak self] in
            for await result in Transaction.updates {
                if case .verified(let transaction) = result {
                    await transaction.finish()
                }
                await self?.updateEntitlements()
            }
        }
    }
}

extension Product {
    /// True if this product offers a free introductory (trial) offer.
    var hasFreeTrial: Bool {
        subscription?.introductoryOffer?.paymentMode == .freeTrial
    }
    var trialDescription: String? {
        guard let offer = subscription?.introductoryOffer, offer.paymentMode == .freeTrial else { return nil }
        return offer.period.localizedLabel + " free trial"
    }
    var periodLabel: String {
        subscription?.subscriptionPeriod.localizedLabel ?? ""
    }
}

extension Product.SubscriptionPeriod {
    var localizedLabel: String {
        let n = value
        switch unit {
        case .day:   return n == 1 ? "1 day" : "\(n) days"
        case .week:  return n == 1 ? "week" : "\(n) weeks"
        case .month: return n == 1 ? "month" : "\(n) months"
        case .year:  return n == 1 ? "year" : "\(n) years"
        @unknown default: return ""
        }
    }
}
