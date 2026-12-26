import AppCore
import SwiftUI

// "Your week": Monday to Sunday from AppCore's WeeklyReview, each number in the wording of the screen it
// comes from, with links to those screens for the explanations. The pain log is not part of it.

extension AppModel {
    var weeklyReview: WeeklyReview {
        WeeklyReview.build(WeeklyReviewInput(
            now: Date(), sessions: summaries, extras: activityLog, calibration: loadCalibration, readiness: readinessInput,
            fixtures: fixtures, manualNextMatch: MatchSchedule.manualMatch(settings.nextMatchDate, fixtures: fixtures, now: Date()), schedule: settings.schedule,
            warmUps: warmUps, plan: settings.trainingPlan.map { anchoredPlan($0) }, ambition: settings.ambition,
            runs: guidedRuns.runs
        ))
    }

    var weeklyReviewTeaser: String {
        WeeklyReview.teaser(sessions: summaries, extras: activityLog, calibration: loadCalibration, now: Date())
    }

    /// The coming Sunday's reminder.
    var nextWeeklyReviewDate: Date? {
        WeeklyReviewReminder.dates(now: Date(), chosen: settings.weeklyReviewMinutes, schedule: settings.schedule,
                                   fixtures: fixtures, plan: settings.trainingPlan).first
    }

    /// `ask` when the player turned the reminder on: then iOS may show its permission prompt.
    func rescheduleWeeklyReview(ask: Bool = false) {
        guard !demo else { return }
        let dates = settings.weeklyReviewReminder
            ? WeeklyReviewReminder.dates(now: Date(), chosen: settings.weeklyReviewMinutes, schedule: settings.schedule,
                                         fixtures: fixtures, plan: settings.trainingPlan)
            : []
        Reminders.scheduleWeeklyReview(at: dates, ask: ask)
    }

    func setWeeklyReviewMinutes(_ minutes: Int?) {
        updateWithoutReindex { $0.weeklyReviewMinutes = minutes }
        rescheduleWeeklyReview()
    }
}

struct WeekReviewView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var addingSession: AddSessionPrefill?

    var body: some View {
        let review = model.weeklyReview
        let w = L10n.weekReview
        ScrollViewReader { proxy in
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text(verbatim: Self.range(review.week))
                    .font(.subheadline)
                    .foregroundStyle(Theme.secondary)
                if let goal = model.currentSeasonGoal {
                    Text(verbatim: ReturnStrings.current.reviewGoal(goal))
                        .font(.footnote)
                        .foregroundStyle(Theme.secondary)
                }
                Card { WeekDaysRow(days: review.days) }
                if !review.highlights.isEmpty {
                    highlights(review)
                }
                AdaptiveColumns {
                    loadCard(review)
                    sessionsCard(review)
                    unrecordedCard(review)
                    if review.plan != nil {
                        planCard(review)
                    }
                } trailing: {
                    recoveryCard(review)
                    if let text = review.fitnessText() {
                        fitnessCard(text)
                    }
                    nextWeekCard(review)
                    WhenWherePlanCard()
                        .id("plan")
                }
                Text(verbatim: w.note)
                    .font(.footnote)
                    .foregroundStyle(Theme.secondary)
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 24)
        }
        .background(Theme.background)
        .navigationTitle(w.title)
        .sheet(item: $addingSession) { AddSessionSheet(prefill: $0) }
        .onAppear { model.reminderOpened(.weeklyReview) }
        // The `weekplan` demo screen: scroll to the plan once.
        .task {
            guard model.scrollToPlan else { return }
            model.scrollToPlan = false
            try? await Task.sleep(for: .milliseconds(400))
            withAnimation { proxy.scrollTo("plan", anchor: .top) }
        }
        }
    }

    /// "Did you train without the watch?": a session with no recording is missing from the weekly load (decision C8).
    private func unrecordedCard(_ review: WeeklyReview) -> some View {
        let s = L10n.srpe
        let days = review.missingSessions.map { $0.day.formatted(.dateTime.weekday(.abbreviated)) }.joined(separator: ", ")
        return Card {
            Text(verbatim: s.unrecordedTitle).font(.headline)
            Text(verbatim: s.unrecordedBody).font(.subheadline).foregroundStyle(Theme.secondary)
            if !days.isEmpty {
                Text(verbatim: s.unrecordedPlanned(days)).font(.footnote.weight(.semibold))
            }
            Button {
                let first = review.missingSessions.first
                addingSession = AddSessionPrefill(
                    start: first.map { $0.start ?? $0.day.addingTimeInterval(18 * 3600) } ?? Date().addingTimeInterval(-3600),
                    minutes: first?.minutes ?? TeamSession.defaultDuration)
            } label: {
                Label { Text(verbatim: s.addSession) } icon: { Image(systemName: "plus.circle") }
            }
        }
    }

    static func range(_ week: DateInterval) -> String {
        let last = week.end.addingTimeInterval(-1)
        return week.start.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated)) + " – "
            + last.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated))
    }

    // MARK: Highlights

    private func highlights(_ review: WeeklyReview) -> some View {
        Card {
            Text(verbatim: L10n.weekReview.sectionHighlights).font(.headline)
            ForEach(Array(review.highlights.enumerated()), id: \.offset) { _, highlight in
                Label {
                    Text(verbatim: highlight.text()).font(.subheadline.weight(.semibold))
                } icon: {
                    Image(systemName: "star.fill").foregroundStyle(Theme.accent)
                }
            }
        }
    }

    // MARK: Load

    private func loadCard(_ review: WeeklyReview) -> some View {
        let trend = review.load
        return Card {
            ReviewHeader(title: L10n.weekReview.sectionLoad, info: MetricGuide.load) {
                Text("effort × minutes").font(.footnote).foregroundStyle(Theme.secondary)
            }
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text("\(Int(trend.lastSevenDays.rounded()))").scaledFont(size: 32, weight: .bold).monospacedDigit()
                if let usual = trend.usual {
                    Text("usually \(Int(usual.rounded()))").font(.subheadline).foregroundStyle(Theme.secondary)
                }
            }
            .accessibilityElement(children: .combine)
            Text(trend.comparisonSentence).font(.footnote).foregroundStyle(Theme.secondary)
            if trend.includesEstimate {
                Text(verbatim: L10n.insights.ldIncludesEstimate).font(.footnote).foregroundStyle(Theme.secondary)
            }
            if trend.lateRated > 0 {
                Text(verbatim: L10n.srpe.lateCount(trend.lateRated)).font(.footnote).foregroundStyle(Theme.secondary)
            }
            Divider().overlay(Theme.divider)
            HStack(spacing: 0) {
                Text(verbatim: review.hardDaysLine()).font(.subheadline.weight(.semibold))
                MetricInfoButton(explanation: MetricGuide.hardDays(limits: model.trainingMemory.limits))
                    .padding(.vertical, -12)
                Spacer(minLength: 0)
            }
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 0) {
                    Text(verbatim: L10n.weekReview.fatigueTitle).font(.subheadline.weight(.semibold))
                    MetricInfoButton(explanation: MetricGuide.freshness)
                        .padding(.vertical, -12)
                    Spacer(minLength: 0)
                }
                Text(verbatim: review.fatigueLine()).font(.footnote)
            }
            Text(L10n.load.ledgerNote).font(.caption).foregroundStyle(Theme.secondary)
        }
    }

    // MARK: Matches and trainings

    /// Running distance beside the matches' and trainings' (docs/RUN_LOG.md).
    private func runTile(_ totals: WeeklyReview.Totals) -> some View {
        ReviewTile(label: String(localized: "Run"), value: Fmt.km(totals.runMeters), unit: "km", spoken: Spoken.km(totals.runMeters))
    }

    private func sessionsCard(_ review: WeeklyReview) -> some View {
        let w = L10n.weekReview
        let t = review.totals
        return Card {
            Text(verbatim: w.sectionSessions).font(.headline)
            if review.sessions.isEmpty {
                Text(verbatim: w.noSessions).font(.subheadline).foregroundStyle(Theme.secondary)
                if t.runMeters > 0 { runTile(t) }
            } else {
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: typeSize.isAccessibilitySize ? 1 : 2),
                          spacing: 10) {
                    ReviewTile(label: w.matches, value: "\(t.matches)")
                    ReviewTile(label: w.trainings, value: "\(t.trainings)")
                    ReviewTile(label: w.minutes, value: "\(Int(t.minutes.rounded()))", unit: String(localized: "min"))
                    ReviewTile(label: w.distance, value: Fmt.km(t.meters), unit: "km", spoken: Spoken.km(t.meters))
                    ReviewTile(label: w.sprints, value: "\(t.sprints)")
                    ReviewTile(label: w.topSpeed, value: t.topSpeed.map(Fmt.kmh) ?? "--", unit: "km/h",
                               spoken: t.topSpeed.map { Spoken.kmh($0) })
                    ReviewTile(label: w.accelerations, value: t.accelerations.map { "\($0)" } ?? "--")
                    if t.runMeters > 0 { runTile(t) }
                }
                ForEach(review.sessions) { session in
                    NavigationLink(value: Route.summary(session.id)) {
                        VStack(alignment: .leading, spacing: 2) {
                        HStack(spacing: 8) {
                            Text(session.startDate.formatted(.dateTime.weekday(.abbreviated)))
                                .font(.footnote.weight(.semibold))
                                .foregroundStyle(Theme.secondary)
                                .fixedSize()
                                .frame(minWidth: 36, alignment: .leading)
                            KindChip(kind: session.kind)
                            Text(verbatim: session.name).font(.subheadline).lineLimit(1)
                            Spacer(minLength: 4)
                            Text("\(Int((session.activeSeconds / 60).rounded())) min")
                                .font(.footnote)
                                .foregroundStyle(Theme.secondary)
                                .monospacedDigit()
                            Image(systemName: "chevron.right").font(.caption.weight(.semibold)).foregroundStyle(Theme.secondary).accessibilityHidden(true)
                        }
                        .frame(minHeight: 32)
                        let notes = Self.rowNotes(session, hardDayOutside: model.settings.isHardDayOutside(session.startDate))
                        if !notes.isEmpty {
                            Text(verbatim: notes).font(.caption).foregroundStyle(Theme.secondary)
                        }
                        }
                    }
                    .buttonStyle(.press)
                }
            }
            if review.extrasDone > 0 {
                Label(w.extrasDone(review.extrasDone), systemImage: "checkmark.circle")
                    .font(.footnote)
                    .foregroundStyle(Theme.secondary)
            }
        }
    }

    /// The marks under a session in the list: "Added later", "Added by hand, no recording", the day's label.
    static func rowNotes(_ session: SessionSummary, hardDayOutside: Bool) -> String {
        let s = L10n.srpe
        var notes: [String] = []
        if session.ratedLate { notes.append(s.lateMark) }
        if session.addedByHand == true { notes.append(s.byHand) }
        if hardDayOutside { notes.append(s.hardDayOutside) }
        return notes.joined(separator: " · ")
    }

    // MARK: Readiness and sleep

    private func recoveryCard(_ review: WeeklyReview) -> some View {
        let w = L10n.weekReview
        let days = review.readinessDays
        return Card {
            Text(verbatim: w.sectionRecovery).font(.headline)
            HStack(spacing: 0) {
                Text(verbatim: w.readinessMornings).font(.subheadline.weight(.semibold))
                MetricInfoButton(explanation: MetricGuide.readiness)
                    .padding(.vertical, -12)
                Spacer(minLength: 0)
            }
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 8) { readinessPills(days) }
                VStack(alignment: .leading, spacing: 6) { readinessPills(days) }
            }
            Divider().overlay(Theme.divider)
            HStack(spacing: 0) {
                Text("Sleep").font(.subheadline.weight(.semibold))
                MetricInfoButton(explanation: MetricGuide.sleep)
                    .padding(.vertical, -12)
                Spacer(minLength: 0)
            }
            ForEach(review.sleepLines(), id: \.self) { line in
                Text(verbatim: line).font(.footnote)
            }
            NavigationLink(value: Route.recovery) {
                Label("Recovery", systemImage: "bed.double").font(.subheadline.weight(.semibold))
            }
        }
    }

    @ViewBuilder
    private func readinessPills(_ days: WeeklyReview.ReadinessDays) -> some View {
        let w = L10n.weekReview
        ReadinessPill(count: days.green, title: w.levelGreen, fill: Theme.accentFill)
        ReadinessPill(count: days.orange, title: w.levelOrange, fill: Theme.warningFill)
        ReadinessPill(count: days.red, title: w.levelRed, fill: Theme.heartFill)
        if days.unknown > 0 {
            ReadinessPill(count: days.unknown, title: w.levelUnknown, fill: Theme.raised, onFill: Theme.text)
        }
    }

    // MARK: Fitness

    private func fitnessCard(_ text: String) -> some View {
        Card {
            Text(verbatim: L10n.weekReview.sectionFitness).font(.headline)
            Text(verbatim: text).font(.subheadline)
            NavigationLink(value: Route.fitnessTests) {
                Label("Fitness test", systemImage: "stopwatch").font(.subheadline.weight(.semibold))
            }
        }
    }

    // MARK: Training plan

    private func planCard(_ review: WeeklyReview) -> some View {
        let s = L10n.plans()
        return Card {
            Text(verbatim: L10n.weekReview.sectionPlan).font(.headline)
            if let plan = review.plan {
                Text(verbatim: plan.next.title).font(.subheadline.weight(.semibold))
                if let week = plan.week {
                    ProgressView(value: Double(min(week.done, week.planned)), total: Double(max(week.planned, 1)))
                        .tint(Theme.accent)
                    Text(verbatim: s.doneOf(week.done, week.planned)).font(.footnote).foregroundStyle(Theme.secondary).monospacedDigit()
                }
                if let gate = review.gateText() {
                    Text(verbatim: gate).font(.footnote)
                }
                if plan.next.isFinished {
                    Text(verbatim: s.finished).font(.footnote).foregroundStyle(Theme.secondary)
                }
            }
            NavigationLink(value: Route.plans) {
                Label("Training plan", systemImage: "list.bullet.clipboard").font(.subheadline.weight(.semibold))
            }
        }
    }

    // MARK: Next week

    private func nextWeekCard(_ review: WeeklyReview) -> some View {
        let w = L10n.weekReview
        let days = review.nextWeek.filter { !$0.isEmpty }
        return Card {
            Text(verbatim: w.sectionNextWeek).font(.headline)
            if days.isEmpty {
                Text(verbatim: w.nextWeekEmpty).font(.subheadline).foregroundStyle(Theme.secondary)
            }
            ForEach(days) { day in
                HStack(alignment: .firstTextBaseline, spacing: 10) {
                    Text(day.day.formatted(.dateTime.weekday(.abbreviated)))
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(Theme.secondary)
                        .fixedSize()
                        .frame(minWidth: 36, alignment: .leading)
                    VStack(alignment: .leading, spacing: 4) {
                        ForEach(day.fixtures) { fixture in
                            HStack(spacing: 6) {
                                Image(systemName: "soccerball").foregroundStyle(Theme.accent)
                                Text(verbatim: fixture.label).font(.subheadline.weight(.semibold)).lineLimit(1)
                                if fixture.hasKickoffTime {
                                    Text(fixture.kickoff.formatted(date: .omitted, time: .shortened))
                                        .font(.footnote)
                                        .foregroundStyle(Theme.secondary)
                                }
                            }
                        }
                        if day.manualMatch {
                            Label(w.matchNoOpponent, systemImage: "soccerball").font(.subheadline.weight(.semibold))
                        }
                        ForEach(day.teamSessions) { session in
                            HStack(spacing: 6) {
                                Image(systemName: "person.3").foregroundStyle(Theme.secondary)
                                Text(verbatim: session.name ?? String(localized: "Team training")).font(.subheadline)
                                if let time = session.timeText() {
                                    Text(verbatim: time).font(.footnote).foregroundStyle(Theme.secondary)
                                }
                            }
                        }
                    }
                }
            }
            if let next = review.plan?.next, !next.isFinished {
                Divider().overlay(Theme.divider)
                TrailingRow(alignment: .firstTextBaseline) {
                    Text(verbatim: next.week.focus.title()).font(.subheadline.weight(.semibold))
                } trailing: {
                    Text(verbatim: next.weekText()).font(.footnote.weight(.semibold)).foregroundStyle(Theme.accent)
                }
                // On Monday and later the week after the reviewed one is already running.
                let running = review.week.end <= Date() ? model.weekGoal : nil
                PlanTargetRows(target: running ?? next.week.target,
                               goals: running == nil ? nil : model.weekProgress(model.weekPlan).goals)
            }
            NavigationLink(value: Route.week) {
                Label(w.openWeekPlan, systemImage: "calendar").font(.subheadline.weight(.semibold))
            }
        }
    }
}

private struct ReviewHeader<Trailing: View>: View {
    let title: String
    var info: MetricExplanation?
    @ViewBuilder let trailing: Trailing

    var body: some View {
        HStack(alignment: .center) {
            Text(verbatim: title).font(.headline)
            if let info {
                MetricInfoButton(explanation: info)
                    .padding(.vertical, -10)
            }
            Spacer()
            trailing
        }
    }
}

private struct ReviewTile: View {
    let label: String
    let value: String
    var unit: String?
    /// The value with its unit as VoiceOver says it.
    var spoken: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(verbatim: label).font(.footnote).foregroundStyle(Theme.secondary)
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text(verbatim: value).font(.title2.bold()).monospacedDigit()
                if let unit {
                    Text(verbatim: unit).font(.footnote.weight(.semibold)).foregroundStyle(Theme.secondary)
                }
            }
            .lineLimit(1)
            .minimumScaleFactor(0.6)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.raised, in: RoundedRectangle(cornerRadius: Corner.button, style: .continuous))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: label))
        .accessibilityValue(Text(verbatim: spoken ?? [value, unit].compactMap { $0 }.joined(separator: " ")))
    }
}

private struct ReadinessPill: View {
    let count: Int
    let title: String
    let fill: Color
    var onFill = Theme.onAccent

    var body: some View {
        HStack(spacing: 6) {
            Text(verbatim: "\(count)")
                .font(.subheadline.weight(.bold))
                .monospacedDigit()
                .frame(minWidth: 24, minHeight: 24)
                .background(fill, in: Circle())
                .foregroundStyle(onFill)
            Text(verbatim: title).font(.footnote)
        }
    }
}

/// On Today on Sunday and Monday: the week at a glance, a tap away from the review.
struct WeekReviewCard: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        if WeeklyReview.showsOnToday(Date()) {
            NavigationLink(value: Route.weekReview) {
                Card {
                    HStack {
                        Label(L10n.weekReview.title, systemImage: "calendar.badge.checkmark").font(.headline)
                        Spacer()
                        Image(systemName: "chevron.right").font(.footnote.weight(.semibold)).foregroundStyle(Theme.secondary).accessibilityHidden(true)
                    }
                    Text(verbatim: model.weeklyReviewTeaser).font(.footnote).foregroundStyle(Theme.secondary)
                }
            }
            .buttonStyle(.press)
        }
    }
}

/// Settings → Reminders: the Sunday reminder, on by default, at a time the player can change.
struct WeeklyReviewReminderRows: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        let w = L10n.weekReview
        Toggle(w.reminderToggle, isOn: Binding(
            get: { model.settings.weeklyReviewReminder },
            set: { value in
                model.updateWithoutReindex { $0.weeklyReviewReminder = value }
                model.rescheduleWeeklyReview(ask: value)
            }
        ))
        if model.settings.weeklyReviewReminder {
            DatePicker("Time", selection: Binding(
                get: { model.nextWeeklyReviewDate ?? Date() },
                set: { date in
                    let c = Calendar.current.dateComponents([.hour, .minute], from: date)
                    model.setWeeklyReviewMinutes((c.hour ?? 19) * 60 + (c.minute ?? 0))
                }
            ), displayedComponents: .hourAndMinute)
            if model.settings.weeklyReviewMinutes == nil {
                if let next = model.nextWeeklyReviewDate {
                    let c = Calendar.current.dateComponents([.hour, .minute], from: next)
                    Text(verbatim: w.reminderFollows(ScheduleFormat.time(minutes: (c.hour ?? 19) * 60 + (c.minute ?? 0), language: .current)))
                        .font(.footnote)
                        .foregroundStyle(Theme.secondary)
                }
            } else {
                Button(w.reminderAutomatic) { model.setWeeklyReviewMinutes(nil) }
            }
        }
    }
}
