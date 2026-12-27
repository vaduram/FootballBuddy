import AppCore
import SwiftUI

/// The Training tab: this week, then tiles with what to train, what to test yourself with, and the plan.
struct TrainingTabView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        @Bindable var model = model
        NavigationStack(path: $model.trainingPath) {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    TrainingWeekCard()
                    TileGrid(items: trainTiles) { TrainingTile(item: $0) }
                    SectionLabel(text: "Tests")
                    testRow
                    SectionLabel(text: "Plan and library")
                    TileGrid(items: planTiles) { TrainingTile(item: $0) }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 24)
                // The cards read the clock themselves; a new day gives them new identities, as on Today.
                .id(model.shownDay)
            }
            .background(Theme.background)
            .navigationTitle("Training")
            .navigationDestination(for: Route.self) { RouteView(route: $0) }
        }
        .zoomStack()
        // The body takes a moment to load; from here it is ready before an exercise opens.
        .task { await FigureStore.shared.load() }
    }

    private var trainTiles: [TrainingTileItem] {
        let home = model.settings.homeStrength.isOn ? Route.homeStrength : .homeStrengthSetup
        let warmUp = TrainingTileItem(title: String(localized: "FIFA 11+ warm-up"), symbol: "figure.cooldown", route: nil,
                                      fill: Theme.accentFill, ink: Theme.onAccent)
        let rest = [
            activityTile(WorkoutActivity.running.title(), WorkoutActivity.running.symbol, .trainingGoals(.running), .run),
            activityTile(String(localized: "Gym"), WorkoutActivity.gym.symbol, .gym, .gym),
            activityTile(HomeStrengthStrings.current.title, "figure.strengthtraining.functional", home, .gym),
            activityTile(WorkoutActivity.mobility.title(), WorkoutActivity.mobility.symbol, .mobilityAreas, .stretching),
            TrainingTileItem(title: String(localized: "All trainings"), symbol: "square.grid.2x2", route: .addTraining),
        ]
        // As on Today: no warm-up on a day marked ill or after a pain-log emergency or head knock.
        return model.painBlocksSuggestions || model.readiness.ill ? rest : [warmUp] + rest
    }

    private func activityTile(_ title: String, _ symbol: String, _ route: Route, _ color: ActivityColor) -> TrainingTileItem {
        TrainingTileItem(title: title, symbol: symbol, route: route, fill: Theme.activity(color), ink: Theme.onActivity)
    }

    private var planTiles: [TrainingTileItem] {
        [
            TrainingTileItem(title: MyRunStrings.current.myRuns, symbol: "figure.run.circle", route: .myRuns, tint: Theme.activity(.run)),
            TrainingTileItem(title: String(localized: "Team training"), symbol: "person.3", route: .schedule,
                             tint: Theme.activity(.training)),
            TrainingTileItem(title: String(localized: "Training plan"), symbol: "chart.line.uptrend.xyaxis", route: .plans),
            TrainingTileItem(title: L10n.exerciseAnimation.title, symbol: "figure.strengthtraining.traditional",
                             route: .exerciseTechnique),
        ]
    }

    /// The three tests stand side by side on the pitch's dark; their results so far are drawn as a line.
    private var testRow: some View {
        let s = L10n.video
        let jumps = model.videoTests.jumps.sorted { $0.date < $1.date }.compactMap(\.bestHeightCm)
        let sprints = model.videoTests.sprints.sorted { $0.date < $1.date }.compactMap { $0.result?.time30 }
        let items = [
            testTile(String(localized: "Fitness test"), "stopwatch", .fitnessTests, fitnessSeries),
            testTile(s.jumpTitle, "figure.jumprope", .jumpTest, Array(jumps.suffix(8))),
            // Up means faster.
            testTile(s.sprintTitle, "figure.run", .sprintTest, sprints.suffix(8).map { -$0 }),
        ]
        return AdaptiveStack(horizontalAlignment: .leading, verticalAlignment: .top, spacing: 10) {
            ForEach(items) { TrainingTile(item: $0) }
        }
        .fixedSize(horizontal: false, vertical: true)
    }

    private func testTile(_ title: String, _ symbol: String, _ route: Route, _ series: [Double]) -> TrainingTileItem {
        TrainingTileItem(title: title, symbol: symbol, route: route, fill: Theme.pitch, ink: Theme.onPitch, spark: series)
    }

    /// The 30-15 IFT speeds of the recorded tests, oldest first; other test kinds have no common number.
    private var fitnessSeries: [Double] {
        Array(model.summaries.compactMap { $0.fitnessTest?.viftKmh }.prefix(8).reversed())
    }
}

/// This week on Training: the strip of days, the circles of the planned extras and what today allows. Opens the week plan.
struct TrainingWeekCard: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        let planner = model.workoutPlanner
        let week = model.weekProgress(model.weekPlan)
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
                    WeekDaysRow(days: week.days, today: Date())
                    if !week.goals.isEmpty {
                        WeekGoalRows(goals: week.goals)
                    }
                    Text(verbatim: WorkoutFormat.headline(planner, calendar: .current))
                        .font(.subheadline.weight(.semibold))
                    // "A hard session fits today" would contradict a finished day; a reason against it still shows.
                    if closing.isEmpty || planner.hardBlockToday != nil, let summary = WorkoutFormat.summary(planner) {
                        Text(verbatim: summary).font(.footnote).foregroundStyle(Theme.secondary)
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

/// One tile of the Training tab; no route means the warm-up, which opens over the tab.
private struct TrainingTileItem: Identifiable {
    let title: String
    let symbol: String
    let route: Route?
    var fill: Color = Theme.surface
    var ink: Color = Theme.text
    /// The symbol's colour on a plain tile; a filled tile draws it in `ink`.
    var tint: Color?
    var spark: [Double] = []

    var id: String { title }
}

private struct TrainingTile: View {
    let item: TrainingTileItem
    @Environment(AppModel.self) private var model

    var body: some View {
        if let route = item.route {
            NavigationLink(value: route) { face.zoomSource(route) }
                .buttonStyle(.press)
        } else {
            Button {
                model.showWarmUp = true
            } label: {
                face
            }
            .buttonStyle(.press)
        }
    }

    private var face: some View {
        // One line for each word, so that a long single word shrinks instead of breaking in the middle.
        let words = item.title.split(separator: " ").count
        return VStack(alignment: .leading, spacing: 8) {
            Image(systemName: item.symbol)
                .font(.title)
                .foregroundStyle(item.tint ?? item.ink)
                .accessibilityHidden(true)
            Spacer(minLength: 0)
            if item.spark.count >= 2 {
                Sparkline(values: item.spark, tint: Theme.heat).frame(height: 22)
            }
            Text(verbatim: item.title)
                .font(.subheadline.weight(.bold))
                .multilineTextAlignment(.leading)
                .lineLimit(min(words, 3))
                .minimumScaleFactor(0.6)
        }
        .padding(12)
        .frame(maxWidth: .infinity, minHeight: 100, maxHeight: .infinity, alignment: .topLeading)
        .foregroundStyle(item.ink)
        .background(item.fill, in: RoundedRectangle(cornerRadius: Corner.row, style: .continuous))
        .contentShape(RoundedRectangle(cornerRadius: Corner.row, style: .continuous))
    }
}
