import AppCore
import Charts
import SwiftUI

/// Trends → Body: opt-in trends from a smart scale, fluid lost in sessions and how to weigh.
/// Neutral colours only: no value or direction is shown as good or bad.
struct BodyView: View {
    @Environment(AppModel.self) private var model
    @State private var weeks = 4

    var body: some View {
        let s = L10n.body
        let overview = model.bodyOverview(weeks: weeks)
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text(verbatim: s.intro)
                    .font(.subheadline)
                    .foregroundStyle(Theme.secondary)
                if let note = overview?.morningNote {
                    BodyMorningNoteCard(note: note)
                }
                if let overview, overview.hasReadings, overview.isMinor {
                    Card {
                        Text(verbatim: s.minorNote)
                            .font(.subheadline)
                            .foregroundStyle(Theme.secondary)
                    }
                    BodyFluidCard(losses: overview.sweatLosses, showsKilograms: false)
                    BodyAccuracyCard()
                    sourceCard
                } else if let overview, overview.hasReadings {
                    Picker("Time range", selection: $weeks) {
                        Text("4 weeks").tag(4)
                        Text("12 weeks").tag(12)
                    }
                    .pickerStyle(.segmented)
                    AdaptiveColumns {
                        ForEach(overview.trends) { BodyTrendCard(trend: $0) }
                        if model.settings.body.composition && overview.trends.count == 1 {
                            Text(verbatim: s.massOnly)
                                .font(.footnote)
                                .foregroundStyle(Theme.secondary)
                        }
                    } trailing: {
                        BodyFluidCard(losses: overview.sweatLosses, showsKilograms: true)
                        BodyAccuracyCard()
                        sourceCard
                    }
                } else {
                    Card {
                        Text(verbatim: s.noReadings)
                            .font(.subheadline)
                            .foregroundStyle(Theme.secondary)
                    }
                    BodyAccuracyCard()
                }
                Button {
                    Task {
                        await model.setBodyTracking(false)
                        model.formPath.removeAll { $0 == .body }
                        model.mePath.removeAll { $0 == .body }
                    }
                } label: {
                    Text(verbatim: s.turnOff)
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity, minHeight: 44)
                }
                .buttonStyle(.action(.secondary))
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 24)
        }
        .background(Theme.background)
        .navigationTitle(Text(verbatim: s.title))
        .navigationBarTitleDisplayMode(.inline)
        .task { await model.refreshBody() }
        .refreshable { await model.refreshBody() }
    }

    private var sourceCard: some View {
        let s = L10n.body
        let usage = model.bodySourceUsage
        return Card {
            HStack {
                Text(verbatim: s.sourceTitle).font(.headline)
                Spacer()
                if usage.count > 1 {
                    Picker(selection: Binding(get: { model.settings.body.source }, set: { model.setBodySource($0) })) {
                        Text(verbatim: s.sourceAutomatic).tag(HealthSourceChoice.automatic)
                        ForEach(usage) { row in
                            Text(verbatim: row.source.name).tag(HealthSourceChoice.source(row.source.id))
                        }
                    } label: {
                        Text(verbatim: s.sourceTitle)
                    }
                    .pickerStyle(.menu)
                }
            }
            ForEach(usage) { row in
                HStack {
                    Text(verbatim: row.source.name)
                    Spacer()
                    Text("\(row.count) days")
                        .foregroundStyle(Theme.secondary)
                        .monospacedDigit()
                }
                .font(.subheadline)
            }
            Text(verbatim: s.sourceFooter)
                .font(.footnote)
                .foregroundStyle(Theme.secondary)
        }
    }
}

struct BodyTrendCard: View {
    let trend: BodyTrend

    var body: some View {
        let s = L10n.body
        Card {
            HStack(alignment: .firstTextBaseline) {
                Text(verbatim: s.title(trend.metric)).font(.headline)
                Spacer()
                if let shown = trend.weekAverage ?? trend.latest?.value {
                    Text(verbatim: s.value(trend.metric, shown))
                        .font(.title3.weight(.bold))
                        .monospacedDigit()
                }
            }
            if trend.weekAverage != nil {
                Text(verbatim: s.legendAverage)
                    .font(.footnote)
                    .foregroundStyle(Theme.secondary)
            } else if let latest = trend.latest {
                Text(verbatim: s.latest(s.value(trend.metric, latest.value), Fmt.day(latest.date)))
                    .font(.footnote)
                    .foregroundStyle(Theme.secondary)
            }
            if trend.metric == .mass {
                Text(verbatim: s.change(trend))
                    .font(.subheadline.weight(.semibold))
            }
            if trend.points.count >= 2 {
                chart
                    .frame(height: 140)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(Text(verbatim: s.title(trend.metric)))
                    .accessibilityValue(Text(verbatim: s.change(trend)))
                legend
            }
            if trend.metric != .mass {
                Text(verbatim: s.estimateNote)
                    .font(.footnote)
                    .foregroundStyle(Theme.secondary)
            }
        }
    }

    private var chart: some View {
        let averaged = trend.points.filter { $0.average != nil }
        return Chart {
            ForEach(trend.points, id: \.day) { point in
                PointMark(x: .value("Day", point.day, unit: .day), y: .value("Reading", point.value))
                    .symbolSize(14)
                    .foregroundStyle(Theme.secondary.opacity(0.7))
            }
            ForEach(averaged, id: \.day) { point in
                LineMark(x: .value("Day", point.day, unit: .day), y: .value("Average", point.average ?? point.value))
                    .foregroundStyle(Theme.accent)
                    .lineStyle(StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))
            }
        }
        .chartYScale(domain: domain)
        .chartXAxis {
            AxisMarks(values: .stride(by: .day, count: trend.weeks > 4 ? 21 : 7)) { _ in
                AxisGridLine().foregroundStyle(Theme.divider)
                AxisValueLabel(format: .dateTime.day().month(.abbreviated))
            }
        }
        .chartYAxis {
            AxisMarks(position: .leading, values: .automatic(desiredCount: 3)) { _ in
                AxisGridLine().foregroundStyle(Theme.divider)
                AxisValueLabel()
            }
        }
    }

    private var legend: some View {
        let s = L10n.body
        return HStack(spacing: 14) {
            HStack(spacing: 4) {
                Capsule().fill(Theme.accent).frame(width: 14, height: 3)
                Text(verbatim: s.legendAverage)
            }
            HStack(spacing: 4) {
                Circle().fill(Theme.secondary).frame(width: 5, height: 5)
                Text(verbatim: s.legendReadings)
            }
        }
        .font(.caption2)
        .foregroundStyle(Theme.secondary)
        .lineLimit(1)
        .minimumScaleFactor(0.8)
    }

    private var domain: ClosedRange<Double> {
        let values = trend.points.map(\.value) + trend.points.compactMap(\.average)
        let low = values.min() ?? 0, high = values.max() ?? 1
        let pad = max((high - low) * 0.15, 0.5)
        return (low - pad)...(high + pad)
    }
}

/// Sweat loss of the latest sessions with weigh-ins before and after.
struct BodyFluidCard: View {
    @Environment(AppModel.self) private var model
    let losses: [SweatLoss]
    let showsKilograms: Bool

    var body: some View {
        let s = L10n.body
        Card {
            Label {
                Text(verbatim: s.fluidTitle)
            } icon: {
                Image(systemName: "drop")
            }
            .font(.headline)
            if losses.isEmpty {
                Text(verbatim: s.fluidHowTo)
                    .font(.subheadline)
                    .foregroundStyle(Theme.secondary)
            } else {
                ForEach(Array(losses.prefix(4).enumerated()), id: \.element.sessionID) { index, loss in
                    if index > 0 { Divider() }
                    VStack(alignment: .leading, spacing: 4) {
                        Text(verbatim: sessionTitle(loss.sessionID))
                            .font(.subheadline.weight(.semibold))
                        ForEach(s.fluidLines(loss, showsKilograms: showsKilograms), id: \.self) { line in
                            Text(verbatim: line).font(.subheadline)
                        }
                    }
                }
                if showsKilograms, let own = model.ownSweatLossRate {
                    Text(verbatim: L10n.nutrition.usualLoss(own.litresPerHour, weighIns: own.weighIns))
                        .font(.subheadline)
                }
                Text(verbatim: s.fluidSource)
                    .font(.footnote)
                    .foregroundStyle(Theme.secondary)
            }
        }
    }

    private func sessionTitle(_ id: UUID) -> String {
        guard let summary = model.summary(id) else { return "" }
        return Fmt.day(summary.startDate) + " · " + summary.name
    }
}

struct BodyAccuracyCard: View {
    var body: some View {
        let s = L10n.body
        Card {
            Text(verbatim: s.tipsTitle).font(.headline)
            ForEach(s.tips, id: \.self) { tip in
                Label {
                    Text(verbatim: tip)
                } icon: {
                    Image(systemName: "checkmark").foregroundStyle(Theme.secondary)
                }
                .font(.subheadline)
            }
            Text(verbatim: s.accuracyTitle).font(.headline)
            Text(verbatim: s.accuracyNote)
                .font(.footnote)
                .foregroundStyle(Theme.secondary)
        }
    }
}

struct BodyMorningNoteCard: View {
    @Environment(AppModel.self) private var model
    let note: MorningWeightNote

    var body: some View {
        let s = L10n.body
        Card {
            Label {
                Text(verbatim: s.morningTitle)
            } icon: {
                Image(systemName: "drop")
            }
            .font(.headline)
            Text(verbatim: s.morning(note)).font(.subheadline)
            Text(verbatim: BodyComposition.morningExplanation(settings: model.settings))
                .font(.footnote)
                .foregroundStyle(Theme.secondary)
        }
    }
}

/// On Today, only on a morning that is more than 1 % light and only with body measurements on.
struct TodayBodyNote: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        if let note = model.bodyMorningNote {
            BodyMorningNoteCard(note: note)
        }
    }
}

/// In a session summary when the player weighed in before and after it.
struct SessionFluidCard: View {
    @Environment(AppModel.self) private var model
    let record: SessionRecord

    var body: some View {
        if let loss = model.sweatLoss(for: record) {
            let s = L10n.body
            Card {
                Label {
                    Text(verbatim: s.fluidTitle)
                } icon: {
                    Image(systemName: "drop")
                }
                .font(.headline)
                ForEach(s.fluidLines(loss, showsKilograms: !model.isBodyMinor), id: \.self) { line in
                    Text(verbatim: line).font(.subheadline)
                }
                Text(verbatim: s.fluidSource)
                    .font(.footnote)
                    .foregroundStyle(Theme.secondary)
            }
        }
    }
}

/// Settings: the opt-in switch, the screen and whether readings go into backups.
struct BodySettingsSection: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        let s = L10n.body
        Section {
            Toggle(isOn: Binding(
                get: { model.settings.body.enabled },
                set: { on in Task { await model.setBodyTracking(on) } }
            )) {
                Text(verbatim: s.settingsToggle)
            }
            if model.settings.body.enabled {
                NavigationLink(value: Route.body) {
                    Text(verbatim: s.title)
                }
                if !model.isBodyMinor {
                    Toggle(isOn: Binding(
                        get: { model.settings.body.composition },
                        set: { on in Task { await model.setBodyComposition(on) } }
                    )) {
                        Text(verbatim: s.compositionToggle)
                    }
                }
                Toggle(isOn: Binding(
                    get: { model.settings.body.includeInBackups },
                    set: { on in Task { await model.setBodyInBackups(on) } }
                )) {
                    Text(verbatim: s.backupToggle)
                }
            }
        } header: {
            Text(verbatim: s.title)
        } footer: {
            VStack(alignment: .leading, spacing: 4) {
                Text(verbatim: s.settingsFooter)
                if model.settings.body.enabled {
                    Text(verbatim: model.isBodyMinor ? s.minorNote : s.compositionFooter)
                    Text(verbatim: s.backupFooter)
                }
            }
        }
    }
}

extension AppModel {
    /// The Trends link's second line: a single reading is never called the 7-day average.
    var bodyTrendsSubtitle: String {
        let s = L10n.body
        if isBodyMinor { return s.fluidTitle }
        return s.summary(bodyOverview(weeks: 4)?.trends.first(where: { $0.metric == .mass }), day: { Fmt.day($0) })
    }
}
