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

                VStack(spacing: 8) {
                    PlayerCard(data: model.playerCard(for: season))
                    Button {
                        model.showCardEditor = true
                    } label: {
                        Label("Edit card", systemImage: "pencil")
                            .font(.subheadline.weight(.semibold))
                    }
                }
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

/// The season at a glance on Trends; opens the season screen.
struct SeasonCompactCard: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        let season = model.seasons[0]
        let card = model.playerCard(for: season)
        let summary = card.summary
        NavigationLink(value: Route.season) {
            HStack(spacing: 14) {
                VStack(spacing: 2) {
                    Text(card.rating.overall.map(String.init) ?? "—")
                        .font(.title2.weight(.heavy))
                        .monospacedDigit()
                        .foregroundStyle(Theme.accentFill)
                    Text(model.settings.position.map(PlayerCard.short) ?? "—")
                        .font(.caption.weight(.heavy))
                        .foregroundStyle(Theme.onPitch)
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
