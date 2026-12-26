import AppCore
import SwiftUI

/// Last night's sleep stages on the Sleep sheet: a stacked bar, one row per stage against the player's
/// usual range and patterns from their own data. A row opens what the stage does and what helps.
struct SleepStagesSection: View {
    let report: SleepStageReport
    /// Collapsed by default: the stages are the least accurate part of the night, so total sleep stays on top and one tap opens
    /// them (decision C10).
    @State private var expanded: Bool

    init(report: SleepStageReport, startExpanded: Bool = false) {
        self.report = report
        _expanded = State(initialValue: startExpanded)
    }

    var body: some View {
        let t = L10n.sleepStages
        let p = L10n.sleepProfile
        VStack(alignment: .leading, spacing: 14) {
            Button {
                withAnimation { expanded.toggle() }
            } label: {
                HStack {
                    Text("SLEEP STAGES").font(.caption.weight(.bold)).kerning(0.8).foregroundStyle(Theme.secondary)
                    Spacer()
                    Text(verbatim: expanded ? p.stagesHide : p.stagesShow)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Theme.accent)
                    Image(systemName: expanded ? "chevron.up" : "chevron.down")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Theme.accent)
                        .accessibilityHidden(true)
                }
                .frame(minHeight: 44)
                .contentShape(Rectangle())
            }
            .buttonStyle(.press)
            .accessibilityAddTraits(.isHeader)
            .accessibilityValue(Text(verbatim: expanded ? p.stagesHide : p.stagesShow))
            if expanded, let stages = report.lastNight {
                SleepStageBar(stages: stages)
                VStack(spacing: 0) {
                    ForEach(report.rows) { row in
                        NavigationLink {
                            SleepStageCardView(guide: SleepStages.guide(row.stage), row: row)
                        } label: {
                            SleepStageRowView(row: row)
                        }
                        .buttonStyle(.press)
                        if row.id != report.rows.last?.id {
                            Divider().overlay(Theme.divider)
                        }
                    }
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 4)
                .background(Theme.surface, in: RoundedRectangle(cornerRadius: Corner.row, style: .continuous))
            }
            if let note = report.note {
                Label {
                    Text(note).font(.subheadline).fixedSize(horizontal: false, vertical: true)
                } icon: {
                    Image(systemName: report.lastNight == nil ? "moon.zzz" : "hourglass").foregroundStyle(Theme.secondary)
                }
            }
            if expanded, !report.patterns.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Stage patterns").font(.headline)
                    ForEach(report.patterns, id: \.text) { pattern in
                        HStack(alignment: .top, spacing: 10) {
                            Image(systemName: "chart.line.uptrend.xyaxis").foregroundStyle(Theme.accent).frame(width: 18)
                                .accessibilityHidden(true)
                            Text(pattern.text).font(.body).fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
            }
            if report.showsAccuracyNote {
                SleepStageCaption(report: report, rowsShown: expanded,
                                  more: expanded ? [t.intro, t.accuracyNote, report.context, report.newSeries,
                                                    report.patterns.isEmpty ? nil : L10n.insights.patternNote]
                                      : [t.accuracyNote])
            }
        }
    }
}

/// The one line under the stages, with the rest behind an i.
struct SleepStageCaption: View {
    let report: SleepStageReport
    var rowsShown = true
    let more: [String?]

    var body: some View {
        HStack(spacing: 4) {
            Text(verbatim: report.caption(rowsShown: rowsShown))
                .font(.footnote)
                .foregroundStyle(Theme.secondary)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
            InfoTextButton(title: String(localized: "Sleep stages"), lines: more.compactMap { $0 })
        }
    }
}

enum SleepStageStyle {
    static func color(_ stage: SleepStage) -> Color {
        switch stage {
        case .awake: Theme.heart
        case .rem: Theme.sleepREM
        case .core: Theme.sleepCore
        case .deep: Theme.sleepDeep
        }
    }
}

/// Awake, REM, core and deep side by side, each as wide as its share of the night.
struct SleepStageBar: View {
    let stages: SleepStageBreakdown

    var body: some View {
        let parts = SleepStage.allCases.filter { stages.seconds($0) > 0 }
        let total = parts.map { stages.seconds($0) }.reduce(0, +)
        GeometryReader { geometry in
            let spacing: CGFloat = 2
            let width = max(0, geometry.size.width - spacing * CGFloat(max(0, parts.count - 1)))
            HStack(spacing: spacing) {
                ForEach(parts) { stage in
                    SleepStageStyle.color(stage)
                        .frame(width: max(3, width * CGFloat(stages.seconds(stage) / max(total, 1))))
                }
            }
        }
        .frame(height: 18)
        .clipShape(Capsule())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(SleepStage.allCases.map { "\(L10n.sleepStages.name($0)) \(L10n.sleepStages.minutes(stages.minutes($0)))" }
            .joined(separator: ", "))
    }
}

/// A stage's minutes and, once the usual range is known, where last night sits against it. The range in numbers is
/// on the stage's card, one tap away.
struct SleepStageRowView: View {
    let row: SleepStageRow

    var body: some View {
        HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 4) {
                TrailingRow(alignment: .firstTextBaseline, stackedSpacing: 2) {
                    Circle().fill(SleepStageStyle.color(row.stage)).frame(width: 10, height: 10)
                        .accessibilityHidden(true)
                    Text(row.name).font(.subheadline.weight(.semibold))
                } trailing: {
                    Text(row.value).font(.subheadline.weight(.bold)).monospacedDigit()
                }
                if let gauge = row.gauge {
                    SleepStageGaugeView(gauge: gauge, color: SleepStageStyle.color(row.stage))
                        .accessibilityElement()
                        .accessibilityLabel(Text(verbatim: row.usual ?? ""))
                }
                if let deviation = row.deviationText {
                    Text(deviation)
                        .font(.caption.weight(.semibold))
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            Image(systemName: "chevron.right")
                .font(.caption.weight(.semibold))
                .foregroundStyle(Theme.secondary)
                .accessibilityHidden(true)
        }
        .padding(.vertical, 10)
        .contentShape(Rectangle())
    }
}

/// The usual range as a band on a track and last night as a dot.
private struct SleepStageGaugeView: View {
    let gauge: SleepStageGauge
    let color: Color

    private static let dotSize: CGFloat = 16

    var body: some View {
        GeometryReader { proxy in
            let width = max(0, proxy.size.width - Self.dotSize)
            ZStack(alignment: .leading) {
                Capsule().fill(Theme.raised).frame(height: 8)
                Capsule().fill(Theme.secondary.opacity(0.45))
                    .frame(width: width * (gauge.bandEnd - gauge.bandStart), height: 8)
                    .offset(x: Self.dotSize / 2 + width * gauge.bandStart)
                Circle().fill(color)
                    .overlay(Circle().stroke(Theme.surface, lineWidth: 2))
                    .frame(width: Self.dotSize, height: Self.dotSize)
                    .offset(x: width * gauge.dot)
            }
            .frame(height: proxy.size.height)
        }
        .frame(height: Self.dotSize)
    }
}

/// What one stage does, what helps and disrupts it, how accurate the watch is, and last night's numbers.
struct SleepStageCardView: View {
    let guide: SleepStageGuide
    var row: SleepStageRow?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Circle().fill(SleepStageStyle.color(guide.stage)).frame(width: 10, height: 10)
                    Text(guide.summary)
                        .font(.title3.weight(.semibold))
                        .fixedSize(horizontal: false, vertical: true)
                }
                if let row {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Last night").font(.caption.weight(.bold)).foregroundStyle(Theme.secondary)
                        Text(row.value).font(.title2.weight(.bold)).monospacedDigit()
                        ForEach([row.share, row.usual, row.firstHalf, row.deviationText].compactMap { $0 }, id: \.self) { line in
                            Text(line).font(.subheadline).foregroundStyle(Theme.secondary)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(14)
                    .background(Theme.surface, in: RoundedRectangle(cornerRadius: Corner.row, style: .continuous))
                }
                section("What it does", guide.what, symbol: "moon.zzz")
                list("What helps", guide.helps, symbol: "checkmark.circle.fill", tint: Theme.accent)
                list("What disrupts it", guide.disrupts, symbol: "minus.circle.fill", tint: Theme.secondary)
                section("How accurate it is", guide.accuracy, symbol: "scope")
                VStack(alignment: .leading, spacing: 4) {
                    Text("HOW STRONG IS THE EVIDENCE").font(.caption.weight(.bold)).kerning(0.8)
                    Text(guide.evidence).font(.footnote)
                }
                .foregroundStyle(Theme.secondary)
            }
            .padding(20)
            .readableWidth()
        }
        .background(Theme.background)
        .navigationTitle(guide.title)
        .navigationBarTitleDisplayMode(.inline)
    }

    private func section(_ title: LocalizedStringKey, _ text: String, symbol: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Label(title, systemImage: symbol)
                .font(.headline)
                .foregroundStyle(Theme.accent)
            Text(text)
                .font(.body)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func list(_ title: LocalizedStringKey, _ items: [String], symbol: String, tint: Color) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title).font(.headline)
            ForEach(items, id: \.self) { item in
                HStack(alignment: .top, spacing: 10) {
                    Image(systemName: symbol).foregroundStyle(tint).frame(width: 18)
                        .accessibilityHidden(true)
                    Text(item).font(.body).fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }
}
