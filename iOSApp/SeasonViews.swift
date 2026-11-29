import AppCore
import SwiftUI

struct SeasonView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.horizontalSizeClass) private var sizeClass
    @State private var selected: Season?

    var body: some View {
        let seasons = model.seasons
        let season = selected ?? seasons[0]
        let summary = model.seasonSummary(season)
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                if seasons.count > 1 {
                    Picker("Season", selection: Binding(get: { season }, set: { selected = $0 })) {
                        ForEach(seasons, id: \.self) { Text($0.label).tag($0) }
                    }
                    .pickerStyle(.menu)
                }

                PlayerCard(summary: summary, position: model.settings.position, club: model.settings.club)
                    .frame(maxWidth: .infinity)

                ForEach(summary.notes(), id: \.self) { note in
                    Label {
                        Text(note)
                    } icon: {
                        Image(systemName: "info.circle")
                    }
                    .font(.footnote)
                    .foregroundStyle(Theme.secondary)
                }

                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: sizeClass == .regular ? 4 : 2),
                          spacing: 10) {
                    StatTile(label: "Matches", value: "\(summary.matches)")
                    StatTile(label: "Minutes played", value: "\(Int(summary.matchMinutes.rounded()))", unit: "min")
                    StatTile(label: "Goals", value: "\(summary.goals)")
                    StatTile(label: "Assists", value: "\(summary.assists)")
                    StatTile(label: "Your average rating", value: summary.ratingAverage.map { Fmt.number($0, digits: 1) } ?? "--")
                    StatTile(label: "Top speed", value: Fmt.kmh(summary.topSpeed), unit: "km/h")
                    StatTile(label: "Distance", value: Fmt.number(summary.kilometres, digits: 1), unit: "km")
                    StatTile(label: "Sessions", value: "\(summary.sessions)")
                }

                AdaptiveColumns(spacing: 16) {
                    per90Card(summary)
                    if summary.wins + summary.draws + summary.losses > 0 {
                        resultsCard(summary)
                    }
                } trailing: {
                    bestMatches(summary)
                    if let line = LiteratureBenchmarks.seasonContext(position: model.settings.position,
                                                                     matches: model.summaries.filter { season.contains($0.startDate) }) {
                        LiteratureContextCard(line: line)
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 32)
        }
        .background(Theme.background)
        .navigationTitle("Season \(season.label)")
        .toolbar {
            Button {
                model.shareCard = .season(season)
            } label: {
                Label("Share card", systemImage: "square.and.arrow.up")
            }
        }
    }

    private func per90Card(_ summary: SeasonSummary) -> some View {
        Card {
            CardHeader(title: "Per 90 minutes", trailing: summary.per90Basis == .matches ? "from matches" : "from all sessions")
            if let per90 = summary.per90 {
                VStack(spacing: 6) {
                    row("Distance", "\(Fmt.number(per90.kilometres, digits: 2)) km")
                    row("High-speed running", "\(Fmt.number(per90.highSpeedMeters, digits: 0)) m")
                    row("Sprints", Fmt.number(per90.sprints, digits: 1))
                    row("Accelerations", per90.accelerations.map { Fmt.number($0, digits: 1) } ?? "--")
                }
            } else {
                Text("Needs at least 90 minutes of football this season.").font(.subheadline).foregroundStyle(Theme.secondary)
            }
            if let trend = summary.trend {
                Text(SeasonStrings.current.trend(trend)).font(.subheadline.weight(.semibold))
            }
            Text("Season totals divided by the minutes played, times 90. A match counts the minutes from its diary, otherwise the recorded time.")
                .font(.footnote)
                .foregroundStyle(Theme.secondary)
        }
    }

    private func row(_ title: LocalizedStringKey, _ value: String) -> some View {
        HStack {
            Text(title).font(.subheadline)
            Spacer()
            Text(value).font(.subheadline.bold()).monospacedDigit()
        }
        .frame(minHeight: 28)
    }

    private func resultsCard(_ summary: SeasonSummary) -> some View {
        Card {
            CardHeader(title: "Results")
            StackedBar(segments: [(value: Double(summary.wins), color: Theme.accent),
                                  (value: Double(summary.draws), color: Theme.secondary),
                                  (value: Double(summary.losses), color: Theme.heart)])
            VStack(spacing: 4) {
                LegendRow(color: Theme.accent, title: String(localized: "Won"), value: "\(summary.wins)")
                LegendRow(color: Theme.secondary, title: String(localized: "Drawn"), value: "\(summary.draws)")
                LegendRow(color: Theme.heart, title: String(localized: "Lost"), value: "\(summary.losses)")
            }
        }
    }

    private func bestMatches(_ summary: SeasonSummary) -> some View {
        Card {
            CardHeader(title: "Best matches")
            if summary.bestMatches.isEmpty {
                Text("No matches yet.").foregroundStyle(Theme.secondary)
            } else {
                ForEach(summary.bestMatches) { match in
                    NavigationLink(value: Route.summary(match.id)) {
                        HStack(spacing: 12) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(match.opponent.map { SeasonStrings.current.versus($0) } ?? match.name)
                                    .font(.subheadline.bold())
                                Text(Fmt.day(match.startDate)).font(.footnote).foregroundStyle(Theme.secondary)
                            }
                            Spacer()
                            if let goalsFor = match.goalsFor, let goalsAgainst = match.goalsAgainst {
                                Text(verbatim: "\(goalsFor):\(goalsAgainst)").font(.subheadline).monospacedDigit()
                            }
                            if let rating = match.diary?.rating {
                                Text(verbatim: "\(rating)/10")
                                    .font(.caption.bold())
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 2)
                                    .background(Theme.accentFill, in: RoundedRectangle(cornerRadius: 5))
                                    .foregroundStyle(Theme.onAccent)
                            }
                            Image(systemName: "chevron.right").font(.footnote.bold()).foregroundStyle(Theme.secondary)
                        }
                        .frame(minHeight: 44)
                    }
                    .buttonStyle(.plain)
                }
                Text("Your own rating first, then distance per minute.").font(.footnote).foregroundStyle(Theme.secondary)
            }
        }
    }
}

/// A trading-card summary of one season in the app's own look: per-90 numbers and totals, no
/// overall rating and no club badge. Fixed dark colours, so it looks the same in both
/// appearances and in shared images.
struct PlayerCard: View {
    let summary: SeasonSummary
    let position: PlayingPosition?
    let club: String?

    static let size = CGSize(width: 300, height: 420)

    var body: some View {
        let per90 = summary.per90
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(position.map(Self.short) ?? "—")
                        .font(.system(size: 40, weight: .heavy))
                        .foregroundStyle(Theme.accentFill)
                    Text(summary.season.label).font(.subheadline.weight(.semibold))
                }
                Spacer()
                Image(systemName: "figure.soccer")
                    .font(.system(size: 64, weight: .regular))
                    .foregroundStyle(Theme.heat.opacity(0.9))
            }
            if let club, !club.isEmpty {
                Text(club)
                    .font(.caption.weight(.semibold))
                    .textCase(.uppercase)
                    .kerning(0.8)
                    .lineLimit(1)
                    .padding(.top, 14)
                    .foregroundStyle(Theme.onPitch.opacity(0.75))
            }
            Spacer(minLength: 12)
            Rectangle().fill(Theme.accentFill.opacity(0.45)).frame(height: 1)
            Grid(alignment: .leading, horizontalSpacing: 10, verticalSpacing: 14) {
                GridRow {
                    stat(per90.map { Fmt.number($0.kilometres, digits: 1) } ?? "--", "km / 90")
                    stat(per90.map { Fmt.number($0.sprints, digits: 1) } ?? "--", "sprints / 90")
                    stat(per90.map { Fmt.number($0.highSpeedMeters, digits: 0) } ?? "--", "fast m / 90")
                }
                GridRow {
                    stat(Fmt.kmh(summary.topSpeed), "top km/h")
                    stat("\(summary.goals)", "goals")
                    stat("\(summary.assists)", "assists")
                }
            }
            .padding(.vertical, 16)
            Rectangle().fill(Theme.accentFill.opacity(0.45)).frame(height: 1)
            Text("Matches \(summary.matches) · \(Int(summary.matchMinutes.rounded())) min")
                .font(.footnote.weight(.semibold))
                .padding(.top, 10)
                .foregroundStyle(Theme.onPitch.opacity(0.75))
        }
        .padding(22)
        .frame(width: Self.size.width, height: Self.size.height, alignment: .topLeading)
        .background(
            LinearGradient(colors: [Color(hex: 0x2A4A2F), Theme.pitch, Color(hex: 0x0B0E0C)],
                           startPoint: .topLeading, endPoint: .bottomTrailing),
            in: RoundedRectangle(cornerRadius: 28, style: .continuous)
        )
        .overlay(
            Circle()
                .stroke(Theme.onPitch.opacity(0.07), lineWidth: 1.5)
                .frame(width: 220, height: 220)
                .offset(x: 120, y: -150)
                .clipped()
        )
        .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 28, style: .continuous).strokeBorder(Theme.accentFill.opacity(0.6), lineWidth: 1.5))
        .foregroundStyle(Theme.onPitch)
        .environment(\.colorScheme, .dark)
        .accessibilityElement(children: .combine)
    }

    private func stat(_ value: String, _ label: LocalizedStringKey) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(value).font(.system(size: 26, weight: .heavy)).monospacedDigit().lineLimit(1).minimumScaleFactor(0.6)
            Text(label).font(.caption2.weight(.semibold)).textCase(.uppercase).foregroundStyle(Theme.onPitch.opacity(0.7))
                .lineLimit(1).minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    static func short(_ position: PlayingPosition) -> String {
        switch position {
        case .goalkeeper: String(localized: "GK")
        case .defender: String(localized: "DEF")
        case .midfielder: String(localized: "MID")
        case .forward: String(localized: "FWD")
        }
    }
}

/// The season at a glance on Trends; opens the season screen.
struct SeasonCompactCard: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        let season = model.seasons[0]
        let summary = model.seasonSummary(season)
        NavigationLink(value: Route.season) {
            HStack(spacing: 14) {
                VStack(spacing: 4) {
                    Text(model.settings.position.map(PlayerCard.short) ?? "—")
                        .font(.headline.weight(.heavy))
                        .foregroundStyle(Theme.accentFill)
                    Image(systemName: "figure.soccer").font(.title3).foregroundStyle(Theme.heat)
                }
                .frame(width: 52, height: 68)
                .background(
                    LinearGradient(colors: [Color(hex: 0x2A4A2F), Theme.pitch], startPoint: .top, endPoint: .bottom),
                    in: RoundedRectangle(cornerRadius: 10, style: .continuous)
                )
                .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).strokeBorder(Theme.accentFill.opacity(0.6)))
                VStack(alignment: .leading, spacing: 3) {
                    Text("Season \(season.label)").font(.headline)
                    Text("Matches \(summary.matches) · Goals \(summary.goals) · Assists \(summary.assists)")
                        .font(.footnote)
                        .foregroundStyle(Theme.secondary)
                    if let per90 = summary.per90 {
                        Text("\(Fmt.number(per90.kilometres, digits: 1)) km per 90 minutes")
                            .font(.footnote)
                            .foregroundStyle(Theme.secondary)
                    }
                }
                Spacer()
                Image(systemName: "chevron.right").font(.footnote.bold()).foregroundStyle(Theme.secondary)
            }
            .padding(16)
            .background(Theme.surface, in: RoundedRectangle(cornerRadius: 16))
        }
        .buttonStyle(.plain)
    }
}
