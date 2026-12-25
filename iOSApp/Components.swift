import AppCore
import SwiftUI

/// The four corner radii of the app: the bigger the surface, the rounder.
enum Corner {
    static let card: CGFloat = 22
    static let row: CGFloat = 18
    static let button: CGFloat = 14
    static let chip: CGFloat = 12
}

struct Card<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            content
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: Corner.card, style: .continuous))
    }
}

struct CardHeader: View {
    let title: LocalizedStringKey
    var trailing: LocalizedStringKey?
    var info: MetricExplanation?
    /// What VoiceOver says for `trailing` when it holds abbreviated units.
    var spokenTrailing: String?

    var body: some View {
        TrailingRow(alignment: info == nil ? .firstTextBaseline : .center) {
            Text(title).font(.headline).accessibilityAddTraits(.isHeader)
            if let info {
                MetricInfoButton(explanation: info)
                    .padding(.vertical, -10)
            }
        } trailing: {
            if let trailing {
                Text(trailing).font(.footnote).foregroundStyle(Theme.secondary)
                    .accessibilityLabel(spokenTrailing.map { Text(verbatim: $0) } ?? Text(trailing))
            }
        }
    }
}

/// A small "i" that holds the explanations a screen or card does not show.
struct InfoSheetButton: View {
    let title: String
    let lines: [String]
    @State private var showing = false

    var body: some View {
        Button {
            showing = true
        } label: {
            Image(systemName: "info.circle")
                .foregroundStyle(Theme.secondary)
                .frame(minWidth: 44, minHeight: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.press)
        .accessibilityLabel(Text("About \(title)"))
        .sheet(isPresented: $showing) {
            NavigationStack {
                ScrollView {
                    VStack(alignment: .leading, spacing: 12) {
                        ForEach(lines, id: \.self) { line in
                            Text(verbatim: line).fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(20)
                }
                .background(Theme.background)
                .navigationTitle(Text(verbatim: title))
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Done") { showing = false }
                    }
                }
            }
            .presentationDetents([.medium, .large])
        }
    }
}

/// Side by side, or one under the other at accessibility text sizes where side by side would
/// squeeze words apart. Use a flexible frame instead of a Spacer inside it.
struct AdaptiveStack<Content: View>: View {
    var horizontalAlignment: HorizontalAlignment = .leading
    var verticalAlignment: VerticalAlignment = .center
    var spacing: CGFloat?
    @ViewBuilder let content: Content
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        if typeSize.isAccessibilitySize {
            VStack(alignment: horizontalAlignment, spacing: spacing) { content }
        } else {
            HStack(alignment: verticalAlignment, spacing: spacing) { content }
        }
    }
}

/// A label with a value, badge or control at its trailing edge: `HStack { leading; Spacer; trailing }`. At
/// accessibility text sizes the trailing part goes under the label, like `LabeledContent` does, so neither side is
/// squeezed into a narrow column and broken mid-word. Always, not only when the row is too wide: in a List row
/// behind a NavigationLink, `ViewThatFits` kept the squeezed row (mobility sets, AX3).
struct TrailingRow<Leading: View, Trailing: View>: View {
    var alignment: VerticalAlignment = .center
    var spacing: CGFloat?
    var minSpacer: CGFloat?
    var stackedSpacing: CGFloat = 6
    @ViewBuilder let leading: Leading
    @ViewBuilder let trailing: Trailing
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        if typeSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: stackedSpacing) {
                HStack(alignment: alignment, spacing: spacing) { leading }
                HStack(alignment: alignment, spacing: spacing) { trailing }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        } else {
            HStack(alignment: alignment, spacing: spacing) {
                leading
                Spacer(minLength: minSpacer)
                trailing
            }
        }
    }
}

/// `HStack` at standard text sizes; at accessibility sizes it stays side by side only while everything fits on
/// one line, else one under the other.
struct FittingStack<Content: View>: View {
    var alignment: VerticalAlignment = .center
    var spacing: CGFloat?
    var stackedAlignment: HorizontalAlignment = .leading
    var stackedSpacing: CGFloat?
    @ViewBuilder let content: Content
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        if typeSize.isAccessibilitySize {
            ViewThatFits(in: .horizontal) {
                HStack(alignment: alignment, spacing: spacing) { content }
                VStack(alignment: stackedAlignment, spacing: stackedSpacing) { content }
            }
        } else {
            HStack(alignment: alignment, spacing: spacing) { content }
        }
    }
}

struct StatTile: View {
    let label: LocalizedStringKey
    let value: String
    var unit: LocalizedStringKey?
    var showsChevron = false
    /// The value with its unit as VoiceOver says it, e.g. `Spoken.kmh(_:)`.
    var spoken: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label).font(.footnote).foregroundStyle(Theme.secondary)
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text(value).scaledFont(size: 32, weight: .bold).monospacedDigit()
                if let unit {
                    Text(unit).font(.callout.weight(.semibold)).foregroundStyle(Theme.secondary)
                }
                if showsChevron {
                    Image(systemName: "chevron.right").font(.footnote.bold()).foregroundStyle(Theme.accent)
                        .accessibilityHidden(true)
                }
            }
            .lineLimit(1)
            .minimumScaleFactor(0.5)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: Corner.row, style: .continuous))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(label))
        .accessibilityValue(spoken.map { Text(verbatim: $0) } ?? valueText)
    }

    private var valueText: Text {
        if let unit { return Text(verbatim: value + " ") + Text(unit) }
        return Text(verbatim: value)
    }
}

/// Shares of a whole as one bar, 2 pt gaps between segments.
struct StackedBar: View {
    let segments: [(value: Double, color: Color)]
    var height: CGFloat = 14

    var body: some View {
        GeometryReader { proxy in
            let total = segments.reduce(0) { $0 + $1.value }
            let visible = segments.filter { $0.value > 0 }
            let gaps = CGFloat(max(0, visible.count - 1)) * 2
            HStack(spacing: 2) {
                ForEach(Array(visible.enumerated()), id: \.offset) { _, segment in
                    RoundedRectangle(cornerRadius: 3)
                        .fill(segment.color)
                        .frame(width: total > 0 ? (proxy.size.width - gaps) * segment.value / total : 0)
                }
            }
        }
        .frame(height: height)
        // The legend rows below it say the same shares in words.
        .accessibilityHidden(true)
    }
}

struct LegendRow: View {
    let color: Color
    let title: String
    var detail: String = ""
    var value: String = ""
    var secondary: String = ""
    /// Detail, value and secondary as VoiceOver says them, with the units written out.
    var spoken: String?
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        Group {
            if typeSize.isAccessibilitySize {
                HStack(alignment: .firstTextBaseline, spacing: 10) {
                    swatch
                    VStack(alignment: .leading, spacing: 2) {
                        label
                        HStack(spacing: 10) { values }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            } else {
                HStack(spacing: 10) {
                    swatch
                    label
                    Spacer()
                    values
                }
            }
        }
        .font(.subheadline)
        .frame(minHeight: 28)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: title))
        .accessibilityValue(Text(verbatim: spoken ?? [detail, value, secondary].filter { !$0.isEmpty }.joined(separator: ", ")))
    }

    private var swatch: some View {
        RoundedRectangle(cornerRadius: 3).fill(color).frame(width: 10, height: 10)
    }

    private var label: Text {
        Text(title) + Text(detail.isEmpty ? "" : "  \(detail)").font(.footnote).foregroundColor(Theme.secondary)
    }

    @ViewBuilder
    private var values: some View {
        if !value.isEmpty {
            Text(value).monospacedDigit()
        }
        if !secondary.isEmpty {
            Text(secondary).monospacedDigit().foregroundStyle(Theme.secondary).frame(minWidth: 48, alignment: .trailing)
        }
    }
}

struct KindChip: View {
    let kind: SessionKind

    var body: some View {
        Text(kind.title.uppercased())
            .font(.caption2.weight(.bold))
            .kerning(0.8)
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(kind == .match ? Theme.seriesB : Theme.raised, in: RoundedRectangle(cornerRadius: 5))
            .foregroundStyle(kind == .match ? Theme.onSeriesB : Theme.text)
            .accessibilityLabel(Text(verbatim: kind.title))
    }
}

struct SectionLabel: View {
    let text: LocalizedStringKey

    var body: some View {
        Text(text)
            .textCase(.uppercase)
            .font(.footnote.weight(.semibold))
            .kerning(0.8)
            .foregroundStyle(Theme.secondary)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// Two bars to compare a value between two series (halves, sessions).
struct PairedBars: View {
    let title: LocalizedStringKey
    let a: Double
    let b: Double
    let format: (Double) -> String

    var body: some View {
        let top = max(a, b, 0.0001)
        VStack(alignment: .leading, spacing: 4) {
            Text(title).font(.footnote).foregroundStyle(Theme.secondary)
            bar(a / top, color: Theme.seriesA, label: format(a))
            bar(b / top, color: Theme.seriesB, label: format(b))
        }
    }

    /// VoiceOver: "Distance, 1st 4.2 kilometres, 2nd 3.9 kilometres", the series named like the legend.
    func spoken(_ nameA: String, _ nameB: String, say: (Double) -> String) -> some View {
        accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(title))
            .accessibilityValue(Text(verbatim: "\(nameA) \(say(a)), \(nameB) \(say(b))"))
    }

    private func bar(_ share: Double, color: Color, label: String) -> some View {
        HStack(spacing: 8) {
            GeometryReader { proxy in
                RoundedRectangle(cornerRadius: 3).fill(color).frame(width: max(2, proxy.size.width * share))
            }
            .frame(height: 10)
            Text(label).font(.subheadline).monospacedDigit().fixedSize().frame(minWidth: 76, alignment: .trailing)
        }
    }
}

/// A value per period when they are not a match's two halves, each bar named, so no colour legend is needed.
struct PeriodBars: View {
    let title: LocalizedStringKey
    let names: [String]
    let values: [Double]
    let format: (Double) -> String
    /// VoiceOver: "Distance, Period 1 3.1 kilometres, Period 2 …".
    let say: (Double) -> String
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let top = max(values.max() ?? 0, 0.0001)
        VStack(alignment: .leading, spacing: 4) {
            Text(title).font(.footnote).foregroundStyle(Theme.secondary)
            ForEach(values.indices, id: \.self) { index in
                let name = Text(verbatim: names[index]).font(.footnote).foregroundStyle(Theme.secondary).fixedSize()
                if typeSize.isAccessibilitySize {
                    name
                    bar(values[index] / top, label: format(values[index]))
                } else {
                    HStack(spacing: 8) {
                        name
                        bar(values[index] / top, label: format(values[index]))
                    }
                }
            }
        }
        .monospacedDigit()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(title))
        .accessibilityValue(Text(verbatim: values.indices.map { "\(names[$0]) \(say(values[$0]))" }.joined(separator: ", ")))
    }

    private func bar(_ share: Double, label: String) -> some View {
        HStack(spacing: 8) {
            GeometryReader { proxy in
                RoundedRectangle(cornerRadius: 3).fill(Theme.seriesA).frame(width: max(2, proxy.size.width * share))
            }
            .frame(height: 10)
            Text(label).font(.subheadline).fixedSize().frame(minWidth: 76, alignment: .trailing)
        }
    }
}

/// One rule for every session screen: halves only in a match of exactly two periods, else numbered periods (thirds,
/// quarters, extra time), so the Sprints screen, the summary cards and the zones agree.
enum PeriodName {
    static func title(_ index: Int, of count: Int, isMatch: Bool) -> String {
        switch (isMatch && count == 2, index) {
        case (true, 0): String(localized: "1st half")
        case (true, 1): String(localized: "2nd half")
        default: String(localized: "Period \(index + 1)")
        }
    }
}

struct SeriesLegend: View {
    let a: LocalizedStringKey
    let b: LocalizedStringKey

    var body: some View {
        HStack(spacing: 12) {
            Label { Text(a) } icon: { RoundedRectangle(cornerRadius: 3).fill(Theme.seriesA).frame(width: 10, height: 10) }
            Label { Text(b) } icon: { RoundedRectangle(cornerRadius: 3).fill(Theme.seriesB).frame(width: 10, height: 10) }
        }
        .font(.footnote)
        .foregroundStyle(Theme.secondary)
        // Each pair of bars names its series itself.
        .accessibilityHidden(true)
    }
}

extension Spoken {
    /// A value next to a unit symbol the way the app writes it ("km", "km/h", "bpm", "m", "min", "s").
    static func value(_ value: Double, unit: String, digits: Int) -> String {
        switch unit {
        case "km": measurement(value, UnitLength.kilometers, digits: digits)
        case "km/h": measurement(value, UnitSpeed.kilometersPerHour, digits: digits)
        case "m": measurement(value, UnitLength.meters, digits: digits)
        case "cm": measurement(value, UnitLength.centimeters, digits: digits)
        case "min": measurement(value, UnitDuration.minutes, digits: digits)
        case "s": measurement(value, UnitDuration.seconds, digits: digits)
        case "bpm": bpm(value)
        case "": Fmt.number(value, digits: digits)
        default: Fmt.number(value, digits: digits) + " " + unit
        }
    }
}

enum Fmt {
    /// Units come from the calculations as they are; only the heart rate is written differently by language.
    static func unit(_ unit: String) -> String { unit == "bpm" ? String(localized: "bpm") : unit }
    static func day(_ date: Date) -> String {
        date.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated))
    }

    static func km(_ meters: Double) -> String {
        number(meters / 1000, digits: 2)
    }

    static func kmh(_ metersPerSecond: Double) -> String {
        number(metersPerSecond * 3.6, digits: 1)
    }

    /// Decimal separator of the user's locale; no grouping, so "1210" stays one block.
    static func number(_ value: Double, digits: Int) -> String {
        value.formatted(.number.precision(.fractionLength(digits)).grouping(.never))
    }

    /// "under 7.2", "7.2–14.4", "over 25.2" for zone `index` of `bands`.
    static func range(_ bands: [ZoneBand], index: Int, digits: Int = 1) -> String {
        let low = number(bands[index].lowerBound, digits: digits)
        if index == 0 {
            let high = number(bands[min(1, bands.count - 1)].lowerBound, digits: digits)
            return String(localized: "under \(high)")
        }
        if index == bands.count - 1 {
            return String(localized: "over \(low)")
        }
        return low + "–" + number(bands[index + 1].lowerBound, digits: digits)
    }

    /// `range` as VoiceOver says it, the unit written out: "7.2 to 14.4 kilometres per hour".
    static func spokenRange(_ bands: [ZoneBand], index: Int, digits: Int = 1, unit: String) -> String {
        guard index > 0, index < bands.count - 1 else { return range(bands, index: index, digits: digits) + " " + unit }
        let low = number(bands[index].lowerBound, digits: digits)
        let high = number(bands[index + 1].lowerBound, digits: digits)
        return String(localized: "\(low) to \(high)") + " " + unit
    }
}
