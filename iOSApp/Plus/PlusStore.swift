import AppCore
import Foundation
import Observation
import StoreKit

/// The App Store side of Football Buddy Plus. It does nothing until Plus is sold (`PlusAccess.isSelling`).
@MainActor
@Observable
final class PlusStore {
    /// Created in App Store Connect under these names (docs/PLUS.md), both with a free first month.
    enum Period: String, CaseIterable {
        case year = "app.footballbuddy.player.plus.year"
        case month = "app.footballbuddy.player.plus.month"
    }

    struct Offer: Identifiable {
        let period: Period
        /// From the App Store, in the player's own currency.
        let price: String
        let freeMonth: Bool
        var id: Period { period }
    }

    enum Message { case pending, failed, nothingToRestore }

    private(set) var subscribed: Bool
    private(set) var offers: [Offer] = []
    private(set) var isLoading = false
    private(set) var isBuying = false
    private(set) var message: Message?

    @ObservationIgnored var onChange: (() -> Void)?
    @ObservationIgnored private var products: [Product] = []
    @ObservationIgnored private var updates: Task<Void, Never>?
    private let demo: Bool
    private static let subscribedKey = "plusSubscribed"

    init(demo: Bool) {
        self.demo = demo
        // The last answer of the App Store until it says otherwise: a launch without a signal keeps Plus open.
        subscribed = !demo && UserDefaults.standard.bool(forKey: Self.subscribedKey)
    }

    func start() {
        guard !demo, updates == nil else { return }
        updates = Task { [weak self] in
            await self?.refresh()
            for await update in Transaction.updates {
                if case .verified(let transaction) = update { await transaction.finish() }
                await self?.refresh()
            }
        }
    }

    func refresh() async {
        guard !demo else { return }
        var active = false
        for await entitlement in Transaction.currentEntitlements {
            if case .verified(let transaction) = entitlement, Period(rawValue: transaction.productID) != nil { active = true }
        }
        guard active != subscribed else { return }
        subscribed = active
        UserDefaults.standard.set(active, forKey: Self.subscribedKey)
        onChange?()
    }

    func loadOffers() async {
        guard !demo else {
            offers = [Offer(period: .year, price: "590 Kč", freeMonth: true), Offer(period: .month, price: "79 Kč", freeMonth: true)]
            return
        }
        guard offers.isEmpty, !isLoading else { return }
        isLoading = true
        defer { isLoading = false }
        products = (try? await Product.products(for: Period.allCases.map(\.rawValue))) ?? []
        var loaded: [Offer] = []
        for period in Period.allCases {
            guard let product = products.first(where: { $0.id == period.rawValue }) else { continue }
            loaded.append(Offer(period: period, price: product.displayPrice, freeMonth: await Self.startsWithFreeMonth(product)))
        }
        offers = loaded
    }

    private static func startsWithFreeMonth(_ product: Product) async -> Bool {
        guard let subscription = product.subscription, let intro = subscription.introductoryOffer, intro.paymentMode == .freeTrial,
              intro.period.unit == .month, intro.period.value == 1 else { return false }
        return await subscription.isEligibleForIntroOffer
    }

    func buy(_ offer: Offer) async {
        guard !isBuying, let product = products.first(where: { $0.id == offer.period.rawValue }) else { return }
        isBuying = true
        message = nil
        defer { isBuying = false }
        do {
            switch try await product.purchase() {
            case .success(.verified(let transaction)):
                await transaction.finish()
                await refresh()
            case .success(.unverified): message = .failed
            case .pending: message = .pending
            case .userCancelled: break
            @unknown default: break
            }
        } catch {
            message = .failed
        }
    }

    /// Apple's sheet checks the code and the discount itself; what it started also arrives in `Transaction.updates`.
    func codeSheetClosed(_ result: Result<Void, any Error>) async {
        message = nil
        if case .failure = result { message = .failed }
        await refresh()
    }

    func restore() async {
        guard !demo else { return }
        message = nil
        // Thrown when the player closes the sign-in: nothing to say then.
        guard (try? await AppStore.sync()) != nil else { return }
        await refresh()
        if !subscribed { message = .nothingToRestore }
    }
}
