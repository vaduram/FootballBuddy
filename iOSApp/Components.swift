import AppCore
import SwiftUI

struct Card<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            content
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }
}

struct CardHeader: View {
    let title: LocalizedStringKey
    var trailing: LocalizedStringKey?
    var info: MetricExplanation?

    var body: some View {
        HStack(alignment: info == nil ? .firstTextBaseline : .center) {
            Text(title).font(.headline)
            if let info {
                MetricInfoButton(explanation: info)
                    .padding(.vertical, -10)
            }
            Spacer()
            if let trailing {
                Text(trailing).font(.footnote).foregroundStyle(Theme.secondary)
            }
        }
    }
}

struct StatTile: View {
    let label: LocalizedStringKey
    let value: String
    var unit: LocalizedStringKey?
    var showsChevron = false

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label).font(.footnote).foregroundStyle(Theme.secondary)
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text(value).font(.system(size: 32, weight: .bold)).monospacedDigit()
                if let unit {
                    Text(unit).font(.callout.weight(.semibold)).foregroundStyle(Theme.secondary)
                }
                if showsChevron {
                    Image(systemName: "chevron.right").font(.footnote.bold()).foregroundStyle(Theme.accent)
                }
            }
            .lineLimit(1)
            .minimumScaleFactor(0.5)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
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
    }
}

struct LegendRow: View {
    let color: Color
    let title: String
    var detail: String = ""
    var value: String = ""
    var secondary: String = ""

    var body: some View {
        HStack(spacing: 10) {
            RoundedRectangle(cornerRadius: 3).fill(color).frame(width: 10, height: 10)
            Text(title) + Text(detail.isEmpty ? "" : "  \(detail)").font(.footnote).foregroundColor(Theme.secondary)
            Spacer()
            if !value.isEmpty {
                Text(value).monospacedDigit()
            }
            if !secondary.isEmpty {
                Text(secondary).monospacedDigit().foregroundStyle(Theme.secondary).frame(minWidth: 48, alignment: .trailing)
            }
        }
        .font(.subheadline)
        .frame(minHeight: 28)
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
            .background(kind == .match ? Theme.accentFill : Theme.raised, in: RoundedRectangle(cornerRadius: 5))
            .foregroundStyle(kind == .match ? Theme.onAccent : Theme.text)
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

    private func bar(_ share: Double, color: Color, label: String) -> some View {
        HStack(spacing: 8) {
            GeometryReader { proxy in
                RoundedRectangle(cornerRadius: 3).fill(color).frame(width: max(2, proxy.size.width * share))
            }
            .frame(height: 10)
            Text(label).font(.subheadline).monospacedDigit().frame(width: 76, alignment: .trailing)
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
    }
}

enum Fmt {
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
}
