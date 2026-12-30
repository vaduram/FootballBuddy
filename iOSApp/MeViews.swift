import AppCore
import SwiftUI

/// The Me tab: the player's card, badges, levels and friends, then the settings as a short list.
struct MeView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dynamicTypeSize) private var typeSize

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
                        HStack(spacing: 4) {
                            Text(verbatim: MeStrings.current.cardStays)
                                .font(.footnote)
                                .foregroundStyle(Theme.secondary)
                            InfoTextButton(title: String(localized: "Player card"), lines: [
                                community.isOffered
                                    ? String(localized: "Tap the card to add your photo and name. The card stays on this iPhone; others see only what you share below.")
                                    : String(localized: "Tap the card to add your photo and name."),
                            ])
                        }
                        shortcuts
                        SectionLabel(text: "Settings")
                            .id("settingsTiles")
                        settingsList
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 24)
                }
                .background(Theme.background)
                .navigationTitle("Me")
                .navigationDestination(for: Route.self) { RouteView(route: $0) }
                // The `settings` demo screen: the list in view.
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

    private var shortcuts: some View {
        let strings = MeStrings.current
        let layout = typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(spacing: 10)) : AnyLayout(HStackLayout(spacing: 10))
        return layout {
            shortcut(.achievements, strings.badges(model.achievementReport?.badgesEarned ?? 0), "rosette", Theme.seriesA)
            shortcut(.levels, LevelStrings.current.title, "chart.bar.xaxis", Theme.accent)
            // Without sharing there are no friends yet: the community screen sets it up.
            if model.community.isOffered {
                shortcut(model.community.isSharing ? .friends : .community, strings.friends, "person.2.fill", Theme.seriesB)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
    }

    private func shortcut(_ route: Route, _ title: String, _ symbol: String, _ tint: Color) -> some View {
        NavigationLink(value: route) {
            let tile = VStack(spacing: 8) {
                icon(symbol, tint, size: 44)
                Text(verbatim: title)
                    .font(.subheadline.weight(.semibold))
                    .lineLimit(typeSize.isAccessibilitySize ? nil : 1)
                    .minimumScaleFactor(0.7)
            }
            .padding(.horizontal, 6)
            .padding(.vertical, 12)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Theme.surface, in: RoundedRectangle(cornerRadius: Corner.row, style: .continuous))
            .accessibilityElement(children: .combine)
            // The community row below is the zoom source of its own route.
            if route == .community {
                tile
            } else {
                tile.zoomSource(route, cornerRadius: Corner.row)
            }
        }
        .buttonStyle(.press)
    }

    private struct SettingsRow: Identifiable {
        let route: Route
        let title: String
        var value: String?
        let symbol: String
        let tint: Color
        var id: Route { route }
    }

    /// The groups, the community, and About last.
    private var rows: [SettingsRow] {
        let groups = SettingsGroup.allCases.filter { $0 != .about }.map {
            SettingsRow(route: .settings($0), title: $0.title, symbol: $0.symbol, tint: $0.tint)
        }
        let about = SettingsGroup.about
        let plus = model.sellsPlus || model.isTesterBuild ? [SettingsRow(route: .plus, title: PlusStrings.name, symbol: "star.fill", tint: Theme.accent)] : []
        let community = model.community.isOffered
            ? [SettingsRow(route: .community, title: String(localized: "Community"),
                           value: model.community.isSharing ? String(localized: "On") : nil, symbol: "person.2.fill", tint: Theme.sleepDeep)]
            : []
        return plus + groups + community + [
            SettingsRow(route: .settings(about), title: about.title, symbol: about.symbol, tint: about.tint),
        ]
    }

    private var settingsList: some View {
        let items = rows
        return VStack(spacing: 0) {
            ForEach(items) { row in
                settingsRow(row)
                if row.id != items.last?.id {
                    Divider().overlay(Theme.divider).padding(.leading, 58)
                }
            }
        }
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: Corner.row, style: .continuous))
    }

    private func settingsRow(_ row: SettingsRow) -> some View {
        NavigationLink(value: row.route) {
            HStack(spacing: 12) {
                icon(row.symbol, row.tint, size: 32)
                Text(verbatim: row.title)
                    .font(.body.weight(.semibold))
                    .multilineTextAlignment(.leading)
                    .lineLimit(typeSize.isAccessibilitySize ? nil : 1)
                    .minimumScaleFactor(0.75)
                Spacer(minLength: 8)
                if let value = row.value {
                    Text(verbatim: value)
                        .font(.subheadline)
                        .foregroundStyle(Theme.secondary)
                }
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Theme.secondary)
                    .accessibilityHidden(true)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .frame(minHeight: 52)
            .contentShape(Rectangle())
            .accessibilityElement(children: .combine)
            .zoomSource(row.route, cornerRadius: Corner.row)
        }
        .buttonStyle(.press)
    }

    private func icon(_ symbol: String, _ tint: Color, size: CGFloat) -> some View {
        Image(systemName: symbol)
            .font(size > 40 ? .title3 : .subheadline)
            .foregroundStyle(tint)
            .frame(width: size, height: size)
            .background(tint.opacity(0.16), in: Circle())
            .accessibilityHidden(true)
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
