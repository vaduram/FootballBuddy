import AppCore
import SwiftUI

/// The Me tab: the player's card, then the settings in groups and the community, one tile each.
struct MeView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        @Bindable var model = model
        let community = model.community
        NavigationStack(path: $model.mePath) {
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(alignment: .leading, spacing: 14) {
                        Button {
                            model.showCardEditor = true
                        } label: {
                            PlayerCard(data: model.currentPlayerCard)
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.press)
                        .accessibilityHint(Text("Edit card"))
                        .accessibilityIdentifier("me.playerCard")
                        Text("Tap the card to add your photo and name. The card stays on this iPhone; others see only what you share below.")
                            .font(.footnote)
                            .foregroundStyle(Theme.secondary)
                        TrendsLink(route: .levels, symbol: "chart.bar.xaxis", title: LocalizedStringKey(LevelStrings.current.openLevels), subtitle: nil)
                        SectionLabel(text: "Settings")
                            .id("settingsTiles")
                        TileGrid(items: tiles) { tile($0) }
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 24)
                }
                .background(Theme.background)
                .navigationTitle("Me")
                .navigationDestination(for: Route.self) { RouteView(route: $0) }
                // The `settings` demo screen: the tiles in view.
                .task {
                    guard model.mePath.isEmpty, model.settingsScrollTarget == "settingsTiles" else { return }
                    model.settingsScrollTarget = nil
                    try? await Task.sleep(for: .milliseconds(400))
                    proxy.scrollTo("settingsTiles", anchor: .top)
                }
            }
        }
        .zoomStack()
        // One alert for every community screen, so a failed delete on the hub shows as a failed request does.
        .alert("Community", isPresented: Binding(get: { community.message != nil }, set: { if !$0 { community.message = nil } })) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(community.message ?? "")
        }
    }

    private struct Tile: Identifiable {
        let route: Route
        let title: String
        let detail: String
        let symbol: String
        let tint: Color
        var id: Route { route }
    }

    /// The groups, the community, and About last.
    private var tiles: [Tile] {
        let groups = SettingsGroup.allCases.filter { $0 != .about }.map {
            Tile(route: .settings($0), title: $0.title, detail: $0.detail, symbol: $0.symbol, tint: $0.tint)
        }
        let about = SettingsGroup.about
        return groups + [
            Tile(route: .community, title: String(localized: "Community"), detail: communityDetail, symbol: "person.2.fill", tint: Theme.sleepDeep),
            Tile(route: .settings(about), title: about.title, detail: about.detail, symbol: about.symbol, tint: about.tint),
        ]
    }

    private var communityDetail: String {
        let base = String(localized: "Compare and friends")
        return model.community.isSharing ? base + " · " + String(localized: "On") : base
    }

    private func tile(_ tile: Tile) -> some View {
        NavigationLink(value: tile.route) {
            VStack(alignment: .leading, spacing: 10) {
                Image(systemName: tile.symbol)
                    .font(.title3)
                    .foregroundStyle(tile.tint)
                    .frame(width: 44, height: 44)
                    .background(tile.tint.opacity(0.16), in: Circle())
                    .accessibilityHidden(true)
                Text(verbatim: tile.title)
                    .font(.headline)
                    .multilineTextAlignment(.leading)
                Text(verbatim: tile.detail)
                    .font(.footnote)
                    .foregroundStyle(Theme.secondary)
                    .multilineTextAlignment(.leading)
                Spacer(minLength: 0)
            }
            .padding(14)
            .frame(maxWidth: .infinity, minHeight: 150, maxHeight: .infinity, alignment: .topLeading)
            .background(Theme.surface, in: RoundedRectangle(cornerRadius: Corner.row, style: .continuous))
            .accessibilityElement(children: .combine)
            .zoomSource(tile.route, cornerRadius: Corner.row)
        }
        .buttonStyle(.press)
    }
}

/// Tiles two to a row, one at accessibility sizes. A `Grid` gives both tiles of a row the height of the taller one;
/// each tile fills its cell with `maxHeight: .infinity`.
struct TileGrid<Item: Identifiable, Tile: View>: View {
    let items: [Item]
    @ViewBuilder let tile: (Item) -> Tile
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let perRow = typeSize.isAccessibilitySize ? 1 : 2
        let rows = stride(from: 0, to: items.count, by: perRow).map { Array(items[$0..<min($0 + perRow, items.count)]) }
        Grid(horizontalSpacing: 12, verticalSpacing: 12) {
            ForEach(rows.indices, id: \.self) { index in
                GridRow {
                    ForEach(rows[index]) { tile($0) }
                    if rows[index].count < perRow {
                        Color.clear.gridCellUnsizedAxes([.horizontal, .vertical])
                    }
                }
            }
        }
    }
}
