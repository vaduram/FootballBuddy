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
        let comparison = FitnessTestTrend.trend(dated, calendar: .current)
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                if tests.isEmpty {
                    Card {
                        Label { Text(verbatim: s.empty) } icon: { Image(systemName: "applewatch") }
                            .foregroundStyle(Theme.secondary)
                    }
                    CameraTestsCard()
                } else {
                    if let baseline = FitnessBaseline.make(dated, calendar: .current) { FitnessBaselineCard(baseline: baseline) }
                    capacityCard(dated: dated, strings: s)
                    trendCard(dated: dated, comparison: comparison, strings: s)
                    CameraTestsCard()
                    if let latest = tests.first, let outcome = latest.fitnessTest {
                        FitnessResultCard(summary: latest, outcome: outcome, title: s.latest)
                    }
                    Card {
                        Text(verbatim: s.history).font(.headline)
                        ForEach(tests) { summary in
                            NavigationLink(value: Route.summary(summary.id)) {
                                FitnessTestRow(summary: summary)
                            }
                            .buttonStyle(.press)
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

    /// VIFT is the capacity measure: shown first, with its change in stages read against the test's typical error.
    private func capacityCard(dated: [DatedFitnessTest], strings s: FitnessStrings) -> some View {
        let ift = dated.filter { $0.outcome.kind == .ift3015 && $0.outcome.viftKmh != nil }.sorted { $0.date < $1.date }
        let change = IFTTrend.latest(dated, calendar: .current)
        return Card {
            Text(verbatim: s.capacityTitle).font(.headline)
            if let latest = ift.last, let vift = latest.outcome.viftKmh {
                HStack(alignment: .firstTextBaseline) {
                    Text(verbatim: s.vift(FitnessStrings.kmh(vift)))
                        .scaledFont(size: 30, weight: .bold, design: .rounded)
                        .foregroundStyle(Theme.accent)
                        .accessibilityLabel(Text(verbatim: s.vift(Spoken.measurement(vift, UnitSpeed.kilometersPerHour, digits: 1))))
                    Spacer()
                    Text(Fmt.day(latest.date)).font(.footnote).foregroundStyle(Theme.secondary)
                }
                if let change {
                    Text(verbatim: s.viftChange(change, language: .current)).font(.subheadline)
                    Text(verbatim: s.viftVerdict(change)).font(.subheadline)
                    Text(verbatim: s.viftChangeNote).font(.footnote).foregroundStyle(Theme.secondary)
                } else {
                    Text(verbatim: s.viftNeedsMore).font(.subheadline).foregroundStyle(Theme.secondary)
                    Text(verbatim: s.viftFirstTest).font(.footnote).foregroundStyle(Theme.secondary)
                }
                if ift.count >= 2 {
                    Chart {
                        ForEach(Array(ift.enumerated()), id: \.offset) { _, test in
                            LineMark(x: .value("Date", test.date), y: .value("km/h", test.outcome.viftKmh ?? 0))
                                .foregroundStyle(Theme.accent)
                                .accessibilityHidden(true)
                            PointMark(x: .value("Date", test.date), y: .value("km/h", test.outcome.viftKmh ?? 0))
                                .foregroundStyle(Theme.accent)
                                .accessibilityLabel(Text(verbatim: Fmt.day(test.date)))
                                .accessibilityValue(Text(verbatim: Spoken.measurement(test.outcome.viftKmh ?? 0, UnitSpeed.kilometersPerHour, digits: 1)))
                        }
                    }
                    .chartYScale(domain: .automatic(includesZero: false))
                    .frame(height: 120)
                }
            } else {
                Text(verbatim: s.viftEmpty).font(.subheadline).foregroundStyle(Theme.secondary)
            }
        }
    }

    private func trendCard(dated: [DatedFitnessTest], comparison: FitnessTestComparison?, strings s: FitnessStrings) -> some View {
        let scored = FitnessTestTrend.scored(dated)
        let source = scored.last?.source
        let points = scored.filter { $0.source == source }.map { (date: $0.date, bpm: $0.score.heartRate) }
        return Card {
            Text(verbatim: s.heartRateAt(FitnessStrings.kmh(SubmaxScore.referenceKmh))).font(.headline)
            if let comparison {
                Text(verbatim: s.trend(comparison, language: .current))
                    .font(.subheadline)
                    .foregroundStyle(comparison.verdict == .lessFit ? Theme.heart : Theme.text)
                ForEach(s.trendNotes(comparison), id: \.self) { note in
                    Text(verbatim: note).font(.footnote).foregroundStyle(Theme.secondary)
                }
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
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(Fmt.day(summary.startDate)).font(.subheadline.weight(.semibold))
                Text(verbatim: fitnessConditions(summary, strings: s)).font(.footnote).foregroundStyle(Theme.secondary)
            }
            Spacer()
            Text(verbatim: keyValue(strings: s)).font(.subheadline.bold()).monospacedDigit()
            Image(systemName: "chevron.right").font(.footnote.bold()).foregroundStyle(Theme.secondary).accessibilityHidden(true)
        }
        .padding(.vertical, 4)
        .contentShape(Rectangle())
    }

    private func keyValue(strings s: FitnessStrings) -> String {
        guard let outcome = summary.fitnessTest else { return "" }
        if let vift = outcome.viftKmh { return s.vift(FitnessStrings.kmh(vift)) }
        guard let score = outcome.score() else { return "--" }
        return "\(FitnessStrings.kmh(SubmaxScore.referenceKmh)) · \(Int(score.heartRate.rounded())) \(L10n.insights.bpm)"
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
                if let score = outcome.score() {
                    Divider()
                    HStack(alignment: .firstTextBaseline) {
                        Text(verbatim: s.correctedAt(FitnessStrings.kmh(SubmaxScore.referenceKmh)))
                        Spacer()
                        Text(verbatim: "\(Int(score.heartRate.rounded())) \(bpm)").bold().monospacedDigit()
                    }
                    .font(.subheadline)
                    if score.lessPrecise {
                        Text(verbatim: s.lessPreciseShort).font(.footnote).foregroundStyle(Theme.secondary)
                    }
                }
                if let drop = outcome.recoveryDrop {
                    Text(verbatim: s.recoveryDrop(Int(drop.rounded()))).font(.footnote).foregroundStyle(Theme.secondary)
                    Text(verbatim: s.recoveryInfo).font(.caption).foregroundStyle(Theme.secondary)
                }
                if !outcome.complete {
                    Text(verbatim: s.partial).font(.footnote).foregroundStyle(Theme.secondary)
                }
            } else if let vift = outcome.viftKmh {
                Text(verbatim: s.vift(FitnessStrings.kmh(vift)))
                    .scaledFont(size: 34, weight: .bold, design: .rounded)
                    .foregroundStyle(Theme.accent)
                    .accessibilityLabel(Text(verbatim: s.vift(Spoken.measurement(vift, UnitSpeed.kilometersPerHour, digits: 1))))
                Text(verbatim: s.viftNote).font(.footnote).foregroundStyle(Theme.secondary)
                IFTMaxHeartRateLines(summary: summary, outcome: outcome)
            }
            Label {
                Text(verbatim: outcome.effectiveHeartRateSource == .strap ? s.sourceStrap : s.sourceWatch)
            } icon: {
                Image(systemName: outcome.effectiveHeartRateSource == .strap ? "heart.circle" : "applewatch")
            }
            .font(.footnote)
            .foregroundStyle(Theme.secondary)
            Divider()
            WeatherConditionsView(id: summary.id, leading: s.timeOfDay(hour: Calendar.current.component(.hour, from: summary.startDate)))
        }
    }
}

/// After a 30-15 test: the highest heart rate held in it and what the zones do with it. The decision is `IFTMaxHeartRateNote`.
struct IFTMaxHeartRateLines: View {
    @Environment(AppModel.self) private var model
    let summary: SessionSummary
    let outcome: FitnessTestOutcome

    var body: some View {
        let note = IFTMaxHeartRateNote.make(
            outcome: outcome, peak: summary.sustainedMaxHeartRate ?? summary.maxHeartRate, testDate: summary.startDate, now: Date(),
            settings: model.settings, profileMaximum: model.measuredMaxHeartRate,
            currentYear: Calendar.current.gregorian.component(.year, from: Date()))
        if let note {
            let t = IFTMaxStrings.current
            Divider()
            Text(verbatim: t.peakLine(note.peak)).font(.subheadline.weight(.semibold))
            Text(verbatim: t.effect(note)).font(.footnote)
            Text(verbatim: t.caution(note)).font(.footnote).foregroundStyle(Theme.secondary)
        }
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
