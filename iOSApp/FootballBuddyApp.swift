import AppCore
import SwiftUI
import UniformTypeIdentifiers
import UserNotifications

@main
struct FootballBuddyApp: App {
    @UIApplicationDelegateAdaptor private var delegate: AppDelegate

    init() {
        ClockStyle.followsDevice = true
        UNUserNotificationCenter.current().delegate = NotificationRouter.shared
        Reminders.registerCategories()
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(delegate.model)
                .tint(Theme.accent)
                .toggleStyle(SwitchStyle())
        }
        .backgroundTask(.appRefresh(BackgroundRefresh.identifier)) {
            await AppModel.refreshInBackground()
        }
    }
}

struct RootView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        @Bindable var model = model
        VStack(spacing: 0) {
            StorageNotices()
            content
        }
            .modifier(DonePill())
            .sheet(item: $model.pendingRestore) { RestoreSheet(pending: $0) }
            .sheet(item: $model.editingPitch) { PitchMapEditor(target: $0) }
            .sheet(item: $model.diaryEntry) { target in
                if target.quick { AfterMatchSheet(id: target.id) } else { MatchDiarySheet(id: target.id) }
            }
            .sheet(item: $model.shareCard) { ShareCardSheet(target: $0) }
            .sheet(isPresented: $model.showCardEditor) { PlayerCardEditor() }
            .fullScreenCover(isPresented: $model.showTour) { TourView() }
            .sheet(item: $model.painSheet) { PainFlowSheet(start: $0) }
            .sheet(item: $model.guidedEffort) { GuidedEffortSheet(target: $0) }
            // Opened from Today and from Recovery on the Form tab.
            .sheet(item: $model.shownExplanation) { explanation in
                NavigationStack {
                    MetricInfoView(explanation: explanation)
                        .toolbar {
                            ToolbarItem(placement: .confirmationAction) {
                                Button("Done") { model.shownExplanation = nil }
                            }
                        }
                }
            }
            // Started from Today, from Training's start sheet or from a reminder.
            .sheet(isPresented: $model.showWarmUp) { WarmUpView() }
            .alert("Backup", isPresented: Binding(
                get: { model.backupMessage != nil }, set: { if !$0 { model.backupMessage = nil } }
            )) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(model.backupMessage ?? "")
            }
            // Errors from the watch transfer or a save can happen on any tab.
            .alert("Football Buddy", isPresented: Binding(
                get: { model.errorMessage != nil }, set: { if !$0 { model.errorMessage = nil } }
            )) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(model.errorMessage ?? "")
            }
            .onAppear {
                NotificationRouter.shared.onOpen = { [weak model] identifier in model?.openNotification(identifier) }
            }
            // The background reindex goes while the app is in front, the onboarding included (docs/PERFORMANCE.md, T1).
            .onChange(of: scenePhase, initial: true) { _, phase in
                // Already when the app switcher opens: a swipe away from there may end the app without going to the background.
                if phase != .active { model.finishPendingDelete() }
                if phase == .active {
                    model.cameToFront()
                    model.resumeReindex()
                } else if phase == .background {
                    model.pauseReindex()
                    if !model.demo { BackgroundRefresh.schedule() }
                }
            }
            // A .footballbuddy file opened from Files, Mail or AirDrop.
            .onOpenURL { url in
                if model.openDeepLink(url) { return }
                if url.pathExtension == BackupArchive.fileExtension, let data = BackupFile.read(url) {
                    BackupFile.removeReceivedCopy(url)
                    model.prepareRestore(data)
                }
            }
    }

    @ViewBuilder
    private var content: some View {
        @Bindable var model = model
        if model.demoScreen == "widgets" {
            WidgetsDemoView()
        } else if model.storageUnavailable || (model.settings.onboardingDone && !model.settings.needsLookupAnswer) {
            // With the storage unopened the settings are empty: the app is not new, so no onboarding and no questions.
            TabView(selection: $model.tab) {
                TodayView()
                    .tabItem { Label("Today", systemImage: "sun.max") }
                    .tag(AppTab.today)
                SessionsView()
                    .tabItem { Label("Sessions", systemImage: "list.bullet.rectangle") }
                    .tag(AppTab.sessions)
                TrainingTabView()
                    .tabItem { Label("Training", systemImage: "figure.run") }
                    .tag(AppTab.training)
                TrendsView()
                    .tabItem { Label("Form", systemImage: "chart.line.uptrend.xyaxis") }
                    .tag(AppTab.form)
                MeView()
                    .tabItem { Label("Me", systemImage: "person.crop.circle") }
                    .tag(AppTab.me)
            }
            .modifier(MinimizingTabBar())
            // The reminders are one-off and reach two weeks ahead; opening the app tops them up.
            .onChange(of: scenePhase, initial: true) { oldPhase, phase in
                // Without the player's settings the reminders and widgets would be rebuilt from nothing.
                if phase == .active && model.storageUnavailable && !model.settings.onboardingDone {
                    model.cameToFront()
                } else if phase == .active {
                    model.cameToFront()
                    model.rollDay()
                    model.openRequestedScreen()
                    QuickAction.publish()
                    model.settleReminders()
                    model.rescheduleWarmUpReminders()
                    model.rescheduleWeeklyReview()
                    model.rescheduleMissedDayReminders()
                    model.rescheduleCheckInReminder()
                    model.rescheduleWhenWherePlan()
                    model.rescheduleSupplementReminders()
                    model.rescheduleHomeStrengthReminders()
                    model.refreshNotificationStatus()
                    model.syncWatchSettings()
                    model.publishWidgetSnapshot()
                    model.flushPendingEfforts()
                    model.offerKickNotice()
                    model.sendKickFolder()
                    Task { await model.refreshFixtures() }
                    Task { await model.fillPendingWeather() }
                    Task { await model.retryPendingPitchLookups() }
                    // Back from the background (the next morning): last night's sleep and resting
                    // heart rate. The first launch loads them from TodayView's task.
                    if oldPhase != phase {
                        Task { await model.refreshHealth() }
                    }
                } else if phase == .background && model.settings.onboardingDone {
                    // Some changes don't publish the snapshot themselves (an important match, the level
                    // questions); the widgets get them when the player leaves the app.
                    model.publishWidgetSnapshot()
                }
            }
            // A new player gets the card when the tour that follows the onboarding closes; a cover that is still
            // closing would swallow the sheet.
            .onChange(of: model.showTour) { _, shown in
                guard !shown else { return }
                Task {
                    try? await Task.sleep(for: .seconds(1))
                    model.offerKickNotice()
                }
            }
            .sheet(isPresented: $model.showKickNotice) { KickNoticeSheet() }
            // Midnight with the app open: nothing else changes, so Today would keep yesterday's cards.
            .task {
                for await _ in NotificationCenter.default.notifications(named: .NSCalendarDayChanged) {
                    model.rollDay()
                }
            }
        } else if model.settings.onboardingDone {
            // S1: a player who set the app up before the question existed answers it once, before anything is sent.
            LookupConsentScreen()
        } else {
            OnboardingView()
        }
    }
}

/// Scrolling down shrinks the tab bar to the open tab, scrolling up brings it back. Before iOS 26 the bar stays.
private struct MinimizingTabBar: ViewModifier {
    func body(content: Content) -> some View {
        if #available(iOS 26.0, *) {
            content.tabBarMinimizeBehavior(.onScrollDown)
        } else {
            content
        }
    }
}

/// Every pushed screen, reachable from any tab's navigation stack.
struct RouteView: View {
    @Environment(AppModel.self) private var model
    let route: Route

    var body: some View {
        destination.zoomTarget(route)
    }

    @ViewBuilder
    private var destination: some View {
        switch route {
        case .summary(let id):
            if model.guidedRun(id) != nil { RunDetailView(id: id) } else { SessionSummaryView(id: id) }
        case .afterTraining(let id): AfterTrainingView(id: id)
        case .pitch(let id): PitchView(id: id)
        case .sprints(let id): SprintsView(id: id)
        case .details(let id): DetailsView(id: id)
        case .compare(let id): CompareView(id: id)
        case .editRecording(let id): RecordingEditView(id: id)
        case .records: RecordsView()
        case .recovery: RecoveryView()
        case .bloodOxygen: RecoveryView(showsBloodOxygen: true)
        case .watchNumbers: WatchNumbersView()
        case .recoveryDetail(let id, let selected): RecoveryDetailView(seriesID: id, initialSelection: selected)
        case .body: BodyView()
        case .fitnessTests: FitnessTestsView()
        case .speedZones: SpeedZonesView()
        case .heartRate: HeartRateSettingsView()
        case .pitches: PitchesView()
        case .club: ClubSettingsView()
        case .fixtures: FixturesView()
        case .achievements: AchievementsView()
        case .challengeHistory: ChallengeHistoryView()
        case .myRuns: MyRunsView()
        case .liveScreen: PlusGate(feature: .watchScreen) { LiveScreenSettingsView() }
        case .plus: PlusView()
        case .community: if model.community.isOffered { CommunityHubView() }
        case .league: if model.community.isOffered { LeagueView() }
        case .levels: LevelsView()
        case .friends: if model.community.isOffered { FriendsView() }
        case .schedule: TrainingScheduleView()
        case .week: WeekPlanView()
        case .season: SeasonView()
        case .bedtime: BedtimeView()
        case .supplements: SupplementsView()
        case .habits: HabitPatternsView()
        case .homeStrength: HomeStrengthView()
        case .homeStrengthSetup: HomeStrengthSetupView()
        case .plans: PlansView()
        case .healthSources: HealthSourcesView()
        case .sleepSettings: SleepSettingsView()
        case .about: AboutAppView()
        case .aboutReferee: RefereeNoticeScreen()
        case .settings(let group): SettingsGroupView(group: group)
        case .readiness: ReadinessDetailView()
        case .addTraining: AddTrainingView()
        case .trainingGoals(let activity): TrainingGoalsView(activity: activity)
        case .trainingOptions(let goal): TrainingOptionsView(goal: goal)
        case .workout(let id, let goal): WorkoutDetailView(id: id, goal: goal)
        case .gym: GymBuilderView()
        case .gymSession: GymSessionView()
        case .gymSummary(let id): GymSummaryView(id: id)
        case .gymHistory: GymHistoryView()
        case .gymExercise(let exercise): PlusGate(feature: .gymProgress) { GymExerciseHistoryView(exercise: exercise) }
        case .mobilityAreas: MobilityAreasView()
        case .mobilitySets: MobilityWholeSetsView()
        case .mobilitySet(let id, let length): MobilitySetView(id: id, startLength: length)
        case .mobilityExercise(let id): MobilityExerciseView(id: id)
        case .exerciseTechnique: ExerciseTechniqueListView()
        case .exerciseAnimation(let id): ExerciseAnimationDetailView(id: id)
        case .jumpTest: JumpTestView()
        case .sprintTest: SprintTestView()
        case .weekReview: PlusGate(feature: .season) { WeekReviewView() }
        case .safetyCards: SafetyLibraryView()
        case .safetyCard(let id): SafetyCardView(id: id)
        }
    }
}

struct SessionsView: View {
    @Environment(AppModel.self) private var model
    @State private var filter = SessionFilter.all
    @State private var importing = false
    @State private var pickedFile: URL?
    @State private var addingSession: AddSessionPrefill?
    @State private var addingMatch = false
    @Environment(\.horizontalSizeClass) private var sizeClass
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        // The importer, dialog and alert sit outside the size-class switch, so folding the
        // device does not close them.
        Group {
            if sizeClass == .regular {
                splitView
            } else {
                stackView
            }
        }
        .fileImporter(isPresented: $importing, allowedContentTypes: [
            UTType(filenameExtension: "gpx") ?? .xml, UTType(filenameExtension: "tcx") ?? .xml,
            UTType(filenameExtension: "fit", conformingTo: .data) ?? .data,
        ]) { result in
            // The fixtures and the training week usually tell; the question comes only when they don't.
            guard let url = try? result.get(), !model.importActivity(from: url, kind: nil) else { return }
            pickedFile = url
        }
        .sheet(item: $addingSession) { AddSessionSheet(prefill: $0) }
        .sheet(isPresented: $addingMatch) { FixtureEditor(fixture: nil) }
        .task { if model.demoScreen == "whynot" { addingMatch = true } }
        .confirmationDialog("What was it?", isPresented: Binding(
            get: { pickedFile != nil }, set: { if !$0 { pickedFile = nil } }
        ), titleVisibility: .visible) {
            Button("Match") { importPicked(.match) }
            Button("Training") { importPicked(.training) }
        } message: {
            Text("Sessions from other watches come in as GPX, TCX or FIT: track and heart rate, no marks.")
        }
    }

    /// Compact width (iPhone, iPhone Duo closed): one stack, as on every iPhone.
    private var stackView: some View {
        @Bindable var model = model
        return NavigationStack(path: $model.sessionsPath) {
            sessionsContent(selectable: false)
                .navigationDestination(for: Route.self) { RouteView(route: $0) }
        }
        .zoomStack()
    }

    /// Regular width (iPhone Duo open): the list and the selected session side by side, like Mail.
    /// Both layouts share `sessionsPath`, so the open session survives folding and unfolding.
    private var splitView: some View {
        NavigationSplitView {
            sessionsContent(selectable: true)
        } detail: {
            NavigationStack(path: detailPath) {
                Group {
                    if let route = model.sessionsPath.first {
                        RouteView(route: route)
                    } else {
                        ContentUnavailableView("Choose a session", systemImage: "list.bullet.rectangle",
                                               description: Text("Its summary appears here."))
                    }
                }
                .navigationDestination(for: Route.self) { RouteView(route: $0) }
            }
        }
        .navigationSplitViewStyle(.balanced)
    }

    private var runs: [GuidedRunRecord] { model.guidedRuns.runs }
    private var gymSessions: [GymSessionLog] { model.gymLog.sessions }
    private var others: [OtherActivity] { SessionListing.otherActivities(log: model.activityLog, runs: runs) }

    /// The detail column shows what was pushed after the selected summary (or the fixtures or the weekly review).
    private var detailPath: Binding<[Route]> {
        Binding(
            get: { Array(model.sessionsPath.dropFirst()) },
            set: { model.sessionsPath = Array(model.sessionsPath.prefix(1)) + $0 }
        )
    }

    private func sessionsContent(selectable: Bool) -> some View {
        Group {
            if model.summaries.isEmpty && runs.isEmpty && gymSessions.isEmpty && others.isEmpty {
                VStack(spacing: 12) {
                    EmptySessionsView()
                    moreRows(selectable: selectable)
                        .padding(.horizontal, 20)
                        .padding(.bottom, 16)
                }
            } else {
                list(selectable: selectable)
            }
        }
        .background(Theme.background)
        .navigationTitle("Sessions")
        .toolbar {
            Menu {
                Button { addingSession = AddSessionPrefill(start: Date().addingTimeInterval(-90 * 60), minutes: 90) } label: {
                    Label(L10n.srpe.addSessionTitle, systemImage: "figure.run")
                }
                Button { model.sessionsPath = [.gym] } label: { Label(L10n.gym.buildSet, systemImage: "dumbbell") }
                Button { addingMatch = true } label: { Label("Add match", systemImage: "soccerball") }
                Button { model.painSheet = .entry(nil) } label: { Label(L10n.pain.logPain, systemImage: "bandage") }
                Divider()
                Button { importing = true } label: {
                    Label("Import from another watch", systemImage: "square.and.arrow.down")
                }
            } label: {
                Label(FeedbackStrings.current.add, systemImage: "plus")
            }
        }
    }

    private func importPicked(_ kind: SessionKind) {
        guard let url = pickedFile else { return }
        pickedFile = nil
        model.importActivity(from: url, kind: kind)
    }

    private func list(selectable: Bool) -> some View {
        let otherRows = others
        let chips = SessionListing.filters(summaries: model.summaries, runs: runs, gym: gymSessions, other: otherRows)
        // The chip of a type whose last record was deleted is gone; the list falls back to all.
        let chosen = chips.contains { $0.filter == filter } ? filter : .all
        let shown = SessionListing.items(summaries: model.summaries, runs: runs, gym: gymSessions, other: otherRows, filter: chosen)
        return ScrollView {
            VStack(spacing: 12) {
                if model.isReindexing {
                    ReindexingLine()
                }
                // At accessibility sizes the chips no longer fit two rows: they keep whole words and scroll sideways.
                if typeSize.isAccessibilitySize {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) { filterChips(chips, chosen: chosen) }
                    }
                } else {
                    FlowLayout(spacing: 8) { filterChips(chips, chosen: chosen) }
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                if let weeks = WeeklyDistanceChartData.weeks(model.weeklyDistance(weeks: 8), shownBy: chosen) {
                    WeeklyDistanceCard(weeks: weeks)
                }
                ForEach(SessionListing.months(shown)) { month in
                    MonthHeading(month: month)
                    ForEach(month.items) { item in
                        row(item, selectable: selectable)
                    }
                }
                SectionLabel(text: "More")
                    .padding(.top, 6)
                moreRows(selectable: selectable)
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 24)
        }
    }
}

extension SessionsView {
    /// The fixtures and the weekly review live with the sessions. In the split view they open in the detail column.
    @ViewBuilder
    private func moreRows(selectable: Bool) -> some View {
        let rows = [
            MoreRow(route: .fixtures, symbol: "calendar", title: "Match schedule", subtitle: nextFixtureLine),
            MoreRow(route: .weekReview, symbol: "calendar.badge.checkmark", title: LocalizedStringKey(L10n.weekReview.title),
                    subtitle: model.weeklyReviewTeaser),
        ]
        VStack(spacing: 12) {
            ForEach(rows) { row in
                if selectable {
                    Button {
                        model.sessionsPath = [row.route]
                    } label: {
                        LinkRowLabel(symbol: row.symbol, title: row.title, subtitle: row.subtitle)
                    }
                    .buttonStyle(.press)
                    .accessibilityAddTraits(model.sessionsPath.first == row.route ? .isSelected : [])
                } else {
                    TrendsLink(route: row.route, symbol: row.symbol, title: row.title, subtitle: row.subtitle)
                }
            }
        }
    }

    private var nextFixtureLine: String? {
        model.nextFixture.map { "\($0.opponent) · \(Fmt.day($0.kickoff(in: .current)))" }
    }

    private func filterChips(_ chips: [SessionFilterCount], chosen: SessionFilter) -> some View {
        ForEach(chips, id: \.filter) { chip in
            FilterChip(title: chip.filter.chipTitle, count: chip.count, selected: chosen == chip.filter) { filter = chip.filter }
                .accessibilityIdentifier("sessions.filter.\(chip.filter)")
        }
    }

    @ViewBuilder
    private func row(_ item: SessionListItem, selectable: Bool) -> some View {
        if let route = item.route, selectable {
            Button {
                model.sessionsPath = [route]
            } label: {
                itemRow(item, isSelected: model.sessionsPath.first == route)
            }
            .buttonStyle(.press)
            .accessibilityAddTraits(model.sessionsPath.first == route ? .isSelected : [])
        } else if let route = item.route {
            NavigationLink(value: route) {
                itemRow(item).zoomSource(route)
            }
            .buttonStyle(.press)
        } else {
            itemRow(item)
        }
    }

    @ViewBuilder
    private func itemRow(_ item: SessionListItem, isSelected: Bool = false) -> some View {
        switch item {
        case .summary(let summary): SessionRow(summary: summary, isSelected: isSelected)
        case .run(let run): RunRow(run: run, isSelected: isSelected)
        case .gym(let session): GymSessionRow(session: session, isSelected: isSelected)
        case .other(let activity): OtherActivityRow(activity: activity, isSelected: isSelected)
        }
    }
}

/// The month a group of rows belongs to and what it adds up to.
private struct MonthHeading: View {
    let month: SessionMonth

    var body: some View {
        FittingStack(alignment: .firstTextBaseline, spacing: 8, stackedSpacing: 2) {
            Text(verbatim: name).font(.title3.bold()).accessibilityAddTraits(.isHeader)
            Spacer(minLength: 0)
            Text(verbatim: totals).font(.footnote).foregroundStyle(Theme.secondary)
        }
        .padding(.top, 6)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var name: String {
        let thisYear = Calendar.current.isDate(month.id, equalTo: Date(), toGranularity: .year)
        let text = month.id.formatted(thisYear ? .dateTime.month(.wide) : .dateTime.month(.wide).year())
        return text.prefix(1).uppercased() + text.dropFirst()
    }

    private var totals: String {
        SessionViewStrings.current.monthTotals(month, distance: month.meters > 0
            ? String(localized: "\(Fmt.number(month.meters / 1000, digits: 0)) km") : nil)
    }
}

private struct MoreRow: Identifiable {
    let route: Route
    let symbol: String
    let title: LocalizedStringKey
    let subtitle: String?
    var id: Route { route }
}

private struct FilterChip: View {
    let title: LocalizedStringKey
    let count: Int
    let selected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Text(title).font(.subheadline.weight(.semibold))
                Text(verbatim: "\(count)").font(.footnote).monospacedDigit().opacity(0.7)
            }
                .fixedSize()
                .padding(.horizontal, 14)
                .frame(minHeight: 36)
                .background(selected ? Theme.text : Theme.surface, in: Capsule())
                .foregroundStyle(selected ? Theme.background : Theme.text)
        }
        .buttonStyle(.press)
        .accessibilityLabel(Text(title))
        .accessibilityValue(Text(verbatim: "\(count)"))
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

/// Shown while the summaries are recomputed in the background; the list still has the numbers from before
/// (docs/PERFORMANCE.md, T1).
private struct ReindexingLine: View {
    var body: some View {
        HStack(spacing: 8) {
            ProgressView()
                .controlSize(.small)
            Text("Recalculating sessions…")
                .font(.footnote)
                .foregroundStyle(Theme.secondary)
            Spacer(minLength: 0)
        }
        .accessibilityElement(children: .combine)
    }
}

struct SessionRow: View {
    let summary: SessionSummary
    var isSelected = false

    var body: some View {
        SessionRowCard(date: summary.startDate, name: summary.name, isMatch: summary.kind == .match, score: score, line: line,
                       spokenLine: spokenLine, isSelected: isSelected, edge: Theme.activity(summary.kind.activityColor),
                       opponent: opponent, heat: summary.kind == .match ? summary.heat?.heatmap : nil)
    }

    /// A match's result, when the player entered it.
    private var score: String? {
        guard summary.kind == .match, let goalsFor = summary.goalsFor, let goalsAgainst = summary.goalsAgainst else { return nil }
        return Format.score(goalsFor, goalsAgainst)
    }

    private var opponent: String? {
        guard summary.kind == .match, let opponent = summary.opponent, !opponent.isEmpty else { return nil }
        return opponent
    }

    private var spokenLine: String {
        var parts = [summary.startDate.formatted(.dateTime.weekday(.wide).day().month(.wide)), Spoken.km(summary.meters),
                     String(localized: "\(summary.sprints) sprints")]
        if summary.kind == .match, let goalsFor = summary.goalsFor, let goalsAgainst = summary.goalsAgainst {
            parts.insert(String(localized: "\(goalsFor) scored, \(goalsAgainst) conceded"), at: 1)
        }
        if let opponent { parts.insert(SeasonStrings.current.versus(opponent), at: 1) }
        if let hr = summary.averageHeartRate {
            parts.append(Spoken.bpm(hr))
        }
        return parts.joined(separator: ", ")
    }

    private var line: String {
        var parts = [String(localized: "\(Fmt.km(summary.meters)) km"), String(localized: "\(summary.sprints) sprints")]
        if let opponent, let name = summary.kind.ownName(summary.name, opponent: opponent) { parts.insert(name, at: 0) }
        if let hr = summary.averageHeartRate {
            parts.append(String(localized: "\(Int(hr.rounded())) bpm"))
        }
        return parts.joined(separator: " · ")
    }
}

/// One row of the Sessions list; a session, a guided run and a gym session look the same.
struct SessionRowCard: View {
    let date: Date
    let name: String
    var isMatch = false
    var score: String?
    let line: String
    let spokenLine: String
    var isSelected = false
    /// The colour of the row's kind, down its leading side.
    let edge: Color
    /// A run or gym row's small mark beside the name, in its colour.
    var symbol: (name: String, tint: Color)?
    /// A match shows its opponent as the title and where the player moved instead of the date column.
    var opponent: String?
    var heat: Heatmap?
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        HStack(spacing: 12) {
            if typeSize.isAccessibilitySize {
                // The date column and the chip beside the name would break words apart: stack them.
                VStack(alignment: .leading, spacing: 3) {
                    Text(Format.day(date))
                        .font(.footnote.weight(.semibold)).foregroundStyle(Theme.secondary)
                    if let heat { picture(heat) }
                    Text(opponent ?? name).font(.headline)
                    if isMatch { KindChip(kind: .match) }
                    kindMark
                    if let score { Text(verbatim: score).font(.headline).monospacedDigit() }
                    if !line.isEmpty { Text(line).font(.footnote).foregroundStyle(Theme.secondary) }
                }
                .padding(.vertical, 10)
            } else if let heat {
                picture(heat)
                VStack(alignment: .leading, spacing: 3) {
                    Text(opponent ?? name).font(.headline).lineLimit(2)
                    Text(Format.day(date)).font(.footnote.weight(.semibold))
                    if !line.isEmpty { Text(line).font(.footnote).foregroundStyle(Theme.secondary) }
                }
                .padding(.vertical, 10)
            } else {
                DateTile(date: date)
                .fixedSize()
                .frame(minWidth: 40)
                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 8) {
                        Text(opponent ?? name).font(.headline)
                        if isMatch { KindChip(kind: .match) }
                        kindMark
                    }
                    if !line.isEmpty { Text(line).font(.footnote).foregroundStyle(Theme.secondary) }
                }
            }
            Spacer()
            if let score, !typeSize.isAccessibilitySize {
                Text(verbatim: score).font(.headline).monospacedDigit()
            }
            Image(systemName: "chevron.right").font(.footnote.bold()).foregroundStyle(Theme.secondary).accessibilityHidden(true)
        }
        .padding(.horizontal, 14)
        .frame(minHeight: 64)
        .background(Theme.surface)
        .overlay(alignment: .leading) { edge.frame(width: 6).accessibilityHidden(true) }
        .clipShape(RoundedRectangle(cornerRadius: Corner.row, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: Corner.row, style: .continuous)
                .strokeBorder(Theme.accent, lineWidth: isSelected ? 2 : 0)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: isMatch ? "\(name), \(SessionKind.match.title)" : name))
        .accessibilityValue(Text(verbatim: spokenLine))
    }

    private func picture(_ heat: Heatmap) -> some View {
        PitchCanvas(heatmap: heat, orientation: .horizontal)
            .frame(width: 84)
            .accessibilityHidden(true)
    }

    @ViewBuilder private var kindMark: some View {
        if let symbol {
            Image(systemName: symbol.name).font(.footnote.weight(.semibold)).foregroundStyle(symbol.tint).accessibilityHidden(true)
        }
    }
}

struct EmptySessionsView: View {
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var showingSteps = false

    /// Scrolls at accessibility text sizes, where it may no longer fit one screen and would be cut off.
    var body: some View {
        if typeSize.isAccessibilitySize {
            ScrollView { content }
        } else {
            content
        }
    }

    private var content: some View {
        let strings = SessionViewStrings.current
        return VStack {
            Spacer()
            PitchEmptyState(sentence: strings.firstMatch, button: strings.howToRecord) { showingSteps = true }
            Spacer()
        }
        .padding(.horizontal, 20)
        .sheet(isPresented: $showingSteps) { steps(title: strings.howToRecord) }
    }

    private func steps(title: String) -> some View {
        NavigationStack {
            ScrollView {
                Card {
                    Step(number: 1, text: "Open Football Buddy on your Apple Watch")
                    Step(number: 2, text: "Choose Match or Training and play")
                    Step(number: 3, text: "End the session, then bring the watch near your iPhone")
                }
                .padding(20)
                .readableWidth()
            }
            .background(Theme.background)
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { showingSteps = false }
                }
            }
        }
        .presentationDetents([.medium, .large])
    }

    private struct Step: View {
        let number: Int
        let text: LocalizedStringKey
        @ScaledMetric(relativeTo: .footnote) private var circle: CGFloat = 26

        var body: some View {
            HStack(alignment: .top, spacing: 12) {
                Text("\(number)")
                    .font(.footnote.bold())
                    .frame(width: circle, height: circle)
                    .background(Theme.raised, in: Circle())
                Text(text).font(.subheadline)
            }
            .accessibilityElement(children: .combine)
        }
    }
}
