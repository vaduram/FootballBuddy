import AppCore
import SwiftUI

// Target load (#110), bedtime (#111), training status (#113) and the habit diary (#112).
// The numbers and sentences come from AppCore; see docs/research/DAY_PLANNING.md.

extension AppModel {
    var matchDays: [Date] {
        phoneDay.matchDays
    }

    /// `advice` is the day advice the card already shows; working it out again here doubled its cost on every Today
    /// redraw (PERFORMANCE.md).
    func loadTarget(for advice: TrainingAdvice) -> LoadTarget? {
        phoneDay.loadTarget(for: advice, readiness: readiness, load: loadTrend, memory: trainingMemory, plan: planSnapshot,
                            teamPaused: teamPaused)
    }

    func loadOutcome(_ target: LoadTarget) -> LoadOutcome? {
        TargetLoad.outcome(target, sessions: summaries, now: Date(), calendar: .current)
    }

    /// Tonight's plan; after midnight it is still the night that has just begun.
    var bedtimePlan: BedtimePlan? {
        let now = Date()
        let calendar = Calendar.current
        let night = calendar.component(.hour, from: now) < 4 ? calendar.date(byAdding: .day, value: -1, to: now) ?? now : now
        return SleepPlanner.plan(night: night, nights: sleepNights, wellness: wellness, fixtures: fixtures, today: now,
                                 calendar: calendar, context: readinessContext)
    }

    var trainingStatus: TrainingStatus {
        TrainingStatus.compute(sessions: summaries, now: Date())
    }

    var habitPatterns: [HabitPattern] {
        HabitPatterns.all(wellness: wellness, nights: sleepNights, today: Date(), calendar: .current, matches: playedMatches,
                          morningHRV: morningHRV, restingHeartRate: restingHeartRate, morningHeartRate: morningHeartRate)
    }

    var habitMornings: Int {
        let start = Calendar.current.date(byAdding: .day, value: -HabitPatterns.windowDays, to: Date()) ?? Date()
        return wellness.filter { Calendar.current.storedDay($0.day) > start && ($0.alcohol != nil || $0.lateCaffeine != nil || $0.outsideStress != nil) }.count
    }

    /// "1:30 PM" or "13:30": coffee after this would be within 9 hours of yesterday's usual bedtime (Gardiner 2023), not of
    /// tonight's plan, which moves earlier before a match.
    var caffeineCutoffText: String? {
        guard let cutoff = SleepPlanner.caffeineCutoff(nights: sleepNights, wellness: wellness, today: Date(), calendar: .current,
                                                       context: readinessContext) else { return nil }
        return ScheduleFormat.time(minutes: cutoff.hour * 60 + cutoff.minute, language: .current)
    }

    func rescheduleBedtimeReminders() {
        guard !demo else { return }
        let calendar = Calendar.current
        let items = settings.bedtimeReminder
            ? plannedBedtimeReminders(now: Date()).map { (date: $0.date, body: $0.plan.reminderBody(calendar: calendar)) }
            : []
        Reminders.scheduleBedtimes(items)
    }

    /// The bedtime reminders from `now` on, with the switch taken as on.
    func plannedBedtimeReminders(now: Date) -> [(date: Date, plan: BedtimePlan)] {
        SleepPlanner.reminderDates(SleepPlanner.plans(from: now, days: SleepPlanner.reminderNights, nights: sleepNights,
                                                      wellness: wellness, fixtures: fixtures, calendar: .current,
                                                      context: readinessContext), now: now)
    }
}

/// Inside the advice card: today's load range, one way to reach it, and how today went.
struct TargetLoadRow: View {
    let target: LoadTarget
    let outcome: LoadOutcome?

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Image(systemName: "gauge.with.dots.needle.50percent").foregroundStyle(Theme.accent)
                VStack(alignment: .leading, spacing: 2) {
                    Text(target.headline()).font(.subheadline.weight(.semibold)).monospacedDigit()
                    Text(target.hint()).font(.footnote).foregroundStyle(Theme.secondary)
                    if let intensity = target.intensityHint() {
                        Text(intensity).font(.footnote).foregroundStyle(Theme.secondary)
                    }
                }
            }
            if let outcome {
                Label(outcome.text(), systemImage: symbol(outcome))
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(outcome == .needsEffort ? Theme.secondary : Theme.text)
            }
            ForEach(target.basisLines(), id: \.self) { line in
                Text(line).font(.caption).foregroundStyle(Theme.secondary)
            }
        }
    }

    private func symbol(_ outcome: LoadOutcome) -> String {
        switch outcome {
        case .onTarget: "checkmark.circle"
        case .over: "arrow.up.circle"
        case .under: "arrow.down.circle"
        case .needsEffort: "square.and.pencil"
        }
    }
}

struct BedtimeCard: View {
    let plan: BedtimePlan
    @Environment(AppModel.self) private var model

    var body: some View {
        let usual = SleepRegularityCalculator.report(nights: model.sleepNights, profile: model.settings.sleepProfile,
                                                     today: Date(), calendar: .current).averageFallAsleep
        let lastNight = model.sleepNights.last { night in
            night.countsAsNight && night.endedAt.map { Calendar.current.isDateInToday($0) } == true
        }?.startedAt
        let lines = plan.lines(calendar: .current)
        NavigationLink(value: Route.bedtime) {
            TintedCard(fill: Theme.sleepTint, border: Theme.sleepTintBorder, spacing: 12) {
                HStack {
                    SleepCardLabel(text: String(localized: "Tonight"))
                    Spacer()
                    // The info button sits here; it cannot be inside the link.
                    Image(systemName: "chevron.right").font(.footnote.weight(.semibold)).foregroundStyle(Theme.secondary)
                        .opacity(lines.count > 1 ? 0 : 1)
                        .accessibilityHidden(true)
                }
                Text(plan.headline(calendar: .current)).font(.title2.bold()).monospacedDigit()
                if usual != nil || lastNight != nil {
                    NightTrack(bedtime: plan.bedtime, usualFallAsleep: usual, lastNight: lastNight)
                }
                Text(verbatim: plan.cardLine(calendar: .current)).font(.footnote).foregroundStyle(Theme.secondary)
            }
        }
        .buttonStyle(.press)
        .overlay(alignment: .topTrailing) {
            if lines.count > 1 {
                InfoTextButton(title: String(localized: "Tonight"), lines: lines)
                    .padding(8)
            }
        }
    }
}

struct BedtimeView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        List {
            if let plan = model.bedtimePlan {
                Section {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(plan.headline(calendar: .current)).font(.title.bold()).monospacedDigit()
                        ForEach(plan.lines(calendar: .current), id: \.self) { Text($0).font(.subheadline) }
                    }
                    .padding(.vertical, 4)
                } footer: {
                    VStack(alignment: .leading, spacing: 4) {
                        ForEach(plan.basisLines(), id: \.self) { Text($0) }
                    }
                }
            }
            Section {
                Toggle("Evening reminder", isOn: Binding(
                    get: { model.settings.bedtimeReminder },
                    set: { value in
                        model.updateWithoutReindex { $0.bedtimeReminder = value }
                        model.rescheduleBedtimeReminders()
                    }
                ))
            } footer: {
                Text("A reminder 30 minutes before this time, for the next seven evenings.")
            }
        }
        .scrollContentBackground(.hidden)
        .readableWidth()
        .background(Theme.background)
        .navigationTitle("Sleep plan")
    }
}

/// The first card on Trends: the last four weeks in one sentence.
struct TrainingStatusCard: View {
    let status: TrainingStatus
    var weeks: [WeekTotal] = []
    var usual: Double?

    var body: some View {
        Card {
            CardHeader(title: "Training status", trailing: "4 weeks")
            Text(status.headline()).font(.subheadline.weight(.semibold))
            if weeks.contains(where: { $0.total > 0 }) {
                EightWeekLoad(weeks: weeks, usual: usual)
            }
            ForEach(status.details(), id: \.self) { line in
                Text(line).font(.footnote).foregroundStyle(Theme.secondary)
            }
            Text(L10n.plan.statusNote).font(.caption).foregroundStyle(Theme.secondary)
        }
    }
}

struct HabitPatternsView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                if !model.settings.habitQuestions {
                    Text("Turn on the habit questions in Settings to add them to the morning check-in.")
                        .font(.subheadline)
                        .foregroundStyle(Theme.secondary)
                }
                ForEach(model.habitPatterns) { pattern in
                    Card {
                        HStack {
                            Image(systemName: symbol(pattern.kind)).foregroundStyle(Theme.accent).frame(width: 24)
                                .accessibilityHidden(true)
                            Text(pattern.title).font(.headline)
                            Spacer()
                            InfoTextButton(title: pattern.title, lines: [pattern.text] + pattern.lines)
                        }
                        if let bars = HabitBars(pattern) {
                            HabitBarsView(bars: bars, sentence: pattern.text)
                            if let verdict = pattern.verdict {
                                Text(verbatim: verdict).font(.footnote).foregroundStyle(Theme.secondary).accessibilityHidden(true)
                            }
                        } else {
                            Text(pattern.text).font(.subheadline).foregroundStyle(Theme.secondary)
                        }
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 24)
        }
        .readableWidth()
        .background(Theme.background)
        .navigationTitle("Habits in your data")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                InfoTextButton(title: String(localized: "Habits in your data"),
                               lines: [L10n.plan.habitNote, L10n.readiness(.current).habitExcluded])
            }
        }
    }

    private func symbol(_ kind: HabitPattern.Kind) -> String {
        switch kind {
        case .alcohol: "wineglass"
        case .lateCaffeine: "cup.and.saucer"
        case .outsideStress: "briefcase"
        }
    }
}

/// The optional questions at the end of the morning check-in; each can stay unanswered.
struct HabitQuestions: View {
    @Binding var alcohol: AlcoholAmount?
    @Binding var lateCaffeine: Bool?
    @Binding var outsideStress: Int?
    /// The latest time for coffee before the usual bedtime, e.g. "1:30 pm".
    var caffeineCutoff: String? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Habits (optional)").font(.title3.bold())
                Text("Stays on your iPhone and in your own backups, never sent anywhere.")
                    .font(.footnote)
                    .foregroundStyle(Theme.secondary)
            }
            question("Alcohol yesterday", options: [
                (String(localized: "No alcohol"), AlcoholAmount.zero),
                (String(localized: "1–2 drinks"), .oneOrTwo),
                (String(localized: "3 or more"), .threeOrMore),
            ], selection: $alcohol)
            VStack(alignment: .leading, spacing: 8) {
                question(caffeineQuestion, options: [
                    (String(localized: "No"), false),
                    (String(localized: "Yes"), true),
                ], selection: $lateCaffeine)
                Text("Coffee, energy drink or cola").font(.caption).foregroundStyle(Theme.secondary)
            }
            VStack(alignment: .leading, spacing: 8) {
                question("Stress outside football", options: (1...5).map { ("\($0)", $0) }, selection: $outsideStress)
                HStack {
                    Text("Very stressed")
                    Spacer()
                    Text("Relaxed")
                }
                .font(.caption)
                .foregroundStyle(Theme.secondary)
            }
        }
    }

    private var caffeineQuestion: LocalizedStringKey {
        if let caffeineCutoff { return "Caffeine after \(caffeineCutoff) yesterday" }
        return "Caffeine after 2 pm yesterday"
    }

    private func question<Value: Hashable>(_ title: LocalizedStringKey, options: [(String, Value)],
                                           selection: Binding<Value?>) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title).font(.headline)
            HStack(spacing: 6) {
                ForEach(options.indices, id: \.self) { index in
                    let value = options[index].1
                    let selected = selection.wrappedValue == value
                    Button {
                        selection.wrappedValue = selected ? nil : value
                    } label: {
                        Text(options[index].0)
                            .font(.subheadline.weight(.semibold))
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                            .frame(maxWidth: .infinity, minHeight: 44)
                            .background(selected ? Theme.accentFill : Theme.surface, in: RoundedRectangle(cornerRadius: Corner.chip))
                            .foregroundStyle(selected ? Theme.onAccent : Theme.text)
                    }
                    .buttonStyle(.press)
                    .accessibilityAddTraits(selected ? .isSelected : [])
                }
            }
        }
    }
}
