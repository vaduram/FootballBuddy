import AppCore
import SwiftUI

/// The picture Form's football half starts with: the last four weeks in one sentence and a dot per session.
struct FootballFormBoard: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        let s = FormStrings.current
        let form = FootballForm.compute(matches: model.summaries.filter { $0.kind == .match }.map(\.startDate),
                                        trainings: model.summaries.filter { $0.kind == .training }.map(\.startDate), now: Date())
        let status = model.trainingStatus
        Card {
            HStack {
                Text(verbatim: s.lastFourWeeks).font(.footnote).foregroundStyle(Theme.secondary)
                Spacer()
                InfoTextButton(title: s.lastFourWeeks,
                               lines: [s.comparedNote, status.headline()] + status.details() + [L10n.plan.statusNote])
                    .padding(.vertical, -12)
            }
            Text(verbatim: form.headline()).font(.title3.bold()).fixedSize(horizontal: false, vertical: true)
            AdaptiveStack(horizontalAlignment: .leading, verticalAlignment: .top, spacing: 12) {
                SessionDots(title: s.matches, symbol: "soccerball", tint: Theme.activity(.match), count: form.matches)
                SessionDots(title: s.trainings, symbol: "figure.indoor.soccer", tint: Theme.activity(.training),
                            count: form.trainings)
            }
        }
    }
}

/// Filled dots for the last four weeks, rings up to what the four weeks before had.
private struct SessionDots: View {
    let title: String
    let symbol: String
    let tint: Color
    let count: FootballForm.Count

    /// More would not fit the card; the number above says it all.
    private static let most = 24

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Label { Text(verbatim: title) } icon: { Image(systemName: symbol).foregroundStyle(tint) }
                .font(.subheadline.weight(.semibold))
            Text(verbatim: "\(count.now)").font(.title.bold()).monospacedDigit()
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 12, maximum: 12), spacing: 5)], alignment: .leading, spacing: 5) {
                ForEach(0..<min(max(count.now, count.before ?? 0), Self.most), id: \.self) { index in
                    Circle()
                        .fill(index < count.now ? tint : .clear)
                        .overlay(Circle().strokeBorder(tint, lineWidth: 1.5))
                        .frame(width: 12, height: 12)
                }
            }
            .accessibilityHidden(true)
            if let before = count.before {
                Text(verbatim: FormStrings.current.before(before)).font(.footnote).foregroundStyle(Theme.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}

/// The picture Form's body half starts with: sleep and resting heart rate against the player's usual, and the weight.
/// The signs open Recovery, the weight opens Body.
struct BodyFormBoard: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        let sleep = model.recoverySeries("sleep"), heart = model.recoverySeries("restingHR")
        let state = BodySignsState.of([sleep, heart].compactMap { $0 }, now: Date(), calendar: .current)
        Card {
            NavigationLink(value: Route.recovery) {
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Text("Recovery").font(.headline)
                        Spacer()
                        chevron
                    }
                    Label {
                        Text(verbatim: state.headline()).fixedSize(horizontal: false, vertical: true)
                    } icon: {
                        if state == .off {
                            Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(Theme.heart)
                        } else if state == .usual {
                            Image(systemName: "checkmark.circle.fill").foregroundStyle(Theme.accent)
                        }
                    }
                    .font(.title3.bold())
                    if let sleep, !sleep.points.isEmpty { SignRow(series: sleep, symbol: "bed.double.fill", tint: Theme.sleepCore) }
                    if let heart, !heart.points.isEmpty { SignRow(series: heart, symbol: "heart.fill", tint: Theme.heart) }
                }
                .contentShape(Rectangle())
                .zoomSource(.recovery)
            }
            .buttonStyle(.press)
            .accessibilityIdentifier("form.recovery")
            if model.settings.body.enabled {
                Divider()
                weight
            }
        }
    }

    private var chevron: some View {
        Image(systemName: "chevron.right").font(.footnote.bold()).foregroundStyle(Theme.secondary).accessibilityHidden(true)
    }

    private var weight: some View {
        // Under 18 there are no trends, so no line of kilograms either.
        let points = model.bodyOverview(weeks: 4)?.trends.first { $0.metric == .mass }?.points.map(\.value) ?? []
        return NavigationLink(value: Route.body) {
            HStack(spacing: 12) {
                Image(systemName: "scalemass").foregroundStyle(Theme.accent).frame(width: 24).accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Body").font(.headline)
                    Text(verbatim: model.bodyTrendsSubtitle).font(.footnote).foregroundStyle(Theme.secondary)
                }
                Spacer()
                if points.count >= 2 {
                    Sparkline(values: points).frame(width: 56, height: 28)
                }
                chevron
            }
            .contentShape(Rectangle())
            .zoomSource(.body)
        }
        .buttonStyle(.press)
        .accessibilityIdentifier("form.weight")
    }
}

/// One sign: its latest value and a dot on a track whose middle third is the player's usual range.
private struct SignRow: View {
    let series: RecoverySeries
    let symbol: String
    let tint: Color

    var body: some View {
        if let point = series.points.last {
            let quote = series.quote(point)
            let off = point.status == .deviation
            VStack(alignment: .leading, spacing: 6) {
                TrailingRow {
                    Label { Text(verbatim: series.title) } icon: { Image(systemName: symbol).foregroundStyle(tint) }
                        .font(.subheadline)
                } trailing: {
                    HStack(spacing: 4) {
                        if off {
                            Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(Theme.heart)
                                .accessibilityLabel(Text("Off your usual"))
                        }
                        Text(verbatim: "\(Fmt.number(quote.value, digits: quote.digits)) \(Fmt.unit(series.unit))")
                            .font(.subheadline.bold()).monospacedDigit()
                    }
                }
                if let usual = quote.usual {
                    track(value: quote.value, usual: usual)
                }
            }
            .accessibilityElement(children: .combine)
        }
    }

    private func track(value: Double, usual: ClosedRange<Double>) -> some View {
        let room = max(usual.upperBound - usual.lowerBound, 1)
        let share = CGFloat(min(max((value - usual.lowerBound + room) / (3 * room), 0), 1))
        return GeometryReader { geometry in
            let width = geometry.size.width
            ZStack(alignment: .leading) {
                Capsule().fill(Theme.raised).frame(height: 8)
                Capsule().fill(Theme.seriesA.opacity(0.55)).frame(width: width / 3, height: 8).offset(x: width / 3)
                Circle()
                    .fill(Theme.text)
                    .overlay(Circle().stroke(Theme.surface, lineWidth: 2))
                    .frame(width: 14, height: 14)
                    .offset(x: (width - 14) * share)
            }
            .frame(height: 14)
        }
        .frame(height: 14)
        .accessibilityHidden(true)
    }
}
