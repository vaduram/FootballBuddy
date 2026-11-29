import AppCore
import Charts
import SwiftUI

/// Trends → Fitness test: the guided tests from the watch, their trend and how to read it.
/// The wording comes from AppCore's `FitnessStrings`, shared with the watch.
struct FitnessTestsView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        let s = L10n.fitness
        let tests = model.summaries.filter { $0.fitnessTest != nil }.sorted { $0.startDate > $1.startDate }
        let dated = tests.compactMap { summary in summary.fitnessTest.map { DatedFitnessTest(date: summary.startDate, outcome: $0) } }
        let comparison = FitnessTestTrend.sinceFirst(dated, calendar: .current)
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                if tests.isEmpty {
                    Card {
                        Label { Text(verbatim: s.empty) } icon: { Image(systemName: "applewatch") }
                            .foregroundStyle(Theme.secondary)
                    }
                } else {
                    trendCard(dated: dated, comparison: comparison, strings: s)
                    if let latest = tests.first, let outcome = latest.fitnessTest {
                        FitnessResultCard(summary: latest, outcome: outcome, title: s.latest)
                    }
                    Card {
                        Text(verbatim: s.history).font(.headline)
                        ForEach(tests) { summary in
                            NavigationLink(value: Route.summary(summary.id)) {
                                FitnessTestRow(summary: summary)
                            }
                            .buttonStyle(.plain)
                            if summary.id != tests.last?.id { Divider() }
                        }
                    }
                }
                Card {
                    Text(verbatim: s.explanation).font(.subheadline)
                    Text(verbatim: s.conditionsHint).font(.footnote).foregroundStyle(Theme.secondary)
                    Text(verbatim: s.sources).font(.caption).foregroundStyle(Theme.secondary)
                }
                Card {
                    HStack(alignment: .firstTextBaseline) {
                        Text(verbatim: s.iftName).font(.headline)
                        Spacer()
                        Text(verbatim: s.courseTitle).font(.footnote).foregroundStyle(Theme.secondary)
                    }
                    IFTCourseDiagram()
                    Text(verbatim: s.coursePenaltyArea).font(.subheadline)
                    Text(verbatim: s.courseTape).font(.footnote).foregroundStyle(Theme.secondary)
                    Text(verbatim: s.courseZones).font(.footnote).foregroundStyle(Theme.secondary)
                    Text(verbatim: s.autoEndRule).font(.footnote).foregroundStyle(Theme.secondary)
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 24)
        }
        .background(Theme.background)
        .navigationTitle("Fitness test")
    }

    private func trendCard(dated: [DatedFitnessTest], comparison: FitnessTestComparison?, strings s: FitnessStrings) -> some View {
        let speed = comparison?.speedKmh ?? dated.compactMap { $0.outcome.keyStage?.targetKmh }.first
        let points = dated.reversed().compactMap { test -> (date: Date, bpm: Double)? in
            guard let speed, let stage = test.outcome.stages.first(where: { $0.targetKmh == speed && $0.comparable }),
                  let bpm = stage.heartRate else { return nil }
            return (test.date, bpm)
        }
        return Card {
            if let speed {
                Text(verbatim: s.heartRateAt(FitnessStrings.kmh(speed))).font(.headline)
            }
            if let comparison {
                Text(verbatim: s.trend(comparison, language: .current))
                    .font(.subheadline)
                    .foregroundStyle(comparison.verdict == .lessFit ? Theme.heart : Theme.text)
            } else {
                Text(verbatim: s.trendNeedsMore).font(.subheadline).foregroundStyle(Theme.secondary)
            }
            if points.count >= 2 {
                Chart {
                    ForEach(Array(points.enumerated()), id: \.offset) { _, point in
                        LineMark(x: .value("Date", point.date), y: .value("bpm", point.bpm))
                            .foregroundStyle(Theme.heart)
                        PointMark(x: .value("Date", point.date), y: .value("bpm", point.bpm))
                            .foregroundStyle(Theme.heart)
                            .annotation(position: .top) {
                                Text(verbatim: "\(Int(point.bpm.rounded()))").font(.caption2).foregroundStyle(Theme.secondary)
                            }
                    }
                }
                .chartYScale(domain: .automatic(includesZero: false))
                .frame(height: 150)
            }
        }
    }
}

struct FitnessTestRow: View {
    let summary: SessionSummary

    var body: some View {
        let s = L10n.fitness
        HStack(spacing: 12) {
            Image(systemName: summary.fitnessTest?.kind == .ift3015 ? "arrow.left.and.right" : "figure.run")
                .foregroundStyle(Theme.accent)
                .frame(width: 24)
            VStack(alignment: .leading, spacing: 2) {
                Text(Fmt.day(summary.startDate)).font(.subheadline.weight(.semibold))
                Text(verbatim: fitnessConditions(summary, strings: s)).font(.footnote).foregroundStyle(Theme.secondary)
            }
            Spacer()
            Text(verbatim: keyValue(strings: s)).font(.subheadline.bold()).monospacedDigit()
            Image(systemName: "chevron.right").font(.footnote.bold()).foregroundStyle(Theme.secondary)
        }
        .padding(.vertical, 4)
        .contentShape(Rectangle())
    }

    private func keyValue(strings s: FitnessStrings) -> String {
        guard let outcome = summary.fitnessTest else { return "" }
        if let vift = outcome.viftKmh { return s.vift(FitnessStrings.kmh(vift)) }
        guard let stage = outcome.keyStage, let bpm = stage.heartRate else { return "--" }
        return "\(FitnessStrings.kmh(stage.targetKmh)) · \(Int(bpm.rounded())) \(L10n.insights.bpm)"
    }
}

/// "Evening · 14 °C"
func fitnessConditions(_ summary: SessionSummary, strings s: FitnessStrings) -> String {
    var text = s.timeOfDay(hour: Calendar.current.component(.hour, from: summary.startDate))
    if let temperature = summary.fitnessTest?.temperatureC {
        text += " · \(Int(temperature.rounded())) °C"
    }
    return text
}

/// One test's result: per-speed heart rate, recovery, VIFT, and the conditions it ran in.
struct FitnessResultCard: View {
    @Environment(AppModel.self) private var model
    let summary: SessionSummary
    let outcome: FitnessTestOutcome
    var title: String?

    var body: some View {
        let s = L10n.fitness
        let bpm = L10n.insights.bpm
        Card {
            HStack(alignment: .firstTextBaseline) {
                Text(verbatim: title ?? s.title).font(.headline)
                Spacer()
                Text(verbatim: outcome.kind == .submax ? s.submaxName : s.iftName).font(.footnote).foregroundStyle(Theme.secondary)
            }
            if outcome.kind == .submax {
                VStack(spacing: 8) {
                    ForEach(Array(outcome.stages.enumerated()), id: \.offset) { _, stage in
                        HStack(alignment: .firstTextBaseline) {
                            Text(verbatim: s.heartRateAt(FitnessStrings.kmh(stage.targetKmh)))
                            Spacer()
                            if stage.comparable, let heartRate = stage.heartRate {
                                Text(verbatim: "\(Int(heartRate.rounded())) \(bpm)").bold().monospacedDigit()
                            } else if stage.heartRate == nil {
                                Text(verbatim: s.noHeartRate).foregroundStyle(Theme.secondary)
                            } else {
                                Text(verbatim: s.offPace(stage.speedKmh.map { FitnessStrings.kmh($0) } ?? "--"))
                                    .font(.footnote)
                                    .foregroundStyle(Theme.heart)
                                    .multilineTextAlignment(.trailing)
                            }
                        }
                        .font(.subheadline)
                    }
                }
                if let drop = outcome.recoveryDrop {
                    Text(verbatim: s.recoveryDrop(Int(drop.rounded()))).font(.footnote).foregroundStyle(Theme.secondary)
                }
                if !outcome.complete {
                    Text(verbatim: s.partial).font(.footnote).foregroundStyle(Theme.secondary)
                }
            } else if let vift = outcome.viftKmh {
                Text(verbatim: s.vift(FitnessStrings.kmh(vift)))
                    .font(.system(size: 34, weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.accent)
                Text(verbatim: s.viftNote).font(.footnote).foregroundStyle(Theme.secondary)
            }
            Label {
                Text(verbatim: outcome.effectiveHeartRateSource == .strap ? s.sourceStrap : s.sourceWatch)
            } icon: {
                Image(systemName: outcome.effectiveHeartRateSource == .strap ? "heart.circle" : "applewatch")
            }
            .font(.footnote)
            .foregroundStyle(Theme.secondary)
            Divider()
            HStack {
                Text(verbatim: s.timeOfDay(hour: Calendar.current.component(.hour, from: summary.startDate)))
                Spacer()
                Picker(selection: temperature) {
                    Text(verbatim: s.notNoted).tag(Int?.none)
                    ForEach(-10...40, id: \.self) { value in
                        Text(verbatim: "\(value) °C").tag(Int?.some(value))
                    }
                } label: {
                    Text(verbatim: s.temperature)
                }
                .pickerStyle(.menu)
            }
            .font(.subheadline)
        }
    }

    /// Saved in the session details, so the summary and the trend pick it up at once.
    private var temperature: Binding<Int?> {
        Binding(
            get: { outcome.temperatureC.map { Int($0.rounded()) } },
            set: { value in
                guard var details = model.session(summary.id)?.record.details else { return }
                details.temperatureC = value.map { Double($0) }
                model.updateDetails(summary.id, details: details)
            }
        )
    }
}

/// The 40 m course along the penalty area's long line: start, middle and far line, each with its 3 m zone.
struct IFTCourseDiagram: View {
    var body: some View {
        Canvas { context, size in
            let inset: CGFloat = 10
            let y = size.height / 2
            let width = size.width - 2 * inset
            let zone = width * CGFloat(IFT3015.zoneMeters / IFT3015.shuttleMeters)
            var run = Path()
            run.move(to: CGPoint(x: inset, y: y))
            run.addLine(to: CGPoint(x: inset + width, y: y))
            context.stroke(run, with: .color(Theme.secondary), style: StrokeStyle(lineWidth: 1, dash: [4, 4]))
            for fraction in [0.0, 0.5, 1.0] {
                let x = inset + width * fraction
                context.fill(Path(roundedRect: CGRect(x: x - zone / 2, y: y - 12, width: zone, height: 24), cornerRadius: 3),
                             with: .color(Theme.accent.opacity(0.25)))
                var line = Path()
                line.move(to: CGPoint(x: x, y: y - 15))
                line.addLine(to: CGPoint(x: x, y: y + 15))
                context.stroke(line, with: .color(Theme.accent), lineWidth: 2)
            }
        }
        .frame(height: 40)
        .overlay(alignment: .bottom) {
            HStack {
                Text(verbatim: "0 m")
                Spacer()
                Text(verbatim: "20 m")
                Spacer()
                Text(verbatim: "40 m")
            }
            .font(.caption2)
            .foregroundStyle(Theme.secondary)
            .offset(y: 14)
        }
        .padding(.bottom, 12)
        .accessibilityHidden(true)
    }
}

/// Published values as context; never a score.
struct LiteratureContextCard: View {
    let line: String

    var body: some View {
        let s = L10n.fitness
        Card {
            Label { Text(verbatim: s.benchmarkTitle) } icon: { Image(systemName: "books.vertical") }
                .font(.headline)
            Text(verbatim: line).font(.subheadline)
            Text(verbatim: LiteratureBenchmarks.sourceLine()).font(.caption).foregroundStyle(Theme.secondary)
        }
    }
}
