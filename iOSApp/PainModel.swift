import AppCore
import Foundation

/// The pain log's sheet: the form (with consent first when needed) or the result of one entry.
enum PainSheet: Identifiable, Hashable {
    case entry(BodyRegion?)
    case result(UUID)

    var id: String {
        switch self {
        case .entry(let region): "entry-\(region?.rawValue ?? "")"
        case .result(let id): "result-\(id.uuidString)"
        }
    }
}

/// The pain log on the iPhone (docs/PAIN_LOG.md). It only refers, lightens the day and guards training
/// with pain; nothing here opens or suggests an exercise.
extension AppModel {
    static let painDemoScreens: Set<String> = ["pain", "painresult", "painconsent", "painmild"]

    var painConsented: Bool { settings.painLogConsent != nil }

    var painAssessments: [PainAssessment] {
        painLog.assessments(now: Date(), calendar: .current).filter { $0.rule != .painFree }
    }

    var stalePainEntries: [PainEntry] {
        painLog.stale(now: Date(), calendar: .current)
    }

    /// Pain per sore area for the extras gate: missing areas are free, 10 means keep everything off it.
    var painLevels: [BodyRegion: Int] {
        painLog.extrasGate(now: Date(), calendar: .current)
    }

    var painBlocksSuggestions: Bool {
        painLog.dayEffect(now: Date(), calendar: .current).blocksAllSuggestions
    }

    /// S8: the day a mild area cannot make lighter (a match day, the day before one, a recovery day), for the result screen
    /// and the status; `nil` when it makes the day one step lighter. Runs the day planner: read it once per screen.
    var painKeptDay: PainKeptDay? {
        painLog.keptDay(planned: plannedAdvice.type, now: Date(), calendar: .current)
    }

    /// Areas the morning check asks about after the player trained with pain yesterday.
    var painMorningChecksDue: [BodyRegion] {
        let trained = summaries.map(\.startDate) + activityLog.filter(\.done).map { $0.day(in: .current) } + warmUps
        return painLog.morningChecksDue(trainedOn: trained, now: Date(), calendar: .current)
    }

    func agreeToPainLog() {
        updateWithoutReindex { $0.painLogConsent = Date() }
    }

    /// S7: the backup would bring pain entries to this iPhone, which has no agreement (never given, or withdrawn): the
    /// restore screen asks for it first.
    func restoreNeedsPainConsent(_ pending: PendingRestore) -> Bool {
        guard let log = try? BackupFile.painLog(pending.data) else { return false }
        return BackupMerge.painRestoreNeedsConsent(log, phoneConsent: settings.painLogConsent, now: Date(), calendar: .current)
    }

    /// Withdrawing the agreement deletes the whole log.
    func withdrawPainLogConsent() {
        deletePainLog()
        updateWithoutReindex { $0.painLogConsent = nil }
    }

    /// The CSV and the backup files made for the share sheet go too, so no copy of the log stays in the app's files.
    func deletePainLog() {
        painStore.deleteUnreadableCopy()
        savePainLog(PainLog())
        try? FileManager.default.removeItem(at: Self.painLogCSVURL)
        BackupFile.removeTemporaryFiles()
    }

    /// Saves the entry (an update that skipped the questions keeps the earlier answers) and returns it as stored.
    @discardableResult
    func savePainEntry(_ entry: PainEntry) -> PainEntry {
        let now = Date()
        let prepared = painLog.prepared(entry, now: now, calendar: .current)
        var log = painLog
        log.add(prepared, now: now, calendar: .current)
        savePainLog(log)
        return prepared
    }

    func answerPainMorningCheck(_ region: BodyRegion, settled: Bool) {
        var log = painLog
        log.recordMorningCheck(region: region, settled: settled, now: Date(), calendar: .current)
        savePainLog(log)
    }

    /// "A doctor or physio has checked it and said I may train."
    func clearPainEntry(_ id: UUID) {
        var log = painLog
        log.clear(id, now: Date())
        savePainLog(log)
    }

    /// The widgets get only today's suggestion type (e.g. "Recovery"), never the area or the level.
    func savePainLog(_ log: PainLog) {
        painLog = log
        painStore.save(log)
        publishWidgetSnapshot()
        refreshAchievements()
        // An emergency or a head knock: no warm-up reminder today.
        rescheduleWarmUpReminders()
        rescheduleHomeStrengthReminders()
    }

    static var painLogCSVURL: URL {
        FileManager.default.temporaryDirectory.appendingPathComponent(TemporaryExports.painLogCSVName)
    }

    /// The player's own copy, for the share sheet.
    func painLogCSVFile() -> URL? {
        let url = Self.painLogCSVURL
        do {
            try painLog.csv().write(to: url, atomically: true, encoding: .utf8)
            return url
        } catch {
            return nil
        }
    }

    /// The `painresult` demo screen: an ankle the player can't walk on, which the app refers.
    static func demoPainLog(now: Date) -> PainLog {
        let calendar = Calendar.current
        let since = calendar.startOfDay(for: now.addingTimeInterval(-86_400))
        var log = PainLog()
        log.add(PainEntry(region: .ankle, level: 5, onset: .sudden, since: since, recordedAt: now, flags: [.cannotWalk], asked: true),
                now: now, calendar: calendar)
        return log
    }

    /// The `painmild` demo screen: a knee at 2/10 on the demo's match day (a recovery day once the 10:00 match is recorded),
    /// which does not make the day lighter (S8).
    static func demoMildPainLog(now: Date) -> PainLog {
        let calendar = Calendar.current
        var log = PainLog()
        log.add(PainEntry(region: .knee, level: 2, onset: .gradual, since: calendar.startOfDay(for: now), recordedAt: now, asked: true),
                now: now, calendar: calendar)
        return log
    }
}
