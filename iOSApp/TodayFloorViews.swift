import AppCore
import SwiftUI

/// What a card says while it waits as a row. With a `route` the row goes straight there, without one it opens the card
/// under itself.
struct TodayRowSummary {
    var symbol: String
    var title: String
    var detail: String?
    var route: Route?
}

extension AppModel {
    /// `nil` when the card has nothing to show.
    func todayRow(_ card: TodayCardID) -> TodayRowSummary? {
        switch card {
        case .advice:
            return TodayRowSummary(symbol: "calendar", title: TodayFloorStrings.current.plan, detail: advice.type.title)
        case .planToday:
            let suggestion = settings.suggestExtraActivities ? planSuggestion : nil
            if let snapshot = planSnapshot, !snapshot.isFinished || (suggestion == nil && snapshot.showsOnToday) {
                return TodayRowSummary(symbol: "chart.line.uptrend.xyaxis", title: snapshot.title,
                                       detail: snapshot.isFinished ? L10n.plans().finished : snapshot.weekText(), route: .plans)
            }
            return suggestion.map {
                TodayRowSummary(symbol: "sparkles", title: String(localized: "Suggested plan"), detail: $0.title, route: .plans)
            }
        case .homeStrength:
            guard settings.homeStrength.isOn else { return nil }
            let title = HomeStrengthStrings.current.title
            let symbol = "figure.strengthtraining.functional"
            let planner = homePlanner
            if planner.homeDoneToday != nil { return TodayRowSummary(symbol: symbol, title: title, route: .homeStrength) }
            return planner.homeSession(settings.homeStrength).routine.map {
                TodayRowSummary(symbol: symbol, title: title, detail: L10n.workouts.duration("\($0.plannedMinutes)"),
                                route: .homeStrength)
            }
        case .addTraining:
            return TodayRowSummary(symbol: "plus.circle.fill", title: L10n.workouts.addTraining,
                                   detail: WorkoutFormat.headline(workoutPlanner, calendar: .current), route: .addTraining)
        case .weekReview:
            guard WeeklyReview.showsOnToday(Date()), allows(.season) else { return nil }
            return TodayRowSummary(symbol: "calendar.badge.checkmark", title: L10n.weekReview.title, route: .weekReview)
        case .load:
            return TodayRowSummary(symbol: "chart.bar.fill", title: String(localized: "Load, last 7 days"),
                                   detail: "\(Int(loadTrend.lastSevenDays.rounded()))")
        case .bedtime:
            return bedtimePlan.map {
                TodayRowSummary(symbol: "moon.fill", title: String(localized: "Tonight"),
                                detail: $0.headline(calendar: .current), route: .bedtime)
            }
        case .supplements:
            return todaySupplements.map {
                TodayRowSummary(symbol: "pills.fill", title: SupplementStrings.current.todayTitle, detail: "\($0.taken)/\($0.total)")
            }
        case .checkIn:
            return TodayRowSummary(symbol: "checklist", title: String(localized: "Morning check-in"))
        case .welcomeBack, .illnessStopped, .illnessReturn, .pain, .readiness, .fitnessInvite, .teamWeek, .scheduleSuggestion,
             .afterTraining, .nextMatch, .body:
            return nil
        }
    }

    /// Cards that warn or ask for something today: they are never folded.
    var todayAttention: Set<TodayCardID> {
        var cards: Set<TodayCardID> = []
        if offersSupplements || todaySupplements?.warns == true { cards.insert(.supplements) }
        if planSnapshot?.ease != nil { cards.insert(.planToday) }
        let day = workoutPlanner.context(0)
        if day.ill || day.painBlocksAll || day.painStop { cards.insert(.addTraining) }
        if TodayTraining.awaitingEffort(log: activityLog, on: Date()) != nil { cards.insert(.load) }
        return cards
    }

    var todayDoneCards: Set<TodayCardID> {
        var cards: Set<TodayCardID> = []
        if todayCheckIn != nil { cards.insert(.checkIn) }
        if settings.homeStrength.isOn, homePlanner.homeDoneToday != nil { cards.insert(.homeStrength) }
        if let supplements = todaySupplements, supplements.total > 0, supplements.taken == supplements.total {
            cards.insert(.supplements)
        }
        return cards
    }

    /// Today's doses, as `SupplementsTodayCard` lists them.
    private var todaySupplements: (taken: Int, total: Int, warns: Bool)? {
        guard !offersSupplements, supplementAccess == .adult, !settings.supplements.planned.isEmpty else { return nil }
        let day = shownDay
        let supplements = settings.supplements
        let football = supplementFootball
        let doses = SupplementPlanner.doses(on: day, settings: supplements, football: football, calendar: .current)
        let late = SupplementPlanner.leavesOutCaffeine(on: day, settings: supplements, football: football, calendar: .current)
        guard !doses.isEmpty || late else { return nil }
        let taken = supplements.taken(on: day, calendar: .current)
        let warns = late || doses.contains { $0.supplement == .iron }
            || !SupplementPlanner.tooCloseToIron(on: day, settings: supplements, football: football, calendar: .current).isEmpty
        return (doses.filter { taken.contains($0.supplement) }.count, doses.count, warns)
    }
}

/// The heading of one of Today's floors.
struct TodayFloorHeading: View {
    let text: String

    var body: some View {
        Text(verbatim: text)
            .font(.title3.bold())
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityAddTraits(.isHeader)
    }
}

/// A card waiting in the "Later" floor, or shrunk to a tick once done.
struct TodayLaterRow<Content: View>: View {
    let summary: TodayRowSummary
    let done: Bool
    @State private var open: Bool
    private let content: Content

    init(summary: TodayRowSummary, done: Bool = false, startsOpen: Bool = false, @ViewBuilder content: () -> Content) {
        self.summary = summary
        self.done = done
        _open = State(initialValue: startsOpen)
        self.content = content()
    }

    var body: some View {
        if let route = summary.route {
            NavigationLink(value: route) { TodayRowLabel(summary: summary, done: done, chevron: "chevron.right") }
                .buttonStyle(.press)
        } else {
            VStack(alignment: .leading, spacing: 14) {
                Button {
                    withAnimation { open.toggle() }
                } label: {
                    TodayRowLabel(summary: summary, done: done, chevron: open ? "chevron.up" : "chevron.down")
                }
                .buttonStyle(.press)
                if open { content }
            }
        }
    }
}

struct TodayRowLabel: View {
    let summary: TodayRowSummary
    let done: Bool
    let chevron: String

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: done ? "checkmark.circle.fill" : summary.symbol)
                .foregroundStyle(Theme.accent)
                .frame(width: 26)
                .accessibilityHidden(true)
            TrailingRow(minSpacer: 8) {
                Text(verbatim: summary.title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(done ? Theme.secondary : Theme.text)
            } trailing: {
                if let detail = summary.detail, !done {
                    Text(verbatim: detail).font(.footnote).foregroundStyle(Theme.secondary).monospacedDigit()
                }
            }
            Image(systemName: chevron)
                .font(.footnote.weight(.semibold))
                .foregroundStyle(Theme.secondary)
                .accessibilityHidden(true)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, done ? 2 : 6)
        .frame(maxWidth: .infinity, minHeight: 44)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: Corner.row, style: .continuous))
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
        .accessibilityValue(done ? Text(verbatim: TodayFloorStrings.current.done) : Text(verbatim: ""))
    }
}
