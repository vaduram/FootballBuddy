import AppCore
import SwiftUI

extension AppModel {
    var fitnessInvite: FitnessInvite? {
        // The demo has its own screens, so the other screenshots keep their cards.
        if demo {
            switch demoScreen {
            case "baselineinvite": return .first
            case "baselineagain": return .again(days: 30)
            default: return nil
            }
        }
        // The test runs on the watch.
        guard watchStatus.paired else { return nil }
        let tests = summaries.compactMap { summary in
            summary.fitnessTest.map { DatedFitnessTest(date: summary.startDate, outcome: $0) }
        }
        return FitnessInvite.make(tests: tests, closed: settings.fitnessInviteClosed, matchDays: phoneDay.matchDays,
                                  limited: illnessStage != .none || !currentPainLevels.isEmpty, now: Date(), calendar: .current)
    }

    func closeFitnessInvite() {
        updateWithoutReindex { $0.fitnessInviteClosed.append(Date()) }
    }
}

/// On Today: a new player is offered a fitness test as the starting point, later the next one. Nothing otherwise.
struct FitnessInviteCard: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        if let invite = model.fitnessInvite {
            let s = FitnessBaselineStrings.current
            Card {
                Label {
                    Text(verbatim: title(invite, s))
                } icon: {
                    Image(systemName: "stopwatch").foregroundStyle(Theme.accent)
                }
                .font(.headline)
                .accessibilityAddTraits(.isHeader)
                Text(verbatim: message(invite, s)).font(.subheadline)
                Text(verbatim: "\(s.effort) \(s.health)").font(.footnote).foregroundStyle(Theme.secondary)
                Label {
                    Text(verbatim: s.whereToStart)
                } icon: {
                    Image(systemName: "applewatch").accessibilityHidden(true)
                }
                .font(.footnote.weight(.semibold))
                AdaptiveStack(verticalAlignment: .center, spacing: 12) {
                    NavigationLink(value: Route.fitnessTests) {
                        Text(verbatim: s.how).frame(minHeight: 32)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(Theme.accentFill)
                    .foregroundStyle(Theme.onAccent)
                    Button {
                        withAnimation { model.closeFitnessInvite() }
                    } label: {
                        Text(verbatim: s.close).frame(minHeight: 32)
                    }
                    .buttonStyle(.bordered)
                }
                .font(.subheadline.weight(.semibold))
            }
            .id("fitnessInviteCard")
        }
    }

    private func title(_ invite: FitnessInvite, _ s: FitnessBaselineStrings) -> String {
        invite == .first ? s.firstTitle : s.againTitle
    }

    private func message(_ invite: FitnessInvite, _ s: FitnessBaselineStrings) -> String {
        switch invite {
        case .first: s.firstBody
        case .again(let days): s.againBody(L10n.fitness.period(days))
        }
    }
}

/// The first test as the starting point, and the latest one read against it.
struct FitnessBaselineCard: View {
    let baseline: FitnessBaseline

    var body: some View {
        let s = FitnessBaselineStrings.current
        let f = L10n.fitness
        Card {
            HStack(alignment: .firstTextBaseline) {
                Text(verbatim: baseline.change == nil ? s.baselineTitle : s.sinceFirst).font(.headline).accessibilityAddTraits(.isHeader)
                Spacer()
                Text(Fmt.day(baseline.date)).font(.footnote).foregroundStyle(Theme.secondary)
            }
            if let change = baseline.change {
                Text(verbatim: f.trend(change, language: .current)).font(.subheadline)
                if change.conditionsDiffer {
                    Text(verbatim: f.trendConditions).font(.footnote).foregroundStyle(Theme.secondary)
                }
            } else {
                HStack(alignment: .firstTextBaseline) {
                    Text(verbatim: f.heartRateAt(FitnessStrings.kmh(SubmaxScore.referenceKmh)))
                    Spacer()
                    Text(verbatim: "\(Int(baseline.heartRate.rounded())) \(L10n.insights.bpm)").font(.title3.bold()).monospacedDigit()
                }
                .font(.subheadline)
                Text(verbatim: s.baselineOnly).font(.subheadline).foregroundStyle(Theme.secondary)
            }
        }
    }
}
