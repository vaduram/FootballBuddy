import AppCore
import PhotosUI
import SwiftUI

struct SeasonView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.horizontalSizeClass) private var sizeClass
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var selected: Season?
    @State private var pickedItem: PhotosPickerItem?
    @State private var processing = false
    @State private var noPersonFound = false

    var body: some View {
        let seasons = model.seasons
        let season = selected ?? seasons[0]
        let summary = model.seasonSummary(season)
        let card = model.playerCard(for: season)
        let counters = DiaryTotals.totals(model.summaries.filter { season.contains($0.startDate) }, position: model.settings.position)
        let keeper = model.settings.position == .goalkeeper
        ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    if seasons.count > 1 {
                        Picker("Season", selection: Binding(get: { season }, set: { selected = $0 })) {
                            ForEach(seasons, id: \.self) { Text($0.label).tag($0) }
                        }
                        .pickerStyle(.menu)
                    }

                    SeasonGoalCard(season: season)

                    let honest = CardHonestStrings.current
                    if model.allows(.season) {
                        Text(honest.developmentTitle).font(.headline)
                        runningTrends
                    }

                    if card.rating.comparison == .compared {
                        Text(honest.comparisonTitle).font(.headline)
                    }
                    VStack(spacing: 8) {
                        PlayerCard(data: card)
                        cardButtons
                    }
                    .frame(maxWidth: .infinity)

                    if card.summary.season != season {
                        note(SeasonStrings.current.cardShowsSeason(card.summary.season.label))
                    }
                    ForEach(summary.notes(), id: \.self) { text in
                        note(text)
                    }

                    if model.allows(.season) {
                        numbers(summary, counters: counters, keeper: keeper, season: season)
                    } else {
                        PlusLockedCard(feature: .season)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 32)
            }
            .task { await showDemoCounters(proxy) }
        }
        .background(Theme.background)
        .navigationTitle("Season \(season.label)")
        .undoBar()
        .toolbar {
            Button {
                model.shareCard = .season(season)
            } label: {
                Label("Share card", systemImage: "square.and.arrow.up")
            }
        }
        .loadsPlayerPhoto($pickedItem, processing: $processing) { photo in
            noPersonFound = !photo.isCutout
            model.setPlayerPhoto(photo)
        }
    }

    @ViewBuilder
    private func numbers(_ summary: SeasonSummary, counters: [DiaryCounterTotal], keeper: Bool, season: Season) -> some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10),
                                 count: sizeClass == .regular ? 4 : typeSize.isAccessibilitySize ? 1 : 2),
                  spacing: 10) {
            StatTile(label: "Matches", value: "\(summary.matches)")
            StatTile(label: "Minutes played", value: "\(Int(summary.matchMinutes.rounded()))", unit: "min",
                     spoken: Spoken.minutes(summary.matchMinutes))
            if keeper {
                ForEach(counters, id: \.counter) { DiaryCounterTile(total: $0) }
            }
            StatTile(label: "Goals", value: "\(summary.goals)")
            StatTile(label: "Assists", value: "\(summary.assists)")
            if !keeper {
                ForEach(counters, id: \.counter) { DiaryCounterTile(total: $0) }
            }
            StatTile(label: "Your average rating", value: summary.ratingAverage.map { Fmt.number($0, digits: 1) } ?? "--")
            StatTile(label: "Top speed", value: Fmt.kmh(summary.topSpeed), unit: "km/h", spoken: Spoken.kmh(summary.topSpeed))
            StatTile(label: "Distance", value: Fmt.number(summary.kilometres, digits: 1), unit: "km",
                     spoken: Spoken.measurement(summary.kilometres, UnitLength.kilometers, digits: 1))
            StatTile(label: "Sessions", value: "\(summary.sessions)")
        }
        .id("seasonCounters")

        AdaptiveColumns(spacing: 16) {
            per90Card(summary)
            if summary.wins + summary.draws + summary.losses > 0 {
                resultsCard(summary)
            }
        } trailing: {
            bestMatches(summary)
            let seasonMatches = model.summaries.filter { season.contains($0.startDate) }
            ForEach(LiteratureBenchmarks.seasonNotes(position: model.settings.position, matches: seasonMatches,
                                                     values: model.settings.referenceValues), id: \.self) { note in
                BenchmarkNoteCard(note: note)
            }
            if !model.settings.playForFun, let mirror = RatingByResult.mirror(seasonMatches) {
                RatingByResultCard(mirror: mirror)
            }
        }
    }

    /// The `seasoncounters` demo screen scrolls to the tiles, which sit below the player card.
    @MainActor
    private func showDemoCounters(_ proxy: ScrollViewProxy) async {
        guard model.demoScreen == "seasoncounters" else { return }
        try? await Task.sleep(for: .milliseconds(500))
        proxy.scrollTo("seasonCounters", anchor: .top)
    }

    /// The card editor and the photo, which is the player card's own: changing it here changes it there.
    private var cardButtons: some View {
        let hasPhoto = model.playerPhoto != nil
        let edit = Button {
            model.showCardEditor = true
        } label: {
            Label("Edit card", systemImage: "pencil")
        }
        let pick = PhotosPicker(selection: $pickedItem, matching: .images) {
            Label(hasPhoto ? LocalizedStringKey("Change photo") : LocalizedStringKey("Choose photo"),
                  systemImage: "person.crop.square")
        }
        .disabled(processing)
        return VStack(spacing: 8) {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 24) {
                    edit
                    pick
                }
                VStack(spacing: 8) {
                    edit
                    pick
                }
            }
            if hasPhoto {
                Button(role: .destructive) {
                    noPersonFound = false
                    model.removePlayerPhotoWithUndo()
                } label: {
                    Label("Remove photo", systemImage: "trash")
                }
                .disabled(processing)
            }
            if processing {
                PhotoProcessingRow()
            }
            if noPersonFound {
                Text(PlayerCardStrings.current.photoNoPerson)
                    .font(.footnote)
                    .foregroundStyle(Theme.secondary)
                    .multilineTextAlignment(.center)
            }
        }
        .font(.subheadline.weight(.semibold))
    }

    private func note(_ text: String) -> some View {
        Label {
            Text(text)
        } icon: {
            Image(systemName: "info.circle").accessibilityHidden(true)
        }
        .font(.footnote)
        .foregroundStyle(Theme.secondary)
    }

    private func per90Card(_ summary: SeasonSummary) -> some View {
        Card {
            HStack {
                CardHeader(title: "Per 90 minutes", trailing: "from matches")
                InfoTextButton(title: String(localized: "Per 90 minutes"),
                               lines: [SeasonStrings.current.per90Note(for: model.settings.referenceValues)])
                    .padding(.vertical, -10)
            }
            if let per90 = summary.per90 {
                let margin = per90.showsRange ? per90.margin : nil
                VStack(spacing: 6) {
                    row("Distance", withMargin("\(Fmt.number(per90.kilometres, digits: 2)) km", margin.map { "\(Fmt.number($0.kilometres, digits: 2)) km" }))
                    row("High-speed running", withMargin("\(Fmt.number(per90.highSpeedMeters, digits: 0)) m",
                                                         margin.map { "\(Fmt.number($0.highSpeedMeters, digits: 0)) m" }))
                    row("Sprints", withMargin(Fmt.number(per90.sprints, digits: 1), margin.map { Fmt.number($0.sprints, digits: 1) }))
                    row("Accelerations", per90.accelerations.map {
                        withMargin(Fmt.number($0, digits: 1), margin?.accelerations.map { Fmt.number($0, digits: 1) })
                    } ?? "--")
                }
            } else {
                Text(SeasonStrings.current.noMatchYet).font(.subheadline).foregroundStyle(Theme.secondary)
            }
            if let trend = summary.trend {
                Text(SeasonStrings.current.trend(trend)).font(.subheadline.weight(.semibold))
            }
            if let formatNote = summary.formatNote() {
                note(formatNote)
            }
        }
    }

    /// "10.2 km ± 0.4 km" while the season rests on fewer than five matches.
    private func withMargin(_ value: String, _ margin: String?) -> String {
        guard let margin else { return value }
        return "\(value) ± \(margin)"
    }

    /// Fast running and sprints over the last matches, judged against match-to-match noise.
    private var runningTrends: some View {
        Card { RunningTrendsContent() }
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
            CardHeader(title: "Best rated matches")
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
                                Text(verbatim: Format.score(goalsFor, goalsAgainst)).font(.subheadline).monospacedDigit()
                                    .accessibilityLabel(Text("\(goalsFor) scored, \(goalsAgainst) conceded"))
                            }
                            if let rating = match.diary?.rating {
                                Text(verbatim: "\(rating)/10")
                                    .font(.caption.bold())
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 2)
                                    .background(Theme.accentFill, in: RoundedRectangle(cornerRadius: 5))
                                    .foregroundStyle(Theme.onAccent)
                                    .accessibilityLabel(Text("Rating \(rating) of 10"))
                            }
                            Image(systemName: "chevron.right").font(.footnote.bold()).foregroundStyle(Theme.secondary).accessibilityHidden(true)
                        }
                        .frame(minHeight: 44)
                    }
                    .buttonStyle(.press)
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
                        .accessibilityLabel(Text("Overall"))
                        .accessibilityValue(Text(verbatim: card.rating.overall.map(String.init) ?? "—"))
                    Text(model.settings.position.map(PlayerCard.short) ?? "—")
                        .font(.caption.weight(.heavy))
                        .foregroundStyle(Theme.onPitch)
                        .accessibilityLabel(Text(verbatim: model.settings.position?.title ?? "—"))
                }
                .fixedSize()
                .padding(.horizontal, 4)
                .frame(minWidth: 52, minHeight: 68)
                .background(
                    LinearGradient(colors: [Color(hex: 0x2A4A2F), Theme.pitch], startPoint: .top, endPoint: .bottom),
                    in: RoundedRectangle(cornerRadius: Corner.chip, style: .continuous)
                )
                .overlay(RoundedRectangle(cornerRadius: Corner.chip, style: .continuous).strokeBorder(Theme.accentFill.opacity(0.6)))
                VStack(alignment: .leading, spacing: 3) {
                    Text("Season \(summary.season.label)").font(.headline)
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
                Image(systemName: "chevron.right").font(.footnote.bold()).foregroundStyle(Theme.secondary).accessibilityHidden(true)
            }
            .padding(16)
            .background(Theme.surface, in: RoundedRectangle(cornerRadius: Corner.row))
        }
        .buttonStyle(.press)
    }
}

/// The player's own running history (high-speed and sprint trends); the card screen opens with it (decision P37). A band
/// for the usual range and a dot for the last matches; the sentences are behind the info button and in VoiceOver.
struct RunningTrendsContent: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        let strings = L10n.metrics
        let trends = RunningTrend.Metric.allCases.compactMap { RunningTrendCalculator.trend($0, summaries: model.summaries) }
        let compared = trends.filter { $0.verdict != nil }
        TrailingRow {
            Text(compared.isEmpty ? strings.trendHighSpeedTitle : strings.trendRecent).font(.headline)
                .accessibilityAddTraits(.isHeader)
        } trailing: {
            InfoTextButton(title: CardHonestStrings.current.developmentTitle, lines: explanations(trends))
                .padding(.vertical, -10)
        }
        if compared.isEmpty {
            Text(strings.trendLearning(trends.first?.matches ?? 0, RunningTrendCalculator.minimumMatches))
                .font(.subheadline).foregroundStyle(Theme.secondary)
        }
        ForEach(compared, id: \.metric) { trend in
            VStack(alignment: .leading, spacing: 6) {
                TrailingRow(alignment: .firstTextBaseline) {
                    Text(strings.trendTitle(trend.metric)).font(.subheadline)
                } trailing: {
                    Text(strings.trendValue(trend.recentMean, trend.metric)).font(.subheadline.bold()).monospacedDigit()
                    Image(systemName: trend.verdict == .up ? "arrow.up" : trend.verdict == .down ? "arrow.down" : "equal")
                        .font(.footnote.bold())
                }
                if let band = trend.band {
                    TrendBand(band: band)
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(verbatim: strings.trendTitle(trend.metric)))
            .accessibilityValue(Text(verbatim: strings.trendText(trend)))
        }
    }

    private func explanations(_ trends: [RunningTrend]) -> [String] {
        let strings = L10n.metrics
        let each = trends.map { trend in
            let zones = trend.personalZones ? strings.trendZonesPersonal : strings.trendZonesStandard
            return "\(strings.trendTitle(trend.metric)) (\(zones)): \(strings.trendText(trend))"
        }
        return each + [strings.trendBandNote, strings.trendNote]
    }
}

/// The usual range as a green band, the last matches as a dot.
private struct TrendBand: View {
    let band: RunningTrend.Band
    private let dot: CGFloat = 16

    var body: some View {
        GeometryReader { proxy in
            let width = proxy.size.width - dot
            ZStack(alignment: .leading) {
                Capsule().fill(Theme.raised).frame(height: 8)
                Capsule().fill(Theme.accent.opacity(0.35))
                    .frame(width: width * CGFloat(band.high - band.low), height: 8)
                    .offset(x: dot / 2 + width * CGFloat(band.low))
                Circle().fill(Theme.text)
                    .frame(width: dot, height: dot)
                    .offset(x: width * CGFloat(band.value))
            }
            .frame(height: dot)
        }
        .frame(height: dot)
    }
}
