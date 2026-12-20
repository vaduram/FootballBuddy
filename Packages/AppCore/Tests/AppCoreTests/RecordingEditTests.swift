import AppCore
import Foundation
import Testing

/// Package D1: the edit of a recording after the match. docs/research/algorithms/RECORDING_EDIT.md.
struct RecordingEditTests {
    let now = Date(timeIntervalSince1970: 1_795_900_000)

    var settings: AppSettings {
        var s = AppSettings()
        s.birthYear = 1992
        s.pitches = [DemoData.pitch]
        return s
    }

    /// 2 × 45 min with 15 min between: stretches [0, 2700] (half 0) and [3600, 6300] (half 1), readings only inside them.
    func match(effort: Int = 7) -> SessionRecord {
        DemoData.session(kind: .match, startDate: now.addingTimeInterval(-3600 * 3), effort: effort, seed: 18)
    }

    /// The same match where the player paused in the first half from 1800 to 2100: the watch kept no readings then.
    func matchWithWatchPause() -> SessionRecord {
        var record = match()
        record.locations.removeAll { $0.time >= 1800 && $0.time < 2100 }
        record.heartRates.removeAll { $0.time >= 1800 && $0.time < 2100 }
        record.intervals = [
            ActiveInterval(period: 0, start: 0, end: 1800),
            ActiveInterval(period: 0, start: 2100, end: 2700),
            ActiveInterval(period: 1, start: 3600, end: 6300),
        ]
        return record
    }

    func summary(_ record: SessionRecord) -> SessionSummary {
        SessionSummary(record: record, analysis: SessionAnalysis(record: record, settings: settings,
                                                                 context: AnalysisContext(currentYear: 2026)))
    }

    func basis(_ record: SessionRecord) -> RecordingEdit.Basis { RecordingEdit.Basis(record: record) }

    // MARK: Operations

    @Test func trimmingTheStartMovesTheFirstEdgeAndKeepsTheRest() throws {
        let record = match()

        let result = try basis(record).trimStart(record.intervals, to: 300)

        #expect(result == [ActiveInterval(period: 0, start: 300, end: 2700), ActiveInterval(period: 1, start: 3600, end: 6300)])
    }

    @Test func trimmingTheEndMovesTheLastEdge() throws {
        let record = match()

        let result = try basis(record).trimEnd(record.intervals, to: 6000)

        #expect(result.last == ActiveInterval(period: 1, start: 3600, end: 6000))
        #expect(result.count == 2)
    }

    @Test func trimmingBackDoesNotStretchTheNextStretchAcrossTheWatchPause() throws {
        let record = matchWithWatchPause()

        let result = try basis(record).trimStart(record.intervals, to: 1900)

        // The first stretch ended before 1900 and left; the next one keeps its own start, not 1900.
        #expect(result.first == ActiveInterval(period: 0, start: 2100, end: 2700))
    }

    @Test func aTrimThatLeavesAShortStretchIsRefused() {
        let record = match()

        #expect(throws: RecordingEdit.Refusal.stretchTooShort) { try basis(record).trimEnd(record.intervals, to: 3630) }
        #expect(throws: RecordingEdit.Refusal.stretchTooShort) { try basis(record).moveHalfBoundary(record.intervals, period: 0, end: 20, nextStart: nil) }
    }

    @Test func anEditThatLeavesNoStretchOrAnEmptyHalfIsRefused() {
        let record = match()

        #expect(throws: RecordingEdit.Refusal.noStretchLeft) { try basis(record).trimStart(record.intervals, to: 7000) }
        #expect(throws: RecordingEdit.Refusal.halfWouldBeEmpty) { try basis(record).trimStart(record.intervals, to: 4000 - 300 + 100) }
        #expect(throws: RecordingEdit.Refusal.halfWouldBeEmpty) { try basis(record).addTimeOff(record.intervals, from: 0, to: 2700) }
    }

    /// The player trims a match recorded as one half, then accepts "Split into halves": the record now has two halves and
    /// the watch's stretches one. The next edit and the way back must both still work.
    @Test func anEditedMatchSplitIntoHalvesAfterwardsStaysEditable() throws {
        var record = match()
        let whole = [ActiveInterval(period: 0, start: 0, end: 6300)]
        record.intervals = whole
        var split = try RecordingEdit.edited(record, stretches: [ActiveInterval(period: 0, start: 0, end: 6000)])
        // What `HalfTimeFinder.apply` leaves: two halves in `intervals`, the watch's one stretch untouched.
        split.intervals = [ActiveInterval(period: 0, start: 0, end: 2700), ActiveInterval(period: 1, start: 3600, end: 6000)]

        let later = try basis(split).trimEnd(split.intervals, to: 5900)
        let saved = try RecordingEdit.edited(split, stretches: later)
        #expect(saved.intervals.map(\.end) == [2700, 5900])
        #expect(saved.watchIntervals == whole)

        let back = try RecordingEdit.edited(split, stretches: split.originalIntervals)
        #expect(!back.isEdited)
        #expect(back.intervals == whole)

        // Dropping the first half is still refused: the halves would start at the second.
        #expect(throws: RecordingEdit.Refusal.halfWouldBeEmpty) { try basis(split).trimStart(split.intervals, to: 3700) }
    }

    @Test func aStretchStaysInsideWhatTheWatchRecorded() {
        let record = match()

        #expect(throws: RecordingEdit.Refusal.outsideRecording) { try basis(record).trimStart(record.intervals, to: -30) }
        #expect(throws: RecordingEdit.Refusal.outsideRecording) { try basis(record).trimEnd(record.intervals, to: 6400) }
    }

    @Test func aStretchCannotReachIntoATimeTheWatchKeptNothing() throws {
        let record = match()

        // Half-time: the watch kept no readings between 2700 and 3600.
        #expect(throws: RecordingEdit.Refusal.noSamples) {
            try basis(record).moveHalfBoundary(record.intervals, period: 0, end: 3000, nextStart: nil)
        }
        #expect(throws: RecordingEdit.Refusal.noSamples) {
            try basis(record).moveHalfBoundary(record.intervals, period: 0, end: nil, nextStart: 3300)
        }
        // Shortening is always allowed there.
        let moved = try basis(record).moveHalfBoundary(record.intervals, period: 0, end: 2500, nextStart: 3800)
        #expect(moved == [ActiveInterval(period: 0, start: 0, end: 2500), ActiveInterval(period: 1, start: 3800, end: 6300)])
    }

    @Test func aStretchMayReachBackWhereTheWatchKeptReadings() throws {
        var record = match()
        // The player split the first half's start away on the phone before: readings exist from 0, the stretch starts at 600.
        record.intervals[0].start = 600
        record.watchIntervals = nil

        let result = try basis(record).trimStart(record.intervals, to: 120)

        #expect(result.first?.start == 120)
    }

    @Test func timeOffThePitchSplitsAStretch() throws {
        let record = match()

        let result = try basis(record).addTimeOff(record.intervals, from: 1200, to: 1800)

        #expect(result == [
            ActiveInterval(period: 0, start: 0, end: 1200), ActiveInterval(period: 0, start: 1800, end: 2700),
            ActiveInterval(period: 1, start: 3600, end: 6300),
        ])
    }

    @Test func timeOffThePitchThatLeavesAShortPieceOrHitsNothingIsRefused() {
        let record = match()

        #expect(throws: RecordingEdit.Refusal.stretchTooShort) { try basis(record).addTimeOff(record.intervals, from: 1200, to: 2680) }
        #expect(throws: RecordingEdit.Refusal.stretchTooShort) { try basis(record).addTimeOff(record.intervals, from: 20, to: 600) }
        #expect(throws: RecordingEdit.Refusal.nothingToChange) { try basis(record).addTimeOff(record.intervals, from: 2800, to: 3500) }
        #expect(throws: RecordingEdit.Refusal.nothingToChange) { try basis(record).addTimeOff(record.intervals, from: 900, to: 900) }
    }

    @Test func timeOffThePitchThatCoversAStretchRemovesIt() throws {
        let record = matchWithWatchPause()

        let result = try basis(record).addTimeOff(record.intervals, from: 1200, to: 2400)

        #expect(result == [
            ActiveInterval(period: 0, start: 0, end: 1200), ActiveInterval(period: 0, start: 2400, end: 2700),
            ActiveInterval(period: 1, start: 3600, end: 6300),
        ])
    }

    @Test func removingTimeOffJoinsTwoStretchesOfTheSameHalf() throws {
        let record = match()
        let split = try basis(record).addTimeOff(record.intervals, from: 1200, to: 1800)

        let joined = try basis(record).removeTimeOff(after: 0, in: split)

        #expect(joined == record.intervals)
    }

    @Test func timeOffThePitchTheWatchPausedThroughCannotBeRemovedWithoutReadings() {
        let record = matchWithWatchPause()

        #expect(throws: RecordingEdit.Refusal.noSamples) { try basis(record).removeTimeOff(after: 0, in: record.intervals) }
        #expect(throws: RecordingEdit.Refusal.notSameHalf) { try basis(record).removeTimeOff(after: 1, in: record.intervals) }
        #expect(throws: RecordingEdit.Refusal.notSameHalf) { try basis(record).removeTimeOff(after: 5, in: record.intervals) }
    }

    @Test func restoreGivesTheWatchStretchesExactly() throws {
        let record = matchWithWatchPause()
        let edited = try RecordingEdit.edited(record, stretches: basis(record).trimStart(record.intervals, to: 300))
        #expect(edited.isEdited)

        let back = RecordingEdit.applying(basis(edited).restore(), to: edited)

        #expect(back.intervals == record.intervals)
        #expect(back.watchIntervals == nil)
        #expect(back == record)
    }

    @Test func theWatchStretchesAreKeptFromTheFirstEditOnly() throws {
        let record = match()
        let first = try RecordingEdit.edited(record, stretches: basis(record).trimStart(record.intervals, to: 300))
        let second = try RecordingEdit.edited(first, stretches: basis(first).trimEnd(first.intervals, to: 6000))

        #expect(second.watchIntervals == record.intervals)
        #expect(second.intervals.first?.start == 300 && second.intervals.last?.end == 6000)
        #expect(second.originalIntervals == record.intervals)
    }

    @Test func editingBackToTheWatchStretchesStoresNothing() throws {
        let record = match()
        let edited = try RecordingEdit.edited(record, stretches: basis(record).trimStart(record.intervals, to: 300))

        let same = try RecordingEdit.edited(edited, stretches: record.intervals)

        #expect(!same.isEdited)
        #expect(same == record)
    }

    // MARK: Samples and marks stay

    @Test func anEditChangesNeitherTheReadingsNorTheMarks() throws {
        var record = match()
        record.marks = [SessionMark(time: 100, kind: .goal), SessionMark(time: 3000, kind: .shot), SessionMark(time: 6200, kind: .goal)]

        let edited = try RecordingEdit.edited(record, stretches: basis(record).trimStart(record.intervals, to: 900))

        #expect(edited.marks == record.marks)
        #expect(edited.locations == record.locations)
        #expect(edited.heartRates == record.heartRates)
        #expect(edited.details == record.details)
    }

    // MARK: Storage, backup, sharing

    @Test func anUneditedRecordStoresNothingNew() throws {
        let record = match()

        let json = try #require(JSONSerialization.jsonObject(with: SessionCodec.encode(record)) as? [String: Any])

        #expect(json["watchIntervals"] == nil)
        #expect(try SessionCodec.decode(SessionCodec.encode(record)) == record)
    }

    @Test func anOlderRecordWithoutTheFieldStillDecodes() throws {
        let record = match()
        var json = try #require(JSONSerialization.jsonObject(with: SessionCodec.encode(record)) as? [String: Any])
        json["watchIntervals"] = nil
        let old = try JSONSerialization.data(withJSONObject: json)

        let decoded = try SessionCodec.decode(old)

        #expect(decoded.watchIntervals == nil && !decoded.isEdited)
        #expect(decoded.intervals == record.intervals)
    }

    @Test func anEditedRecordSurvivesStorageTransferAndBackup() throws {
        let record = match()
        let edited = try RecordingEdit.edited(record, stretches: basis(record).addTimeOff(record.intervals, from: 1200, to: 1800))

        #expect(try SessionCodec.decode(SessionCodec.encode(edited)).watchIntervals == record.intervals)
        #expect(try SessionCodec.decode(SessionCodec.encodeForTransfer(edited)).watchIntervals == record.intervals)
        let (restored, _) = try BackupArchive.decode(BackupArchive.encode(BackupContents(createdAt: now, appVersion: "0.1.0",
                                                                                          sessions: [edited])))
        let back = try #require(restored.sessions.first)
        #expect(back.intervals == edited.intervals)
        #expect(back.watchIntervals == record.intervals)
        #expect(back.isEdited)
    }

    @Test func anOldBackupWithoutEditsRestoresUnedited() throws {
        let record = match()

        let (restored, _) = try BackupArchive.decode(BackupArchive.encode(BackupContents(createdAt: now, appVersion: "0.1.0",
                                                                                          sessions: [record])))

        #expect(restored.sessions.first?.watchIntervals == nil)
        #expect(restored.sessions.first?.intervals == record.intervals)
    }

    @Test func oldSettingsStillDecode() throws {
        let old = try JSONDecoder().decode(AppSettings.self, from: Data("{}".utf8))

        #expect(old.onboardingDone == false)
    }

    @Test func theSharedRecordingCarriesTheEditedStretchesButNotTheWatchOnes() throws {
        let record = match()
        let edited = try RecordingEdit.edited(record, stretches: basis(record).trimStart(record.intervals, to: 300))

        let shared = edited.forSharing

        #expect(shared.intervals == edited.intervals)
        #expect(shared.watchIntervals == nil)
        #expect(edited.watchIntervals == record.intervals)
    }

    @Test func aResentRecordingKeepsTheEdit() throws {
        let library = SessionLibrary(store: InMemorySessionStore())
        let record = match()
        try library.save(record, settings: settings, now: now)
        try library.editRecording(record.id, stretches: basis(record).trimEnd(record.intervals, to: 6000), settings: settings, now: now)

        try library.ingest(SessionCodec.encodeForTransfer(record), settings: settings, now: now)

        let stored = try library.store.record(record.id)
        #expect(stored.intervals.last?.end == 6000)
        #expect(stored.watchIntervals == record.intervals)
    }

    // MARK: The numbers after an edit

    @Test func trimmingTheEndShortensTheMinutesAndTheLoad() throws {
        let record = match()
        let before = summary(record)

        let edited = try RecordingEdit.edited(record, stretches: basis(record).trimEnd(record.intervals, to: 5400))
        let after = summary(edited)

        #expect(isClose(after.activeSeconds, 2700 + 1800))
        #expect(isClose(SeasonCalculator.playedMinutes(of: after), 75))
        #expect(after.meters < before.meters)
        #expect(isClose(after.load ?? 0, 7 * 5400 / 60))
        #expect((after.load ?? 0) < (before.load ?? 0))
    }

    @Test func trimmingTheStartShortensThePlayedMinutesButNotTheLoad() throws {
        let record = match()
        let before = summary(record)

        let edited = try RecordingEdit.edited(record, stretches: basis(record).trimStart(record.intervals, to: 600))
        let after = summary(edited)

        #expect(isClose(after.activeSeconds, before.activeSeconds - 600))
        #expect(after.meters < before.meters)
        // `SessionDuration.recorded` counts from the session start to the end of the last stretch.
        #expect(isClose(after.load ?? 0, before.load ?? 0))
    }

    @Test func timeOffThePitchInTheMiddleStaysInTheLoadButNotInThePlayedMinutes() throws {
        let record = match()
        let before = summary(record)

        let edited = try RecordingEdit.edited(record, stretches: basis(record).addTimeOff(record.intervals, from: 1200, to: 1800))
        let after = summary(edited)

        #expect(isClose(after.activeSeconds, before.activeSeconds - 600))
        #expect(isClose(SeasonCalculator.playedMinutes(of: after), SeasonCalculator.playedMinutes(of: before) - 10))
        #expect(isClose(after.load ?? 0, before.load ?? 0))
        #expect(after.meters < before.meters)
    }

    @Test func theDistancePerMinuteUsesOnlyTheMinutesOnThePitch() throws {
        let record = match()
        let edited = try RecordingEdit.edited(record, stretches: basis(record).addTimeOff(record.intervals, from: 1200, to: 1800))
        let analysis = SessionAnalysis(record: edited, settings: settings, context: AnalysisContext(currentYear: 2026))

        // The distance of the minutes off the pitch is not counted in it.
        let full = SessionAnalysis(record: record, settings: settings, context: AnalysisContext(currentYear: 2026))
        let inGap = MovementAnalyzer.segments(record.locations, within: [ActiveInterval(period: 0, start: 1200, end: 1800)])
            .reduce(0) { $0 + $1.meters }
        #expect(isClose(analysis.report.movement.meters, full.report.movement.meters - inGap, tolerance: 25))
        #expect(isClose(analysis.report.duration, 4800))
    }

    @Test func aMatchEditedUnderThirtyPlayedMinutesStaysOutOfThePer90Numbers() throws {
        let record = match()
        let cut = try basis(record).addTimeOff(record.intervals, from: 1000, to: 2640)
        let edited = try RecordingEdit.edited(record, stretches: try basis(record).addTimeOff(cut, from: 3800, to: 6240))

        let after = summary(edited)

        #expect(SeasonCalculator.playedMinutes(of: after) < SeasonCalculator.minimumAppearanceMinutes)
        #expect(SeasonCalculator.exclusion(after) == .short)
        #expect(SeasonCalculator.exclusion(summary(record)) == nil)
    }

    /// The card and the comparison read `SeasonCalculator.playedMinutes` (the active seconds of the stretches), so an edited
    /// match counts with its minutes on the pitch, not with the minutes the watch recorded.
    @Test func theCardUsesTheMinutesOnThePitchOfAnEditedMatch() throws {
        let record = match()
        let edited = try RecordingEdit.edited(record, stretches: basis(record).addTimeOff(record.intervals, from: 1200, to: 2400))
        let after = summary(edited)
        let minutes = SeasonCalculator.playedMinutes(of: after)

        let per90 = try #require(SeasonCalculator.per90([after, after]))
        let card = PlayerRatingCalculator.rating(matches: [after, after], sessionsPerWeek: nil, position: .midfielder)

        #expect(isClose(minutes, 70))
        #expect(isClose(per90.kilometres, after.meters / 1000 / minutes * 90, tolerance: 1e-6))
        #expect(isClose(try #require(card.score(.stamina)).value, per90.kilometres))
        #expect(SeasonCalculator.qualifyingMatches([after]).count == 1)
    }

    @Test func savingAnEditAnalysesAgainWithoutANewAnalysisVersion() throws {
        let library = SessionLibrary(store: InMemorySessionStore())
        let record = match()
        let first = try library.save(record, settings: settings, now: now)

        let after = try library.editRecording(record.id, stretches: basis(record).trimEnd(record.intervals, to: 5400),
                                              settings: settings, now: now)

        #expect(first.analysisVersion == SessionSummary.currentAnalysisVersion)
        #expect(after.analysisVersion == SessionSummary.currentAnalysisVersion)
        #expect(SessionSummary.currentAnalysisVersion == 17)
        #expect(after.activeSeconds < first.activeSeconds)
        #expect(try library.summaries().first { $0.id == record.id } == after)
        #expect(try library.store.record(record.id).isEdited)
    }

    @Test func anEditIsRefusedByTheLibraryWhenItBreaksTheRules() throws {
        let library = SessionLibrary(store: InMemorySessionStore())
        let record = match()
        try library.save(record, settings: settings, now: now)

        #expect(throws: RecordingEdit.Refusal.noStretchLeft) {
            try library.editRecording(record.id, stretches: [], settings: settings, now: now)
        }
        #expect(throws: RecordingEdit.Refusal.noSamples) {
            try library.editRecording(record.id, stretches: [ActiveInterval(period: 0, start: 0, end: 3000),
                                                             ActiveInterval(period: 1, start: 3600, end: 6300)],
                                      settings: settings, now: now)
        }
        #expect(try library.store.record(record.id) == record)
    }

    @Test func anEditOfAnOldMatchKeepsWhatWasEarnedAndDoesNotCrash() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC") ?? .gmt
        let library = SessionLibrary(store: InMemorySessionStore())
        var records: [SessionRecord] = []
        for (index, seed) in [18, 19, 20].enumerated() {
            records.append(DemoData.session(kind: .match, startDate: now.addingTimeInterval(Double(-index - 1) * 86_400 * 7),
                                            effort: 7, seed: UInt64(seed)))
        }
        for record in records { try library.save(record, settings: settings, now: now) }
        let before = Achievements.evaluate(AchievementInput(today: now, sessions: try library.summaries()), calendar: calendar)

        let target = records[2]
        try library.editRecording(target.id, stretches: basis(target).trimEnd(target.intervals, to: 4000), settings: settings, now: now)
        let after = Achievements.evaluate(AchievementInput(today: now, sessions: try library.summaries(), saved: before.saved,
                                                           ledger: before.ledger), calendar: calendar)

        #expect(Set(after.saved.keys).isSuperset(of: Set(before.saved.keys)))
        #expect(after.achievements.filter(\.isEarned).count >= before.achievements.filter(\.isEarned).count)
        #expect(Set(after.achievements.map(\.id)).count == after.achievements.count)
        #expect(try library.summaries().count == 3)
    }

    // MARK: What the match shows

    @Test func theMatchLineNamesTheMinutesOnThePitch() throws {
        #expect(RecordingEdit.pitchMinutesText(of: match()) == "0–90")
        #expect(RecordingEdit.pitchMinutesText(of: matchWithWatchPause()) == "0–30, 35–90")
    }

    @Test func aTimeOffInTheMiddleShowsAsTwoRanges() throws {
        let record = match()
        let edited = try RecordingEdit.edited(record, stretches: basis(record).addTimeOff(record.intervals, from: 1920, to: 2160))

        #expect(RecordingEdit.pitchMinutesText(of: edited) == "0–32, 36–90")
        #expect(RecordingEdit.showsStretches(edited))
        #expect(RecordingEdit.showsStretches(matchWithWatchPause()))
        #expect(!RecordingEdit.showsStretches(match()))
        #expect(!RecordingEdit.showsStretches(matchWithWatchPause().with(kind: .training)))
    }

    @Test func aTrimmedStartMakesTheMatchBeginAtMinuteZero() throws {
        let record = match()
        let edited = try RecordingEdit.edited(record, stretches: basis(record).trimStart(record.intervals, to: 600))

        #expect(RecordingEdit.pitchMinutes(of: edited).first == 0...35)
    }

    @Test func aRecordingNeedsReadingsAndStretchesToBeEditable() {
        var byHand = match()
        byHand.addedByHand = true
        var empty = match()
        empty.locations = []
        empty.heartRates = []

        #expect(RecordingEdit.isEditable(match()))
        #expect(!RecordingEdit.isEditable(byHand))
        #expect(!RecordingEdit.isEditable(empty))
    }

    // MARK: Hints

    func standing(from start: Double) -> SessionRecord {
        var record = match()
        let anchor = record.locations.first { $0.time >= start }?.coordinate
        record.locations = record.locations.map { sample in
            var copy = sample
            if sample.time >= start, let anchor { copy.coordinate = anchor }
            return copy
        }
        return record
    }

    @Test func aRecordingThatEndsStandingStillGetsAnOfferToTrim() throws {
        let record = standing(from: 5900)

        let trims = RecordingEditHints.trims(for: record, position: .midfielder)

        let end = try #require(trims.first { $0.edge == .end })
        // Where the last window at walking pace or faster ends: not after the player stopped, and not long before.
        #expect(end.time <= 5900 + 15 && end.time > 5600)
        #expect(!trims.contains { $0.edge == .start })
        // The offer is a number only: nothing was changed.
        #expect(record.intervals == match().intervals)
    }

    @Test func aRecordingThatBeginsStandingStillGetsAnOfferAtTheStart() throws {
        var record = match()
        let anchor = record.locations[400].coordinate
        for index in record.locations.indices where record.locations[index].time < 400 { record.locations[index].coordinate = anchor }

        let trims = RecordingEditHints.trims(for: record, position: nil)

        let start = try #require(trims.first { $0.edge == .start })
        #expect(abs(start.time - 400) < 30)
    }

    @Test func noOfferForARunningMatchOrAGoalkeeperOrAShortStand() {
        #expect(RecordingEditHints.trims(for: match(), position: .forward).isEmpty)
        #expect(RecordingEditHints.trims(for: standing(from: 5900), position: .goalkeeper).isEmpty)
        #expect(RecordingEditHints.trims(for: standing(from: 6100), position: .defender).isEmpty)
    }

    @Test func theCurveIsSpeedWithGPSAndHeartRateWithout() throws {
        let withGPS = try #require(RecordingEditHints.curve(of: match()))
        var noGPS = match()
        noGPS.locations = []
        let heart = try #require(RecordingEditHints.curve(of: noGPS))

        #expect(withGPS.unit == .kmh && !withGPS.points.isEmpty)
        #expect(heart.unit == .bpm && heart.points.allSatisfy { $0.value > 40 })
        noGPS.heartRates = []
        #expect(RecordingEditHints.curve(of: noGPS) == nil)
    }

    @Test func everyRefusalHasATextInEveryLanguage() {
        let refusals: [RecordingEdit.Refusal] = [.noStretchLeft, .halfWouldBeEmpty, .stretchTooShort, .outsideRecording, .noSamples,
                                                 .overlap, .notSameHalf, .nothingToChange]
        for language in AppLanguage.allCases {
            let strings = RecordingEditStrings.strings(language)
            for refusal in refusals { #expect(!strings.text(for: refusal).isEmpty) }
        }
    }
}

private extension SessionRecord {
    func with(kind: SessionKind) -> SessionRecord {
        var copy = self
        copy.kind = kind
        return copy
    }
}
