import AppCore
import StoreKit
import SwiftUI

extension AppModel {
    var plusAccess: PlusAccess {
        PlusAccess.access(selling: sellsPlus, subscribed: plus.subscribed, early: settings.keepsPlus, testingWithoutPlus: testsWithoutPlus)
    }

    func allows(_ feature: PlusFeature) -> Bool { plusAccess.allows(feature) }

    /// Bought, restored or run out: the watch, the widgets and the reminders follow.
    func plusChanged() {
        forgetGymAhead()
        syncWatchSettings()
        sendGymAhead()
        publishWidgetSnapshot()
        rescheduleWeeklyReview()
    }
}

extension PlusFeature {
    var symbol: String {
        switch self {
        case .trainingPlan: "chart.line.uptrend.xyaxis"
        case .season: "calendar"
        case .readinessDetail: "gauge.with.needle"
        case .replay: "play.rectangle"
        case .gymProgress: "dumbbell.fill"
        case .ownRuns: "figure.run"
        case .testTrends: "stopwatch"
        case .longMobility: "figure.flexibility"
        case .meals: "fork.knife"
        case .watchScreen: "applewatch"
        case .widgets: "square.grid.2x2"
        }
    }
}

/// What Plus adds, what stays free, the prices; for a player who has it, a thank you and the subscription's settings.
struct PlusView: View {
    @Environment(AppModel.self) private var model
    /// The part the player asked for, first in the list.
    var feature: PlusFeature?
    @State private var managing = false
    @State private var enteringCode = false

    private static let terms = URL(string: "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/")!

    private var features: [PlusFeature] {
        guard let feature else { return PlusFeature.allCases }
        return [feature] + PlusFeature.allCases.filter { $0 != feature }
    }

    var body: some View {
        let s = PlusStrings.current
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                if model.isTesterBuild { testerSwitch }
                Text(verbatim: s.headline)
                    .font(.title2.bold())
                    .fixedSize(horizontal: false, vertical: true)
                if model.plusAccess.hasPlus {
                    owned(s)
                } else {
                    shop(s)
                }
                Card {
                    ForEach(features) { row($0, s) }
                }
                Label { Text(verbatim: s.staysFree) } icon: { Image(systemName: "checkmark.circle.fill").foregroundStyle(Theme.accent) }
                    .font(.footnote)
                links(s)
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 24)
        }
        .background(Theme.background)
        .navigationTitle(Text(verbatim: PlusStrings.name))
        .navigationBarTitleDisplayMode(.inline)
        .manageSubscriptionsSheet(isPresented: $managing)
        .offerCodeRedemption(isPresented: $enteringCode) { result in
            Task { await model.plus.codeSheetClosed(result) }
        }
        .task(id: model.plusAccess.hasPlus) { if !model.plusAccess.hasPlus { await model.plus.loadOffers() } }
    }

    /// Testers only, so not translated.
    private var testerSwitch: some View {
        Card {
            Toggle(isOn: Binding(get: { model.testsWithoutPlus }, set: { model.setTestsWithoutPlus($0) })) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: "Test build: app without Plus").font(.subheadline.weight(.semibold))
                    Text(verbatim: "Locks Plus and opens the shop. Purchases in TestFlight are only a test.")
                        .font(.footnote)
                        .foregroundStyle(Theme.secondary)
                }
            }
            .accessibilityIdentifier("plus.tester")
        }
    }

    private func row(_ feature: PlusFeature, _ s: PlusStrings) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: feature.symbol)
                .foregroundStyle(Theme.accent)
                .frame(width: 26)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: s.title(feature)).font(.subheadline.weight(.semibold))
                Text(verbatim: s.line(feature)).font(.footnote).foregroundStyle(Theme.secondary)
            }
            .fixedSize(horizontal: false, vertical: true)
        }
        .accessibilityElement(children: .combine)
    }

    private func owned(_ s: PlusStrings) -> some View {
        Card {
            Label { Text(verbatim: model.plus.subscribed ? s.active : s.early) } icon: { Image(systemName: "checkmark.seal.fill") }
                .font(.headline)
                .foregroundStyle(Theme.accent)
            if model.plus.subscribed {
                Button(s.manage) { managing = true }.buttonStyle(.action(.secondary))
            }
        }
    }

    private func shop(_ s: PlusStrings) -> some View {
        let store = model.plus
        return Card {
            if store.offers.isEmpty {
                if store.isLoading {
                    ProgressView().frame(maxWidth: .infinity, minHeight: 44)
                } else {
                    Text(verbatim: s.unavailable).font(.subheadline)
                    Button(s.tryAgain) { Task { await store.loadOffers() } }.buttonStyle(.action(.secondary))
                }
            }
            ForEach(store.offers) { offer in
                Button {
                    Task { await store.buy(offer) }
                } label: {
                    VStack(spacing: 2) {
                        Text(verbatim: offer.period == .year ? s.year(offer.price) : s.month(offer.price)).font(.headline)
                        if offer.freeMonth { Text(verbatim: s.freeMonth).font(.caption) }
                    }
                    .frame(maxWidth: .infinity, minHeight: 44)
                }
                .buttonStyle(.action(offer.period == .year ? .primary : .secondary))
                .disabled(store.isBuying)
                .accessibilityIdentifier("plus.\(offer.period == .year ? "year" : "month")")
            }
            if let message = store.message {
                Text(verbatim: text(message, s)).font(.subheadline.weight(.semibold))
            }
            Text(verbatim: s.renews).font(.caption).foregroundStyle(Theme.secondary)
        }
    }

    private func text(_ message: PlusStore.Message, _ s: PlusStrings) -> String {
        switch message {
        case .pending: s.pending
        case .failed: s.failed
        case .nothingToRestore: s.nothingToRestore
        }
    }

    private func links(_ s: PlusStrings) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            if !model.plusAccess.hasPlus || model.plus.subscribed {
                Button(s.enterCode) { enteringCode = true }
                    .frame(minHeight: 44)
                    .accessibilityIdentifier("plus.code")
            }
            Button(s.restore) { Task { await model.plus.restore() } }.frame(minHeight: 44)
            Link(s.terms, destination: Self.terms).frame(minHeight: 44)
            Link(s.privacy, destination: AppLinks.privacyPolicy).frame(minHeight: 44)
        }
        .font(.footnote.weight(.semibold))
    }
}

extension View {
    /// The shop over this view, opened by a tap on a locked part.
    func plusSheet(_ feature: Binding<PlusFeature?>) -> some View {
        sheet(item: feature) { asked in
            NavigationStack {
                PlusView(feature: asked)
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) {
                            Button(PlusStrings.current.close) { feature.wrappedValue = nil }
                        }
                    }
            }
        }
    }
}

/// In place of a part that belongs to Plus: what it is and the way to it. `PlusLockedCard` for a page, this inside a card.
struct PlusLockedRow: View {
    let feature: PlusFeature
    @State private var shown: PlusFeature?

    var body: some View {
        let s = PlusStrings.current
        Button {
            shown = feature
        } label: {
            HStack(spacing: 12) {
                Image(systemName: "lock.fill").foregroundStyle(Theme.accent).accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: s.title(feature)).font(.subheadline.weight(.semibold)).foregroundStyle(Theme.text)
                    Text(verbatim: s.line(feature)).font(.footnote).foregroundStyle(Theme.secondary)
                    Text(verbatim: s.see).font(.footnote.weight(.semibold)).foregroundStyle(Theme.accent)
                }
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
            }
            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
            .contentShape(Rectangle())
            .accessibilityElement(children: .combine)
        }
        .buttonStyle(.press)
        .accessibilityHint(Text(verbatim: s.partOfPlus))
        .accessibilityIdentifier("plus.locked.\(feature.rawValue)")
        .plusSheet($shown)
    }
}

struct PlusLockedCard: View {
    let feature: PlusFeature

    var body: some View {
        Card { PlusLockedRow(feature: feature) }
    }
}

/// A whole screen that belongs to Plus.
struct PlusGate<Content: View>: View {
    let feature: PlusFeature
    @ViewBuilder let content: () -> Content
    @Environment(AppModel.self) private var model

    var body: some View {
        if model.allows(feature) {
            content()
        } else {
            ScrollView {
                PlusLockedCard(feature: feature).padding(.horizontal, 20)
            }
            .background(Theme.background)
            .navigationTitle(Text(verbatim: PlusStrings.current.title(feature)))
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}
