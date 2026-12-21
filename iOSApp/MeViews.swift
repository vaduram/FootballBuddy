import AppCore
import SwiftUI

/// The Me tab: the player's card, then the settings in groups and the community, one tile each.
struct MeView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        @Bindable var model = model
        let community = model.community
        NavigationStack(path: $model.mePath) {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Button {
                        model.showCardEditor = true
                    } label: {
                        PlayerCard(data: model.currentPlayerCard)
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.plain)
                    .accessibilityHint(Text("Edit card"))
                    Text("Tap the card to add your photo and name. The card stays on this iPhone; others see only what you share below.")
                        .font(.footnote)
                        .foregroundStyle(Theme.secondary)
                    TrendsLink(route: .levels, symbol: "chart.bar.xaxis", title: LocalizedStringKey(LevelStrings.current.openLevels), subtitle: nil)
                    SectionLabel(text: "Settings")
                    LazyVGrid(columns: columns, spacing: 12) {
                        ForEach(SettingsGroup.allCases.filter { $0 != .about }) { group in
                            tile(route: .settings(group), title: group.title, detail: group.detail, symbol: group.symbol, tint: group.tint)
                        }
                        tile(route: .community, title: String(localized: "Community"), detail: communityDetail,
                             symbol: "person.2.fill", tint: Theme.sleepDeep)
                        tile(route: .settings(.about), title: SettingsGroup.about.title, detail: SettingsGroup.about.detail,
                             symbol: SettingsGroup.about.symbol, tint: SettingsGroup.about.tint)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 24)
            }
            .background(Theme.background)
            .navigationTitle("Me")
            .navigationDestination(for: Route.self) { RouteView(route: $0) }
        }
        // One alert for every community screen, so a failed delete on the hub shows as a failed request does.
        .alert("Community", isPresented: Binding(get: { community.message != nil }, set: { if !$0 { community.message = nil } })) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(community.message ?? "")
        }
    }

    private var columns: [GridItem] {
        Array(repeating: GridItem(.flexible(), spacing: 12), count: typeSize.isAccessibilitySize ? 1 : 2)
    }

    private var communityDetail: String {
        let base = String(localized: "Compare and friends")
        return model.community.isSharing ? base + " · " + String(localized: "On") : base
    }

    private func tile(route: Route, title: String, detail: String, symbol: String, tint: Color) -> some View {
        NavigationLink(value: route) {
            VStack(alignment: .leading, spacing: 10) {
                Image(systemName: symbol)
                    .font(.title3)
                    .foregroundStyle(tint)
                    .frame(width: 44, height: 44)
                    .background(tint.opacity(0.16), in: Circle())
                    .accessibilityHidden(true)
                Text(verbatim: title)
                    .font(.headline)
                    .multilineTextAlignment(.leading)
                Text(verbatim: detail)
                    .font(.footnote)
                    .foregroundStyle(Theme.secondary)
                    .multilineTextAlignment(.leading)
                Spacer(minLength: 0)
            }
            .padding(14)
            .frame(maxWidth: .infinity, minHeight: 150, maxHeight: .infinity, alignment: .topLeading)
            .background(Theme.surface, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            .accessibilityElement(children: .combine)
        }
        .buttonStyle(.plain)
    }
}
