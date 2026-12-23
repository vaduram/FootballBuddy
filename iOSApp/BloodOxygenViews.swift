import AppCore
import SwiftUI

// Blood oxygen as the watch wrote it to Health: the card on Recovery and the row on Today before a match
// (SENSORS_AND_SAMPLING.md 1.3). No app can start the measurement, so the card says how to do it on the watch.

private func percentText(_ value: Double) -> String {
    BloodOxygenStrings.current.percent(Int(value.rounded()))
}

/// The time of a reading today, else its day and time.
private func readingTime(_ date: Date, now: Date) -> String {
    let time = date.formatted(.dateTime.hour().minute())
    return Calendar.current.isDate(date, inSameDayAs: now) ? time : "\(Fmt.day(date)), \(time)"
}

struct BloodOxygenCard: View {
    @Environment(AppModel.self) private var model
    @State private var showsHowTo = false

    var body: some View {
        let s = BloodOxygenStrings.current
        let now = Date()
        let report = model.bloodOxygen(now: now)
        Card {
            Text(verbatim: s.title).font(.headline).accessibilityAddTraits(.isHeader)
            if report.isEmpty {
                line(s.empty)
            } else {
                if let latest = report.latest {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(verbatim: percentText(latest.percent)).font(.largeTitle.bold()).monospacedDigit()
                        Text(verbatim: readingTime(latest.date, now: now)).font(.subheadline).foregroundStyle(Theme.secondary)
                    }
                    .accessibilityElement(children: .combine)
                    if report.latestIsBelow95 { line(s.lowHint) }
                    line(report.usual.map { s.usual(Int($0.lowerBound.rounded()), Int($0.upperBound.rounded())) }
                        ?? s.usualLater(SleepDetailChartBuilder.minimumNights))
                }
                if let night = report.lastNight { line(s.lastNight(percentText(night))) }
            }
            DisclosureGroup(isExpanded: $showsHowTo) {
                line(s.howTo)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.top, 8)
            } label: {
                Text(verbatim: s.measureNow).font(.subheadline.weight(.semibold)).frame(minHeight: 44)
            }
            .tint(Theme.accent)
            BloodOxygenBreathingLink()
            Text(verbatim: s.breathingNote).font(.footnote).foregroundStyle(Theme.secondary)
                .fixedSize(horizontal: false, vertical: true)
            Text(verbatim: s.footer).font(.footnote).foregroundStyle(Theme.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .task {
            if model.demoScreen == "bloodoxygen" { showsHowTo = true }
        }
    }

    private func line(_ text: String) -> some View {
        Text(verbatim: text).font(.subheadline).fixedSize(horizontal: false, vertical: true)
    }
}

/// On a match day before the kickoff, for a player whose watch has measured it at least once: today's latest reading
/// and the way to the breathing set.
struct BloodOxygenMatchRow: View {
    @Environment(AppModel.self) private var model
    let now: Date

    var body: some View {
        if BloodOxygen.matchAhead(fixtures: model.fixtures, now: now, calendar: .current) {
            let report = model.bloodOxygen(now: now)
            if report.latest != nil {
                row(report)
            }
        }
    }

    private func row(_ report: BloodOxygenReport) -> some View {
        let s = BloodOxygenStrings.current
        let today = report.today.last
        return Card {
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: s.title).font(.headline).accessibilityAddTraits(.isHeader)
                Text(verbatim: today.map { "\(percentText($0.percent)), \(readingTime($0.date, now: now))" } ?? s.notToday)
                    .font(.subheadline)
                    .monospacedDigit()
            }
            if today != nil && report.latestIsBelow95 {
                Text(verbatim: s.lowHint).font(.footnote).foregroundStyle(Theme.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            BloodOxygenBreathingLink()
        }
    }
}

private struct BloodOxygenBreathingLink: View {
    var body: some View {
        NavigationLink(value: Route.mobilitySet(.breathing)) {
            HStack {
                Label {
                    Text(verbatim: BloodOxygenStrings.current.breathing).multilineTextAlignment(.leading)
                } icon: {
                    Image(systemName: MobilitySetID.breathing.symbol)
                }
                Spacer()
                Image(systemName: "chevron.right").font(.footnote.bold()).accessibilityHidden(true)
            }
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(Theme.accent)
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.press)
    }
}
