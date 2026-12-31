import AppCore
import Foundation
import HealthKit
import Observation
import os
import SwiftData
import UIKit
import WatchConnectivity

enum Route: Hashable {
    case summary(UUID)
    case afterTraining(UUID)
    case pitch(UUID)
    case sprints(UUID)
    case details(UUID)
    case compare(UUID)
    case editRecording(UUID)
    case records
    case recovery
    /// Recovery, scrolled to the blood oxygen card.
    case bloodOxygen
    case watchNumbers
    /// The full readiness card, from Today's glance.
    case readiness
    case recoveryDetail(String, selected: Date? = nil)
    case body
    case fitnessTests
    case speedZones
    case heartRate
    case pitches
    case club
    case fixtures
    case achievements
    case challengeHistory
    /// Quick run goals and My runs (`MyRunsView`).
    case myRuns
    case community
    case league
    case levels
    case friends
    case schedule
    case week
    case season
    case bedtime
    case supplements
    case habits
    case homeStrength
    case homeStrengthSetup
    case plans
    case healthSources
    case sleepSettings
    case about
    case aboutReferee
    /// What the watch shows while it records (`LiveScreenSettingsView`).
    case liveScreen
    /// One group of settings under Me (`SettingsGroup`).
    case settings(SettingsGroup)
    case addTraining
    case trainingGoals(WorkoutActivity)
    case trainingOptions(WorkoutGoal)
    /// The goal it was picked under: the weekly cap can depend on it (WORKOUTS.md §3.2 D).
    case workout(WorkoutID, goal: WorkoutGoal? = nil)
    case gym
    case gymSession
    case gymSummary(UUID)
    case gymHistory
    case gymExercise(Exercise)
    case mobilityAreas
    case mobilitySets
    case mobilitySet(MobilitySetID, MobilityLength? = nil)
    case mobilityExercise(MobilityExerciseID)
    case exerciseTechnique
    case exerciseAnimation(ExerciseAnimationID)
    case jumpTest
    case sprintTest
    case weekReview
    case plus
    case safetyCards
    case safetyCard(SafetyCardID)
}

extension Route {
    /// The recorded session this screen shows.
    var sessionID: UUID? {
        switch self {
        case .summary(let id), .afterTraining(let id), .pitch(let id), .sprints(let id), .details(let id), .compare(let id), .editRecording(let id): id
        default: nil
        }
    }
}

enum AppTab: Hashable {
    case today, sessions, training, form, me
}

/// App state for the iPhone: settings, the session library and navigation.
@MainActor
@Observable
final class AppModel {
    private(set) var settings: AppSettings {
        // Every way My runs changes (an edit, a restore, "Delete all data", the watch) reaches the watch from here.
        didSet { if settings.myRuns != oldValue.myRuns { receiver.myRuns = settings.myRuns.encoded() } }
    }
    /// The run builder's sheet on the Run screen.
    var runEditor: RunEditorTarget?
    let plus: PlusStore
    /// `PlusAccess.isSelling`, or a demo screen that shows how it will look.
    private let plusOnSale: Bool
    /// A build for internal testers (scripts/testflight.sh) or run from Xcode: it can be used as if Plus was sold already.
    let isTesterBuild: Bool
    private(set) var testsWithoutPlus: Bool
    var sellsPlus: Bool { plusOnSale || testsWithoutPlus }
    private static let testsWithoutPlusKey = "testsWithoutPlus"
    private(set) var summaries: [SessionSummary] = []
    private(set) var wellness: [WellnessEntry] = []
    private(set) var sleepNights: [SleepNight] = []
    /// This morning's stages over time; `nil` when the night has none (Today then draws the stage bar). Held in memory only.
    private(set) var sleepHypnogram: SleepHypnogram?
    private(set) var restingHeartRate: [DailyValue] = []
    /// Raw Health samples from every writer; the settings decide which one each night or day uses.
    @ObservationIgnored private var healthSleepSamples: [HealthSleepSample] = []
    @ObservationIgnored private var healthRestingSamples: [HealthValueSample] = []
    /// What the watch measured; charts on the Sleep sheet and the blood oxygen card, no score uses it.
    private(set) var sleepMeasurements: [SleepMetric: [HealthValueSample]] = [:]
    /// The watch's own estimates from Health, shown on their screen only.
    private(set) var watchNumbers: [WatchNumber: [DailyValue]] = [:]
    private(set) var morningHRV: [DailyValue] = []
    /// Mean heart rate of the morning HRV recordings: the strap user's resting heart rate.
    private(set) var morningHeartRate: [DailyValue] = []
    private(set) var fixtures: [Fixture] = []
    /// Why the last fixture refresh found nothing or failed; `nil` when it went fine.
    private(set) var fixtureMessage: String?
    @ObservationIgnored private var lastFixtureRefresh: Date?
    /// L22: the club's teams in the calendar loaded last (`ClubTeams`), for the "Your team" choice.
    private(set) var fixtureTeams: [ClubTeam] = []
    /// The calendar loaded last, so a team choice applies without loading it again (L22).
    @ObservationIgnored private var loadedFixtureEvents: (source: FixtureSource, events: [CalendarEvent])?
    /// A calendar on the iPhone that looks like the player's match schedule, offered in Club & fixtures.
    private(set) var calendarSuggestion: FixtureCalendarSuggestion?
    @ObservationIgnored private var lastCalendarScan: Date?
    var showCheckIn = false
    var showHRV = false
    var showWarmUp = false
    /// Opened by the `explain` demo screen; the ⓘ buttons keep their own sheets.
    var shownExplanation: MetricExplanation?
    /// The pitch map editor, when open (a saved pitch or one session outline).
    var editingPitch: PitchEditorTarget?
    /// The match diary sheet: offered once after a match syncs, or opened from the summary.
    var diaryEntry: DiaryEntryTarget?
    /// H10: the sheet that rates a guided workout the watch logged without an effort.
    var guidedEffort: GuidedEffortTarget?
    /// The demo screen `combine` opens the builder of combined runs on the workout's page.
    var showsCombineDemo = false
    /// The story or square image being prepared for sharing.
    var shareCard: ShareCardTarget?
    private(set) var warmUps: [Date] = []
    /// Badges, levels and this month's challenges (Achievements.swift); `nil` before the first evaluation.
    private(set) var achievementReport: AchievementReport?
    /// A fresh unlock, level or completed challenge for the toast on Today; cleared when the toast goes.
    var celebration: Celebration?
    /// Set by the `achievementlevels` demo screen: the Achievements screen scrolls down to the levels once.
    var scrollToLevels = false
    /// Set by the `returnsbadge` demo screen: the Achievements screen scrolls down to that badge once.
    var scrollToBadge: String?
    /// Set by the `pitchzones` demo screen: the Pitch screen scrolls down to the zones once.
    var scrollToZones = false
    /// Set by the `weekplan` demo screen: the weekly review scrolls down to the plan once.
    var scrollToPlan = false
    /// Set by the `sleepstages` demo screen: the Sleep sheet scrolls down to the stages once.
    var scrollToSleepStages = false
    /// Set by the `sleepcharts` demo screen: the Sleep sheet scrolls down to the night charts once.
    var scrollToSleepCharts = false
    /// Set by the `summarycharts` demo screen: the session screen scrolls down to its heart-rate chart once.
    var scrollToHeartRate = false
    var scrollToFitnessResult = false
    /// The `sprintmarkers` demo screen.
    var showsSprintMarkerDemo = false
    /// Set by the `score` demo screen: Today scrolls down to the readiness card once.
    var scrollToReadiness = false
    /// Demo screens fix the part of the day, so a screenshot does not depend on the runner's clock.
    var demoDayPart: DayPart?
    /// Set by the `todayload` and `todaymatch` demo screens: Today scrolls to that card once.
    var todayScrollTarget: String?
    /// U3: a widget tap scrolls Today back to its top; each tap counts one up (`TodayView` watches it).
    var todayTopRequests = 0
    /// Set by the `healthsave` and `notificationsoff` demo screens: Settings scrolls to that row once.
    var settingsScrollTarget: String?
    /// U2: notifications for Football Buddy are turned off in iOS Settings (`refreshNotificationStatus`).
    var notificationsDenied = false
    /// Extra activities the player marked done or dismissed.
    private(set) var activityLog: [ActivityLogEntry] = []
    /// When each workout last went to the watch; the watch logs it when the player finishes it there.
    private(set) var sentToWatch: [WorkoutID: Date] = [:]
    /// The same for the mobility sets, per set.
    private(set) var mobilitySentToWatch: [MobilitySetID: Date] = [:]
    var tab: AppTab = .today
    /// The start of the day Today shows; it moves on at midnight while the app stays open (`rollDay`).
    private(set) var shownDay = Calendar.current.startOfDay(for: Date())
    var todayPath: [Route] = []
    var sessionsPath: [Route] = []
    var trainingPath: [Route] = []
    var formPath: [Route] = []
    /// Which half of Form the player looked at last.
    var formHalf = FormHalf.football {
        didSet { if savesEntries { UserDefaults.standard.set(formHalf.rawValue, forKey: Self.formHalfKey) } }
    }
    static let formHalfKey = "formHalf"
    var mePath: [Route] = []
    /// The app tour over everything (`TourView`).
    var showTour = false
    /// The card that says what kick data is collected (KickRecordingFolder.swift).
    var showKickNotice = false
    @ObservationIgnored private var hasKickData: [UUID: Bool] = [:]
    /// "Send automatically": `nil` until the player picks a folder.
    var kickFolder: KickFolderState?
    var kickFolderWaiting = 0
    @ObservationIgnored private var kickFolderRunning = false
    @ObservationIgnored private var kickFolderRunAgain = false
    /// The running write, for whoever keeps the app awake until it is done.
    @ObservationIgnored private(set) var kickFolderTask: Task<Void, Never>?
    /// Set while the app stays awake for files from the watch (`waitForWatch`).
    @ObservationIgnored var watchWaitEnds: Date?
    /// The player has seen the app since it was launched; until then a launch in the background publishes nothing that needs Health.
    @ObservationIgnored private(set) var openedSinceLaunch = false
    /// Changes when the folder is chosen or forgotten, so a run in progress stops.
    @ObservationIgnored private var kickFolderGeneration = 0
    var errorMessage: String?
    /// "Saved" with a tick, shown by `DonePill` for a moment.
    var doneNotice: DoneNotice?
    @ObservationIgnored var launchAction: QuickAction?
    /// Scale readings from Health and restored backups; empty while body measurements are off.
    var bodyReadings: [BodyReading] = []
    let demo: Bool
    /// What the player enters is written to the store: always in the real app, in a demo run only on the UI tests' own store.
    let savesEntries: Bool
    /// Comparison with other players and friends; nothing is shared before the player opts in.
    @ObservationIgnored let community: CommunityModel
    /// The `OnboardingStep` to open; the `access`, `birthstep` and `clubstep` demo screens start further in.
    let onboardingStartStep: Int
    /// The `-screen` a demo run opens, for views that stage a moment (the HRV countdown).
    let demoScreen: String?
    /// The consent sheet before full recordings are shared.
    var showRecordingConsent = false
    /// The player card's photo; on this phone and in backups only.
    private(set) var playerPhoto: PlayerPhoto?
    var showCardEditor = false
    /// Pain entries (PainModel.swift); health data in its own on-device store.
    var painLog = PainLog()
    var painSheet: PainSheet?
    @ObservationIgnored let painStore: PainLogStore
    /// The gym diary (AppModel+Gym.swift): sets, weights and ratings, on this phone and in backups.
    var gymLog = GymLog()
    /// Guided runs from the watch (AppModel+Runs.swift): numbers, reps and a thin route, on this phone and in backups.
    var guidedRuns = GuidedRunLog()
    private var askingHealth = false
    @ObservationIgnored var readingHealthRuns = false
    /// The gym builder's choice: body part, variant, compound or isolation, place.
    var gymRequest = GymSetRequest(part: .legs)
    /// The built set with the player's swaps; `nil` shows the generator's set for `gymRequest`.
    var gymDraft: GymSetPlan?
    /// What the "Undo" bar can still take back (`AppModel+Undo`).
    var pendingDelete = PendingDelete<Removal>()
    /// The set in progress on the iPhone; stored on every change (`saveGymSession`), not in backups.
    var gymSession: GymSessionState?
    /// What "Start on watch" achieved for the set in progress (AppModel+Gym.swift); `nil` before it was tried.
    var gymWatchOutcome: GuidedLaunchOutcome?
    /// The set in progress is shared with the watch: every set logged here goes there too.
    @ObservationIgnored var gymWatchLinked = false
    /// Today's set last sent ahead, so the watch can start it alone, and the id its session will have.
    @ObservationIgnored var gymAheadSent: GymSessionState?
    /// The swap sheet's exercise (the `gymswap` demo screen opens it).
    var gymSwapping: Exercise?
    /// Camera jump and sprint tests (AppModel+VideoTests.swift); numbers only, videos are never kept.
    var videoTests = VideoTestLog()
    /// Bumped on every change of the weather queue (`setWeatherQueue`, WeatherFill.swift), which lives in UserDefaults
    /// and is not observed, so the weather rows redraw (Z22).
    var weatherQueueRevision = 0

    @ObservationIgnored let library: SessionLibrary
    /// Settings, check-ins, morning HRV, fixtures and warm-ups (SwiftData, see Persistence).
    @ObservationIgnored let state: AppStateStore
    @ObservationIgnored private let container: ModelContainer?
    @ObservationIgnored private let storeKind: Persistence.Stores.Kind
    @ObservationIgnored private let saveStatus: SaveStatus
    @ObservationIgnored let keepsSessions: Bool
    /// The last save did not reach the disk; shown until a later one does.
    private(set) var saveFailed = false
    /// SwiftData could not be opened: the app runs on other storage and shows none of the player's data.
    private(set) var storageUnavailable = false
    @ObservationIgnored let receiver = WatchReceiver()
    @ObservationIgnored var watchCatalogueTask: Task<Void, Never>?
    @ObservationIgnored private var cache: [UUID: (SessionRecord, SessionAnalysis)] = [:]
    /// Goes up when a session in `cache` is saved again: a screen that reads only `session(_:)` would not redraw otherwise.
    private var cacheRevision = 0
    @ObservationIgnored private var loadCache: (key: Int, calibration: LoadCalibration, memory: TrainingMemory)?
    @ObservationIgnored private var plannerCache: (key: Int, redMornings: Set<Date>, lowLoadTwoWeeks: Bool, hardExtrasOffDays: Int)?
    @ObservationIgnored private var readinessCache: (key: ReadinessInput.Key, readiness: Readiness)?
    @ObservationIgnored private var recoveryCache: (key: ReadinessInput.Key, series: [RecoverySeries])?
    @ObservationIgnored private var recoveryWeekCache: (key: ReadinessInput.Key, series: [RecoverySeries])?
    @ObservationIgnored var adjustmentCache: (key: AdjustmentKey, adjustment: TrainingAdjustment)?
    @ObservationIgnored var planCache: (key: PlanKey, snapshot: PlanSnapshot)?
    @ObservationIgnored var levelMemory = ReadinessLevelMemory()
    @ObservationIgnored private var halfTimeSplits: [UUID: HalfTimeSplit?] = [:]
    private(set) var dismissedSplits: Set<String> = []
    /// A background reindex is running and the lists still show the summaries from before it (docs/PERFORMANCE.md, T1):
    /// Sessions shows a quiet line. Set once the run has lasted `reindexLineDelay`, so a short run never flashes it.
    private(set) var isReindexing = false
    @ObservationIgnored private var reindexTask: Task<Void, Never>?
    /// Bumped when a run stops or a new one starts; a step that comes back to an older value is dropped.
    @ObservationIgnored private var reindexGeneration = 0
    /// The scope of the run in `reindexTask`.
    @ObservationIgnored private var runningReindexScope: ReindexScope?
    /// Between the scene's activation and its move to the background; a run goes only then.
    @ObservationIgnored private var sceneActive = false
    /// A backup restore still saving its sessions, one per step (`SessionRestore`). No reindex runs meanwhile.
    @ObservationIgnored private var restoreRun: RestoreRun?
    @ObservationIgnored private var restoreTask: Task<Void, Never>?
    @ObservationIgnored private var restoreGeneration = 0
    /// The scope of a reindex asked for during a restore; it starts when the restore ends.
    @ObservationIgnored private var reindexAfterRestore: ReindexScope?
    /// The restore's records, kept on the device while it runs (`PendingRestoreFile`); writes and removals go through
    /// `restoreFileQueue` one after the other, off the main actor.
    private static let restoreFile = PendingRestoreStore(
        url: FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("PendingRestore.fbr"))
    @ObservationIgnored private var restoreFileQueue: Task<Void, Never>?
    /// Reading the file of a restore a kill interrupted.
    @ObservationIgnored private var restoreResume: Task<Void, Never>?

    private struct RestoreRun {
        let job: SessionRestore
        var alreadyOnPhone: Int
        var skippedSessions: Int
        var skippedEntries: Int
    }

    init(arguments: [String] = ProcessInfo.processInfo.arguments) {
        demo = arguments.contains("-demo")
        community = CommunityModel(demo: arguments.contains("-demo"))
        let asked = arguments.firstIndex(of: "-screen").flatMap { $0 + 1 < arguments.count ? arguments[$0 + 1] : nil }
        // `plus` is the shop; `plus-season` is the `season` demo screen as a player without Plus sees it.
        let screen = asked.map { $0.hasPrefix("plus-") ? String($0.dropFirst(5)) : $0 }
        let isDemo = arguments.contains("-demo")
        plusOnSale = PlusAccess.isSelling || (isDemo && asked?.hasPrefix("plus") == true)
        isTesterBuild = isDemo ? asked == "plustester" : Self.isBuiltForTesters
        testsWithoutPlus = !isDemo && Self.isBuiltForTesters && UserDefaults.standard.bool(forKey: Self.testsWithoutPlusKey)
        plus = PlusStore(demo: isDemo)
        onboardingStartStep = !demo ? 0 : screen == "watchstep" ? 5 : screen == "lookupstep" ? 4 : screen == "clubstep" ? 3
            : screen == "birthstep" ? 2 : screen == "access" ? 1 : 0
        demoScreen = demo ? screen : nil

        let uiTest = UITestRun(arguments: arguments)
        savesEntries = !demo || uiTest != nil
        let stores = uiTest?.openStores() ?? (demo ? Persistence.makeDemo() : Persistence.make())
        library = SessionLibrary(store: stores.sessions)
        state = stores.state
        container = stores.container
        storeKind = stores.kind
        saveStatus = stores.saveStatus
        keepsSessions = stores.keepsSessions
        storageUnavailable = stores.kind != .swiftData
        painStore = uiTest.map { PainLogStore(file: $0.painLogFile) } ?? PainLogStore(inMemory: demo)
        kickFolder = demo || AppBuild.isStore ? nil : KickFolderFiles.load()

        if demo && uiTest == nil {
            var settings = AppSettings()
            settings.onboardingDone = !["welcome", "clubstep", "access", "birthstep", "lookupstep", "watchstep"].contains(screen)
            settings.sleepProfile.needAsked = screen != "sleepask"
            settings.birthYear = 1992
            settings.plusEarly = false
            settings.position = ["cardgk", "matchdaykeeper", "aboutrefereekeeper"].contains(screen ?? "") ? .goalkeeper : .midfielder
            settings.foot = .right
            // The `...estimated` screens show a session whose pitch is only guessed from the track; the `...small` ones a 40 x 25 m pitch.
            let demoPitches = screen?.hasSuffix("small") == true ? DemoData.smallPitches : DemoData.pitches
            settings.pitches = screen?.hasSuffix("estimated") == true ? [] : demoPitches
            // `summarygaps`: the wrist heart rate with an age-estimated maximum (the 90 % tile is muted); `summarymeasured`: the same
            // session with a typed-in maximum (the tile shows the number).
            if screen == "summarygaps" { settings.maxHeartRateSource = .estimate }
            if screen == "summarymeasured" { settings.maxHeartRateSource = .custom(190) }
            settings.myRuns = DemoRuns.library(now: Date())
            settings.checkInReminderHour = 8
            settings.warmUpReminder = true
            if screen != "routine" {
                settings.schedule = WeeklySchedule(sessions: [TeamSession(weekday: 3, startMinutes: 18 * 60),
                                                              TeamSession(weekday: 5, startMinutes: 18 * 60)])
            }
            settings.suggestExtraActivities = true
            settings.extraActivities = [.gymStrength, .swimming, .cycling, .mobility, .easyRun]
            settings.bedtimeReminder = true
            settings.habitQuestions = true
            settings.eveningMarks = ["evening", "affected"].contains(screen)
            settings.cycleMark = screen == "evening"
            let now = Date()
            // Every demo screen but the two that show the S1 question runs as answered, so the tabs show.
            if !["lookupstep", "lookupask"].contains(screen) { settings.lookupConsentAnswered = now }
            settings.nextMatchDate = Calendar.current.date(byAdding: .day, value: 4, to: Calendar.current.startOfDay(for: now))
            settings.country = "CZ"
            settings.competition = DemoData.competition
            settings.club = DemoData.club
            settings.fixtureSource = screen == "calendarsuggest" ? nil : .calendarLink
            settings.fixtureCalendarURL = "https://example.com/sokol-lipova.ics"
            let weekCalendar = Trends.weekCalendar()
            let thisWeek = weekCalendar.dateInterval(of: .weekOfYear, for: now)?.start ?? now
            let lastWeek = weekCalendar.date(byAdding: .weekOfYear, value: -1, to: thisWeek) ?? thisWeek
            settings.trainingPlan = screen == "breakmissed" ? AppModel.demoMissedPlan(now: now) : ["breakplan", "breakplangoals", "planstart", "trainingbreak", "todaytraining"].contains(screen) ? AppModel.demoBreakPlan(now: now, allGoals: screen == "breakplangoals") : TrainingPlan(kind: .preseason, start: lastWeek, weeks: 5)
            settings.setCzechTier(6)
            settings.cardName = "Martin V."
            settings.achievementLedger = ReturnDemo.ledger(DemoData.achievementLedger(now: now), screen: screen, now: now)
            settings.seasonGoals = ReturnDemo.goals(screen)
            if ["share", "sharesquare", "shareseason", "season", "valuesseason"].contains(screen) { playerPhoto = DemoPlayerPhoto.make() }
            if ["body", "trends", "details"].contains(screen) { settings.body = BodySettings.demo }
            // The kick data card was answered, so the other screens show collection on.
            if screen != "kickconsent" { settings.kickNoticeAnswered = now }
            settings.playForFun = ["summaryfun", "matchdiaryfun", "settingsfun", "cardfun"].contains(screen)
            // The `values...` screens run with "Values from: Women's football" chosen.
            if ["valuessettings", "valueszones", "valuescard", "valuessummary", "valuesseason"].contains(screen) { settings.setReferenceValues(.women) }
            if screen == "settingshalf" { settings.setHalfMinutes(25, for: .fiveASide) }
            settings.nutrition.approximateMassKg = 75
            settings.nutrition.approximateMassSetAt = now.addingTimeInterval(-20 * 86_400)
            settings.matchDay = MatchDayDemo.settings(screen)
            if screen == "pain" || screen == "painresult" || screen == "painmild" { settings.painLogConsent = now.addingTimeInterval(-20 * 86_400) }
            self.settings = settings
            let demoLog: [(Int, ActivityKind)] = [(0, .gymStrength), (1, .easyRun), (2, .mobility), (3, .gymStrength), (4, .swimming),
                                                  (5, .mobility)]
            // The review looks at this week on a Sunday, so its extras go there.
            let logWeek = screen == "weekreview" ? WeeklyReview.reviewedWeek(now: now, calendar: weekCalendar).start : lastWeek
            activityLog = demoLog.compactMap { offset, kind in
                weekCalendar.date(byAdding: .day, value: offset, to: logWeek).map { ActivityLogEntry(day: $0, kind: kind, done: true) }
            }
            if screen == "guidedeffort" {
                // A 4×4 the watch logged two hours ago with its estimate: the question was skipped (H10).
                activityLog.append(ActivityLogEntry(day: now.addingTimeInterval(-2 * 3600), kind: WorkoutID.fourByFour.workout.logKind,
                                                    done: true, workout: .fourByFour, minutes: 38,
                                                    effort: 6, effortEstimated: true))
            }
            if screen == "workoutretry" {
                // A guided easy run the watch lost after 12 minutes: partial, no effort, logged today at any hour of the shot.
                let early = Calendar.current.startOfDay(for: now).addingTimeInterval(60)
                activityLog.append(ActivityLogEntry(day: early, kind: WorkoutID.easyRun.workout.logKind, done: true,
                                                    workout: .easyRun, minutes: 12, partial: true, fromWatch: true))
            }
            if screen == "workoutanyway" {
                // A whole 4×4 is in the log today, so the next one is advised for next week.
                let early = Calendar.current.startOfDay(for: now).addingTimeInterval(60)
                activityLog.append(ActivityLogEntry(day: early, kind: WorkoutID.fourByFour.workout.logKind, done: true,
                                                    workout: .fourByFour, minutes: 46, effort: 8, fromWatch: true))
            }
            if screen == "todaytraining" {
                // A short mobility set is done; it does not close the day, so the planned session stays beside it.
                activityLog.append(ActivityLogEntry(day: Calendar.current.startOfDay(for: now).addingTimeInterval(600), kind: .mobility,
                                                    done: true, minutes: 8, effort: 2, mobility: MobilitySetKey(.breathing, .short)))
            }
            if ["todayloadrate", "todaydone"].contains(screen ?? "") {
                let early = Calendar.current.startOfDay(for: now).addingTimeInterval(600)
                activityLog.append(ActivityLogEntry(day: early, kind: WorkoutID.easyRun.workout.logKind, done: true, workout: .easyRun,
                                                    minutes: 46, effort: 3, fromWatch: true))
                // The 4 x 4 the watch lost halfway: partial and unrated, so it is in no load until rated.
                activityLog.append(ActivityLogEntry(day: early.addingTimeInterval(60), kind: WorkoutID.fourByFour.workout.logKind, done: true,
                                                    workout: .fourByFour, minutes: 21, partial: true, fromWatch: true))
            }
            fixtures = DemoData.fixtures(now: now)
            if screen == "bedtime" || screen == "sleepsettings" || screen == "matchmorning" {
                // An away match tomorrow at 10:30 with the player leaving at 7:30, and an answer to the need question.
                let tomorrow = Calendar.current.date(byAdding: .day, value: 1, to: Calendar.current.startOfDay(for: now))!
                if let kickoff = Calendar.current.date(bySettingHour: 10, minute: 30, second: 0, of: tomorrow) {
                    let away = Fixture(id: "demo-fixture-away-tomorrow", kickoff: kickoff, opponent: "FK Horní Lhota", isHome: false,
                                       competition: DemoData.competition, source: .calendarLink)
                    fixtures = (fixtures + [away]).sorted { $0.kickoff < $1.kickoff }
                    if screen == "bedtime" { settings.sleepProfile.setDeparture(minutes: 7 * 60 + 30, fixture: away.id) }
                }
                settings.sleepProfile.needAnswerHours = 9.5
                if screen == "sleepsettings" { settings.sleepProfile.worksShifts = true }
            }
            if let match = MatchDayDemo.fixture(screen, now: now) { fixtures = [match] }
            // `trainingbreak`: the season is over, so no match is on the calendar. The others need a day without one: a match
            // closes the workout (`workoutretry`) and keeps the plan card from saying the day is done (`todaydone`).
            if ["trainingbreak", "todaytraining", "todaydone", "workoutretry", "workoutanyway", "planstart"].contains(screen ?? "") {
                fixtures = []
                settings.nextMatchDate = nil
            }
            if screen == "painresult" { painLog = Self.demoPainLog(now: now) }
            if screen == "painmild" { painLog = Self.demoMildPainLog(now: now) }
            if screen != "empty" {
                let records = ReturnDemo.library(screen, now: now)
                let newest = records.max { $0.startDate < $1.startDate }?.id
                let newestMatch = records.filter { $0.kind == .match }.max { $0.startDate < $1.startDate }?.id
                for var record in records {
                    // The match-day screens show the hours before today's match, so it is not recorded yet.
                    if MatchDayDemo.screens.contains(screen ?? ""), record.id == newest { continue }
                    // These screens are about a training day, so no match was played today.
                    if ["todayloadrate", "todaydone", "workoutretry"].contains(screen ?? ""), record.id == newest { continue }
                    // `trainingbreak`: nothing recorded since the last match of the season, 24 days ago (`demoBreakSetup`).
                    if screen == "trainingbreak" || screen == "todaytraining", record.startDate > now.addingTimeInterval(-24 * 86_400) { continue }
                    if screen?.hasSuffix("small") == true { record = DemoData.onSmallPitch(record) }
                    // D1: the newest match was edited, with a time off the pitch; `editrecording` also ends standing still.
                    if ["editrecording", "matchstretches"].contains(screen ?? ""), record.id == newestMatch {
                        record = Self.demoEditedMatch(record, standingAtTheEnd: screen == "editrecording")
                    }
                    // `weatherfailed`: the newest session's weather lookup gave up (Z22, `weatherWait`).
                    if screen == "weatherfailed", record.id == newest {
                        record.details.weather = nil
                        record.details.temperatureC = nil
                    }
                    // The format screens: the match of five days ago was an indoor friendly, so the next one starts as one.
                    if ["matchdiaryindoor", "summaryindoor"].contains(screen ?? ""), record.details.opponent == "TJ Slavoj Krásná" {
                        record.details.diary?.format = .indoor
                        record.details.diary?.type = .friendly
                    }
                    // `matchdiarykeeper`: the match of five days ago was played in goal; the goals conceded start from the result.
                    if screen == "matchdiarykeeper", record.details.diary?.nextTime != nil {
                        record.details.diary?.position = .goalkeeper
                        record.details.diary?.shotsOnTarget = nil
                        record.details.diary?.saves = 7
                    }
                    // `summarygaps`: the watch held back the readings around the first fast efforts of the newest session.
                    if screen == "summarygaps", record.id == newest {
                        let fast = HeartRateAnalyzer.fastRunning(MovementAnalyzer.segments(record.locations, within: record.intervals),
                                                                 aboveKmh: SpeedThresholds.standardHighSpeedKmh)
                        let dropped = fast.prefix(12).map { ($0.lowerBound - 3)...($0.lowerBound + 40) }
                        record.heartRates.removeAll { sample in dropped.contains { $0.contains(sample.time) } }
                    }
                    // The newest session's rating was entered days later, and its day carries the label (decision C8).
                    if ["details", "weekreview"].contains(screen ?? ""), record.id == newest {
                        record.details.effortRatedAt = record.startDate.addingTimeInterval(4 * 86_400)
                        settings.setHardDayOutside(record.startDate, true)
                    }
                    try? library.save(record, settings: settings, now: now)
                }
                if screen == "seasonmirror" {
                    for record in DemoData.mirrorMatches(now: now) {
                        try? library.save(record, settings: settings, now: now)
                    }
                }
                self.settings = settings
                if screen == "baselinefirst", let first = DemoData.fitnessTests(now: now).filter({ $0.fitnessTest?.kind == .submax }).min(by: { $0.startDate < $1.startDate }) {
                    try? library.save(first, settings: settings, now: now)
                }
                if ["fitnesstest", "fitnessmax", "addtraining", "workout"].contains(screen) {
                    for record in DemoData.fitnessTests(now: now, iftPeak: screen == "fitnessmax" ? 189 : nil) {
                        try? library.save(record, settings: settings, now: now)
                    }
                }
                if Self.videoDemoScreens.contains(screen ?? "") { videoTests = DemoData.videoTests(now: now) }
                if Self.gymDemoScreens.contains(screen ?? "") { gymLog = DemoData.gymLog(now: now) }
                if Self.runDemoScreens.contains(screen ?? "") {
                    guidedRuns = DemoData.guidedRuns(now: now)
                    gymLog = DemoData.gymLog(now: now)
                    let startOfToday = Calendar.current.startOfDay(for: now)
                    func logged(_ days: Int, hour: Int, _ entry: (Date) -> ActivityLogEntry) -> ActivityLogEntry {
                        entry(Calendar.current.date(byAdding: .day, value: -days, to: startOfToday)?.addingTimeInterval(Double(hour) * 3600) ?? now)
                    }
                    activityLog += [
                        logged(1, hour: 19) { ActivityLogEntry(day: $0, kind: WorkoutID.coreCircuit.workout.logKind, done: true, workout: .coreCircuit, minutes: 25, effort: 5) },
                        logged(3, hour: 8) { ActivityLogEntry(day: $0, kind: .mobility, done: true, minutes: 15, mobility: MobilitySetKey(.hips, .short)) },
                        logged(5, hour: 18) { ActivityLogEntry(day: $0, kind: WorkoutID.easySwim.workout.logKind, done: true, workout: .easySwim, minutes: 40, effort: 4) },
                    ]
                    if screen == "rundetailhealth", let run = guidedRuns.runs.last(where: \.isFromHealth) {
                        activityLog.append(ActivityLogEntry(day: run.start.addingTimeInterval(run.seconds), kind: .easyRun, done: true,
                                                            minutes: Int(run.seconds / 60), effort: 6, effortEstimated: true, healthRun: run.id))
                    }
                    if ["todayloadrate", "todaydone"].contains(screen ?? ""),
                       var run = guidedRuns.runs.first(where: { $0.workout == .easyRun }) {
                        run.id = UUID()
                        run.start = Calendar.current.startOfDay(for: now).addingTimeInterval(600)
                        guidedRuns.add(run)
                    }
                }
                wellness = DemoData.wellness(now: now).filter { !["checkin", "evening"].contains(screen) || !Calendar.current.isStoredDay($0.day, sameDayAs: now) }
                sleepNights = DemoData.sleepNights(now: now)
                if screen == "matchmorning", !sleepNights.isEmpty { sleepNights[0].asleepSeconds = 5.2 * 3600 }
                sleepHypnogram = sleepNights.first { Calendar.current.isDate($0.day, inSameDayAs: now) }.flatMap(DemoData.hypnogram(of:))
                restingHeartRate = DemoData.restingHeartRate(now: now)
                sleepMeasurements = DemoData.sleepMeasurements(now: now)
                sleepMeasurements[.oxygenSaturation, default: []] += DemoData.daytimeOxygen(now: now, todayPercent: screen == "bloodoxygenlow" ? 93 : nil)
                watchNumbers = DemoData.watchNumbers(now: now)
                library.restingHeartRate = RestingHeartRateBaseline.value(restingHeartRate, now: now)
                morningHRV = DemoData.morningHRV(now: now)
                morningHeartRate = DemoData.morningHeartRate(now: now)
                if screen == "affected" {
                    let marked = DemoData.affectedMorning(wellness: wellness, hrv: morningHRV, heart: morningHeartRate, now: now)
                    wellness = marked.wellness
                    morningHRV = marked.hrv
                    morningHeartRate = marked.heart
                }
                warmUps = DemoData.warmUps(now: now)
                bodyReadings = DemoData.bodyReadings(now: now)
            }
        } else {
            // Nothing is being shared or filmed at launch, so the copies an earlier run left in tmp can go.
            Self.removeTemporaryExports()
            var loaded = stores.state.loadSettings() ?? uiTest?.firstSettings ?? AppSettings()
            if loaded.markPlusEarly(selling: plusOnSale) { stores.state.saveSettings(loaded) }
            settings = loaded
            wellness = stores.state.loadWellness()
            morningHRV = stores.state.loadMorningHRV()
            morningHeartRate = stores.state.loadMorningHeartRate()
            let loadedFixtures = stores.state.loadFixtures()
            fixtures = loadedFixtures
            Reminders.kickoffs = QuietBeforeKickoff.kickoffs(loadedFixtures, now: Date())
            warmUps = stores.state.loadWarmUps()
            activityLog = stores.state.loadActivityLog()
            dismissedSplits = Set(stores.state.loadDismissedHalfTimeSplits())
            if !demo { playerPhoto = PlayerPhotoStore.load() }
            painLog = painStore.load()
            videoTests = stores.state.loadVideoTests()
            gymLog = stores.state.loadGymLog()
            guidedRuns = stores.state.loadGuidedRuns()
            gymRequest.place = gymLog.place
            gymSession = stores.state.loadGymSession()
        }
        library.guidedSprintSpeeds = videoTests.guidedSprintSpeeds
        reload()
        community.attach(to: self)
        saveStatus.onChange = { [weak self] in MainActor.assumeIsolated { self?.noteSaveStatus() } }
        painStore.status.onChange = saveStatus.onChange
        noteSaveStatus()
        migrateTrainingPlan()
        if savesEntries, let half = UserDefaults.standard.string(forKey: Self.formHalfKey).flatMap(FormHalf.init) { formHalf = half }
        open(screen: screen)

        receiver.onSessionData = { [weak self] data, transferID in
            BackgroundHold.run("session") {
                self?.ingest(data, transferID: transferID)
                await self?.kickFolderTask?.value
            }
        }
        receiver.onPitch = { [weak self] pitch in
            BackgroundHold.run("pitch") {
                self?.rememberMarkedPitch(pitch)
            }
        }
        receiver.onGuidedResult = { [weak self] result in
            BackgroundHold.run("workout") {
                self?.logGuidedResult(result)
            }
        }
        receiver.onMyRuns = { [weak self] library in
            BackgroundHold.run("runs") {
                self?.receiveMyRuns(library)
            }
        }
        receiver.onGym = { [weak self] message in
            BackgroundHold.run("gym") {
                self?.receiveGym(message)
            }
        }
        receiver.onKickSensor = { [weak self] has in
            Task { @MainActor in self?.watchReportsKickSensor(has) }
        }
        receiver.onKickRecording = { [weak self] in
            BackgroundHold.run("kicks") {
                self?.sendKickFolder()
                await self?.kickFolderTask?.value
            }
        }
        receiver.onGuidedRun = { [weak self] data in
            BackgroundHold.run("run") {
                self?.ingestGuidedRun(data)
            }
        }
        receiver.onWake = { [weak self] in
            BackgroundHold.run("wake") { await self?.waitForWatch(seconds: PhoneWake.waitSeconds) }
        }
        receiver.onCatalogueFailed = { [weak self] in
            Task { @MainActor in self?.forgetSentWatchCatalogue() }
        }
        receiver.onWatchChanged = { [weak self] reinstalled in
            Task { @MainActor in
                if reinstalled { self?.forgetSentWatchCatalogue() }
                self?.syncWatchCatalogue()
            }
        }
        plus.onChange = { [weak self] in self?.plusChanged() }
        if sellsPlus { plus.start() }
        receiver.isInert = demo
        receiver.myRuns = settings.myRuns.encoded()
        receiver.watchSettings = currentWatchSettings(settings)
        if !demo { receiver.activate() }
        Self.current = self
    }

    /// The model Siri and Shortcuts read and navigate (PhoneIntents.swift).
    static weak var current: AppModel?


    /// The app came to the front the first time since its launch. A launch in the background, maybe on a locked iPhone, could not
    /// read Health or the card photo.
    func cameToFront() {
        guard !openedSinceLaunch else { return }
        openedSinceLaunch = true
        guard !demo else { return }
        if playerPhoto == nil { playerPhoto = PlayerPhotoStore.load() }
        receiver.phoneOpened()
        syncWatchCatalogue()
        scheduleCloudBackup()
    }

    // MARK: Today

    /// The system's day-change notice or a return to the app: Today rebuilds its cards for a new day, and does nothing on the
    /// same day.
    func rollDay() {
        guard let day = DayRollover.newDay(shown: shownDay, now: Date(), calendar: .current) else { return }
        shownDay = day
    }

    var todayCheckIn: WellnessEntry? {
        wellness.first { Calendar.current.isStoredDay($0.day, sameDayAs: Date()) }
    }

    func saveCheckIn(_ entry: WellnessEntry) {
        let calendar = Calendar.current
        wellness.removeAll { calendar.isStoredDay($0.day, sameDayAs: entry.day) }
        wellness.append(entry)
        // A year of check-ins is plenty for any baseline.
        if let cutoff = calendar.date(byAdding: .day, value: -365, to: Date()) {
            wellness.removeAll { $0.day < cutoff }
        }
        state.saveWellness(wellness)
        let record = IllnessReturn.updated(settings.illnessReturn, with: entry, calendar: calendar)
        updateWithoutReindex { $0.illnessReturn = record }
        publishWidgetSnapshot()
        refreshAchievements()
        rescheduleHomeStrengthReminders()
        rescheduleBedtimeReminders()
        // A day marked ill gets no warm-up reminder.
        rescheduleWarmUpReminders()
    }

    func refreshHealth() async {
        guard !demo else { return }
        await completeHealthAccess()
        // Every day of the four-week Recovery charts with the whole sleep need behind it (decision R13).
        healthSleepSamples = await HealthReader.sleepSamples(days: RecoveryTrends.healthSleepDays)
        healthRestingSamples = await HealthReader.restingHeartRateSamples(days: 70)
        let heartRate = sleepMeasurements[.heartRate]
        var measured = await HealthReader.sleepMeasurementSamples(days: SleepDetailChartBuilder.historyDays + 2)
        measured[.heartRate] = heartRate
        sleepMeasurements = measured
        applyHealthSources()
        // After the sources: which night counts decides the hours it is read for.
        let since = Calendar.current.date(byAdding: .day, value: -SleepDetailChartBuilder.historyDays, to: Date()) ?? Date()
        sleepMeasurements[.heartRate] = await HealthReader.nightHeartRateSamples(nights: sleepNights.filter { $0.day >= since })
        watchNumbers = await HealthReader.watchNumbers(days: WatchNumberBuilder.historyDays)
        _ = fillBirthYearFromHealth()
        await refreshBody()
        await refreshHealthRuns()
    }

    /// Takes the birth year from the Health app when the player hasn't entered one; returns it
    /// only when it came from Health.
    func fillBirthYearFromHealth() -> Int? {
        guard settings.birthYear == nil else { return nil }
        let currentYear = Calendar.current.gregorian.component(.year, from: Date())
        guard let year = AppSettings.birthYear(fromHealthYear: HealthReader.birthYear(), currentYear: currentYear) else { return nil }
        update { $0.birthYear = year }
        return year
    }

    /// Recomputes nights and resting heart rate after new samples or a changed source choice.
    func applyHealthSources() {
        guard !demo else { return }
        sleepNights = HealthSourceSelector.sleepNights(healthSleepSamples, choice: settings.sleepSource, calendar: .current)
        sleepHypnogram = sleepNights.first { Calendar.current.isDateInToday($0.day) }
            .flatMap { SleepHypnogram.lastNight(samples: healthSleepSamples, night: $0) }
        restingHeartRate = HealthSourceSelector.restingHeartRate(healthRestingSamples, choice: settings.restingHeartRateSource,
                                                                 calendar: .current)
        library.restingHeartRate = RestingHeartRateBaseline.value(restingHeartRate, now: Date())
        // H16: the watch's reserve zones use this resting heart rate; sent only when it changed.
        syncWatchSettings(loaded: summaries)
        publishWidgetSnapshot()
        refreshAchievements()
        rescheduleBedtimeReminders()
        rescheduleSupplementReminders()
        followWakeUpWithCheckIn()
    }

    // MARK: Learned from history

    private var wakeTimes: [Date] {
        sleepNights.compactMap(\.endedAt)
    }

    /// The usual wake-up of the last two weeks, minutes after midnight.
    var usualWakeMinutes: Int? {
        demo ? 6 * 60 + 50 : RoutineLearner.usualWakeMinutes(wakeTimes: wakeTimes, now: Date(), calendar: .current)
    }

    /// The check-in reminder hour that fits the usual wake-up.
    var learnedCheckInHour: Int? {
        demo ? 7 : RoutineLearner.checkInHour(wakeTimes: wakeTimes, now: Date(), calendar: .current)
    }

    /// Until the player sets the hour by hand, the reminder follows when they usually wake up.
    private func followWakeUpWithCheckIn() {
        guard !settings.checkInHourChosen, let current = settings.checkInReminderHour,
              let learned = learnedCheckInHour, learned != current else { return }
        updateClub { $0.checkInReminderHour = learned }
        rescheduleCheckInReminder()
    }

    /// The team week the player's trainings suggest, while no schedule is set and the player
    /// hasn't declined it.
    var scheduleSuggestion: WeeklySchedule? {
        guard settings.schedule.sessions.isEmpty, !settings.learnedScheduleDismissed else { return nil }
        let sessions = summaries.map { RoutineSession(start: $0.startDate, kind: $0.kind, durationMinutes: $0.activeSeconds / 60) }
        let learned = RoutineLearner.teamSessions(from: sessions, now: Date(), calendar: .current)
        return learned.isEmpty ? nil : WeeklySchedule(sessions: learned)
    }

    func acceptScheduleSuggestion() {
        guard let suggestion = scheduleSuggestion else { return }
        updateSchedule(suggestion)
    }

    func dismissScheduleSuggestion() {
        updateClub { $0.learnedScheduleDismissed = true }
    }

    /// Consent to share full recordings (GPS track and heart rate); withdrawing clears the date.
    func setRecordingSharingConsent(_ given: Bool) {
        updateClub { $0.recordingSharingConsent = given ? Date() : nil }
    }

    static let healthSourceWindowDays = 30

    /// Who wrote sleep in the last 30 days, most nights first.
    var sleepSourceUsage: [HealthSourceUsage] {
        if demo { return Self.demoSourceUsage(nights: true) }
        let since = Calendar.current.date(byAdding: .day, value: -Self.healthSourceWindowDays, to: Date()) ?? Date()
        return HealthSourceSelector.sleepUsage(healthSleepSamples, since: since, calendar: .current)
    }

    /// Who wrote resting heart rate in the last 30 days, most days first.
    var restingSourceUsage: [HealthSourceUsage] {
        if demo { return Self.demoSourceUsage(nights: false) }
        let since = Calendar.current.date(byAdding: .day, value: -Self.healthSourceWindowDays, to: Date()) ?? Date()
        return HealthSourceSelector.restingUsage(healthRestingSamples, since: since, calendar: .current)
    }

    private static func demoSourceUsage(nights: Bool) -> [HealthSourceUsage] {
        let watch = HealthSource(id: "com.apple.health.demo", name: "Apple Watch", isAppleWatch: true)
        let ring = HealthSource(id: "com.ouraring.oura", name: "Oura", isAppleWatch: false)
        return nights ? [HealthSourceUsage(source: watch, count: 19), HealthSourceUsage(source: ring, count: 11)]
                      : [HealthSourceUsage(source: watch, count: 28)]
    }

    /// Matches played: recorded match sessions and fixtures that are over.
    var playedMatches: [PlayedMatch] {
        PlayedMatch.from(sessions: summaries, fixtures: fixtures, now: Date(), calendar: .current)
    }

    var readinessInput: ReadinessInput {
        ReadinessInput(now: Date(), wellness: wellness, sleep: sleepNights, restingHeartRate: restingHeartRate,
                       morningHeartRate: morningHeartRate, morningHRV: morningHRV, matches: playedMatches,
                       sleepProfile: settings.sleepProfile, matchToday: matchToday)
    }

    /// A match is today: a fixture or a recorded match with today's date, or the date the player typed in.
    var matchToday: Bool {
        let calendar = Calendar.current
        let now = Date()
        if let manual = settings.nextMatchDate, calendar.isDate(manual, inSameDayAs: now) { return true }
        if fixtures.contains(where: { calendar.isDate($0.kickoff, inSameDayAs: now) }) { return true }
        return summaries.contains { $0.kind == .match && calendar.isDate($0.startDate, inSameDayAs: now) }
    }

    var readinessContext: ReadinessContext {
        readinessInput.context(calendar: .current)
    }

    /// Worked out once per change of its key (the data, played matches, day, hour, language); Today reads it about ten
    /// times per redraw.
    var readiness: Readiness {
        let input = readinessInput
        let key = input.key(calendar: .current)
        if let readinessCache, readinessCache.key == key { return readinessCache.readiness }
        let light = ReadinessCalculator.evaluate(input, calendar: .current)
        readinessCache = (key, light)
        return light
    }

    /// Cached like `readiness`: Trends reads it on every redraw only to count the days off.
    var recoveryTrends: [RecoverySeries] {
        let input = readinessInput
        let key = input.key(calendar: .current)
        if let recoveryCache, recoveryCache.key == key { return recoveryCache.series }
        let series = RecoveryTrends.all(input, calendar: .current)
        recoveryCache = (key, series)
        return series
    }

    /// The last seven days of the same signs, so their captions count the week only. Cached like the four weeks.
    var recoveryWeek: [RecoverySeries] {
        let input = readinessInput
        let key = input.key(calendar: .current)
        if let recoveryWeekCache, recoveryWeekCache.key == key { return recoveryWeekCache.series }
        let series = RecoveryTrends.all(input, calendar: .current, days: RecoveryTrends.weekDays)
        recoveryWeekCache = (key, series)
        return series
    }

    var warmUpsThisWeek: Int {
        FIFA11Plus.completionsThisWeek(warmUps, now: Date())
    }

    func recordWarmUp() {
        warmUps.append(Date())
        warmUps = Array(warmUps.suffix(200))
        state.saveWarmUps(warmUps)
        rescheduleWarmUpReminders()
        refreshAchievements()
    }

    static let warmUpReminderHour = 9

    func rescheduleWarmUpReminders() {
        guard !demo else { return }
        Reminders.scheduleWarmUps(settings.warmUpReminder ? plannedWarmUpReminders(now: Date()) : [])
    }

    /// The warm-up reminders from `now` on, with the switch taken as on.
    func plannedWarmUpReminders(now: Date) -> [FIFA11Plus.WarmUpReminder] {
        let restToday = painBlocksSuggestions || readiness.ill
        return FIFA11Plus.warmUpReminders(now: now, schedule: settings.schedule,
                                          defaultHour: Self.warmUpReminderHour, completions: warmUps,
                                          matchDays: phoneDay.scheduledMatchDays, teamDays: settings.teamWarmUpDays,
                                          plan: settings.trainingPlan, restDays: restToday ? [now] : [])
    }

    func saveMorningHRV(lnRMSSD: Double, heartRate: Double) {
        let today = Calendar.current.startOfDay(for: Date())
        morningHRV.removeAll { Calendar.current.isStoredDay($0.day, sameDayAs: today) }
        morningHRV.append(DailyValue(day: today, value: lnRMSSD))
        morningHeartRate.removeAll { Calendar.current.isStoredDay($0.day, sameDayAs: today) }
        morningHeartRate.append(DailyValue(day: today, value: heartRate))
        if let cutoff = Calendar.current.date(byAdding: .day, value: -365, to: today) {
            morningHRV.removeAll { $0.day < cutoff }
            morningHeartRate.removeAll { $0.day < cutoff }
        }
        state.saveMorningHRV(morningHRV)
        state.saveMorningHeartRate(morningHeartRate)
        publishWidgetSnapshot()
        refreshAchievements()
    }

    var loadTrend: LoadTrend {
        ReadinessCalculator.loadTrend(loads: trainingMemory.loads,
                                      activity: summaries.map(\.startDate) + activityLog.filter(\.done).map { $0.day(in: .current) }, now: Date())
    }

    /// The day planner's advice before the pain log; the pain screens read its type (S8, `painKeptDay`).
    var plannedAdvice: TrainingAdvice {
        phoneDay.plannedAdvice(readiness: readiness, load: loadTrend, memory: trainingMemory, teamPaused: teamPaused,
                               adjustment: dayAdjustment, plan: planSnapshot)
    }

    var advice: TrainingAdvice {
        phoneDay.advice(planned: plannedAdvice)
    }

    // MARK: Load channels, hard days, leftover fatigue

    /// Learned once per change of the history; SwiftUI reads it many times per screen.
    private var loadState: (calibration: LoadCalibration, memory: TrainingMemory) {
        let now = Date()
        let calendar = Calendar.current
        var hasher = Hasher()
        hasher.combine(summaries)
        hasher.combine(activityLog)
        hasher.combine(wellness)
        hasher.combine(fixtures)
        hasher.combine(restingHeartRate)
        hasher.combine(currentMaxHeartRate)
        hasher.combine(settings.position)
        hasher.combine(settings.loadWeighting)
        hasher.combine(calendar.component(.hour, from: now))
        hasher.combine(calendar.startOfDay(for: now))
        let key = hasher.finalize()
        if let loadCache, loadCache.key == key { return (loadCache.calibration, loadCache.memory) }
        let calibration = LoadCalibration.learn(sessions: summaries, restingHeartRates: restingHeartRate,
                                                maxHeartRate: currentMaxHeartRate, weighting: settings.loadWeighting, position: settings.position,
                                                wellness: wellness, fixtures: fixtures, now: now, calendar: calendar)
        let memory = TrainingMemory.build(sessions: summaries, calibration: calibration, now: now, calendar: calendar,
                                          extras: WorkoutLoad.sessionLoads(activityLog))
        loadCache = (key, calibration, memory)
        return (calibration, memory)
    }

    var loadCalibration: LoadCalibration { loadState.calibration }
    var trainingMemory: TrainingMemory { loadState.memory }

    /// How a session's load was found, its hard minutes and high-speed running.
    func sessionLoadLines(_ id: UUID) -> [String] {
        guard let summary = summaries.first(where: { $0.id == id }) else { return [] }
        let calibration = loadCalibration
        let load = calibration.load(summary)
        var lines = load.lines(calibration: calibration)
        // The rated load is already the number next to the effort buttons.
        if load.source == .rated, !lines.isEmpty { lines.removeFirst() }
        return lines
    }

    /// The effort an unrated session's heart rate suggests; the player's rating buttons mark it, nothing is saved.
    func effortEstimate(_ id: UUID) -> Int? {
        guard let summary = summaries.first(where: { $0.id == id }) else { return nil }
        let calibration = loadCalibration
        return calibration.heartRate(summary).flatMap {
            EffortEstimate.fromHeartRate(trimp: $0.trimp, minutes: summary.recordedSeconds / 60, ratio: calibration.ratio)
        }
    }

    // MARK: Training week

    /// The next seven days: matches, team trainings and, when the player opted in, extra activities.
    var weekPlan: [PlannedDay] {
        var days = phoneDay.weekPlan(readiness: readiness, load: loadTrend, memory: trainingMemory, plan: planSnapshot,
                                     adjustment: trainingAdjustment)
        // Demo screens `todaytraining` and `planstart`: a session planned today whatever the demo's readiness leaves, so its
        // step or row shows.
        if demoScreen == "todaytraining" || demoScreen == "planstart", var planned = days.compactMap({ $0.suggestions.first }).first {
            planned.day = days[0].day
            days[0].suggestions = [planned]
        }
        return days
    }

    /// The calendar week for the strip and its circles; `plan` is `weekPlan`, which callers already have.
    func weekProgress(_ plan: [PlannedDay]) -> WeekProgress {
        phoneDay.weekProgress(week: plan, plan: planSnapshot, adjustment: trainingAdjustment, runs: guidedRuns.runs)
    }

    var weekGoal: PlanWeekTarget? { phoneDay.weekGoal(plan: planSnapshot, adjustment: trainingAdjustment) }

    /// "1 of 3" for the plan's current week: the same sessions as the circles while the plan runs.
    func weekCount(_ current: PlanWeekProgress) -> (done: Int, planned: Int) {
        planSnapshot?.isRunning == true ? weekProgress(weekPlan).total : (done: current.done, planned: current.planned)
    }

    func emptyWeekNote(_ days: [PlannedDay]) -> String? {
        // Demo screen `weekempty`: the demo player has matches and a plan, so the note never comes up by itself.
        if demoScreen == "weekempty" { return TeamLevelStrings.current.emptyWeek(LevelDefaults.fallbackTeamSessions) }
        return phoneDay.emptyWeekNote(days, readiness: readiness, load: loadTrend, memory: trainingMemory, plan: planSnapshot,
                               adjustment: trainingAdjustment)
    }

    func updateSchedule(_ schedule: WeeklySchedule) {
        updateClub { $0.schedule = schedule }
        rescheduleWarmUpReminders()
        rescheduleSupplementReminders()
        rescheduleWeeklyReview()
        rescheduleHomeStrengthReminders()
        receiver.watchSettings = currentWatchSettings(settings)
        syncWatchCatalogue()
    }

    func markActivity(_ suggestion: ActivitySuggestion, done: Bool) {
        activityLog.removeAll { $0.kind == suggestion.kind && Calendar.current.isDate($0.day(in: .current), inSameDayAs: suggestion.day) }
        activityLog.append(ActivityLogEntry(day: suggestion.day, kind: suggestion.kind, done: done, workout: suggestion.workout))
        saveActivityLog()
    }

    // MARK: Extra-workout library

    /// The rules' view of today and the next two weeks (WorkoutRules.swift).
    var workoutPlanner: WorkoutPlanner {
        let calendar = Calendar.current
        let now = Date()
        let state = readiness
        let memory = trainingMemory
        let history = plannerHistory
        let schedule = teamSchedule
        let context = ActivityPlanContext(
            today: now, schedule: schedule, fixtures: fixtures,
            recordedMatches: summaries.filter { $0.kind == .match }.map(\.startDate), manualNextMatch: settings.nextMatchDate,
            available: [], readiness: state.level, lastNightHours: nil, loadWellAbove: false, log: []
        )
        var planner = WorkoutPlanner(
            today: now, calendar: calendar, matchDays: WorkoutPlanner.matchDays(context, calendar: calendar),
            schedule: schedule, readiness: state.level,
            lastNightHours: ReadinessCalculator.lastNightHours(sleepNights, on: now, calendar: calendar),
            soreness: wellness.first { calendar.isStoredDay($0.day, sameDayAs: now) }?.soreness,
            restCeiling: phoneDay.restCeiling(RestDayCall.decide(memory, readiness: state)?.ceiling, readiness: state),
            fatigueLevel: memory.fatigue.level,
            hardDayStreak: memory.hardDays.streak, hardStreakLimit: memory.limits.light, loadRatio: loadTrend.ratio,
            lowLoadTwoWeeks: history.lowLoadTwoWeeks, lastMatch: memory.lastMatch, pain: currentPainLevels, log: activityLog,
            redMornings: history.redMornings
        )
        planner.ill = state.ill
        planner.fatigueWeekPeak = memory.fatigueWeekPeak
        planner.hardExtrasOffDays = history.hardExtrasOffDays
        planner.elevenPlusDays = warmUps + settings.postTrainingWarmUps
        planner.preparationWeeks = planSnapshot?.preparationWeeks(calendar: Trends.weekCalendar()) ?? []
        // G16: the running plan's week reaches the library.
        let snapshot = planSnapshot
        planner.planWeeks = snapshot?.libraryWeeks(calendar: Trends.weekCalendar()) ?? []
        planner.keepUpWithoutIntervals = PlanLibraryLimit.keepUpWithoutIntervals(snapshot, ambition: settings.ambition,
                                                                                 teamPerWeek: settings.schedule.perWeek)
        return planner
    }

    /// The planner's look-back (WORKOUTS.md 3.6 and 3.2 B, PLANNING.md R13): red mornings after logged workouts, two weeks
    /// under the usual load and the days without hard extras after a run of off mornings. Worked out once per hour and per
    /// change of the history; Today redraws read it many times.
    private var plannerHistory: (redMornings: Set<Date>, lowLoadTwoWeeks: Bool, hardExtrasOffDays: Int) {
        let now = Date()
        let calendar = Calendar.current
        var hasher = Hasher()
        hasher.combine(calendar.startOfDay(for: now))
        hasher.combine(calendar.component(.hour, from: now))
        hasher.combine(summaries)
        hasher.combine(fixtures)
        hasher.combine(wellness)
        hasher.combine(sleepNights)
        hasher.combine(restingHeartRate)
        hasher.combine(morningHeartRate)
        hasher.combine(morningHRV)
        hasher.combine(activityLog)
        hasher.combine(settings)
        let key = hasher.finalize()
        if let plannerCache, plannerCache.key == key {
            return (plannerCache.redMornings, plannerCache.lowLoadTwoWeeks, plannerCache.hardExtrasOffDays)
        }
        let red = WorkoutProgression.redMornings(after: activityLog, readiness: readinessInput, calendar: calendar)
        let adjustment = dayAdjustment
        plannerCache = (key, red, adjustment.addBack, adjustment.hardExtrasOffDays)
        return (red, adjustment.addBack, adjustment.hardExtrasOffDays)
    }

    /// Current pain per body region (0–10) from the pain log; it only keeps workouts off a sore area.
    var currentPainLevels: [BodyRegion: Int] { painLog.extrasGate(now: Date(), calendar: .current) }

    /// Max HR with where it came from and the latest plausible 30-15 IFT result with its date and whether it is older than
    /// 12 weeks (G17), for the personal numbers in a workout.
    var workoutAnchors: WorkoutAnchors {
        let test = WorkoutAnchors.latestVIFTTest(summaries)
        return WorkoutAnchors(maxHeartRate: currentMaxHeartRate, maxHeartRateBasis: maxHeartRateBasis, viftKmh: test?.kmh,
                              viftDate: test?.date, viftOld: test.map { WorkoutAnchors.isOld($0.date, now: Date()) } ?? false)
    }

    /// A finished gym set: an extra in the activity log like a library workout (GymRules.logEntry).
    func logActivity(_ entry: ActivityLogEntry) {
        activityLog.append(entry)
        saveActivityLog()
    }

    /// "Done" on a library workout: an extra in the activity log that counts in load and fatigue. Once a day: a watch
    /// result for it that came in while the sheet was open stays, with this effort if the watch sent none.
    /// `again`: it was already done today when the sheet opened, so this is a second one.
    func logWorkout(_ id: WorkoutID, minutes: Int, effort: Int, again: Bool = false) {
        let entry = ActivityLogEntry(day: Date(), kind: id.workout.logKind, done: true, workout: id, minutes: minutes, effort: effort)
        // The watch's unrated result of today gets this effort (`addingDone`): its "How hard was it?" reminder goes (H10).
        let unrated = activityLog.first { $0.awaitsRating && $0.workout == id && Calendar.current.isDateInToday($0.day) }
        let updated = again ? activityLog + [entry] : entry.addingDone(to: activityLog, calendar: .current)
        guard updated != activityLog else { return }
        activityLog = updated
        saveActivityLog()
        if let unrated, !demo { EffortReminder.cancelGuided(id, end: unrated.day) }
    }

    /// "Start on watch": the workout at today's level with the personal numbers, queued for the watch, then the
    /// watch app woken to show it (`GuidedLaunch`).
    func sendToWatch(_ id: WorkoutID, goal: WorkoutGoal? = nil) async -> GuidedLaunchOutcome {
        if demo {
            sentToWatch[id] = Date()
            return .opened
        }
        guard receiver.isPaired else { return .notPaired }
        let planner = workoutPlanner
        guard let plan = planner.watchPlan(id, goal: goal, anchors: workoutAnchors), receiver.send(plan) else { return .appMissing }
        if planner.isDoneToday(id) {
            updateWithoutReindex { $0.repeatPlans = Array(($0.repeatPlans + [plan.id]).suffix(20)) }
        }
        sentToWatch[id] = Date()
        return await WatchAppLauncher.open(plan.activity)
    }

    func noteSentToWatch(_ id: WorkoutID) { sentToWatch[id] = Date() }

    /// The planner the builder of combined runs asks; the demo has no match near, so its screen shows the choice.
    var combinePlanner: WorkoutPlanner {
        demo ? WorkoutPlanner(today: Date(), calendar: .current, matchDays: [], schedule: WeeklySchedule(sessions: []), readiness: .green)
            : workoutPlanner
    }

    /// "Start on watch" for several runs in one session (`CombineRunsView`).
    func sendToWatch(parts: [WorkoutID]) async -> GuidedLaunchOutcome {
        if demo { return .opened }
        guard receiver.isPaired else { return .notPaired }
        guard let plan = workoutPlanner.guidedPlan(parts, anchors: workoutAnchors), receiver.send(plan) else { return .appMissing }
        for id in parts { sentToWatch[id] = Date() }
        return await WatchAppLauncher.open(plan.activity)
    }

    /// The phone never hears when the player discards the workout on the watch, so after "Start on watch" its
    /// page keeps Done for the rest of the day only with a note that the watch logs it.
    func sentToWatchToday(_ id: WorkoutID) -> Bool {
        sentToWatch[id].map { Calendar.current.isDateInToday($0) } ?? false
    }

    /// A watch attempt at it is in today's log: the button says "again" also after the app was relaunched.
    func triedOnWatchToday(_ id: WorkoutID) -> Bool {
        activityLog.contains { $0.isWatchAttempt && $0.workout == id && Calendar.current.isDateInToday($0.day) }
    }

    /// A guided workout finished on the watch: logged like "Done", so it counts in load and fatigue. A workout the
    /// player already logged with Done that day is not logged again. Without an effort the phone asks for one later (H10).
    func logGuidedResult(_ result: GuidedResult) {
        let updated = result.adding(to: activityLog, calendar: .current, again: settings.repeatPlans.contains(result.planID) || result.again == true)
        guard updated != activityLog else { return }
        // A better result replaced an attempt of the day: its effort reminder is obsolete.
        if !demo {
            for old in activityLog where old.awaitsRating && !updated.contains(old) {
                if let workout = old.workout { EffortReminder.cancelGuided(workout, end: old.day) }
            }
        }
        activityLog = updated
        saveActivityLog()
        // H10: no effort from the watch: ask for it later, as after a match.
        // A combined session asks once, under its last workout, which carries the end time.
        if !demo, let last = result.logEntries.last, last.awaitsRating, let workout = last.workout {
            EffortReminder.scheduleGuided(workout, end: result.end, minutes: result.minutes)
        }
    }

    /// H10: the effort (and the minutes) given afterwards for a guided workout the watch logged without one. From then on it
    /// counts in load and fatigue. Nothing happens when the entry changed meanwhile.
    func rateGuidedWorkout(_ entry: ActivityLogEntry, minutes: Int, effort: Int) {
        let updated = entry.rated(effort: effort, minutes: minutes, in: activityLog)
        guard updated != activityLog else { return }
        activityLog = updated
        saveActivityLog()
        if let session = entry.gym?.session { rateGymSession(session, effort: effort, minutes: minutes) }
        if !demo, let last = entry.sessionEntries(in: activityLog).last, let workout = last.workout {
            EffortReminder.cancelGuided(workout, end: last.day)
        }
    }

    // MARK: Mobility and yoga sets

    /// "Done" on a mobility set: logged as mobility with the set, so it counts in the load (MOBILITY.md). Once a day:
    /// a watch result for the same set that came in while the sheet was open wins.
    func logMobility(_ key: MobilitySetKey, minutes: Int, effort: Int) {
        let entry = ActivityLogEntry(day: Date(), kind: .mobility, done: true, minutes: minutes, effort: effort, mobility: key)
        let updated = entry.addingDone(to: activityLog, calendar: .current)
        guard updated != activityLog else { return }
        activityLog = updated
        saveActivityLog()
    }

    /// "Start on watch" for a set: the set as today's pain gate leaves it, every block timed.
    func sendMobilityToWatch(_ key: MobilitySetKey) async -> GuidedLaunchOutcome {
        if demo {
            mobilitySentToWatch[key.set] = Date()
            return .opened
        }
        guard receiver.isPaired else { return .notPaired }
        let plan = GuidedPlanner.mobilityPlan(workoutPlanner.mobilitySet(key.set, key.length))
        guard receiver.send(plan) else { return .appMissing }
        mobilitySentToWatch[key.set] = Date()
        return await WatchAppLauncher.open(plan.activity)
    }

    func mobilitySentToWatchToday(_ id: MobilitySetID) -> Bool {
        mobilitySentToWatch[id].map { Calendar.current.isDateInToday($0) } ?? false
    }

    func undoActivity(_ entry: ActivityLogEntry) {
        if !demo, entry.awaitsRating, let workout = entry.workout { EffortReminder.cancelGuided(workout, end: entry.day) }
        activityLog.removeAll { $0 == entry }
        if let run = entry.healthRun {
            var runs = guidedRuns
            runs.uncount(run)
            saveGuidedRuns(runs)
        }
        saveActivityLog()
    }

    func replaceActivityLog(_ log: [ActivityLogEntry]) {
        activityLog = log
        saveActivityLog()
    }

    private func saveActivityLog() {
        defer { syncWatchCatalogue() }
        // An entry the player just logged may stand for a run from Apple Health. A restore brings the log before its runs.
        activityLog = withHealthRuns(activityLog, removesOrphans: false)
        activityLog = ActivityLogRetention.retained(activityLog, now: Date(), calendar: .current)
        refreshAchievements()
        rescheduleMissedDayReminders()
        rescheduleHomeStrengthReminders()
        guard savesEntries else { return }
        state.saveActivityLog(activityLog)
    }

    /// Settings for the watch, with the team's trainings, the weeks a break plan pauses them and the next two weeks of matches
    /// for the start prompt.
    /// `loaded`: the summaries `reload()` just read, so the anchors need no second decode of every summary.
    private func currentWatchSettings(_ settings: AppSettings, loaded: [SessionSummary]? = nil) -> WatchSettings {
        let analysis = loaded.map { library.context(now: Date(), settings: settings, summaries: $0) }
            ?? (try? library.context(now: Date(), settings: settings))
        var day = phoneDay
        day.settings = settings
        var watch = day.watchSettings(maxHeartRate: currentMaxHeartRate, analysis: analysis, weekCalendar: Trends.weekCalendar())
        // The ratio and resting heart rate of the load, so the watch's pickers open on the same estimate. No wellness: the
        // fatigue fit is not needed for it.
        watch.effortScale = EffortScale(LoadCalibration.learn(
            sessions: loaded ?? summaries, restingHeartRates: restingHeartRate, maxHeartRate: currentMaxHeartRate,
            weighting: settings.loadWeighting, now: Date(), calendar: .current))
        watch.healthAsked = HealthAccess.asked
        let locked = plusAccess.locked
        watch.plusLocked = locked.isEmpty ? nil : locked
        return watch
    }

    // MARK: Personal insights

    var insightInput: PersonalInsightInput {
        PersonalInsightInput(today: Date(), wellness: wellness, sleep: sleepNights, restingHeartRate: restingHeartRate,
                             morningHRV: morningHRV, sessions: summaries, fixtures: fixtures, warmUps: warmUps,
                             warmUpReminder: settings.warmUpReminder, advice: advice, morningHeartRate: morningHeartRate, memory: trainingMemory, load: loadTrend,
                             sleepProfile: settings.sleepProfile, matchToday: matchToday)
    }

    func personalInsight(_ id: String) -> PersonalInsight? {
        PersonalInsights.insight(id, insightInput, calendar: .current)
    }

    /// The rows under the readiness signs read neither the day advice nor the training memory, so their input leaves
    /// both out: `insightInput` worked out a whole advice for every row of every Today redraw (PERFORMANCE.md).
    func personalHint(component id: String) -> String? {
        let input = PersonalInsightInput(today: Date(), wellness: wellness, sleep: sleepNights, restingHeartRate: restingHeartRate,
                                         morningHRV: morningHRV, sessions: summaries, fixtures: fixtures, warmUps: warmUps,
                                         warmUpReminder: settings.warmUpReminder, morningHeartRate: morningHeartRate,
                                         sleepProfile: settings.sleepProfile, matchToday: matchToday)
        return PersonalInsights.rowHint(component: id, input, calendar: .current)
    }

    /// The last 14 nights as charts for the Sleep sheet.
    func bloodOxygen(now: Date) -> BloodOxygenReport {
        BloodOxygen.report(samples: sleepMeasurements[.oxygenSaturation] ?? [], nights: sleepNights, now: now, calendar: .current)
    }

    var sleepDetailCharts: SleepDetailCharts {
        SleepDetailChartBuilder.build(today: Date(), nights: sleepNights, restingHeartRate: restingHeartRate, samples: sleepMeasurements,
                                      usualHours: recoverySeries("sleep")?.points.last?.usual, calendar: .current)
    }

    /// Last night's sleep stages against the player's usual range, for the Sleep sheet.
    var sleepStageReport: SleepStageReport {
        SleepStages.report(PersonalInsightInput(today: Date(), wellness: wellness, sleep: sleepNights, sessions: summaries,
                                                fixtures: fixtures, sleepProfile: settings.sleepProfile), calendar: .current)
    }

    // MARK: Achievements

    /// Re-evaluates from the history, saves new unlock dates and the levels' ledger without reindexing
    /// the library and queues the newest fresh unlock, level or challenge for the toast.
    func refreshAchievements() {
        let report = Achievements.evaluate(achievementInput(), calendar: .current)
        achievementReport = report
        if settings.achievementDates != report.saved || settings.achievementLedger != report.ledger {
            settings.achievementDates = report.saved
            settings.achievementLedger = report.ledger
            state.saveSettings(settings)
        }
        if let fresh = report.celebrations.last {
            celebration = fresh
        }
    }

    private func achievementInput() -> AchievementInput {
        AchievementInput(
            today: Date(), sessions: summaries, wellness: wellness, sleep: sleepNights, morningHRV: morningHRV,
            warmUps: warmUps, hasPitch: settings.pitches.contains { $0.source != .estimated },
            saved: settings.achievementDates, activities: activityLog,
            videoTests: videoTests.jumps.map(\.date) + videoTests.sprints.map(\.date), fixtures: fixtures.map { $0.kickoff(in: .current) },
            pain: settings.painLogConsent == nil ? [] : painLog.entries, plan: settings.trainingPlan,
            position: settings.position, extrasOn: settings.suggestExtraActivities,
            community: communityProgress, ledger: settings.achievementLedger
        )
    }

    /// Swaps one of this month's challenges for the next candidate (once a month, `ChallengeStatus.swapTo`); the new one counts from
    /// the start of the month. Stored with the month's challenges, so it goes with the backup.
    func swapChallenge(_ kind: ChallengeKind) {
        guard let ledger = Achievements.swapChallenge(kind, input: achievementInput(), calendar: .current) else { return }
        settings.achievementLedger = ledger
        state.saveSettings(settings)
        refreshAchievements()
    }

    /// The community facts for its badges, only while the player shares: no badge asks anyone to start.
    private var communityProgress: CommunityProgress? {
        guard community.isSharing, let profile = community.profile, let joined = profile.consentedAt else { return nil }
        var friends: [UUID: Date] = [:]
        for request in community.graph.requests where request.status == .accepted {
            guard request.from == profile.id || request.to == profile.id else { continue }
            let other = request.from == profile.id ? request.to : request.from
            friends[other] = min(friends[other] ?? request.date, request.date)
        }
        return CommunityProgress(joinedOn: joined, competitionSince: profile.isInCompetitionComparison ? joined : nil,
                                 friendsSince: Array(friends.values))
    }

    func openAchievements() {
        celebration = nil
        tab = .form
        formPath = [.achievements]
    }

    // MARK: Fixtures

    var nextFixture: Fixture? {
        MatchSchedule.nextFixture(fixtures, now: Date())
    }

    /// Club and fixture fields change nothing in the analysis, so typing in them skips the reindex.
    func updateClub(_ change: (inout AppSettings) -> Void) {
        var next = settings
        change(&next)
        guard next != settings else { return }
        let sourceChanged = next.fixtureSource != settings.fixtureSource || next.fixtureCalendarID != settings.fixtureCalendarID
        let calendarChanged = sourceChanged || next.fixtureCalendarURL != settings.fixtureCalendarURL || next.club != settings.club
        let planChanged = next.trainingPlan != settings.trainingPlan
        if planChanged, let ledger = next.achievementLedger {
            // O2: the days the outgoing break plan paused stay paused after it is stopped or replaced.
            next.achievementLedger = ledger.recordingBreak(settings.trainingPlan, today: Date(), calendar: .current)
        }
        settings = next
        state.saveSettings(next)
        community.settingsChanged(next)
        if sourceChanged {
            Task { await findFixtureCalendar(force: true) }
        }
        if calendarChanged {
            // L22: the teams belong to the calendar and the club loaded last.
            fixtureTeams = []
            loadedFixtureEvents = nil
        }
        if planChanged {
            // A break plan pauses the team: the Sunday reminder, the warm-up reminders and the watch's training-time
            // prompts follow it.
            rescheduleWeeklyReview()
            rescheduleWarmUpReminders()
            rescheduleMissedDayReminders()
            receiver.watchSettings = currentWatchSettings(next)
            refreshAchievements()
        }
    }

    /// Looks through the iPhone's calendars for the one with the matches, while none is set up. Only
    /// with calendar access the player already granted; titles and times stay on the phone.
    func findFixtureCalendar(force: Bool = false) async {
        guard !demo else { return }
        let needed: Bool
        switch settings.fixtureSource {
        case nil: needed = true
        case .deviceCalendar?: needed = settings.fixtureCalendarID == nil
        default: needed = false
        }
        guard needed, FixtureSync.hasCalendarAccess else {
            calendarSuggestion = nil
            return
        }
        if !force, let last = lastCalendarScan, Date().timeIntervalSince(last) < 30 * 60 { return }
        lastCalendarScan = Date()
        let now = Date()
        let dismissed = Set(UserDefaults.standard.stringArray(forKey: Self.dismissedCalendarsKey) ?? [])
        let candidates = await Task.detached(priority: .utility) {
            FixtureCalendarDetector.candidates(FixtureSync.scanCalendars(around: now))
        }.value
        calendarSuggestion = candidates.first { !dismissed.contains($0.calendarID) }
    }

    func useSuggestedCalendar(_ suggestion: FixtureCalendarSuggestion) {
        calendarSuggestion = nil
        updateClub { settings in
            settings.fixtureSource = .deviceCalendar
            settings.fixtureCalendarID = suggestion.calendarID
            if settings.club?.isEmpty ?? true { settings.club = suggestion.club }
        }
        Task { await refreshFixtures(force: true) }
    }

    func dismissCalendarSuggestion() {
        guard let suggestion = calendarSuggestion else { return }
        calendarSuggestion = nil
        guard !demo else { return }
        let dismissed = (UserDefaults.standard.stringArray(forKey: Self.dismissedCalendarsKey) ?? []) + [suggestion.calendarID]
        UserDefaults.standard.set(Array(dismissed.suffix(20)), forKey: Self.dismissedCalendarsKey)
    }

    private static let dismissedCalendarsKey = "dismissedFixtureCalendars"

    /// Downloads the calendar link or reads the iPhone calendar. `force` skips the half-hour throttle.
    func refreshFixtures(force: Bool = false) async {
        await findFixtureCalendar()
        guard !demo, let source = settings.fixtureSource else { return }
        if !force, let last = lastFixtureRefresh, Date().timeIntervalSince(last) < 30 * 60 { return }
        let kept = fixtures.filter { $0.source == .manual || $0.source == source }
        guard source != .manual else {
            saveFixtures(kept)
            fixtureMessage = nil
            fixtureTeams = []
            return
        }
        let requestedLink = settings.fixtureCalendarURL
        let requestedCalendar = settings.fixtureCalendarID
        do {
            let events: [CalendarEvent]
            switch source {
            case .calendarLink:
                guard let url = FixtureSync.feedURL(settings.fixtureCalendarURL ?? "") else {
                    fixtureMessage = String(localized: "Paste a calendar link that starts with https:// or webcal://.")
                    return
                }
                events = try await FixtureSync.download(url)
            case .deviceCalendar:
                guard let id = settings.fixtureCalendarID else {
                    fixtureMessage = String(localized: "Choose the calendar with your matches.")
                    return
                }
                events = FixtureSync.events(calendarID: id, around: Date())
            case .manual:
                return
            }
            guard settings.fixtureSource == source, settings.fixtureCalendarURL == requestedLink,
                  settings.fixtureCalendarID == requestedCalendar else { return }
            if settings.club?.isEmpty ?? true, let club = FixtureCalendarDetector.club(in: events.map(\.summary)) {
                updateClub { $0.club = club }
            }
            loadedFixtureEvents = (source, events)
            applyFixtureEvents(events, source: source)
        } catch {
            fixtureMessage = String(localized: "The calendar could not be loaded. Check the link and your connection.")
        }
    }

    /// Turns the loaded calendar into fixtures. L22: finds the club's teams in it for the "Your team" choice, keeps the
    /// chosen team only while the calendar has it (spelled as the calendar spells it now), and counts that team's matches,
    /// or every team's without a choice.
    private func applyFixtureEvents(_ events: [CalendarEvent], source: FixtureSource) {
        let club = settings.club ?? ""
        let teams = ClubTeams.teams(in: events, club: club)
        fixtureTeams = teams
        if let chosen = settings.fixtureTeam {
            let found = teams.first { ClubTeams.sameTeam($0.name, chosen) }?.name
            if found != chosen { updateClub { $0.fixtureTeam = found } }
        }
        let incoming = Fixtures.fixtures(from: events, club: club, team: settings.fixtureTeam,
                                         competition: settings.competition, source: source)
        // Taken again after the download: a match the player added meanwhile must stay.
        let current = fixtures.filter { $0.source == .manual || $0.source == source }
        saveFixtures(Fixtures.replacing(source, in: current, with: incoming))
        lastFixtureRefresh = Date()
        fixtureMessage = incoming.isEmpty
            ? String(localized: "No matches found in this calendar. Football Buddy looks for titles with both teams, like \"Home - Away\".")
            : nil
    }

    /// L22: the player's team in a club-wide calendar; `nil` ("All teams") counts every team of the club. Applied at once
    /// to the calendar loaded last, else with a fresh load.
    func chooseFixtureTeam(_ team: String?) {
        guard team != settings.fixtureTeam else { return }
        updateClub { $0.fixtureTeam = team }
        if let loaded = loadedFixtureEvents, loaded.source == settings.fixtureSource {
            applyFixtureEvents(loaded.events, source: loaded.source)
        } else {
            Task { await refreshFixtures(force: true) }
        }
    }

    func saveFixture(_ fixture: Fixture) {
        var next = fixtures.filter { $0.id != fixture.id }
        next.append(fixture)
        saveFixtures(next)
    }

    func addFixtures(_ new: [Fixture]) {
        saveFixtures(fixtures + new)
    }

    func deleteFixture(_ id: String) {
        saveFixtures(fixtures.filter { $0.id != id })
    }

    private func saveFixtures(_ list: [Fixture]) {
        fixtures = list.sorted { $0.kickoff < $1.kickoff }
        Reminders.kickoffs = QuietBeforeKickoff.kickoffs(fixtures, now: Date())
        state.saveFixtures(fixtures)
        receiver.watchSettings = currentWatchSettings(settings)
        publishWidgetSnapshot()
        rescheduleBedtimeReminders()
        rescheduleSupplementReminders()
        rescheduleWarmUpReminders()
        rescheduleWeeklyReview()
        rescheduleCheckInReminder()
        rescheduleWhenWherePlan()
        rescheduleHomeStrengthReminders()
        if fillFromFixtures(summaries.filter { $0.kind == .match }.map(\.id)) {
            reload()
        }
    }

    /// Matches get what the fixtures know: opponent, name, home/away and competition once, the score as
    /// soon as the calendar title carries it. Runs when a match arrives and whenever the fixtures change.
    /// Returns whether a session changed; the caller reloads.
    private func fillFromFixtures(_ ids: [UUID]) -> Bool {
        guard !demo, !fixtures.isEmpty else { return false }
        var changed = false
        for id in ids {
            guard var record = try? library.store.record(id), record.kind == .match else { continue }
            let original = record.details
            if let filled = FixtureAutofill.fill(record, fixtures: fixtures, calendar: .current) {
                record.details = filled
            }
            if let scored = FixtureAutofill.laterScore(record, fixtures: fixtures, calendar: .current) {
                record.details = scored
            }
            guard record.details != original,
                  (try? library.updateDetails(id, details: record.details, settings: settings, now: Date())) != nil else { continue }
            invalidate(id)
            changed = true
        }
        return changed
    }

    /// The card's picker shows only the day, so the clock time the date came with ("Set date" takes now + 3 days) is not a
    /// kickoff: kept at midnight, it never reads as one (watch start prompt, after-training card).
    func setNextMatch(_ date: Date?) {
        update { $0.nextMatchDate = date.map { Calendar.current.startOfDay(for: $0) } }
    }

    // MARK: Sessions

    func reload() {
        let loaded = try? library.summaries()
        summaries = loaded ?? []
        scheduleCloudBackup()
        publishWidgetSnapshot()
        refreshAchievements()
        // A new or deleted session moves the top speed the watch's sprint count uses.
        syncWatchSettings(loaded: loaded)
    }

    /// Sends the watch its settings again when they changed without a settings edit: the sessions or a camera sprint
    /// moved the anchors, or time did (the next two weeks of matches, the break plan's pause, an aerobic speed that
    /// got too old). Called on every return to the app, so a phone app kept in memory for days does not leave the
    /// watch with what was true when it last launched.
    func syncWatchSettings(loaded: [SessionSummary]? = nil) {
        let watch = currentWatchSettings(settings, loaded: loaded)
        if receiver.watchSettings != watch { receiver.watchSettings = watch }
        syncWatchCatalogue()
    }

    private static let failedTransfersKey = "failedTransfers"
    @ObservationIgnored private var failedTransfers: [String] = UserDefaults.standard.stringArray(forKey: failedTransfersKey) ?? []

    private func noteSaveStatus() {
        saveFailed = saveStatus.failed || painStore.status.failed
    }

    /// An unreadable or unsaved file stays unacknowledged, so the watch keeps it and resends it (a newer
    /// watch version may write a schema this phone does not know yet); the error shows once.
    func ingest(_ data: Data, transferID: String?) {
        let key = transferID ?? "bytes-\(data.count)-\(data.prefix(48).base64EncodedString())"
        // Taken and confirmed before but not on the phone now: the player deleted it, and a watch that has not seen the
        // confirmation yet sends it again.
        if let transferID, let id = UUID(uuidString: transferID), receiver.hasAcknowledged(id),
           !summaries.contains(where: { $0.id == id }) {
            receiver.acknowledge(id)
            return
        }
        do {
            let ingested = try library.ingest(TransferCompression.decompress(data), settings: settings, now: Date())
            if keepsSessions { receiver.acknowledge(ingested.id) }
            // Until reload() below, `summaries` lists the sessions from before this transfer.
            let isNew = !summaries.contains(where: { $0.id == ingested.id })
            let replaced = !demo && isNew ? replaceImportedCopy(with: ingested) : nil
            let summary = replaced?.summary ?? ingested
            if !demo, isNew, replaced?.effortFromImport != true {
                if summary.effort == nil {
                    EffortReminder.schedule(for: summary.id, start: summary.startDate)
                } else {
                    saveWatchEffortToHealth(summary)
                }
            }
            Task { await autoAssignPitch(summary.id) }
            queueWeather(summary.id)
            if failedTransfers.contains(key) {
                failedTransfers.removeAll { $0 == key }
                UserDefaults.standard.set(failedTransfers, forKey: Self.failedTransfersKey)
            }
            _ = fillFromFixtures([summary.id])
            reload()
            refineSprintStarts(with: summary.id)
            sendToKickFolder(arrived: summary.id)
            if isNew {
                offerDiary(for: summary.id)
                let summaries = self.summaries
                Task { await community.publishWeeksQuietly(from: summaries) }
            }
        } catch {
            Self.log.error("Session transfer \(key, privacy: .public) not taken: \(String(describing: error), privacy: .public)")
            guard !failedTransfers.contains(key) else { return }
            failedTransfers.append(key)
            failedTransfers = Array(failedTransfers.suffix(50))
            UserDefaults.standard.set(failedTransfers, forKey: Self.failedTransfersKey)
            errorMessage = error is SessionNotSaved
                ? String(localized: "A session from the watch could not be saved. Free up space on the iPhone; the watch keeps it and sends it again.")
                : String(localized: "A session from the watch could not be read. The watch keeps it and sends it again; updating Football Buddy on the iPhone may help.")
        }
    }

    /// A new session from the watch that an imported file already holds (`ActivityFile.importRepeated`) takes the
    /// import's place, so its load counts once; what the player entered on the import moves over. An effort that
    /// came from the import already went to Health with it, unless it was still waiting there.
    private func replaceImportedCopy(with summary: SessionSummary) -> (summary: SessionSummary, effortFromImport: Bool)? {
        guard let watch = try? library.store.record(summary.id),
              let copy = ActivityFile.importRepeated(by: watch, among: summaries, isImported: { id in
                  (try? library.store.record(id)).map(ActivityFile.isImported) ?? false
              }),
              let imported = try? library.store.record(copy.id) else { return nil }
        let details = ActivityFile.carryingEntries(of: imported.details, onto: watch.details, kind: watch.kind)
        let effortFromImport = watch.details.effort == nil && details.effort != nil
        let healthWaiting = pendingEfforts.contains { $0.sessionID == copy.id }
        var updated = summary
        if details != watch.details {
            guard let saved = try? library.updateDetails(summary.id, details: details, settings: settings, now: Date()) else { return nil }
            updated = saved
        }
        delete(copy.id)
        if effortFromImport, healthWaiting, let effort = updated.effort {
            queueEffortForHealth(updated, effort: effort)
        }
        errorMessage = String(localized: "The watch's recording replaced the imported session from the same time. What you entered on it stays.")
        return (updated, effortFromImport)
    }

    private static let log = os.Logger(subsystem: "app.footballbuddy.player", category: "sync")

    func summary(_ id: UUID) -> SessionSummary? {
        summaries.first { $0.id == id }
    }

    func session(_ id: UUID) -> (record: SessionRecord, analysis: SessionAnalysis)? {
        _ = cacheRevision
        if let cached = cache[id] { return cached }
        guard let opened = try? library.open(id, settings: settings, now: Date()) else { return nil }
        cache[id] = opened
        return opened
    }

    /// `kind`: the Details sheet's Match / Training choice (decision Z16). Another kind saves the session again as
    /// that kind, so the season, per-90 numbers, card, badges and the comparison count it anew; a new match gets
    /// what the fixtures know, as one arriving from the watch.
    func updateDetails(_ id: UUID, details: SessionDetails, kind: SessionKind? = nil) {
        do {
            let stored = try? library.store.record(id)
            let previousEffort = stored?.details.effort
            let newKind = kind == stored?.kind ? nil : kind
            let summary: SessionSummary
            if let newKind {
                summary = try library.changeKind(id, to: newKind, details: details, settings: settings, now: Date())
            } else {
                summary = try library.updateDetails(id, details: details, settings: settings, now: Date())
            }
            invalidate(id)
            if newKind == .match {
                _ = fillFromFixtures([id])
            }
            reload()
            updateSprintTemperatures(from: id)
            if details.effort != nil {
                EffortReminder.cancel(id)
            }
            if let effort = details.effort, effort != previousEffort {
                queueEffortForHealth(summary, effort: effort)
            }
            if newKind != nil {
                let summaries = self.summaries
                Task { await community.publishWeeksQuietly(from: summaries) }
            }
        } catch {
            errorMessage = String(localized: "The details could not be saved.")
        }
    }

    /// The edit of the time on the pitch (package D1): saved and analysed again from the new stretches. `nil` when saved,
    /// else the rule the stretches broke; nothing is saved then.
    @discardableResult
    func saveRecordingEdit(_ id: UUID, stretches: [ActiveInterval]) -> RecordingEdit.Refusal? {
        do {
            try library.editRecording(id, stretches: stretches, settings: settings, now: Date())
            invalidate(id)
            reload()
            return nil
        } catch let refusal as RecordingEdit.Refusal {
            return refusal
        } catch {
            errorMessage = String(localized: "The details could not be saved.")
            return nil
        }
    }

    /// The Details sheet: only the fields changed in the sheet go onto the session as it is now, so
    /// a pitch found on the map or an effort from the watch that arrived meanwhile stays. `kind` is the sheet's
    /// Match / Training choice (decision Z16).
    func saveDetailsEdit(_ id: UUID, original: SessionDetails, edited: SessionDetails, kind: SessionKind? = nil) {
        guard let current = (try? library.store.record(id))?.details else { return }
        updateDetails(id, details: SessionDetailsEdit.apply(original: original, edited: edited, to: current), kind: kind)
    }

    /// The player says the heatmap and zones show the attacking direction the wrong way round.
    func swapAttackingDirection(_ id: UUID) {
        guard var details = session(id)?.record.details else { return }
        details.attackingDirectionFlipped = details.attackingDirectionFlipped == true ? nil : true
        updateDetails(id, details: details)
    }

    /// Effort the player picked on the watch right after the session goes to Health like one
    /// entered on the phone; only on the first arrival, not on the watch's resends.
    private func saveWatchEffortToHealth(_ summary: SessionSummary) {
        guard let effort = summary.effort else { return }
        queueEffortForHealth(summary, effort: effort)
    }

    // MARK: Effort to Health

    private static let pendingEffortsKey = "pendingHealthEfforts"
    /// Device-local retry list: it is about this phone's Health store, not the player's data.
    @ObservationIgnored private var pendingEfforts: [PendingEffort] = UserDefaults.standard.data(forKey: AppModel.pendingEffortsKey)
        .flatMap { try? JSONDecoder().decode([PendingEffort].self, from: $0) } ?? []
    @ObservationIgnored private var flushingEfforts = false

    private func queueEffortForHealth(_ summary: SessionSummary, effort: Int) {
        guard !demo, settings.saveToHealth else { return }
        let item = PendingEffort(sessionID: summary.id, effort: effort, start: summary.startDate,
                                 end: summary.startDate.addingTimeInterval(max(summary.activeSeconds, 60)),
                                 isFitnessTest: summary.fitnessTest != nil, addedAt: Date())
        pendingEfforts = PendingEfforts.adding(item, to: pendingEfforts)
        savePendingEfforts()
        flushPendingEfforts()
    }

    /// Writes waiting ratings to Health. Permission is asked only while the app is in front, so a
    /// rating that arrives from the watch in the background is written the next time the app opens.
    func flushPendingEfforts() {
        guard !demo, settings.saveToHealth, !flushingEfforts else { return }
        pendingEfforts = PendingEfforts.pruned(pendingEfforts, now: Date())
        guard !pendingEfforts.isEmpty else {
            savePendingEfforts()
            return
        }
        flushingEfforts = true
        let mayAsk = UIApplication.shared.applicationState == .active
        let waiting = pendingEfforts
        Task {
            for item in waiting {
                let outcome = await HealthWriter.saveEffort(item.effort, sessionStart: item.start, sessionEnd: item.end,
                                                            fitnessTest: item.isFitnessTest, mayAskPermission: mayAsk)
                pendingEfforts = PendingEfforts.after(outcome, tried: item, in: pendingEfforts, now: Date())
            }
            savePendingEfforts()
            flushingEfforts = false
            if !PendingEfforts.queued(since: waiting, in: pendingEfforts).isEmpty { flushPendingEfforts() }
        }
    }

    private func savePendingEfforts() {
        guard !demo, let data = try? JSONEncoder().encode(pendingEfforts) else { return }
        UserDefaults.standard.set(data, forKey: Self.pendingEffortsKey)
    }

    private func forgetOpenedSessions() {
        cache.removeAll()
        cacheRevision += 1
    }

    /// Forgets what was worked out for a session, so the next read sees its current kind and data.
    private func invalidate(_ id: UUID) {
        cache[id] = nil
        cacheRevision += 1
        halfTimeSplits[id] = nil
    }

    /// A match planned in halves but recorded as one, with a long stillness in the middle.
    func halfTimeSplit(_ id: UUID) -> HalfTimeSplit? {
        guard !dismissedSplits.contains(id.uuidString) else { return nil }
        if let known = halfTimeSplits[id] { return known }
        let split = session(id).flatMap { HalfTimeFinder.suggest($0.record) }
        halfTimeSplits[id] = split
        return split
    }

    func applyHalfTimeSplit(_ split: HalfTimeSplit, to id: UUID) {
        guard let record = session(id)?.record else { return }
        do {
            try library.save(HalfTimeFinder.apply(split, to: record), settings: settings, now: Date())
            invalidate(id)
            reload()
        } catch {
            errorMessage = String(localized: "The details could not be saved.")
        }
    }

    func dismissHalfTimeSplit(_ id: UUID) {
        dismissedSplits.insert(id.uuidString)
        if savesEntries { state.saveDismissedHalfTimeSplits(dismissedSplits.sorted()) }
    }

    func delete(_ id: UUID) {
        try? library.delete(id)
        EffortReminder.cancel(id)
        pendingEfforts = PendingEfforts.removing(id, from: pendingEfforts)
        savePendingEfforts()
        invalidate(id)
        closeScreens(of: id)
        reload()
    }

    /// A deleted session's screens leave every tab, with what was pushed on top of them: deleting from
    /// Records or Today must not leave the player on an empty Details screen.
    func closeScreens(of id: UUID) {
        func trimmed(_ path: [Route]) -> [Route] {
            path.firstIndex { $0.sessionID == id }.map { Array(path.prefix($0)) } ?? path
        }
        todayPath = trimmed(todayPath)
        sessionsPath = trimmed(sessionsPath)
        trainingPath = trimmed(trainingPath)
        formPath = trimmed(formPath)
        mePath = trimmed(mePath)
    }

    /// "Delete all data": sessions, check-ins, the pain log, morning HRV, warm-ups, the activity log,
    /// badges and the card photo, also the copies the running store does not read. Settings, pitches and
    /// fixtures stay; saved backups, Apple Health and the watch are not touched (docs/PRIVACY.md).
    func deleteAll() {
        deletions &+= 1
        finishPendingDelete()
        cancelRestore()
        if !demo { UserDefaults.standard.removeObject(forKey: Self.unreadableRowsKey) }
        deletePainLog()
        updateWithoutReindex { $0.myRuns.deleteAll() }
        if !demo {
            RepRecordingFolder.deleteAll()
            KickRecordingFolder.deleteAll()
            forgetKickFolder()
        }
        Self.removeTemporaryExports()
        if !demo { Persistence.removeInactiveCopies(running: storeKind) }
        saveVideoTests(VideoTestLog())
        saveGymLog(GymLog())
        saveGuidedRuns(GuidedRunLog())
        saveGymSession(nil)
        for id in storedSessionIDs() {
            try? library.delete(id)
            EffortReminder.cancel(id)
        }
        forgetOpenedSessions()
        halfTimeSplits.removeAll()
        pendingEfforts = []
        savePendingEfforts()
        wellness = []
        morningHRV = []
        morningHeartRate = []
        warmUps = []
        for entry in activityLog where entry.awaitsRating {
            if let workout = entry.workout { EffortReminder.cancelGuided(workout, end: entry.day) }
        }
        activityLog = []
        state.saveWellness(wellness)
        state.saveMorningHRV(morningHRV)
        state.saveMorningHeartRate(morningHeartRate)
        state.saveWarmUps(warmUps)
        saveActivityLog()
        dismissedSplits = []
        if savesEntries { state.saveDismissedHalfTimeSplits([]) }
        updateWithoutReindex {
            $0.achievementDates = nil
            $0.achievementLedger = nil
            // FIFA 11+ history kept in the settings, which goes with the warm-ups.
            $0.teamWarmUpDays = []
            $0.postTrainingWarmUps = []
        }
        clearBodyData()
        clearNutritionMass()
        clearMatchDayWords()
        updateWithoutReindex { $0.supplements.clear() }
        clearSeasonGoals()
        updateWithoutReindex { $0.homeStrength = HomeStrengthSettings() }
        updateWithoutReindex { $0.clearReferenceValues() }
        updateWithoutReindex { $0.kickPlayerNumber = nil }
        state.deleteUnreadableCopies()
        setPlayerPhoto(nil)
        celebration = nil
        reload()
        rescheduleWarmUpReminders()
        rescheduleBedtimeReminders()
        rescheduleSupplementReminders()
        rescheduleHomeStrengthReminders()
    }

    // MARK: Kick data

    private static let kickSensorDefaultsKey = "watchHasKickSensor"

    private func watchReportsKickSensor(_ has: Bool) {
        UserDefaults.standard.set(has, forKey: Self.kickSensorDefaultsKey)
        offerKickNotice()
    }

    /// The card, when it is due and nothing else is on the screen; called again at the next chance. Never in the store build:
    /// without it kick data is off until the player turns it on in Settings.
    func offerKickNotice() {
        guard !demo, !AppBuild.isStore, settings.onboardingDone, !settings.needsLookupAnswer, !showTour, !isSheetShown,
              settings.kickNoticeDue(watchHasSensor: UserDefaults.standard.bool(forKey: Self.kickSensorDefaultsKey)) else { return }
        showKickNotice = true
    }

    func answerKickNotice(turnOff: Bool) {
        showKickNotice = false
        update { $0.answerKickNotice(turnOff: turnOff) }
    }

    /// The one file with everything collected, in the temporary folder for the share sheet.
    func writeKickDataExport() async throws -> URL {
        var generator = SystemRandomNumberGenerator()
        var player = 0
        update { player = $0.makeKickPlayerNumber(using: &generator) }
        if player == 0 { player = settings.kickPlayerNumber ?? 0 }
        // Oldest first; a session whose summary cannot be read goes last.
        let starts = Dictionary(summaries.map { ($0.id, $0.startDate) }, uniquingKeysWith: { first, _ in first })
        let ids = storedSessionIDs().filter { hasKickData[$0] != false }
            .sorted { starts[$0] ?? .distantFuture < starts[$1] ?? .distantFuture }
        let files = demo ? [] : KickRecordingFolder.files()
        let name = KickDataExport(player: player, recordings: [], sessions: []).fileName
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(name)
        let partial = url.appendingPathExtension("part")
        return try await Task.detached(priority: .userInitiated) {
            defer { try? FileManager.default.removeItem(at: partial) }
            let writer = try KickDataExportWriter(url: partial, player: player)
            for file in files {
                if let recording = (try? Data(contentsOf: file)).flatMap(KickRecording.decode) { try writer.add(recording) }
            }
            // One session at a time: its windows are megabytes.
            for id in ids {
                guard let stored = await self.storedRecord(id) else { continue }
                if let session = (try? stored.decode()).flatMap(KickDataExport.Session.init) { try writer.add(session) }
            }
            try writer.finish()
            try? FileManager.default.removeItem(at: url)
            try FileManager.default.moveItem(at: partial, to: url)
            return url
        }.value
    }

    private func storedRecord(_ id: UUID) -> StoredRecord? {
        try? library.store.storedRecord(id)
    }

    /// The player picked the folder, which is the consent. Everything is written into it anew; the names are stable, so a
    /// file already there is replaced.
    func chooseKickFolder(_ folder: URL) -> Bool {
        guard !demo, !AppBuild.isStore, settings.collectKickData, let bookmark = try? KickFolderFiles.bookmark(of: folder) else { return false }
        var generator = SystemRandomNumberGenerator()
        update { _ = $0.makeKickPlayerNumber(using: &generator) }
        kickFolderGeneration += 1
        let state = KickFolderState(bookmark: bookmark, folderName: folder.lastPathComponent)
        kickFolder = state
        KickFolderFiles.save(state)
        sendKickFolder()
        return true
    }

    func forgetKickFolder() {
        kickFolderGeneration += 1
        kickFolder = nil
        kickFolderWaiting = 0
        if !demo { KickFolderFiles.forget() }
    }

    /// At app start, when the app comes to the front and after something new arrives from the watch.
    func sendKickFolder() {
        guard !demo, !AppBuild.isStore, kickFolder != nil, settings.collectKickData else { return }
        guard !kickFolderRunning else {
            kickFolderRunAgain = true
            return
        }
        kickFolderRunning = true
        kickFolderTask = Task {
            repeat {
                kickFolderRunAgain = false
                await writeKickFolder()
            } while kickFolderRunAgain
            kickFolderRunning = false
        }
    }

    /// One file after another; the first that cannot be written ends the run, and the rest waits for the next chance.
    private func writeKickFolder() async {
        guard let player = settings.kickPlayerNumber, let state = kickFolder else { return }
        let generation = kickFolderGeneration
        let sessions = storedSessionIDs().filter { hasKickData[$0] != false }.map { KickFolderItem(.session($0)) }
        let recordings = KickRecordingFolder.files().map { KickFolderItem(.recording($0.lastPathComponent)) }
        let waiting = state.waiting(sessions + recordings)
        kickFolderWaiting = waiting.count
        // What failed is gone (deleted), so there is nothing to complain about.
        if waiting.isEmpty, state.failed {
            var cleared = state
            cleared.failed = false
            kickFolder = cleared
            KickFolderFiles.save(cleared)
        }
        for item in waiting {
            guard generation == kickFolderGeneration, settings.collectKickData, let bookmark = kickFolder?.bookmark else { return }
            let source: KickFolderFiles.Source
            switch item.source {
            case .session(let id):
                guard let stored = try? library.store.storedRecord(id) else { continue }
                source = .session(stored)
            case .recording(let name):
                source = .recording(KickRecordingFolder.url.appendingPathComponent(name))
            }
            let outcome = await Task.detached(priority: .utility) {
                KickFolderFiles.send(source, player: player, bookmark: bookmark)
            }.value
            guard generation == kickFolderGeneration, var state = kickFolder else { return }
            switch outcome {
            case .written(let renewed):
                state.markWritten(item, at: Date())
                if let renewed { state.bookmark = renewed }
                kickFolderWaiting -= 1
            case .empty:
                state.markEmpty(item)
                kickFolderWaiting -= 1
            case .unreadable:
                continue
            case .failed:
                state.failed = true
            }
            kickFolder = state
            KickFolderFiles.save(state)
            if case .failed = outcome { return }
        }
    }

    /// A session that arrived again is written again, over its file.
    private func sendToKickFolder(arrived id: UUID) {
        hasKickData[id] = nil
        if var state = kickFolder {
            state.forget(KickFolderItem(.session(id)))
            kickFolder = state
            KickFolderFiles.save(state)
        }
        sendKickFolder()
    }

    /// How much there is to share: kick recordings and sessions with kick data.
    /// A session with kick data is megabytes, so each is opened once, one after another, off the main thread.
    func kickDataCounts() async -> (recordings: Int, sessions: Int) {
        let ids = storedSessionIDs()
        for id in ids where hasKickData[id] == nil {
            guard !Task.isCancelled, let stored = try? library.store.storedRecord(id) else { continue }
            hasKickData[id] = await Task.detached(priority: .utility) {
                (try? stored.decode()).flatMap(KickDataExport.Session.init) != nil
            }.value
        }
        return (demo ? 2 : KickRecordingFolder.files().count, ids.count { hasKickData[$0] == true })
    }

    // MARK: Match diary and season

    /// Asks for the few taps a match still needs, right after it first synced.
    private func offerDiary(for id: UUID) {
        guard let summary = self.summary(id), let details = (try? library.store.record(id))?.details,
              MatchDiaryPrefill.needsEntry(details, kind: summary.kind, playForFun: settings.playForFun) else { return }
        // SwiftUI shows one sheet at a time: over the check-in, the HRV measurement or another sheet the
        // diary would not appear and would block the next offer. The summary's diary card stays.
        guard !isSheetShown else { return }
        diaryEntry = DiaryEntryTarget(id: id, quick: details.diary == nil)
    }

    private var isSheetShown: Bool {
        showCheckIn || showHRV || showWarmUp || showRecordingConsent || shownExplanation != nil || pendingRestore != nil
            || editingPitch != nil || diaryEntry != nil || shareCard != nil || showCardEditor || painSheet != nil
            || showKickNotice
    }

    /// The details with what the recording and the fixture list know filled in; nothing is saved
    /// until the player confirms.
    func diaryDraft(_ id: UUID) -> SessionDetails? {
        guard let summary = self.summary(id), let record = try? library.store.record(id) else { return nil }
        return MatchDiaryPrefill.prefill(record.details, activeSeconds: summary.activeSeconds,
                                         fixture: MatchDiaryPrefill.fixture(for: summary.startDate, in: fixtures),
                                         position: settings.position,
                                         setup: MatchDefaults.setup(before: summary.startDate, in: summaries), marks: record.marks)
    }

    /// Saves the diary sheet's fields onto the session as it is now, so a pitch found on the map
    /// while the sheet was open stays assigned.
    func saveDiary(_ id: UUID, entry: SessionDetails) {
        guard let current = (try? library.store.record(id))?.details else { return }
        let wholeMatch = DiaryCounters.wholeMatchMinutes(format: entry.diary?.effectiveFormat ?? .standard, settings: settings)
        let saved = MatchDiaryPrefill.applyEntry(entry, to: current, recordedMinutes: self.summary(id).map { Int(($0.activeSeconds / 60).rounded()) },
                                                 wholeMatchMinutes: wholeMatch)
        updateDetails(id, details: saved)
    }

    /// Seasons with a recorded session, newest first; the current one when nothing is recorded yet.
    var seasons: [Season] {
        var out: [Season] = []
        for summary in summaries {
            let season = Season.containing(summary.startDate)
            if !out.contains(season) { out.append(season) }
        }
        return out.isEmpty ? [Season.containing(Date())] : out.sorted { $0.start > $1.start }
    }

    func seasonSummary(_ season: Season) -> SeasonSummary {
        SeasonCalculator.summary(summaries, season: season)
    }

    /// Everything the player card draws for a season, read before rendering so the card needs no environment. Until
    /// the running season has per-90 numbers the card is last season's, with its label (decision O10).
    func playerCard(for season: Season) -> PlayerCardData {
        let now = Date()
        let shown = PlayerRatingCalculator.cardSeason(for: season, summaries: summaries, now: now)
        return PlayerCardData(
            summary: seasonSummary(shown),
            rating: PlayerRatingCalculator.rating(summaries: summaries, season: shown, position: settings.position, now: now,
                                                  compare: !settings.playForFun, values: settings.referenceValues),
            position: settings.position,
            comparing: !settings.playForFun,
            club: settings.club,
            competition: settings.competition,
            name: settings.cardName,
            photo: playerPhoto?.cardPhoto
        )
    }

    var currentPlayerCard: PlayerCardData { playerCard(for: seasons[0]) }

    /// Saves (or with `nil` removes) the card photo on this phone; demo runs keep it in memory.
    func setPlayerPhoto(_ photo: PlayerPhoto?) {
        playerPhoto = photo
        guard !demo else { return }
        PlayerPhotoStore.save(photo)
    }

    /// The latest earlier session of the same kind, the default to compare with.
    func comparable(to id: UUID) -> SessionSummary? {
        guard let current = summary(id) else { return nil }
        return summaries.first { $0.id != id && $0.kind == current.kind && $0.startDate < current.startDate }
            ?? summaries.first { $0.id != id }
    }

    var records: [PersonalRecord] {
        Trends.records(summaries, runs: guidedRuns.runs)
    }

    /// The nights of the last year for the sleep records, read when that screen opens.
    func sleepNightsOfYear() async -> [SleepNight] {
        guard !demo else { return sleepNights }
        let samples = await HealthReader.sleepSamples(days: RecordBook.sleepDays)
        let choice = settings.sleepSource
        return await Task.detached(priority: .userInitiated) {
            HealthSourceSelector.sleepNights(samples, choice: choice, calendar: .current)
        }.value
    }

    /// Demo screens `recordstraining`, `recordsrun`, `recordsgym` and `recordssleep` open their area.
    var demoRecordArea: RecordArea? {
        demoScreen.flatMap { $0.hasPrefix("records") ? RecordArea(rawValue: String($0.dropFirst("records".count))) : nil }
    }

    func weekly(weeks: Int, value: (SessionSummary) -> Double?) -> [WeekTotal] {
        Trends.weekly(summaries, weeks: weeks, now: Date(), value: value)
    }

    /// Kilometres per week: training, matches and runs (guided and from Apple Health) as their own series.
    func weeklyDistance(weeks: Int) -> [WeekTotal] {
        Trends.weekly(summaries, weeks: weeks, now: Date(), runs: guidedRuns.runs, runValue: { ($0.meters ?? 0) / 1000 }) { $0.meters / 1000 }
    }

    /// Robust top speed (MSS) and aerobic speed (MAS) the personal zones come from.
    var personalSpeeds: PersonalSpeeds {
        PersonalSpeeds(summaries: summaries, now: Date(), guidedSprints: videoTests.guidedSprintSpeeds)
    }

    /// The calibrated MSS: personal sprint zones need it.
    var personalTopSpeedKmh: Double? {
        personalSpeeds.calibratedMSSKmh
    }

    var aerobicSpeedKmh: Double? {
        personalSpeeds.masKmh
    }

    var speedThresholds: SpeedThresholds {
        settings.speedThresholds(personalTopSpeedKmh: personalTopSpeedKmh, aerobicSpeedKmh: aerobicSpeedKmh)
    }

    /// Resting heart rate for heart-rate-reserve zones; `nil` until 7 mornings in 30 days.
    var restingHeartRateBaseline: Double? {
        RestingHeartRateBaseline.value(restingHeartRate, now: Date())
    }

    var maxHeartRateBasis: MaxHeartRateBasis {
        settings.maxHeartRateBasis(currentYear: Calendar.current.gregorian.component(.year, from: Date()), measured: measuredMaxHeartRate)
    }

    var measuredMaxHeartRate: Double? {
        let estimate = settings.estimatedMaxHeartRate(currentYear: Calendar.current.gregorian.component(.year, from: Date()))
        return PlayerProfile(summaries, now: Date(), ageEstimate: estimate).maxHeartRate
    }

    var currentMaxHeartRate: Double {
        settings.maxHeartRate(currentYear: Calendar.current.gregorian.component(.year, from: Date()), measured: measuredMaxHeartRate)
    }

    /// The full recording as a file to share, e.g. for testers sending their sessions for analysis.
    func exportFile(_ id: UUID) -> URL? {
        guard let record = try? library.store.record(id), let data = try? SessionCodec.encode(record.forSharing) else { return nil }
        let day = Calendar.current.isoDay(record.startDate)
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("\(TemporaryExports.sessionPrefix)\(day)-\(record.kind.rawValue)-\(record.id.uuidString.prefix(8)).json")
        do {
            try data.write(to: url, options: .atomic)
            return url
        } catch {
            return nil
        }
    }

    /// GPX for other apps (Strava, Garmin Connect ...).
    func exportGPX(_ id: UUID) -> URL? {
        guard let record = try? library.store.record(id) else { return nil }
        let day = Calendar.current.isoDay(record.startDate)
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("\(TemporaryExports.sessionPrefix)\(day)-\(record.kind.rawValue).gpx")
        do {
            try Data(GPX.export(record).utf8).write(to: url, options: .atomic)
            return url
        } catch {
            return nil
        }
    }

    /// The copies written for the share sheet (a session summary writes its recording and GPX each time it opens), a
    /// backup, the pain log CSV and a camera clip a killed test left behind: removed at launch and with Delete all data.
    static func removeTemporaryExports() {
        TemporaryExports.remove(in: FileManager.default.temporaryDirectory)
    }

    /// A session recorded by another watch, exported as GPX or TCX.
    /// Without a `kind` the fixtures and the training week decide match or training; returns `false`
    /// when they cannot tell and the player has to say.
    @discardableResult
    func importActivity(from url: URL, kind: SessionKind?) -> Bool {
        let scoped = url.startAccessingSecurityScopedResource()
        defer { if scoped { url.stopAccessingSecurityScopedResource() } }
        do {
            let data = try Data(contentsOf: url)
            var record = try ActivityFile.importSession(data, kind: kind ?? .training)
            if ActivityFile.existing(record, among: summaries) != nil {
                errorMessage = String(localized: "A session at the same time is already in the app.")
                return true
            }
            let guess = FixtureAutofill.importKind(start: record.startDate, fixtures: fixtures, schedule: settings.schedule,
                                                   calendar: .current)
            guard let chosen = kind ?? guess?.kind else { return false }
            if chosen != record.kind {
                record = try ActivityFile.importSession(data, kind: chosen)
            }
            record.details.pitchID = nil
            if chosen == .match {
                record.details = FixtureAutofill.fillImported(record, fixtures: fixtures, calendar: .current)
            }
            try library.save(record, settings: settings, now: Date())
            reload()
            sessionsPath = [.summary(record.id)]
            let id = record.id
            Task { await autoAssignPitch(id) }
            queueWeather(id)
        } catch {
            errorMessage = String(localized: "This file has no GPS track Football Buddy can read.")
        }
        return true
    }

    func csvExport() -> String {
        let formatter = ISO8601DateFormatter()
        var lines = ["date,kind,name,minutes,distance_km,high_speed_km,sprints,top_speed_kmh,avg_hr,effort,load"]
        for s in summaries {
            let fields: [String] = [
                formatter.string(from: s.startDate), s.kind.rawValue, "\"\(s.name.replacingOccurrences(of: "\"", with: "\"\""))\"",
                String(format: "%.0f", s.activeSeconds / 60), String(format: "%.2f", s.meters / 1000),
                String(format: "%.2f", s.highSpeedMeters / 1000), "\(s.sprints)", String(format: "%.1f", s.robustTopSpeed * 3.6),
                s.averageHeartRate.map { String(format: "%.0f", $0) } ?? "", s.effort.map(String.init) ?? "",
                s.load.map { String(format: "%.0f", $0) } ?? "",
            ]
            lines.append(fields.joined(separator: ","))
        }
        return lines.joined(separator: "\n")
    }

    // MARK: Settings

    func update(_ change: (inout AppSettings) -> Void) {
        var next = settings
        change(&next)
        guard next != settings else { return }
        // A control tapped during the onboarding left its screen in the App Group; like a reminder or Siri, it must not
        // pop up once the onboarding (or a restore during it) ends.
        if !settings.onboardingDone && next.onboardingDone {
            _ = ControlRequestStore.take()
        }
        let previous = settings
        settings = next
        state.saveSettings(next)
        community.settingsChanged(next)
        // Every summary again with the new settings, in the background (T2); the lists show the old ones meanwhile.
        // Only when the analysis reads what changed (AppSettings.changesAnalysis).
        if AppSettings.changesAnalysis(from: previous, to: next) {
            startReindex(.all)
            forgetOpenedSessions()
        }
        reload()
        receiver.watchSettings = currentWatchSettings(next)
    }

    /// Day-plan settings change nothing in the session analysis, so they skip the reindex.
    // MARK: Illness and the test session after it (docs/research/SAFETY_CARDS.md)

    /// Where the player is in the test session after an illness today.
    var illnessStage: IllnessReturn.Stage { phoneDay.illnessStage(readiness: readiness) }

    func answerIllness(_ change: (IllnessReturn) -> IllnessReturn) {
        guard let record = settings.illnessReturn else { return }
        let next = change(record)
        updateWithoutReindex { $0.illnessReturn = next }
    }

    /// The player's answer to the AED question of a saved pitch; the note stays on the device with the pitch.
    func setPitchAED(_ id: UUID, answer: AEDAnswer?, note: String?) {
        updateWithoutReindex { settings in
            guard let index = settings.pitches.firstIndex(where: { $0.id == id }) else { return }
            settings.pitches[index].setAED(answer: answer, note: note)
        }
    }

    func updateWithoutReindex(_ change: (inout AppSettings) -> Void) {
        var next = settings
        change(&next)
        guard next != settings else { return }
        settings = next
        state.saveSettings(next)
    }

    private static var isBuiltForTesters: Bool {
        #if DEBUG
        return true
        #else
        return Bundle.main.object(forInfoDictionaryKey: "FootballBuddyTester") as? String == "YES"
        #endif
    }

    func setTestsWithoutPlus(_ on: Bool) {
        testsWithoutPlus = on
        UserDefaults.standard.set(on, forKey: Self.testsWithoutPlusKey)
        if on { plus.start() }
        plusChanged()
    }

    // MARK: Background reindex (docs/PERFORMANCE.md, T1 and T2)

    private static let pendingReindexKey = "pendingReindex"
    private static let reindexLineDelay: Duration = .milliseconds(500)
    private static let reindexLog = os.Logger(subsystem: "app.footballbuddy.player", category: "reindex")

    /// The scene became active: a stopped run continues, summaries an update left outdated get recomputed. Not in the
    /// demo, whose sessions are saved fresh at launch (as `init` never reindexed there before).
    func resumeReindex() {
        sceneActive = true
        if restoreRun != nil {
            startRestoreTask()
            return
        }
        guard !demo, restoreResume == nil else { return }
        if Self.restoreFile.exists {
            resumeRestoreFromFile()
            return
        }
        guard reindexTask == nil else { return }
        startReindex(.outdated)
    }

    /// The scene went to the background: a reindex stops after the step in hand, whose result is dropped, so no store
    /// write starts while iOS suspends the app. A restore goes on under its background task until iOS ends it (the
    /// expiration handler stops it the same way). The next activation continues.
    func pauseReindex() {
        sceneActive = false
        stopReindex()
    }

    /// Replaces a running run with one of `scope`, plus the sessions a stopped run still owed. What the new run owes is
    /// kept before it starts, so a kill before its end leaves it for the next activation.
    private func startReindex(_ scope: ReindexScope) {
        stopReindex()
        if restoreRun != nil || restoreResume != nil {
            deferReindex(scope)
            return
        }
        let made: SessionReindex?
        do {
            made = try library.makeReindex(scope, settings: settings, now: Date(), carryOver: loadPendingReindex(),
                                           ignoring: loadUnreadableRows())
        } catch {
            Self.reindexLog.error("Reindex not started: \(String(describing: error), privacy: .public)")
            return
        }
        guard let job = made else {
            savePendingReindex([])
            return
        }
        savePendingReindex(job.pending)
        guard sceneActive else { return }
        runningReindexScope = scope
        reindexGeneration &+= 1
        let generation = reindexGeneration
        reindexTask = Task { [weak self] in
            await self?.runReindex(job, generation: generation)
        }
    }

    /// Keeps a reindex for the end of the restore. A kill during the restore must not lose a run of `.all`: every
    /// session stored now and every record the restore has not saved yet is owed. A restore still being read from its
    /// file adds its records when it starts.
    private func deferReindex(_ scope: ReindexScope) {
        reindexAfterRestore = scope == .all || reindexAfterRestore == .all ? .all : .outdated
        if scope == .all {
            savePendingReindex(SessionReindex.owedDuringRestore(pending: loadPendingReindex(), stored: storedSessionIDs(),
                                                                restore: restoreRun?.job))
        }
    }

    private func stopReindex() {
        guard let task = reindexTask else { return }
        reindexGeneration &+= 1
        task.cancel()
        reindexTask = nil
        isReindexing = false
    }

    /// One session per step: read on the main actor, decoded and analysed off it, its summary saved back here. The lists
    /// reload once, at the end.
    private func runReindex(_ job: SessionReindex, generation: Int) async {
        let started = ContinuousClock.now
        while generation == reindexGeneration {
            let next: ReindexWork?
            do {
                next = try job.next()
            } catch {
                Self.reindexLog.error("Reindex stopped: \(String(describing: error), privacy: .public)")
                break
            }
            guard let work = next else {
                savePendingReindex([])
                rememberUnreadableRows(job.skippedRows)
                if !job.skipped.isEmpty {
                    Self.reindexLog.error("Reindex kept \(job.skipped.count) unreadable sessions as they were")
                }
                forgetOpenedSessions()
                reload()
                break
            }
            let summary = try? await Task.detached(priority: .utility) { try work.run() }.value
            guard generation == reindexGeneration else { return }
            do {
                if try job.finish(work, with: summary) { savePendingReindex(job.pending) }
            } catch {
                Self.reindexLog.error("Reindex stopped: \(String(describing: error), privacy: .public)")
                break
            }
            if !isReindexing, ContinuousClock.now - started >= Self.reindexLineDelay {
                isReindexing = true
            }
        }
        guard generation == reindexGeneration else { return }
        reindexTask = nil
        isReindexing = false
    }

    /// Device-local, like the transfer retry list, and not in backups: the sessions a run still owes. Outdated summaries
    /// are found by their version anyway; this keeps a run of every summary (a settings change) going after a kill.
    private func savePendingReindex(_ ids: [UUID]) {
        guard !demo else { return }
        if ids.isEmpty {
            UserDefaults.standard.removeObject(forKey: Self.pendingReindexKey)
        } else {
            UserDefaults.standard.set(ids.map(\.uuidString), forKey: Self.pendingReindexKey)
        }
    }

    private static let unreadableRowsKey = "unreadableSessionRows"

    /// Device-local: rows a run could not read, until their row changes (`UnreadableRow`), so a row that never decodes
    /// does not start a run, a cache clear and a reload at every activation.
    private func loadUnreadableRows() -> Set<UnreadableRow> {
        storedUnreadableRows().rows(for: Self.buildIdentifier)
    }

    /// Kept with the build that failed to read them: a new build tries them again (`UnreadableRows`). A list from before
    /// this, a bare array, does not decode and counts as empty.
    private func storedUnreadableRows() -> UnreadableRows {
        let empty = UnreadableRows(build: Self.buildIdentifier)
        guard !demo, let data = UserDefaults.standard.data(forKey: Self.unreadableRowsKey) else { return empty }
        return (try? JSONDecoder().decode(UnreadableRows.self, from: data)) ?? empty
    }

    private func rememberUnreadableRows(_ rows: [UnreadableRow]) {
        guard !demo, !rows.isEmpty else { return }
        let kept = storedUnreadableRows().remembering(rows, build: Self.buildIdentifier)
        UserDefaults.standard.set(try? JSONEncoder().encode(kept), forKey: Self.unreadableRowsKey)
    }

    private func loadPendingReindex() -> Set<UUID> {
        guard !demo else { return [] }
        return Set((UserDefaults.standard.stringArray(forKey: Self.pendingReindexKey) ?? []).compactMap { UUID(uuidString: $0) })
    }

    var watchStatus: (paired: Bool, installed: Bool) {
        (receiver.isPaired, receiver.isWatchAppInstalled)
    }

    /// Everything Health at once (`HealthAccess`); the system shows only what it has not asked before. The watch then takes
    /// its own turn, if it needs one.
    func requestHealthAccess() async {
        guard !demo else { return }
        await HealthAccess.request()
        receiver.watchSettings = currentWatchSettings(settings)
    }

    /// A player who gave Health access to an earlier version gets the types added since in one sheet, once.
    private func completeHealthAccess() async {
        guard settings.onboardingDone, !HealthAccess.asked, !askingHealth,
              UIApplication.shared.applicationState == .active, await HealthRunReader.askedBefore() else { return }
        askingHealth = true
        defer { askingHealth = false }
        await requestHealthAccess()
    }

    // MARK: Backup

    /// The backup waiting for the player to confirm; RootView shows it as a sheet.
    var pendingRestore: PendingRestore?
    /// What the last backup or restore did, or why it failed.
    var backupMessage: String?
    private(set) var lastBackupDate: Date? = UserDefaults.standard.object(forKey: "lastBackupDate") as? Date
    @ObservationIgnored private var cloudBackupTask: Task<Void, Never>?
    /// Counts "Delete all data", so a backup still being made from the deleted data is dropped.
    @ObservationIgnored private var deletions = 0

    static var buildIdentifier: String {
        "\(appVersion) (\(Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? ""))"
    }

    static var appVersion: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""
    }

    /// The `backup` demo screen: the sessions read on the main actor.
    /// During a restore, the sessions it has not saved yet are in it too.
    func backupContents() -> BackupContents {
        var records = storedSessionIDs().compactMap { try? library.store.record($0) }
        if let run = restoreRun {
            let have = Set(records.map(\.id))
            records += run.job.remaining.filter { !have.contains($0.id) }
        }
        return backupContents(sessions: records)
    }

    /// Everything the backup holds, taken from the state the app shows rather than from storage,
    /// so backups keep working whatever the storage underneath is.
    private func backupContents(sessions records: [SessionRecord]) -> BackupContents {
        var contents = BackupContents(createdAt: Date(), appVersion: Self.appVersion, sessions: records,
                                      settings: settings.withoutNutritionMassUnlessIncluded(),
                                      wellness: wellness, morningHRV: morningHRV, fixtures: fixtures, warmUps: warmUps,
                                      activityLog: activityLog, dismissedHalfTimeSplits: dismissedSplits.sorted(),
                                      playerPhoto: playerPhoto, morningHeartRate: morningHeartRate)
            .including(bodyReadings: BodyComposition.backupReadings(settings: settings.body, readings: bodyReadings))
        contents.painLog = painLog
        contents.videoTests = videoTests
        contents.gymLog = gymLog
        contents.guidedRuns = guidedRuns
        return contents
    }

    /// Every stored session, also one whose summary this version cannot read, so a backup never leaves it out.
    private func storedSessionIDs() -> [UUID] {
        (try? library.store.storedIDs()) ?? summaries.map(\.id)
    }

    func noteBackup(at date: Date = Date()) {
        lastBackupDate = date
        // Device-local note, not part of the synced data.
        if !demo { UserDefaults.standard.set(date, forKey: "lastBackupDate") }
    }

    /// The manual backup: the file for the share sheet, and what the player has to know about it.
    /// `nil` when "Delete all data" ran meanwhile.
    func makeBackup() async throws -> MadeBackup? {
        let base = backupContents(sessions: [])
        guard let made = try await backupData(base) else { return nil }
        let url = try BackupFile.temporaryFile(made.data, createdAt: base.createdAt)
        var notes: [String] = []
        if made.tooLarge {
            notes.append(String(localized: "This backup is over 64 MB, so the app cannot restore it."))
        }
        if made.unreadable > 0 {
            notes.append(String(localized: "\(made.unreadable) sessions could not be read and are not in the backup."))
        }
        if !notes.isEmpty { backupMessage = notes.joined(separator: " ") }
        return MadeBackup(url: url, sessions: made.sessions, tooLarge: made.tooLarge)
    }

    /// The backup file of `base` and every stored session, also those a restore has not saved yet. The main actor only
    /// fetches one session's bytes at a time; decoding, encoding and compressing run off it, so only one decoded record
    /// is in memory (docs/PERFORMANCE.md V5). `nil` when the task was cancelled or all data deleted meanwhile.
    private func backupData(_ base: BackupContents) async throws
        -> (data: Data, sessions: Int, unreadable: Int, tooLarge: Bool)? {
        let deletionsBefore = deletions
        let ids = storedSessionIDs()
        let have = Set(ids)
        let unsaved = restoreRun?.job.remaining.filter { !have.contains($0.id) } ?? []
        var sessions = BackupSessions()
        for record in unsaved { sessions.append(try? BackupSessions.Item(record)) }
        for id in ids {
            let stored: StoredRecord
            do {
                stored = try library.store.storedRecord(id)
            } catch SessionStoreError.notFound(_) {
                continue // deleted meanwhile
            } catch {
                sessions.append(nil)
                continue
            }
            let item = await Task.detached(priority: .utility) {
                try? BackupSessions.Item(stored.decode())
            }.value
            sessions.append(item)
            guard !Task.isCancelled, deletions == deletionsBefore else { return nil }
        }
        let encoded = sessions
        let made = try await Task.detached(priority: .utility) {
            let archive = try BackupArchive.encode(base, sessions: encoded)
            let data = try TransferCompression.compress(archive)
            let tooLarge = data.count > TransferCompression.maxFileBytes
                || archive.count > TransferCompression.maxDecompressedBytes
            return (data: data, sessions: encoded.count, unreadable: encoded.unreadable, tooLarge: tooLarge)
        }.value
        guard !Task.isCancelled, deletions == deletionsBefore else { return nil }
        return made
    }

    func prepareRestore(_ data: Data) {
        do {
            guard data.count <= TransferCompression.maxFileBytes else { throw TransferCompression.DecompressionError.tooLarge }
            // Unpacked once: the preview, the pain-log step and the restore all read this.
            let archive = try TransferCompression.decompress(data)
            pendingRestore = PendingRestore(data: archive, summary: try BackupArchive.summary(archive))
        } catch BackupError.newerVersion {
            backupMessage = String(localized: "This backup comes from a newer version of Football Buddy. Update the app, then try again.")
        } catch {
            backupMessage = String(localized: "This file is not a Football Buddy backup, or it is damaged.")
        }
    }

    /// Adds what this phone does not have yet; anything already here wins.
    /// `agreedToPainLog`: the player agreed on the restore screen's pain-log step (S7); the log then comes back with today's date.
    /// `false` when the backup could not be read or its sessions could not be taken over.
    func performRestore(_ pending: PendingRestore, settingsChoice: BackupMerge.SettingsChoice,
                        agreedToPainLog: Bool = false) -> Bool {
        finishPendingDelete()
        pendingRestore = nil
        do {
            let reading = try BackupFile.contents(pending.data)
            let contents = reading.contents
            var result = BackupMerge.merge(contents, existingSessionIDs: Set(storedSessionIDs()), settings: settings,
                                           wellness: wellness, morningHRV: morningHRV, fixtures: fixtures,
                                           warmUps: warmUps, activityLog: activityLog,
                                           dismissedHalfTimeSplits: dismissedSplits.sorted(), playerPhoto: playerPhoto,
                                           morningHeartRate: morningHeartRate, settingsChoice: settingsChoice)
            let pain = BackupMerge.mergePainLog(contents, phone: painLog, settings: result.settings,
                                                agreedAt: agreedToPainLog ? Date() : nil, now: Date(), calendar: .current)
            result.settings.painLogConsent = pain.consent
            // The sessions are saved after everything else, one per step (`runRestore`); no reindex runs meanwhile.
            var notStarted = 0
            var run: RestoreRun?
            do {
                // A restore still running hands over what it has not saved (union by id, its record wins) and its counts.
                let carried = restoreRun
                if let job = try library.makeRestore(result.newSessions, settings: result.settings, now: Date(),
                                                     carrying: carried?.job) {
                    stopReindex()
                    stopRestoreTask()
                    let made = RestoreRun(job: job, alreadyOnPhone: result.sessionsAlreadyOnPhone + (carried?.alreadyOnPhone ?? 0),
                                          skippedSessions: reading.skippedSessions + (carried?.skippedSessions ?? 0),
                                          skippedEntries: reading.skippedEntries + (carried?.skippedEntries ?? 0))
                    run = made
                    restoreRun = made
                    keepRestoreFile(made)
                }
            } catch {
                Persistence.log.error("Restored sessions not saved: \(error.localizedDescription, privacy: .public)")
                notStarted = result.newSessions.count
            }
            apply(result)
            restoreBody(contents.bodyReadings)
            // The backup's settings can turn body measurements on: ask Health for their types, as the switch does.
            if !demo && !bodyMetrics.isEmpty {
                Task {
                    await requestHealthAccess()
                    await refreshBody()
                }
            }
            savePainLog(pain.log)
            saveVideoTests(VideoTestLog.merged(phone: videoTests, other: contents.videoTests))
            saveGymLog(GymLog.merged(phone: gymLog, other: contents.gymLog))
            saveGuidedRuns(GuidedRunLog.merged(phone: guidedRuns, other: contents.guidedRuns))
            if run != nil {
                startRestoreTask()
            } else {
                backupMessage = Self.restoreMessage(saved: 0, failed: notStarted, alreadyOnPhone: result.sessionsAlreadyOnPhone,
                                                    skippedSessions: reading.skippedSessions,
                                                    skippedEntries: reading.skippedEntries)
            }
            return notStarted == 0
        } catch {
            backupMessage = String(localized: "The backup could not be read.")
            return false
        }
    }

    /// Everything of a restore but its sessions, which `runRestore` saves.
    private func apply(_ result: BackupMerge.Result) {
        wellness = result.wellness
        morningHRV = result.morningHRV
        morningHeartRate = result.morningHeartRate
        warmUps = result.warmUps
        state.saveWellness(wellness)
        state.saveMorningHRV(morningHRV)
        state.saveMorningHeartRate(morningHeartRate)
        state.saveWarmUps(warmUps)
        activityLog = result.activityLog
        saveActivityLog()
        dismissedSplits = Set(result.dismissedHalfTimeSplits)
        state.saveDismissedHalfTimeSplits(result.dismissedHalfTimeSplits)
        halfTimeSplits.removeAll()
        if result.playerPhoto != playerPhoto { setPlayerPhoto(result.playerPhoto) }
        saveFixtures(result.fixtures)
        forgetOpenedSessions()
        update { $0 = result.settings }
        community.attach(to: self)
        reload()
        rescheduleWarmUpReminders()
        rescheduleBedtimeReminders()
        rescheduleSupplementReminders()
        rescheduleWeeklyReview()
        rescheduleCheckInReminder(ask: true)
        rescheduleHomeStrengthReminders(ask: true)
    }

    private static func restoreMessage(saved: Int, failed: Int, alreadyOnPhone: Int, skippedSessions: Int,
                                       skippedEntries: Int) -> String {
        var message = String(localized: "Restored \(saved) sessions.")
        if failed > 0 {
            message += " " + String(localized: "Some sessions could not be saved. Free up space on the phone, then restore the backup again.")
        }
        if alreadyOnPhone > 0 {
            message += " " + String(localized: "\(alreadyOnPhone) were already on this phone.")
        }
        if skippedSessions > 0 {
            message += " " + String(localized: "\(skippedSessions) damaged sessions could not be read.")
        }
        if skippedEntries > 0 {
            message += " " + String(localized: "Some entries come from a newer version of Football Buddy and were left out. Update the app, then restore the backup again.")
        }
        return message
    }

    /// One record per step: read on the main actor, analysed off it, saved back here; the lists reload once, at the end.
    /// A pause (scene in the background) stops after the step in hand, whose result is dropped; the next activation
    /// continues. If the app is killed meanwhile, the next activation continues from the restore's file
    /// (`PendingRestoreFile`): the records already stored are skipped.
    private func startRestoreTask() {
        guard restoreRun != nil, restoreTask == nil, sceneActive else { return }
        restoreGeneration &+= 1
        let generation = restoreGeneration
        restoreTask = Task { [weak self] in
            await self?.runRestore(generation: generation)
        }
        // Time to finish the step in hand when the scene goes to the background; the run itself stops there.
        endRestoreBackgroundTask()
        restoreBackgroundTask = UIApplication.shared.beginBackgroundTask(withName: "restore") { [weak self] in
            // Called on the main thread; the task must end before this returns, or iOS ends the app.
            MainActor.assumeIsolated {
                self?.stopRestoreTask()
                self?.endRestoreBackgroundTask()
            }
        }
    }

    @ObservationIgnored private var restoreBackgroundTask = UIBackgroundTaskIdentifier.invalid

    private func endRestoreBackgroundTask() {
        guard restoreBackgroundTask != .invalid else { return }
        UIApplication.shared.endBackgroundTask(restoreBackgroundTask)
        restoreBackgroundTask = .invalid
    }

    /// Writes the records still to save, off the main actor; kept out of backups, never leaves the device.
    private func keepRestoreFile(_ run: RestoreRun) {
        guard !demo else { return }
        let file = PendingRestoreFile(total: run.job.total, alreadyOnPhone: run.alreadyOnPhone,
                                      skippedSessions: run.skippedSessions, skippedEntries: run.skippedEntries,
                                      records: run.job.remaining)
        let store = Self.restoreFile
        queueRestoreFile {
            do {
                try store.save(file)
                var url = store.url
                var values = URLResourceValues()
                values.isExcludedFromBackup = true
                try url.setResourceValues(values)
            } catch {
                Persistence.log.error("Restore file not kept: \(error.localizedDescription, privacy: .public)")
            }
        }
    }

    private func removeRestoreFile() {
        let store = Self.restoreFile
        queueRestoreFile { store.remove() }
    }

    private func queueRestoreFile(_ work: @escaping @Sendable () -> Void) {
        let previous = restoreFileQueue
        restoreFileQueue = Task.detached(priority: .utility) {
            await previous?.value
            work()
        }
    }

    /// The scene is active and a restore file is left from a run the system killed: read it, then continue.
    private func resumeRestoreFromFile() {
        let store = Self.restoreFile
        let previous = restoreFileQueue
        // The read is a step of the file queue: the file of a restore confirmed meanwhile is written after it, so the
        // read never sees that file instead of the interrupted one.
        let read = Task.detached(priority: .utility) { () -> PendingRestoreFile? in
            await previous?.value
            return store.load()
        }
        restoreFileQueue = Task.detached(priority: .utility) { _ = await read.value }
        restoreResume = Task { [weak self] in
            let file = await read.value
            guard !Task.isCancelled, let self else { return }
            self.restoreResume = nil
            let carried = self.restoreRun
            guard let file else {
                if carried == nil { self.startDeferredReindex() }
                return
            }
            do {
                let job: SessionRestore
                let made: RestoreRun
                if var running = carried {
                    // A restore the player started meanwhile goes on as it is and takes the file's records in place.
                    try running.job.adopt(file.records)
                    running.alreadyOnPhone += file.alreadyOnPhone
                    running.skippedSessions += file.skippedSessions
                    running.skippedEntries += file.skippedEntries
                    job = running.job
                    made = running
                } else {
                    job = try self.library.resumeRestore(file, settings: self.settings, now: Date())
                    if let running = self.reindexTask != nil ? self.runningReindexScope : nil {
                        self.reindexAfterRestore = running == .all || self.reindexAfterRestore == .all ? .all : .outdated
                    }
                    self.stopReindex()
                    made = RestoreRun(job: job, alreadyOnPhone: file.alreadyOnPhone, skippedSessions: file.skippedSessions,
                                      skippedEntries: file.skippedEntries)
                }
                self.restoreRun = made
                self.keepRestoreFile(made)
                if self.reindexAfterRestore == .all {
                    self.savePendingReindex(SessionReindex.owedDuringRestore(
                        pending: self.loadPendingReindex(), stored: self.storedSessionIDs(), restore: job))
                }
                if carried == nil { self.startRestoreTask() }
            } catch {
                Persistence.log.error("Restore not resumed: \(error.localizedDescription, privacy: .public)")
                if carried == nil { self.startDeferredReindex() }
            }
        }
    }

    /// No restore follows the file read: the reindex asked for meanwhile starts, or the usual one.
    private func startDeferredReindex() {
        let scope = reindexAfterRestore
        reindexAfterRestore = nil
        guard sceneActive, reindexTask == nil else { return }
        startReindex(scope ?? .outdated)
    }

    /// Delete all data: the restore stops and its remaining sessions are dropped; no restore message follows.
    private func cancelRestore() {
        restoreResume?.cancel()
        restoreResume = nil
        stopRestoreTask()
        restoreRun = nil
        reindexAfterRestore = nil
        isReindexing = false
        endRestoreBackgroundTask()
        removeRestoreFile()
    }

    private func stopRestoreTask() {
        guard let task = restoreTask else { return }
        restoreGeneration &+= 1
        task.cancel()
        restoreTask = nil
        isReindexing = false
        endRestoreBackgroundTask()
    }

    private func runRestore(generation: Int) async {
        guard let job = restoreRun?.job else { return }
        let started = ContinuousClock.now
        while generation == restoreGeneration {
            let next: RestoreWork?
            do {
                next = try job.next()
            } catch {
                Persistence.log.error("Restore stopped: \(error.localizedDescription, privacy: .public)")
                break
            }
            guard let work = next else { break }
            let summary = await Task.detached(priority: .utility) { work.run() }.value
            guard generation == restoreGeneration else { return }
            job.finish(work, with: summary)
            if !isReindexing, ContinuousClock.now - started >= Self.reindexLineDelay {
                isReindexing = true
            }
        }
        guard generation == restoreGeneration else { return }
        // The counts as they stand now: a file read meanwhile added its own (`resumeRestoreFromFile`).
        guard let run = restoreRun else { return }
        restoreTask = nil
        restoreRun = nil
        isReindexing = false
        endRestoreBackgroundTask()
        removeRestoreFile()
        forgetOpenedSessions()
        reload()
        backupMessage = Self.restoreMessage(saved: job.saved, failed: job.total - job.saved, alreadyOnPhone: run.alreadyOnPhone,
                                            skippedSessions: run.skippedSessions, skippedEntries: run.skippedEntries)
        let scope = reindexAfterRestore ?? .outdated
        reindexAfterRestore = nil
        if !demo { startReindex(scope) }
    }

    /// Keeps the latest backup in the app's iCloud Drive folder. Without the iCloud entitlement
    /// (unsigned builds, a free developer account) the folder is nil and this does nothing.
    private func scheduleCloudBackup() {
        // Before the app was opened the card photo may be missing (`cameToFront`), and the copy would lose it.
        guard !demo, openedSinceLaunch, restoreRun == nil else { return }
        cloudBackupTask?.cancel()
        cloudBackupTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(30))
            // Not while a restore runs: the copy would hold only the sessions saved so far; the restore's end schedules it.
            guard !Task.isCancelled, let self, !self.summaries.isEmpty, self.restoreRun == nil else { return }
            // Without the entitlement there is no folder: skip reading every session for nothing.
            guard await CloudBackup.fileURL() != nil, !Task.isCancelled else { return }
            // A file the app could not restore would replace the last good copy.
            guard let made = try? await self.backupData(self.backupContents(sessions: []).withoutPainLog()),
                  !made.tooLarge, !Task.isCancelled else { return }
            if await CloudBackup.save(made.data) {
                self.noteBackup()
            }
        }
    }

    // MARK: Deep links for the simulator and CI screenshots

    private func open(screen: String?) {
        let latest = summaries.first?.id
        if demo { demoDayPart = ["todayday", "matchdaykickoff"].contains(screen ?? "") ? .day : screen == "todayevening" ? .evening : .morning }
        if let screen, !["today", "todayday", "todayevening", "todayload", "todaymatch", "checkin", "evening", "affected", "warmup", "hrv", "welcome", "explain", "clubstep", "watchstep", "celebration", "bedtime", "access", "lookupstep", "lookupask", "routine", "hrvauto", "insights", "sleepstages", "sleepcharts", "matchmorning", "addtraining", "workout", "score", "exercises", "exercise", "exercisestill", "exercisegym1", "exercisegym2", "exercisegym3", "exercisegym4", "exercisegym5", "workoutmobility", "mobility", "mobilityset", "aftertraining", "aftertrainingveg", "nutritionsettings", "widgettap", "widgettapgym", "illnessoffer", "safetylibrary", "safetycollapse", "safetyheart", "safetyrecovery", "safetyankle", "todaytraining", "todayloadrate", "todaydone", "workoutretry", "workoutanyway", "combine", "baselineinvite", "baselineagain", "myruns", "runbuilder", "supplements", "supplementsnew", "supplementstoday", "supplementsoffer", "homestrengthtoday"].contains(screen) && !Self.painDemoScreens.contains(screen)
            && !Self.gymDemoScreens.contains(screen) && !MatchDayDemo.screens.contains(screen) && !ReturnDemo.todayScreens.contains(screen) {
            tab = .sessions
        }
        switch screen {
        case "notsaved": saveFailed = true
        case "dataunopened": storageUnavailable = true
        case "pain": painSheet = .entry(.ankle)
        case "painconsent": painSheet = .entry(nil)
        case "myruns": tab = .training; trainingPath = [.myRuns]
        case "runbuilder":
            tab = .training
            trainingPath = [.myRuns]
            // The sheet hangs on My runs, which is not on screen yet.
            Task { @MainActor in
                try? await Task.sleep(for: .seconds(1))
                runEditor = RunEditorTarget(run: DemoRuns.intervals(now: Date()), isNew: false)
            }
        case "painresult", "painmild": painSheet = painLog.entries.last.map { PainSheet.result($0.id) }
        case "explain": shownExplanation = MetricGuide.readiness
        case "score", "affected": todayPath = [.readiness]
        case "community": tab = .me; mePath = [.community]
        case "league": tab = .me; mePath = [.community, .league]
        case "levels": tab = .me; mePath = [.levels]
        case "friends": tab = .me; mePath = [.community, .friends]
        case "playercard", "cardgk", "cardfun", "valuescard": tab = .me; showCardEditor = true
        case "plus", "plustester": tab = .me; mePath = [.plus]
        case "me": tab = .me
        case "tour", "tournumbers", "tourstart": tab = .today; showTour = true
        case "training", "trainingbreak": tab = .training
        case "backup":
            tab = .me
            mePath = [.settings(.data)]
            if let data = try? BackupFile.data(backupContents()) { prepareRestore(data) }
        case "checkin", "evening": showCheckIn = true
        case "warmup": showWarmUp = true
        case "hrv", "hrvauto": showHRV = true
        case "consent": tab = .me; mePath = [.settings(.data)]; showRecordingConsent = true
        case "trends", "trendsweek": tab = .form
        case "bedtime": todayPath = [.bedtime]
        case "supplements", "supplementsnew":
            seedDemoSupplements(noticeRead: screen == "supplements")
            todayPath = [.supplements]
        case "supplementstoday", "supplementsoffer":
            if screen == "supplementstoday" { seedDemoSupplements(noticeRead: true) }
            todayScrollTarget = "supplementsCard"
        case "homestrength", "homestrengthsetup", "homestrengthswap":
            seedDemoHomeStrength()
            tab = .training
            trainingPath = [screen == "homestrengthsetup" ? .homeStrengthSetup : .homeStrength]
        case "homestrengthtoday":
            seedDemoHomeStrength()
            todayScrollTarget = "homeStrengthCard"
        case "addtraining": todayPath = [.addTraining]
        case "aftertraining": if let latest { todayPath = [.afterTraining(latest)] }
        case "aftertrainingveg":
            updateWithoutReindex { $0.nutrition.vegetarianExamples = true }
            if let latest { todayPath = [.afterTraining(latest)] }
        case "nutritionsettings":
            updateWithoutReindex { $0.nutrition.vegetarianExamples = true }
            tab = .me
            mePath = [.settings(.body)]
            settingsScrollTarget = "vegetarian"
        case "todaytraining", "todaydone": todayScrollTarget = "trainingTodayCard"
        case "todayloadrate": todayScrollTarget = "loadCard"
        case "workoutretry": todayPath = [.workout(.easyRun)]
        case "workoutanyway": todayPath = [.workout(.fourByFour)]
        case "workout": todayPath = [.addTraining, .trainingGoals(.running), .trainingOptions(.vo2max), .workout(.fifteenFifteen)]
        case "gym", "gymswap", "gymsession", "gymrest", "gymdone", "gymfinish", "gymsummary", "gymhistory", "gymparts", "gympartsset":
            openGymDemo(screen ?? "")
        case "illnessoffer":
            let yesterday = Calendar.current.date(byAdding: .day, value: -1, to: Calendar.current.startOfDay(for: Date()))!
            updateWithoutReindex { $0.illnessReturn = IllnessReturn(lastIllDay: yesterday, level: .wholeBody) }
        case "safetylibrary": todayPath = [.safetyCards]
        case "safetycollapse": todayPath = [.safetyCards, .safetyCard(.collapse)]
        case "safetyheart": todayPath = [.safetyCards, .safetyCard(.heart)]
        case "safetyrecovery": todayPath = [.safetyCards, .safetyCard(.recovery)]
        case "safetyankle": todayPath = [.safetyCards, .safetyCard(.ankleSprain)]
        case "mobility": todayPath = [.addTraining, .mobilityAreas]
        case "mobilityset": todayPath = [.addTraining, .mobilitySets, .mobilitySet(.evening)]
        case "workoutmobility": todayPath = [.addTraining, .trainingGoals(.mobility), .trainingOptions(.mobility), .workout(.mobility)]
        case "exercises": todayPath = [.addTraining, .exerciseTechnique]
        case "exercise": todayPath = [.addTraining, .exerciseTechnique, .exerciseAnimation(.nordicCurl)]
        case "exercisestill": todayPath = [.addTraining, .exerciseTechnique, .exerciseAnimation(.reverseLunge)]
        case "exercisegym1": todayPath = [.addTraining, .exerciseTechnique, .exerciseAnimation(.barbellBenchPress)]
        case "exercisegym2": todayPath = [.addTraining, .exerciseTechnique, .exerciseAnimation(.pullUp)]
        case "exercisegym3": todayPath = [.addTraining, .exerciseTechnique, .exerciseAnimation(.broadJump)]
        case "exercisegym4": todayPath = [.addTraining, .exerciseTechnique, .exerciseAnimation(.cableWoodchop)]
        case "exercisegym5": todayPath = [.addTraining, .exerciseTechnique, .exerciseAnimation(.suitcaseCarry)]
        case "habits": tab = .form; formHalf = .body; formPath = [.habits]
        case "records", "recordstraining", "recordsrun", "recordsgym", "recordssleep": tab = .form; formPath = [.records]
        case "watchnumbers": tab = .form; formHalf = .body; formPath = [.watchNumbers]
        case "recovery", "sleepask", "recoverytrends", "bloodoxygen", "bloodoxygenlow": tab = .form; formHalf = .body; formPath = [.recovery]
        case "recoveryday":
            tab = .form
            formHalf = .body
            let checkIn = recoveryTrends.first { $0.id == "wellness" }
            formPath = [.recovery, .recoveryDetail("wellness", selected: checkIn?.points.last { $0.status == .deviation }?.day)]
        case "body": tab = .form; formHalf = .body; formPath = [.body]
        case "fitnesstest", "baselinefirst": tab = .training; trainingPath = [.fitnessTests]
        case "baselineinvite", "baselineagain": todayScrollTarget = "fitnessInviteCard"
        case "fitnessmax":
            if let test = summaries.first(where: { $0.fitnessTest?.kind == .ift3015 })?.id {
                sessionsPath = [.summary(test)]
                scrollToFitnessResult = true
            }
        case "jumptest": tab = .training; trainingPath = [.jumpTest]
        case "sprinttest": tab = .training; trainingPath = [.sprintTest]
        case "sprintmarkers": tab = .training; trainingPath = [.sprintTest]; showsSprintMarkerDemo = true
        case "achievements": tab = .form; formPath = [.achievements]
        case "achievementlevels": tab = .form; formPath = [.achievements]; scrollToLevels = true
        case "challengehistory": tab = .form; formPath = [.achievements, .challengeHistory]
        case "returnsbadge": tab = .form; formPath = [.achievements]; scrollToBadge = AchievementKind.returns.rawValue
        case "challengeswap": tab = .form; formPath = [.achievements]
        case "celebration":
            celebration = achievementReport?.ladders.first { $0.kind == .checkIns && $0.isEarned }
                .map { Celebration.level(LevelUnlock(kind: $0.kind, level: $0.level, date: Date())) }
        case "settings": tab = .me; settingsScrollTarget = "settingsTiles"
        case "valuessettings": tab = .me; mePath = [.settings(.profile)]
        case "speedzones", "valueszones": tab = .me; mePath = [.settings(.profile), .speedZones]
        case "heartrate": tab = .me; mePath = [.settings(.profile), .heartRate]
        case "pitches": tab = .me; mePath = [.settings(.club), .pitches]
        case "pitchsetup":
            tab = .me
            mePath = [.settings(.club), .pitches]
            editingPitch = settings.pitches.first.map { .saved($0.id) } ?? .newPitch
        case "pitchedit":
            if let latest {
                sessionsPath = [.summary(latest), .pitch(latest)]
                editingPitch = .session(latest)
            }
        case "fixtures": tab = .sessions; sessionsPath = [.fixtures]
        case "whynot": tab = .sessions
        case "savednotice": doneNotice = DoneNotice(text: FeedbackStrings.current.saved)
        case "deleteall": tab = .me; mePath = [.settings(.data)]
        case "club": tab = .me; mePath = [.settings(.club), .club]
        case "fixtureteams":
            // L22: a club calendar with three teams of the club, before the player chose one.
            tab = .me
            mePath = [.settings(.club), .fixtures]
            fixtureTeams = [ClubTeam(name: "TJ Sokol Lipová", matches: 26), ClubTeam(name: "TJ Sokol Lipová B", matches: 24),
                            ClubTeam(name: "TJ Sokol Lipová U19", matches: 22)]
        case "healthsave": tab = .me; mePath = [.settings(.data)]; settingsScrollTarget = "data"
        case "matchdaysettings": tab = .me; mePath = [.settings(.watch)]; settingsScrollTarget = "matchday"
        case "livescreen": tab = .me; mePath = [.settings(.watch), .liveScreen]
        case "watchsettings": tab = .me; mePath = [.settings(.watch)]; settingsScrollTarget = "waterlock"
        case "about": tab = .me; mePath = [.settings(.about), .about]
        case "aboutreferee", "aboutrefereekeeper": tab = .me; mePath = [.settings(.about), .about, .aboutReferee]
        case "notificationsoff":
            tab = .me
            mePath = [.settings(.reminders)]
            notificationsDenied = true
            settingsScrollTarget = "reminders"
        case "todayload":
            todayScrollTarget = "loadCard"
        case "todaymatch":
            todayScrollTarget = "nextMatchCard"
        case "widgettap", "widgettapgym":
            // U3: a page open on Today (a running gym session for the second), then a widget tap.
            if screen == "widgettapgym" {
                openGymDemo("gymsession")
            } else {
                todayPath = [.bedtime]
                scrollToReadiness = true
            }
            Task { @MainActor [weak self] in
                try? await Task.sleep(for: .milliseconds(1500))
                if let url = URL(string: "footballbuddy://today") { _ = self?.openDeepLink(url) }
            }
        case "calendarsuggest":
            tab = .me
            mePath = [.settings(.club), .club]
            calendarSuggestion = FixtureCalendarSuggestion(calendarID: "demo-calendar", calendarTitle: "Sokol Lipová – muži",
                                                           club: DemoData.club, matchCount: 14)
        case "schedule": tab = .training; trainingPath = [.schedule]
        case "week", "weekempty": tab = .training; trainingPath = [.week]
        case "guidedeffort":
            tab = .training
            trainingPath = [.week]
            guidedEffort = activityLog.last { $0.awaitsRating }.map { GuidedEffortTarget(entry: $0) }
        case "plans", "breakquiz", "breakplan", "breakgoals", "breakplangoals", "breakmissed", "planstart": tab = .training; trainingPath = [.plans]
        case "healthsources": tab = .me; mePath = [.settings(.data), .healthSources]
        case "insights": shownExplanation = MetricGuide.sleep
        case "sleepsettings": tab = .me; mePath = [.settings(.data), .sleepSettings]
        case "matchmorning": todayPath = [.readiness]
        case "sleepstages":
            shownExplanation = MetricGuide.sleep
            scrollToSleepStages = true
        case "sleepcharts":
            shownExplanation = MetricGuide.sleep
            scrollToSleepCharts = true
        case "summary", "summaryestimated", "summarysmall": if let latest { sessionsPath = [.summary(latest)] }
        case "rundetail": if let run = guidedRuns.runs.last(where: { $0.workout == .fourByFour }) { sessionsPath = [.summary(run.id)] }
        case "rundetailcombined":
            guidedRuns.add(DemoData.combinedRun(now: Date()))
            if let run = guidedRuns.runs.last(where: { $0.workoutIDs.count > 1 }) { sessionsPath = [.summary(run.id)] }
        case "combine":
            todayPath = [.addTraining, .trainingGoals(.running), .trainingOptions(.vo2max), .workout(.fourByFour)]
            showsCombineDemo = true
        case "rundetailhealth": if let run = guidedRuns.runs.last(where: \.isFromHealth) { sessionsPath = [.summary(run.id)] }
        case "valuessummary":
            if let match = summaries.first(where: { $0.kind == .match })?.id { sessionsPath = [.summary(match)] }
        case "weatherfailed": if let latest { sessionsPath = [.summary(latest)] }
        case "summarycharts", "summarygaps", "summarymeasured":
            if let latest {
                sessionsPath = [.summary(latest)]
                scrollToHeartRate = true
            }
        case "pitch", "pitchestimated", "pitchsmall": if let latest { sessionsPath = [.summary(latest), .pitch(latest)] }
        case "pitchzones":
            if let latest {
                sessionsPath = [.summary(latest), .pitch(latest)]
                scrollToZones = true
            }
        case "sprints": if let latest { sessionsPath = [.summary(latest), .sprints(latest)] }
        case "details": if let latest { sessionsPath = [.summary(latest), .details(latest)] }
        case "matchstretches":
            if let match = summaries.first(where: { $0.kind == .match })?.id { sessionsPath = [.summary(match)] }
        case "editrecording":
            if let match = summaries.first(where: { $0.kind == .match })?.id { sessionsPath = [.summary(match), .editRecording(match)] }
        case "compare": if let latest { sessionsPath = [.summary(latest), .compare(latest)] }
        case "season", "valuesseason", "seasonmirror", "seasongoal", "seasongoaledit", "seasoncounters": tab = .form; formPath = [.season]
        case "summaryindoor": if let match = summaries.first(where: { $0.diary?.format == .indoor }) { sessionsPath = [.summary(match.id)] }
        case "summaryfun":
            if let match = summaries.first(where: { $0.kind == .match && $0.diary?.rating != nil }) { sessionsPath = [.summary(match.id)] }
        case "settingsfun": tab = .me; mePath = [.settings(.watch)]; settingsScrollTarget = "playforfun"
        case "kickconsent": showKickNotice = true
        case "settingskicks": tab = .me; mePath = [.settings(.watch)]; settingsScrollTarget = "kickdata"
        case "kickfolder":
            tab = .me
            mePath = [.settings(.watch)]
            settingsScrollTarget = "kickdata"
            // Sending: two files written, one still waiting.
            var state = KickFolderState(bookmark: Data(), folderName: "FootballBuddy kicks")
            state.markWritten(KickFolderItem(.recording("demo-1")), at: Date())
            state.markWritten(KickFolderItem(.recording("demo-2")), at: Date())
            kickFolder = state
            kickFolderWaiting = 1
        case "settingshalf": tab = .me; mePath = [.settings(.watch)]; settingsScrollTarget = "halfbyformat"
        case "watchtips":
            updateWithoutReindex { $0.halfTimeTips = true }
            tab = .me
            mePath = [.settings(.watch)]
            settingsScrollTarget = "halftimetips"
        case "weekreview": tab = .sessions; sessionsPath = [.weekReview]
        case "weekplan":
            updateWithoutReindex {
                $0.whenWherePlan = WhenWherePlan(item: .copenhagen, weekday: 7, part: .morning, place: .home,
                                                 fallbackWeekday: 1, fallbackPart: .evening)
            }
            tab = .sessions
            sessionsPath = [.weekReview]
            scrollToPlan = true
        case "remindercounts":
            seedDemoReminderCounts()
            tab = .me
            mePath = [.settings(.reminders)]
            settingsScrollTarget = "remindercounts"
        case "matchdiarycounters", "matchdiarykeeper", "matchdiaryreflect":
            if let match = summaries.first(where: { $0.diary?.nextTime != nil })?.id {
                sessionsPath = [.summary(match)]
                diaryEntry = DiaryEntryTarget(id: match)
            }
        case "summarydiary":
            if let match = summaries.first(where: { $0.diary?.nextTime != nil })?.id { sessionsPath = [.summary(match)] }
        case "aftermatch":
            if let match = summaries.first(where: { $0.kind == .match })?.id {
                sessionsPath = [.summary(match)]
                diaryEntry = DiaryEntryTarget(id: match, quick: true)
            }
        case "matchdiary", "matchdiaryindoor", "matchdiaryfun":
            if let match = summaries.first(where: { $0.kind == .match })?.id {
                sessionsPath = [.summary(match)]
                diaryEntry = DiaryEntryTarget(id: match)
            }
        case "share", "sharesquare", "shareestimated", "sharesmall":
            if let match = summaries.first(where: { $0.kind == .match })?.id {
                sessionsPath = [.summary(match)]
                shareCard = .session(match)
            }
        case "shareseason":
            tab = .form
            formPath = [.season]
            shareCard = .season(seasons[0])
        case "reindexing": isReindexing = true
        default: break
        }
    }
}

/// A logged guided workout waiting for its effort (`ActivityLogEntry.awaitsEffort`, H10).
struct GuidedEffortTarget: Identifiable, Hashable {
    let entry: ActivityLogEntry
    var id: ActivityLogEntry { entry }
}

/// Receives finished sessions from the watch.
final class WatchReceiver: NSObject, WCSessionDelegate {
    /// The session file and the id the watch put in its transfer metadata.
    var onSessionData: ((Data, String?) -> Void)?
    var onPitch: ((PitchCalibration) -> Void)?
    var onGuidedResult: ((GuidedResult) -> Void)?
    var onGym: ((GymWatchMessage) -> Void)?
    var onKickSensor: ((Bool) -> Void)?
    var onKickRecording: (() -> Void)?
    var onWake: (() -> Void)?
    var onMyRuns: ((MyRunLibrary) -> Void)?
    var onGuidedRun: ((Data) -> Void)?
    var onCatalogueFailed: (() -> Void)?
    /// `true`: the watch or its app may be new.
    var onWatchChanged: ((Bool) -> Void)?

    func session(_ session: WCSession, didReceiveUserInfo userInfo: [String: Any]) {
        guard !isInert else { return }
        if let pitch = PitchMarking.pitch(fromUserInfo: userInfo) {
            onPitch?(pitch)
        }
        if let result = GuidedResult(userInfo: userInfo) {
            onGuidedResult?(result)
        }
        if let message = GymWatchMessage(userInfo: userInfo) {
            onGym?(message)
        }
        if let library = MyRunLibrary.decode(userInfo[MyRunLibrary.userInfoKey] as? Data) {
            onMyRuns?(library)
        }
    }

    /// The gym session for the watch, queued like a plan; `false` when the watch app is not there.
    func send(_ message: GymWatchMessage) -> Bool {
        guard !isInert, isWatchAppInstalled, let info = try? message.userInfo() else { return false }
        WCSession.default.transferUserInfo(info)
        return true
    }

    /// Queued like the watch's own transfers: the watch gets it when it is near, also later.
    func send(_ plan: GuidedPlan) -> Bool {
        guard !isInert, isWatchAppInstalled, let info = try? plan.userInfo() else { return false }
        WCSession.default.transferUserInfo(info)
        return true
    }

    /// Set on the main thread, read on the WatchConnectivity queue as well.
    private let lock = NSLock()
    private var storedWatchSettings: WatchSettings?
    private var storedReadiness: Data?
    private var storedMyRuns: Data?
    private var opened = false

    /// From now on the phone's own settings and readiness go out (`PhoneWake.contextBase`).
    func phoneOpened() {
        lock.withLock { opened = true }
        pushSettings()
    }

    /// My runs for the watch: in the application context while they fit, else queued as a transfer of their own.
    var myRuns: Data? {
        get { lock.withLock { storedMyRuns } }
        set {
            let changed = lock.withLock { () -> Bool in
                defer { storedMyRuns = newValue }
                return storedMyRuns != newValue
            }
            guard changed else { return }
            if let newValue, newValue.count > MyRunLibrary.contextByteLimit {
                transfer(myRuns: newValue)
            } else {
                pushSettings()
            }
        }
    }

    private func transfer(myRuns data: Data) {
        guard !isInert, isWatchAppInstalled else { return }
        WCSession.default.transferUserInfo([MyRunLibrary.userInfoKey: data])
    }

    /// The readiness widgets on the watch read the phone's snapshot from the application context.
    var readinessSnapshot: Data? {
        get { lock.withLock { storedReadiness } }
        set {
            let changed = lock.withLock { () -> Bool in
                defer { storedReadiness = newValue }
                return storedReadiness != newValue
            }
            if changed { pushSettings() }
        }
    }

    /// Kept as application context, so the watch gets the latest value whenever it connects.
    var watchSettings: WatchSettings? {
        get { lock.withLock { storedWatchSettings } }
        set {
            lock.withLock { storedWatchSettings = newValue }
            pushSettings()
        }
    }

    /// The demo run: the watch's files, settings and confirmations belong to the real app, so nothing is taken, sent or
    /// confirmed. The session is not even activated (`AppModel.init`), because the system would hand it the queued
    /// userInfo and recordings, which are delivered once and are gone from the watch afterwards. These guards stay as a
    /// safety net. Not activated, `isPaired` is false, so the watch rows in a demo run read "not paired".
    var isInert = false

    private static let ackedKey = "ackedSessions"
    /// The last sessions saved; the watch drops its copy of each. Idempotent: re-sending is harmless.
    private var acked: [String] = UserDefaults.standard.stringArray(forKey: ackedKey) ?? []

    func hasAcknowledged(_ id: UUID) -> Bool {
        lock.withLock { acked.contains(id.uuidString) }
    }

    func acknowledge(_ id: UUID) {
        guard !isInert else { return }
        let snapshot: [String] = lock.withLock {
            acked.removeAll { $0 == id.uuidString }
            acked.append(id.uuidString)
            acked = Array(acked.suffix(30))
            return acked
        }
        UserDefaults.standard.set(snapshot, forKey: Self.ackedKey)
        pushSettings()
    }

    /// Settings and confirmations travel together: application context is replaced as a whole.
    /// Runs under the lock so a push from the delegate queue cannot overwrite a newer one.
    private func pushSettings() {
        guard !isInert, WCSession.isSupported(), WCSession.default.activationState == .activated, WCSession.default.isPaired else { return }
        lock.withLock {
            var fresh = (try? storedWatchSettings?.context()) ?? [:]
            if let storedReadiness { fresh[ReadinessSnapshot.storageKey] = storedReadiness }
            var context = PhoneWake.contextBase(opened: opened, fresh: fresh, last: WCSession.default.applicationContext)
            context[WatchSettings.ackedKey] = acked
            if let storedMyRuns, storedMyRuns.count <= MyRunLibrary.contextByteLimit {
                context[MyRunLibrary.userInfoKey] = storedMyRuns
            }
            try? WCSession.default.updateApplicationContext(context)
        }
    }

    func activate() {
        guard WCSession.isSupported() else { return }
        WCSession.default.delegate = self
        WCSession.default.activate()
    }

    var isPaired: Bool {
        WCSession.isSupported() && WCSession.default.activationState == .activated && WCSession.default.isPaired
    }

    var isWatchAppInstalled: Bool {
        isPaired && WCSession.default.isWatchAppInstalled
    }

    func session(_ session: WCSession, didReceiveApplicationContext applicationContext: [String: Any]) {
        receiveKickSensor(applicationContext)
    }

    private func receiveKickSensor(_ context: [String: Any]) {
        guard !isInert, let has = context[WatchSettings.kickSensorKey] as? Bool else { return }
        onKickSensor?(has)
    }

    func session(_ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState, error: Error?) {
        pushSettings()
        receiveKickSensor(session.receivedApplicationContext)
        onWatchChanged?(false)
        // A library too large for the context waited for the session.
        if let data = myRuns, data.count > MyRunLibrary.contextByteLimit { transfer(myRuns: data) }
    }

    /// A watch paired or the watch app installed (also after a watch reset) while this app runs: a context sent before
    /// did not reach it, and nothing else would send one until the next change.
    func sessionWatchStateDidChange(_ session: WCSession) {
        pushSettings()
        onWatchChanged?(true)
    }

    func sessionDidBecomeInactive(_ session: WCSession) {}

    func sessionDidDeactivate(_ session: WCSession) {
        session.activate()
    }

    func session(_ session: WCSession, didReceiveMessage message: [String: Any]) {
        guard !isInert, PhoneWake.isWake(message) else { return }
        onWake?()
    }

    func session(_ session: WCSession, didFinish fileTransfer: WCSessionFileTransfer, error: Error?) {
        catalogueSent(session, fileTransfer, error: error)
    }

    /// The file is deleted when this returns, so it is read here.
    func session(_ session: WCSession, didReceive file: WCSessionFile) {
        guard !isInert, let data = try? Data(contentsOf: file.fileURL) else { return }
        if file.metadata?["type"] as? String == RepRecordingBatch.transferType {
            RepRecordingFolder.save(data)
            return
        }
        if file.metadata?["type"] as? String == KickRecording.transferType {
            KickRecordingFolder.save(data)
            onKickRecording?()
            return
        }
        if file.metadata?["type"] as? String == GuidedRunRecording.transferType {
            onGuidedRun?(data)
            return
        }
        onSessionData?(data, file.metadata?["id"] as? String)
    }
}

// MARK: Pitch: found automatically, adjusted on the map

/// What the pitch map editor edits.
enum PitchEditorTarget: Hashable, Identifiable {
    case saved(UUID)
    case newPitch
    case session(UUID)

    var id: String {
        switch self {
        case .saved(let id): "saved-\(id)"
        case .newPitch: "new"
        case .session(let id): "session-\(id)"
        }
    }
}

//// What "Find automatically" came back with.
struct PitchFinding {
    var corners: [GeoCoordinate]
    var name: String?
    var source: PitchSource
    var osmID: Int64?
    /// The mapped pitch, for its names (operator, ground) when the outline becomes a saved pitch.
    var osm: OSMPitch?
}

extension AppModel {
    /// After a session arrives or is imported (`PitchMemory.check`): the player's own choice stays;
    /// a saved pitch holding most of the track is assigned, also over the watch's choice; with none,
    /// the mapped pitch on OpenStreetMap is remembered and assigned when automatic lookup is on.
    /// Without either, the analysis keeps estimating the outline from the track. A lookup the server
    /// could not answer (no signal in the changing room, an error) waits in `PendingPitchStore`. So does a
    /// session that arrived while this one's lookup ran (one request at a time): it is asked right after.
    func autoAssignPitch(_ id: UUID) async {
        let outcome = await assignPitchAutomatically(id)
        guard !demo else { return }
        if outcome != .done {
            let queued = PendingPitchQueue.adding(id, to: PendingPitchStore.list, now: Date())
            PendingPitchStore.list = PendingPitchQueue.after(outcome, for: id, in: queued, now: Date())
        }
        if outcome != .offline {
            await retryPendingPitchLookups()
        }
    }

    /// The waiting lookups, one request at a time, when the app opens or a session arrives: the same search
    /// box goes out as on the first try, and a session queued while the round runs is asked in it too.
    /// Without a connection the round stops; off, the switch empties the queue; before the S1 answer it waits.
    func retryPendingPitchLookups() async {
        guard !demo, !PendingPitchStore.retrying else { return }
        switch pitchLookupGate {
        case .drop:
            PendingPitchStore.list = []
            return
        case .hold:
            // Not answered yet (S1): the queue waits, nothing is sent.
            return
        case .send:
            break
        }
        PendingPitchStore.retrying = true
        defer { PendingPitchStore.retrying = false }
        PendingPitchStore.list = PendingPitchQueue.pruned(PendingPitchStore.list, now: Date())
        var tried: Set<UUID> = []
        while let item = PendingPitchQueue.next(in: PendingPitchStore.list, now: Date(), tried: tried) {
            guard pitchLookupGate == .send else { return }
            tried.insert(item.sessionID)
            let outcome = await assignPitchAutomatically(item.sessionID)
            PendingPitchStore.list = PendingPitchQueue.after(outcome, for: item.sessionID, in: PendingPitchStore.list, now: Date())
            if outcome == .offline { return }
        }
    }

    private func assignPitchAutomatically(_ id: UUID) async -> PendingPitchQueue.Outcome {
        guard !demo, let record = try? library.store.record(id) else { return .done }
        switch PitchMemory.check(record.details, track: record.playedLocations, pitches: settings.pitches) {
        case .keep:
            return .done
        case .assign(let pitchID):
            assignPitch(pitchID, to: id)
            return .done
        case .lookUp:
            if record.details.pitchID != nil {
                assignPitch(nil, to: id)
            }
            guard let box = PitchFinder.searchBox(for: record.playedLocations) else { return .done }
            switch pitchLookupGate {
            case .drop:
                return .done
            case .hold:
                // Not answered yet (S1): waits in the queue uncounted, like a lookup without a connection.
                return .offline
            case .send:
                break
            }
            switch await PitchLookup.shared.answer(in: box) {
            case .notNow:
                return .offline
            case .failed:
                return .retry
            case .pitches(let mapped):
                // Z20: the ground of a pitch the player deleted is not added again on its own.
                let allowed = PitchMemory.notDeleted(mapped, deleted: settings.deletedPitches)
                guard let match = PitchFinder.bestMatch(allowed, track: record.playedLocations) else { return .done }
                let pitchID = remember(ConfirmedOutline(corners: match.corners, source: .openStreetMap, osm: match.pitch,
                                                        confirmedByPlayer: false))
                assignPitch(pitchID, to: id)
                return .done
            }
        }
    }

    /// The editor button "Find automatically": the mapped pitch for this session or outline, else the rectangle around the
    /// session track. Asks OpenStreetMap only with pitch lookup allowed and on (S1). An answer kept from an earlier lookup
    /// that holds no match is asked again (Z23): the pitch may have been mapped since. Pitches the player deleted are
    /// found too (Z20 holds back only the automatic lookup).
    func findPitch(for target: PitchEditorTarget, current corners: [GeoCoordinate]) async -> PitchFinding? {
        var track: [LocationSample] = []
        if case .session(let id) = target, let record = try? library.store.record(id) {
            track = record.playedLocations
        }
        let box = PitchFinder.searchBox(for: track)
            ?? (corners.count == 4 ? GeoBox.around(PitchCalibration(name: "", corners: corners).center,
                                                   radiusMeters: PitchFinder.searchRadiusMeters) : nil)
        // The demo and the UI tests never ask the public server.
        if let box, pitchLookupGate == .send, !demo {
            let kept = await PitchLookup.shared.hasCachedAnswer(for: box)
            let first = await PitchLookup.shared.pitches(in: box)
            var found = Self.mappedMatch(first, track: track, corners: corners)
            if found == nil, kept {
                let fresh = await PitchLookup.shared.pitches(in: box, refresh: true)
                found = Self.mappedMatch(fresh, track: track, corners: corners)
            }
            if let found {
                return PitchFinding(corners: found.corners, name: PitchMemory.osmName(found.pitch), source: .openStreetMap,
                                    osmID: found.pitch.id, osm: found.pitch)
            }
        }
        if let estimate = PitchFinder.estimatedCorners(from: track) {
            return PitchFinding(corners: estimate, name: nil, source: .estimated, osmID: nil)
        }
        return nil
    }

    private static func mappedMatch(_ mapped: [OSMPitch]?, track: [LocationSample], corners: [GeoCoordinate]) -> PitchMatch? {
        guard let mapped else { return nil }
        return track.isEmpty ? PitchFinder.bestMatch(mapped, covering: corners) : PitchFinder.bestMatch(mapped, track: track)
    }

    /// Where the editor starts: the outline already in use, else the estimate from the track, else
    /// a full-size pitch around the latest session (or a default spot to pan from).
    func startingPitch(for target: PitchEditorTarget) -> PitchCalibration {
        switch target {
        case .saved(let id):
            if let pitch = settings.pitch(id) { return pitch }
        case .session(let id):
            if let record = try? library.store.record(id) {
                if let pitch = record.details.pitch(in: settings) { return pitch }
                if let estimate = record.estimatedPitch(name: String(localized: "This match")) {
                    return estimate
                }
            }
        case .newPitch:
            break
        }
        let latest = summaries.first.flatMap { try? library.store.record($0.id) }
        let center = latest.flatMap { PitchFinder.center(of: $0.locations) } ?? DemoData.pitchOrigin
        return PitchCalibration(name: String(localized: "New pitch"),
                                corners: PitchFinder.rectangle(center: center, length: 100, width: 64, bearingDegrees: 90),
                                source: .manual)
    }

    /// The editor on a saved pitch (Settings → Pitches): its outline, and the name when the player changed it.
    func updateSavedPitch(_ id: UUID, corners: [GeoCoordinate], source: PitchSource, osmID: Int64?, name: String?) {
        update { settings in
            guard let index = settings.pitches.firstIndex(where: { $0.id == id }) else { return }
            settings.pitches[index].corners = corners
            settings.pitches[index].source = source
            settings.pitches[index].osmID = osmID
            settings.pitches[index].savedAt = Date()
            if let name, !name.isEmpty {
                settings.pitches[index].name = name
                settings.pitches[index].namedAutomatically = nil
            }
        }
    }

    /// The editor's Save for one session. Remembered (the default): the outline becomes or updates a
    /// saved pitch and the session points to it. Not remembered: the session keeps it as its own outline.
    func saveSessionPitch(_ outline: PitchCalibration, for id: UUID, remember keep: Bool, typedName: String?, osm: OSMPitch?) {
        guard let record = try? library.store.record(id) else { return }
        var details = record.details
        if keep {
            details.pitchID = remember(ConfirmedOutline(corners: outline.corners, source: outline.source, osmID: outline.osmID, osm: osm,
                                                        name: typedName, confirmedByPlayer: true))
            details.pitchOverride = nil
        } else {
            var own = outline
            own.setAED(answer: nil, note: nil)
            details.pitchOverride = own
        }
        details.pitchChoice = .player
        updateDetails(id, details: details)
    }

    /// Corners marked on the watch: kept like any confirmed outline; the same ground updates its pitch.
    func rememberMarkedPitch(_ pitch: PitchCalibration) {
        remember(ConfirmedOutline(corners: pitch.corners, source: .watch, confirmedByPlayer: true, provisionalName: pitch.name),
                 newID: pitch.id)
    }

    /// Adds or updates the saved pitch for an outline and returns its id. A new pitch the map has
    /// no name for is named from its address once the geocoder answers.
    @discardableResult
    func remember(_ outline: ConfirmedOutline, newID: UUID = UUID()) -> UUID {
        let result = PitchMemory.remember(outline, into: settings.pitches, now: Date(), newID: newID)
        update { settings in
            settings.pitches = result.pitches
            // Z20: the player saved this ground again (editor, watch corners), so it is no longer a deleted one.
            if outline.confirmedByPlayer {
                settings.deletedPitches = PitchMemory.restoring(outline.corners, osmID: outline.osmID, in: settings.deletedPitches)
            }
        }
        if result.needsPlaceName, let pitch = settings.pitch(result.pitchID) {
            nameFromAddress(pitch)
        }
        return result.pitchID
    }

    /// Apple's geocoder gets the pitch's centre, so it is asked only with pitch lookup allowed and on (S1); before the
    /// answer a new pitch keeps its provisional name.
    private func nameFromAddress(_ pitch: PitchCalibration) {
        guard !demo, pitchLookupGate == .send else { return }
        let provisional = pitch.name
        Task {
            guard let place = await PitchPlaces.place(at: pitch.center),
                  let named = PitchMemory.applyingPlace(place, to: pitch.id, provisionalName: provisional, in: settings.pitches)
            else { return }
            updatePitchNames(named)
        }
    }

    // MARK: Pitch list

    /// Sessions per saved pitch and the latest of them.
    var pitchUsage: [UUID: PitchUsage] {
        PitchMemory.usage(of: settings.pitches, summaries: summaries)
    }

    func renamePitch(_ id: UUID, to name: String) {
        updatePitchNames(PitchMemory.rename(id, to: name, in: settings.pitches))
    }

    /// Sessions on `source` use `target` from now on; the target keeps its outline and name.
    func mergePitch(_ source: UUID, into target: UUID) {
        update { $0.pitches = PitchMemory.merge(source, into: target, in: $0.pitches) }
    }

    /// Sessions on the pitch go back to the outline estimated from their track; the map does not bring it back (Z20).
    func deletePitch(_ id: UUID) {
        update { settings in
            let result = PitchMemory.delete(id, from: settings.pitches, remembering: settings.deletedPitches, now: Date())
            settings.pitches = result.pitches
            settings.deletedPitches = result.deleted
        }
    }

    /// A name changes nothing in the analysis: no reindex, but the watch shows the new name.
    private func updatePitchNames(_ pitches: [PitchCalibration]) {
        updateWithoutReindex { $0.pitches = pitches }
        receiver.watchSettings = currentWatchSettings(settings)
    }

    /// An automatic choice; never over the player's own.
    private func assignPitch(_ pitchID: UUID?, to id: UUID) {
        guard let record = try? library.store.record(id), record.details.pitchChoice != .player,
              record.details.pitchOverride == nil else { return }
        var details = record.details
        details.pitchID = pitchID
        details.pitchChoice = pitchID == nil ? nil : .automatic
        updateDetails(id, details: details)
    }
}
