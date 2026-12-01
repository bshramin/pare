import Observation
import StoreKit
import SwiftUI

/// Optional tips via consumable In-App Purchases. Tips unlock nothing.
/// Product IDs must match the ones created in App Store Connect (and Sift.storekit for local testing).
@MainActor
@Observable
final class TipJar {
    enum LoadState { case loading, loaded, unavailable }

    static let productIDs = [
        "com.amin.Sift.tip.small",
        "com.amin.Sift.tip.medium",
        "com.amin.Sift.tip.large",
        "com.amin.Sift.tip.huge",
    ]

    private(set) var products: [Product] = []
    private(set) var state: LoadState = .loading
    private(set) var purchasingID: String?
    private(set) var tipCount = UserDefaults.standard.integer(forKey: "tipCount")
    var showThanks = false
    var errorMessage: String?

    @ObservationIgnored private var updatesTask: Task<Void, Never>?

    init() {
        // Finish transactions that complete outside a direct purchase (e.g. Ask to Buy approvals).
        updatesTask = Task { [weak self] in
            for await update in Transaction.updates {
                guard case .verified(let transaction) = update else { continue }
                await transaction.finish()
                self?.recordTip()
            }
        }
    }

    func loadProducts() async {
        guard products.isEmpty else { return }
        state = .loading
        do {
            let fetched = try await Product.products(for: Self.productIDs)
            products = fetched.sorted { $0.price < $1.price }
            state = products.isEmpty ? .unavailable : .loaded
        } catch {
            state = .unavailable
        }
    }

    func tip(_ product: Product, using purchase: PurchaseAction) async {
        guard purchasingID == nil else { return }
        purchasingID = product.id
        defer { purchasingID = nil }
        do {
            let result = try await purchase(product)
            if case .success(let verification) = result, case .verified(let transaction) = verification {
                await transaction.finish()
                recordTip()
            }
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func recordTip() {
        tipCount += 1
        UserDefaults.standard.set(tipCount, forKey: "tipCount")
        withAnimation(.spring(response: 0.4, dampingFraction: 0.75)) { showThanks = true }
    }

    static func emoji(for productID: String) -> String {
        switch productID {
        case "com.amin.Sift.tip.small": "☕️"
        case "com.amin.Sift.tip.medium": "🍕"
        case "com.amin.Sift.tip.large": "🍱"
        default: "🎁"
        }
    }
}
