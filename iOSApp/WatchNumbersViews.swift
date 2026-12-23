import AppCore
import SwiftUI

/// VO2max, heart rate recovery, active calories and stride length from Health, each with how far off it can be.
struct WatchNumbersView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        let s = WatchNumberStrings.current
        let series = WatchNumberBuilder.build(model.watchNumbers, today: Date(), calendar: .current)
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                if series.isEmpty {
                    Text(verbatim: s.empty).font(.subheadline).foregroundStyle(Theme.secondary)
                } else {
                    ForEach(series) { WatchNumberCard(series: $0) }
                    Text(verbatim: s.footer).font(.footnote).foregroundStyle(Theme.secondary)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 20)
            .padding(.bottom, 24)
        }
        .readableWidth()
        .background(Theme.background)
        .navigationTitle(s.title)
        .navigationBarTitleDisplayMode(.inline)
    }
}

private struct WatchNumberCard: View {
    let series: WatchNumberSeries

    var body: some View {
        let s = WatchNumberStrings.current
        let number = series.number
        let text = { (value: Double) in Fmt.number(value, digits: number.digits) }
        let unit = s.unit(number)
        ChartCard(title: LocalizedStringKey(s.name(number)), value: series.values.last.map { "\(text($0.value)) \(unit)" },
                  usual: series.usual.map { String(localized: "Your usual: \(text($0.lowerBound))–\(text($0.upperBound) + " " + unit)") }) {
            SleepSeriesChart(values: series.values.map { NightValue(day: $0.day, value: $0.value) }, usual: series.usual, color: color)
            DateCaptions(first: series.values.first?.day, last: series.values.last?.day)
            Text(verbatim: s.note(number))
                .font(.caption)
                .foregroundStyle(Theme.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var color: Color {
        switch series.number {
        case .vo2max: Theme.accent
        case .heartRateRecovery: Theme.heart
        case .activeEnergy: Theme.heartZones[2]
        case .strideLength: Theme.seriesB
        }
    }
}
