import AppCore
import SwiftUI

/// How demanding the player's competition is and what the next level up would take, against
/// other competitions in the app (medians only) and, marked approximate, published levels.
struct LevelsView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var metric: ComparisonMetric = .highSpeed

    private var strings: LevelStrings { .current }

    var body: some View {
        let community = model.community
        let values = model.settings.referenceValues
        let levels = community.levels(summaries: model.summaries, settings: model.settings)
        let report = values.comparesWithMenReferences ? levels : levels.withoutMenReferences()
        let row = report.levels(metric)
        List {
            Section {
                // Four segments cut their titles off at accessibility text sizes; a menu keeps them whole.
                if typeSize.isAccessibilitySize {
                    metricPicker.pickerStyle(.menu)
                } else {
                    metricPicker
                        .pickerStyle(.segmented)
                        .listRowBackground(Color.clear)
                        .listRowInsets(EdgeInsets())
                }
            }
            // The place among the app's competitions comes from the community.
            if community.isOffered {
                Section(strings.demandHeader) {
                    demand(report, sharing: community.sharesInCompetition)
                }
            }
            if let row {
                Section(strings.nextLevelHeader) {
                    if let you = row.you {
                        LabeledContent(strings.yourValue, value: metric.formatted(you))
                            .monospacedDigit()
                    } else {
                        Text(strings.notEnoughMinutes(report.minutes, report.minimumMinutes))
                            .foregroundStyle(Theme.secondary)
                    }
                    // LEVEL_AND_OFFSEASON.md §1.4: the own competition first; a higher one stays folded unless the
                    // player aims higher.
                    if let own = report.own?.median(metric) {
                        Text(TeamLevelStrings.current.ownMedian(metric.formatted(own))).font(.subheadline)
                    }
                    if let gap = row.gap {
                        if model.settings.ambition == .keepUp {
                            DisclosureGroup(TeamLevelStrings.current.nextLevelFolded) {
                                Text(gap.text(metric)).font(.subheadline)
                                Text(TeamLevelStrings.current.keepUpHint).font(.footnote).foregroundStyle(Theme.secondary)
                            }
                        } else {
                            Text(gap.text(metric)).font(.subheadline)
                        }
                    }
                }
                if community.sharesInCompetition && !row.competitions.isEmpty {
                    Section {
                        let top = row.competitions.compactMap { $0.median(metric) }.max() ?? 1
                        ForEach(row.competitions) { competition in
                            CompetitionRow(competition: competition, metric: metric, you: row.you, top: top,
                                           isYours: competition.key == report.own?.key)
                        }
                    } header: {
                        Text(strings.inAppHeader)
                    } footer: {
                        Text(strings.inAppFooter(LeagueLevels.minimumPlayers, report.minimumMinutes))
                    }
                }
                if values.comparesWithMenReferences {
                    Section {
                        if metric == .sprints {
                            Text(strings.sprintsNoStudies).foregroundStyle(Theme.secondary)
                        }
                        ForEach(StudyLevel.allCases.filter { StudyLevels.value($0, metric) != nil }, id: \.self) { level in
                            HStack(alignment: .firstTextBaseline, spacing: 12) {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(strings.levelName(level)).font(.subheadline.weight(.semibold))
                                    Text(strings.levelSample(level)).font(.caption).foregroundStyle(Theme.secondary)
                                }
                                Spacer()
                                Text(StudyLevels.value(level, metric).map { metric.formattedStudy($0) } ?? "–")
                                    .font(.subheadline)
                                    .monospacedDigit()
                            }
                        }
                    } header: {
                        SettingsHeader(strings.studiesHeader, [strings.studiesFooter])
                    }
                } else {
                    Section {
                        Text(ValuesStrings.current.noReference).foregroundStyle(Theme.secondary)
                    }
                }
            }
        }
        .scrollContentBackground(.hidden)
        .background(Theme.background)
        .navigationTitle(strings.title)
        .navigationBarTitleDisplayMode(.inline)
        .task { await community.refresh() }
    }

    private var metricPicker: some View {
        Picker(strings.title, selection: $metric) {
            ForEach(LeagueLevels.metrics, id: \.self) { Text(strings.shortTitle($0)).tag($0) }
        }
    }

    @ViewBuilder
    private func demand(_ report: LevelsReport, sharing: Bool) -> some View {
        let competition = model.settings.competition?.trimmingCharacters(in: .whitespaces) ?? ""
        if competition.isEmpty {
            Text(strings.noCompetition).foregroundStyle(Theme.secondary)
        } else {
            Text(strings.yourCompetition(report.own?.name ?? competition)).font(.headline)
            if !sharing {
                Text(strings.notSharing).font(.subheadline).foregroundStyle(Theme.secondary)
            } else if report.own == nil {
                Text(strings.ownTooFew(report.ownPlayers, LeagueLevels.minimumPlayers))
                    .font(.subheadline)
                    .foregroundStyle(Theme.secondary)
            } else if let demand = report.demand {
                Text(demand.country.map { strings.demandPlaceCountry(Self.countryName($0), demand.place, demand.of) }
                     ?? strings.demandPlace(demand.place, demand.of))
                    .font(.subheadline.weight(.semibold))
                Text(strings.demandIndex(demand.index)).font(.footnote).foregroundStyle(Theme.secondary)
            } else {
                Text(strings.onlyCompetition).font(.subheadline).foregroundStyle(Theme.secondary)
            }
        }
    }

    static func countryName(_ code: String) -> String {
        Locale.current.localizedString(forRegionCode: code) ?? code
    }
}

/// One competition: name, country and players behind the median, the median as a bar and the
/// player against it. No handles: other competitions are medians only.
private struct CompetitionRow: View {
    let competition: CompetitionMedians
    let metric: ComparisonMetric
    let you: Double?
    let top: Double
    let isYours: Bool

    var body: some View {
        let strings = LevelStrings.current
        let median = competition.median(metric) ?? 0
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 6) {
                        Text(competition.name).font(.subheadline.weight(.semibold)).lineLimit(1)
                        if isYours {
                            Text(strings.yours)
                                .font(.caption2.weight(.bold))
                                .padding(.horizontal, 6).padding(.vertical, 2)
                                .background(Theme.accentFill, in: Capsule())
                                .foregroundStyle(Theme.onAccent)
                        }
                    }
                    Text([competition.country.map(LevelsView.countryName), strings.players(competition.players)]
                        .compactMap { $0 }.joined(separator: " · "))
                        .font(.caption)
                        .foregroundStyle(Theme.secondary)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 2) {
                    Text(metric.formatted(median)).font(.subheadline).monospacedDigit()
                    if let you {
                        Text(strings.youDiff(metric.formattedAmount(you - median)))
                            .font(.caption)
                            .monospacedDigit()
                            .foregroundStyle(Theme.secondary)
                    }
                }
            }
            ProgressView(value: min(median, top), total: max(top, 0.001))
                .tint(isYours ? Theme.accent : Theme.secondary)
        }
        .padding(.vertical, 2)
        .accessibilityElement(children: .combine)
    }
}
