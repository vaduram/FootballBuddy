import AppCore
import SwiftUI

/// Today's plan: the day's training type, the last seven days of load, and the steps of the day in order: the morning
/// check-in, the warm-up, what is still planned (each opens where it starts), then what is done (each opens its detail).
/// Once the day holds finished work and the week plan has nothing left for it, the title says so (PLANNING.md L21).
struct TodayPlanCard: View {
    @Environment(AppModel.self) private var model
    /// In the "Now" floor the next step is the card's one big button.
    var isNow = false

    var body: some View {
        let advice = model.advice
        let closing = model.closingToday
        let done = model.todayDone
        let plan = model.weekPlan
        let week = model.weekProgress(plan)
        let today = plan.first
        // The week plan already drops what a finished session rules out; a break plan's second unit of the day stays (L21).
        let planned = TodayTraining.planned(today?.suggestions ?? [], done: done, log: model.activityLog)
        let finished = !closing.isEmpty && planned.isEmpty
        let session = today?.teamSessions.first
        let rest = done.filter { item in !closing.contains { $0.id == item.id } }
        let checkInNext = isNow && model.todayCheckIn == nil
        let next = isNow && !checkInNext ? planned.first : nil
        Card {
            HStack(alignment: .top, spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 0) {
                        Text("PLAN FOR TODAY").font(.caption.weight(.bold)).kerning(0.8).foregroundStyle(Theme.secondary)
                            .accessibilityAddTraits(.isHeader)
                        MetricInfoButton(explanation: MetricGuide.dayAdvice(limits: model.trainingMemory.limits))
                            .padding(.vertical, -12)
                    }
                    let title = finished ? String(localized: "Done for today") : advice.type.title
                    // One long word (German "Regeneration") gets smaller instead of being hyphenated.
                    Text(title).font(.title.bold()).lineLimit(title.contains(" ") ? nil : 1).minimumScaleFactor(0.6)
                    Text(finished ? String(localized: "Another extra waits for tomorrow. A short mobility set is still fine.")
                         : (advice.reasons.first ?? advice.type.detail))
                        .font(.subheadline)
                        .foregroundStyle(Theme.secondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                VStack(alignment: .trailing, spacing: 4) {
                    Text("LOAD · 7 DAYS").font(.caption.weight(.bold)).kerning(0.8).foregroundStyle(Theme.secondary)
                    LoadDayBars(days: ReadinessCalculator.dailyLoads(model.trainingMemory.loads, now: Date()))
                        .frame(width: 112)
                }
            }
            if checkInNext {
                checkInButton
            } else if let next {
                nextButton(next)
            }
            VStack(alignment: .leading, spacing: 8) {
                if !checkInNext {
                    checkInRow
                }
                if warmUpOffered {
                    warmUpRow
                }
                if let session {
                    stepRow(symbol: "person.3", tint: Theme.accent) {
                        Text(session.name ?? L10n.schedule().teamTraining(session.timeText())).font(.subheadline.weight(.semibold))
                    }
                }
                ForEach(planned.filter { $0.id != next?.id }) { suggestion in
                    NavigationLink(value: suggestion.start.route) {
                        stepRow(symbol: suggestion.kind.symbol, tint: suggestion.kind.tint) {
                            VStack(alignment: .leading, spacing: 1) {
                                Text(suggestion.workout?.title() ?? suggestion.kind.title()).font(.subheadline.weight(.semibold))
                                Text(L10n.schedule().minutes(suggestion.minutes)).font(.footnote).foregroundStyle(Theme.secondary)
                            }
                        } trailing: {
                            // The filled button: the next thing to do, and what was broken off.
                            if done.contains(where: { $0.isAttempt(at: suggestion) })
                                || (model.todayCheckIn != nil && suggestion.id == planned.first?.id) {
                                StartPill()
                            } else {
                                openLabel
                            }
                        }
                    }
                    .buttonStyle(.press)
                }
                ForEach(closing + rest) { item in
                    TodayDoneRow(item: item, offersStart: item.isAborted && !planned.contains(where: item.isAttempt))
                }
            }
            // The line that joins the marks of the steps, from the first to the last.
            .background(alignment: .leading) {
                Rectangle().fill(Theme.divider).frame(width: 2).padding(.vertical, 22).padding(.leading, TodayMark.size / 2 - 1)
            }
            if warmUpOffered {
                TeamWarmUpRow()
            }
            if closing.isEmpty, let target = model.loadTarget(for: advice) {
                Divider().overlay(Theme.divider)
                TargetLoadRow(target: target, outcome: model.loadOutcome(target))
            }
            Divider().overlay(Theme.divider)
            WeekDaysRow(days: week.days, today: Date())
            if !week.goals.isEmpty {
                WeekGoalRows(goals: week.goals)
            }
            NavigationLink(value: Route.week) {
                HStack {
                    Label("Week plan", systemImage: "calendar").font(.footnote.weight(.semibold))
                    Spacer()
                    Image(systemName: "chevron.right").font(.footnote.weight(.semibold)).foregroundStyle(Theme.secondary)
                        .accessibilityHidden(true)
                }
                .frame(minHeight: 32)
            }
            .buttonStyle(.press)
            Text("A suggestion, not a rule: you know your body best.")
                .font(.caption)
                .foregroundStyle(Theme.secondary)
        }
    }

    private var checkInButton: some View {
        Button {
            model.showCheckIn = true
        } label: {
            Label("Morning check-in", systemImage: "checklist")
        }
        .buttonStyle(.action(.primary, wide: true))
        .accessibilityLabel(Text("Start the morning check-in"))
    }

    private func nextButton(_ suggestion: ActivitySuggestion) -> some View {
        NavigationLink(value: suggestion.start.route) {
            Label {
                Text(verbatim: "\(suggestion.workout?.title() ?? suggestion.kind.title()) · \(L10n.schedule().minutes(suggestion.minutes))")
            } icon: {
                Image(systemName: suggestion.kind.symbol)
            }
        }
        .buttonStyle(.action(.primary, wide: true))
    }

    /// An emergency or a knock to the head in the pain log, or a day marked ill ("rest today"): no training suggestion of
    /// any kind, the warm-up included.
    private var warmUpOffered: Bool { !model.painBlocksSuggestions && !model.readiness.ill }

    private var warmUpRow: some View {
        Button {
            model.showWarmUp = true
        } label: {
            stepRow(symbol: "figure.cooldown", tint: Theme.accent) {
                VStack(alignment: .leading, spacing: 1) {
                    Text("FIFA 11+ warm-up").font(.subheadline.weight(.semibold))
                    Text("\(model.warmUpsThisWeek) of \(FIFA11Plus.sessionsPerWeek) this week")
                        .font(.footnote)
                        .foregroundStyle(Theme.secondary)
                }
            } trailing: {
                openLabel
            }
        }
        .buttonStyle(.press)
    }

    private var openLabel: some View {
        Text("Open").font(.footnote.weight(.semibold)).foregroundStyle(Theme.accent)
    }

    private var checkInRow: some View {
        let checkIn = model.todayCheckIn
        return Button {
            model.showCheckIn = true
        } label: {
            stepRow(symbol: checkIn == nil ? "checklist" : "checkmark", tint: Theme.accent) {
                VStack(alignment: .leading, spacing: 1) {
                    Text("Morning check-in").font(.subheadline.weight(.semibold))
                }
            } trailing: {
                if checkIn == nil {
                    StartPill()
                } else {
                    Text("Edit").font(.footnote.weight(.semibold)).foregroundStyle(Theme.accent)
                }
            }
        }
        .buttonStyle(.press)
        .accessibilityLabel(checkIn == nil ? Text("Start the morning check-in") : Text("Edit the morning check-in"))
    }

    private func stepRow<Content: View>(symbol: String, tint: Color, @ViewBuilder content: () -> Content) -> some View {
        stepRow(symbol: symbol, tint: tint, content: content) { EmptyView() }
    }

    private func stepRow<Content: View, Trailing: View>(symbol: String, tint: Color, @ViewBuilder content: () -> Content,
                                                        @ViewBuilder trailing: () -> Trailing) -> some View {
        HStack(spacing: 12) {
            TodayMark(symbol: symbol, tint: tint, done: false)
            content()
            Spacer(minLength: 8)
            trailing()
        }
        .frame(minHeight: 44)
        .contentShape(Rectangle())
    }
}
