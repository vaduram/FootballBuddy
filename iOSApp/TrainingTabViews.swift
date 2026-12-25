import AppCore
import SwiftUI

/// The Training tab: this week, one button that offers what to start, the tests, and the plan and the whole library.
struct TrainingTabView: View {
    @Environment(AppModel.self) private var model
    /// What the player picked in the start sheet; it opens once the sheet has gone.
    @State private var picked: StartChoice?

    var body: some View {
        @Bindable var model = model
        NavigationStack(path: $model.trainingPath) {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    TrainingWeekCard()
                    StartTrainingButton()
                    TrendsLink(route: .myRuns, symbol: "figure.run", title: LocalizedStringKey(MyRunStrings.current.run),
                               subtitle: runSubtitle)
                    SectionLabel(text: "Tests")
                    TrendsLink(route: .fitnessTests, symbol: "stopwatch", title: "Fitness test", subtitle: fitnessTestSubtitle, spark: fitnessSeries, sparkTint: Theme.heart)
                    CameraTestsCard()
                    SectionLabel(text: "Plan and library")
                    HomeStrengthLink()
                    TrendsLink(route: .addTraining, symbol: "square.grid.2x2", title: "All trainings",
                               subtitle: WorkoutFormat.summary(model.workoutPlanner))
                    TrendsLink(route: .schedule, symbol: "person.3", title: "Team training",
                               subtitle: model.settings.schedule.sessions.isEmpty ? String(localized: "Not set") : ScheduleText.summary(model.settings.schedule))
                    TrendsLink(route: .plans, symbol: "chart.line.uptrend.xyaxis", title: "Training plan", subtitle: planSubtitle)
                    TrendsLink(route: .exerciseTechnique, symbol: "figure.strengthtraining.traditional",
                               title: LocalizedStringKey(L10n.exerciseAnimation.title), subtitle: nil)
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 24)
                // The cards read the clock themselves; a new day gives them new identities, as on Today.
                .id(model.shownDay)
            }
            .background(Theme.background)
            .navigationTitle("Training")
            .navigationDestination(for: Route.self) { RouteView(route: $0) }
            .sheet(isPresented: $model.showTrainingStart, onDismiss: openPicked) {
                StartTrainingSheet { picked = $0 }
            }
        }
        .zoomStack()
    }

    private func openPicked() {
        guard let choice = picked else { return }
        picked = nil
        switch choice {
        case .warmUp: model.showWarmUp = true
        case .running: model.trainingPath = [.trainingGoals(.running)]
        case .gym: model.trainingPath = [.gym]
        case .mobility: model.trainingPath = [.mobilityAreas]
        case .all: model.trainingPath = [.addTraining]
        }
    }

    /// The 30-15 IFT speeds of the recorded tests, oldest first; other test kinds have no common number.
    private var fitnessSeries: [Double] {
        Array(model.summaries.compactMap { $0.fitnessTest?.viftKmh }.prefix(8).reversed())
    }

    private var fitnessTestSubtitle: String {
        let s = L10n.fitness
        guard let latest = model.summaries.first(where: { $0.fitnessTest != nil }), let outcome = latest.fitnessTest else {
            return s.submaxSubtitle
        }
        if let vift = outcome.viftKmh { return Fmt.day(latest.startDate) + " · " + s.vift(FitnessStrings.kmh(vift)) }
        guard let score = outcome.score() else { return Fmt.day(latest.startDate) }
        return Fmt.day(latest.startDate) + " · " + s.heartRateAt(FitnessStrings.kmh(SubmaxScore.referenceKmh))
            + " \(Int(score.heartRate.rounded())) \(L10n.insights.bpm)"
    }

    private var runSubtitle: String {
        let s = MyRunStrings.current
        let names = model.settings.myRuns.recent.prefix(2).map { MyRunFormat.name($0) }
        return names.isEmpty ? s.cardSubtitle : names.joined(separator: " · ")
    }

    private var planSubtitle: String {
        guard let snapshot = model.planSnapshot else { return String(localized: "Not set") }
        return snapshot.title + " · " + (snapshot.isFinished ? L10n.plans().finished : snapshot.weekText())
    }
}

/// This week on Training: what today allows, today's team training and the next suggestion. Opens the week plan.
struct TrainingWeekCard: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        let planner = model.workoutPlanner
        let today = model.weekPlan.first
        let closing = model.closingToday
        Card {
            NavigationLink(value: Route.week) {
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Text("This week").font(.headline)
                        Spacer()
                        Image(systemName: "chevron.right").font(.footnote.weight(.semibold)).foregroundStyle(Theme.secondary)
                            .accessibilityHidden(true)
                    }
                    WeekStrip(days: model.weekPlan)
                    Text(verbatim: WorkoutFormat.headline(planner, calendar: .current))
                        .font(.subheadline.weight(.semibold))
                    // "A hard session fits today" would contradict a finished day; a reason against it still shows.
                    if closing.isEmpty || planner.hardBlockToday != nil, let summary = WorkoutFormat.summary(planner) {
                        Text(verbatim: summary).font(.footnote).foregroundStyle(Theme.secondary)
                    }
                    if let session = today?.teamSessions.first {
                        Label(session.name ?? L10n.schedule().teamTraining(session.timeText()), systemImage: "person.3")
                            .font(.subheadline.weight(.semibold))
                    }
                    if let suggestion = TodayTraining.planned(today?.suggestions ?? [], done: model.todayDone, log: model.activityLog).first {
                        Label("\(suggestion.workout?.title() ?? suggestion.kind.title()) · \(L10n.schedule().minutes(suggestion.minutes))",
                              systemImage: suggestion.kind.symbol)
                            .font(.subheadline.weight(.semibold))
                    }
                }
            }
            .buttonStyle(.press)
            ForEach(closing) { item in
                TodayDoneRow(item: item)
            }
        }
    }
}

/// The one way to start something on Training; the choices open in a sheet.
private struct StartTrainingButton: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        Button {
            model.showTrainingStart = true
        } label: {
            HStack(spacing: 14) {
                Image(systemName: "play.fill").font(.title3).accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Start training").font(.headline)
                    Text(verbatim: StartChoice.offered.map(\.title).joined(separator: " · "))
                        .font(.footnote.weight(.semibold))
                        .multilineTextAlignment(.leading)
                }
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 12)
            .frame(maxWidth: .infinity, minHeight: 64, alignment: .leading)
            .background(Theme.accentFill, in: RoundedRectangle(cornerRadius: Corner.row, style: .continuous))
            .foregroundStyle(Theme.onAccent)
        }
        .buttonStyle(.press)
    }
}

enum StartChoice: Hashable, Identifiable {
    case warmUp, running, gym, mobility, all

    var id: Self { self }

    /// The four the sheet shows as tiles; "all" is the row under them.
    static let offered: [StartChoice] = [.warmUp, .running, .gym, .mobility]

    var title: String {
        switch self {
        case .warmUp: String(localized: "FIFA 11+ warm-up")
        case .running: WorkoutActivity.running.title()
        case .gym: WorkoutActivity.gym.title()
        case .mobility: WorkoutActivity.mobility.title()
        case .all: String(localized: "All trainings")
        }
    }

    var symbol: String {
        switch self {
        case .warmUp: "figure.cooldown"
        case .running: WorkoutActivity.running.symbol
        case .gym: WorkoutActivity.gym.symbol
        case .mobility: WorkoutActivity.mobility.symbol
        case .all: "square.grid.2x2"
        }
    }

    var tint: Color {
        switch self {
        case .warmUp: Theme.accent
        case .running: Theme.heart
        case .gym: Theme.seriesB
        case .mobility: Theme.sleepDeep
        case .all: Theme.secondary
        }
    }
}

/// "Start training": the four kinds as tiles and the whole library under them.
struct StartTrainingSheet: View {
    let pick: (StartChoice) -> Void
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    TileGrid(items: shown) { tile($0) }
                    Button {
                        choose(.all)
                    } label: {
                        LinkRowLabel(symbol: StartChoice.all.symbol, title: "All trainings", subtitle: WorkoutFormat.summary(model.workoutPlanner))
                    }
                    .buttonStyle(.press)
                }
                .padding(20)
            }
            .background(Theme.background)
            .navigationTitle("Start training")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                }
            }
        }
        .presentationDetents([.medium, .large])
    }

    /// As on Today: no warm-up on a day marked ill or after a pain-log emergency or head knock.
    private var shown: [StartChoice] {
        StartChoice.offered.filter { $0 != .warmUp || (!model.painBlocksSuggestions && !model.readiness.ill) }
    }

    private func choose(_ choice: StartChoice) {
        pick(choice)
        dismiss()
    }

    private func tile(_ choice: StartChoice) -> some View {
        Button {
            choose(choice)
        } label: {
            VStack(alignment: .leading, spacing: 14) {
                Image(systemName: choice.symbol)
                    .font(.title2)
                    .foregroundStyle(choice.tint)
                    .frame(width: 48, height: 48)
                    .background(choice.tint.opacity(0.18), in: Circle())
                    .accessibilityHidden(true)
                Text(verbatim: choice.title)
                    .font(.headline)
                    .multilineTextAlignment(.leading)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(16)
            .frame(maxWidth: .infinity, minHeight: 124, maxHeight: .infinity, alignment: .topLeading)
            .background(Theme.surface, in: RoundedRectangle(cornerRadius: Corner.row, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: Corner.row, style: .continuous).strokeBorder(choice.tint.opacity(0.4))
            }
        }
        .buttonStyle(.press)
    }
}
