@testable import AppCore
import Foundation
import Testing

/// Runs in the speed zones, and runs another app saved to Apple Health.
struct HealthRunTests {
    var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Europe/Prague")!
        return calendar
    }
    let now = Date(timeIntervalSince1970: 1_797_000_000)
    let heartZones = ZoneScale.heartRate(maxHeartRate: 190)

    func track(_ legs: [(Int, Double)]) -> [LocationSample] {
        var samples = [LocationSample(time: 0, coordinate: GeoCoordinate(latitude: 49, longitude: 16), horizontalAccuracy: 5)]
        var time = 0.0, meters = 0.0
        for (seconds, speed) in legs {
            for _ in 0..<seconds {
                time += 1
                meters += speed
                samples.append(LocationSample(time: time, coordinate: GeoCoordinate(latitude: 49 + meters / 111_195, longitude: 16),
                                              horizontalAccuracy: 5))
            }
        }
        return samples
    }

    func recording(_ legs: [(Int, Double)]) -> GuidedRunRecording {
        GuidedRunRecording(planID: UUID(), workout: .easyRun, start: now, seconds: Double(legs.reduce(0) { $0 + $1.0 }), effort: 5,
                           locations: track(legs), heartRates: [], blocks: [])
    }

    func workout(_ minutesAgo: Double, minutes: Double, bundle: String = "com.strava", id: UUID = UUID()) -> HealthWorkoutInfo {
        let start = now.addingTimeInterval(-minutesAgo * 60)
        return HealthWorkoutInfo(id: id, start: start, end: start.addingTimeInterval(minutes * 60), sourceBundleID: bundle,
                                 sourceName: "Strava")
    }

    // MARK: Speed zones

    @Test func aRunGetsSecondsAndMetresPerFootballSpeedZone() throws {
        // 1.5 m/s = 5.4 km/h walk, 3 m/s = 10.8 km/h jog, 5 m/s = 18 km/h run.
        let run = GuidedRunBuilder.build(recording([(100, 1.5), (200, 3), (100, 5)]), heartZones: heartZones)
        let zones = try #require(run.speedZones)
        #expect(zones.bounds == ZoneScale.footballSpeedKmh.bands.map(\.lowerBound))
        #expect(abs(zones.seconds[0] - 100) < 2 && abs(zones.seconds[1] - 200) < 2 && abs(zones.seconds[2] - 100) < 2)
        #expect(abs(zones.meters[2] - 500) < 10)
        #expect(abs(zones.meters.reduce(0, +) - (run.meters ?? 0)) < 0.01)
        #expect(zones.totals.map(\.band.title) == ZoneScale.footballSpeedKmh.bands.map(\.title))
    }

    @Test func thePlayersOwnSpeedZonesAreUsed() throws {
        let personal = ZoneScale.speed(SpeedThresholds.personal(mssKmh: 30, masKmh: 12))
        let run = GuidedRunBuilder.build(recording([(200, 3)]), heartZones: heartZones, speedZones: personal)
        let zones = try #require(run.speedZones)
        #expect(zones.bounds == personal.bands.map(\.lowerBound))
        #expect(zones.bounds != ZoneScale.footballSpeedKmh.bands.map(\.lowerBound) && zones.seconds[2] > 190)
    }

    @Test func aRunWithoutATrackHasNoSpeedZones() {
        let run = GuidedRunBuilder.build(GuidedRunRecording(planID: UUID(), workout: .easyRun, start: now, seconds: 600, effort: nil,
                                                            locations: [], heartRates: [], blocks: []), heartZones: heartZones)
        #expect(run.speedZones == nil)
    }

    @Test func aRunKeptBeforeTheZonesDecodes() throws {
        let old = #"{"id":"6B2E0000-0000-4000-8000-000000000001","planID":"6B2E0000-0000-4000-8000-000000000002","workout":"easyRun","start":0,"seconds":600,"zoneBounds":[],"zoneSeconds":[],"reps":[],"route":[],"heartLine":[]}"#
        let run = try JSONDecoder().decode(GuidedRunRecord.self, from: Data(old.utf8))
        #expect(run.speedZones == nil && run.healthSource == nil && run.workout == .easyRun)
        let log = try JSONDecoder().decode(GuidedRunLog.self, from: Data(#"{"runs":[]}"#.utf8))
        #expect(log.ignoredHealthWorkouts.isEmpty)
    }

    @Test func speedZonesSurviveTheLogRoundTrip() throws {
        let run = GuidedRunBuilder.build(recording([(300, 3)]), heartZones: heartZones)
        let log = GuidedRunLog(runs: [run])
        let back = try JSONDecoder().decode(GuidedRunLog.self, from: JSONEncoder().encode(log))
        #expect(back.runs.first?.speedZones == run.speedZones && run.speedZones != nil)
    }

    // MARK: Weekly distance

    @Test func runsAreTheirOwnSeriesInTheWeeklyDistance() throws {
        let run = GuidedRunBuilder.build(recording([(600, 3)]), heartZones: heartZones)
        let weeks = Trends.weekly([], weeks: 2, now: now, calendar: Trends.weekCalendar(timeZone: calendar.timeZone),
                                  runs: [run], runValue: { ($0.meters ?? 0) / 1000 }) { $0.meters / 1000 }
        let last = try #require(weeks.last)
        #expect(abs(last.run - 1.8) < 0.05 && last.training == 0 && last.match == 0)
        #expect(last.total == last.run)
        #expect(weeks.first?.run == 0)
    }

    // MARK: Health runs

    @Test func aHealthRunHasNoPlanAndNoRepsButTheSameNumbers() throws {
        let legs: [(Int, Double)] = [(100, 2), (400, 3), (600, 3.4)]
        let samples = track(legs)
        let heart = (0..<110).map { HeartRateSample(time: Double($0) * 10, bpm: 140 + Double($0 % 5)) }
        let input = HealthRunInput(id: UUID(), start: now, seconds: 1100, meters: nil, sourceName: "Strava", locations: samples,
                                   heartRates: heart)
        let run = GuidedRunBuilder.build(input, heartZones: heartZones)
        let guided = GuidedRunBuilder.build(recording(legs), heartZones: heartZones)
        #expect(run.isFromHealth && run.healthSource == "Strava" && run.planID == nil && run.workout == nil && run.reps.isEmpty)
        #expect(run.meters == guided.meters && run.topSpeedKmh == guided.topSpeedKmh && run.speedZones == guided.speedZones)
        #expect(run.fastestKilometerSeconds == guided.fastestKilometerSeconds && run.fastestKilometerSeconds != nil)
        #expect(run.averageHeartRate != nil && !run.heartLine.isEmpty && run.route.count >= 2)
        #expect(run.load == nil)
        #expect(run.title == RunStrings.current.healthRunTitle)
    }

    @Test func aHealthRunWithoutARouteKeepsTheWorkoutDistance() {
        let input = HealthRunInput(id: UUID(), start: now, seconds: 1800, meters: 5000, sourceName: "Workout", locations: [], heartRates: [])
        let run = GuidedRunBuilder.build(input, heartZones: heartZones)
        #expect(run.meters == 5000 && abs((run.averageSpeedKmh ?? 0) - 10) < 0.01)
        #expect(run.topSpeedKmh == nil && run.fastestKilometerSeconds == nil && run.speedZones == nil && run.route.isEmpty)
    }

    @Test func theAppsOwnWorkoutsAreReadOnlyWhenNoRecordCoversThem() {
        let guided = GuidedRunBuilder.build(recording([(1800, 3)]), heartZones: heartZones)
        var log = GuidedRunLog()
        log.add(guided)
        let covered = HealthWorkoutInfo(id: UUID(), start: guided.start, end: guided.start.addingTimeInterval(1805),
                                        sourceBundleID: "com.example.footballbuddy.watchkitapp", sourceName: "Football Buddy")
        let orphan = workout(3000, minutes: 30, bundle: "com.example.footballbuddy.watchkitapp")
        #expect(HealthRunPlanner.toRead([covered, orphan], log: log, now: now, calendar: calendar) == [orphan])
    }

    @Test func aDeletedWatchRunIsNotBroughtBackFromHealth() {
        let guided = GuidedRunBuilder.build(recording([(1800, 3)]), heartZones: heartZones)
        var log = GuidedRunLog()
        log.add(guided)
        log.remove(guided.id)
        let again = HealthWorkoutInfo(id: UUID(), start: guided.start, end: guided.start.addingTimeInterval(1800),
                                      sourceBundleID: "com.example.footballbuddy.watchkitapp", sourceName: "Football Buddy")
        #expect(log.runs.isEmpty && log.ignoredSpans.count == 1)
        #expect(HealthRunPlanner.toRead([again], log: log, now: now, calendar: calendar).isEmpty)
    }

    @Test func theRecordingReplacesTheHealthRunReadBeforeItArrived() {
        let w = HealthWorkoutInfo(id: UUID(), start: now, end: now.addingTimeInterval(1800), sourceBundleID: "x", sourceName: "Football Buddy")
        var log = GuidedRunLog()
        log.add(GuidedRunBuilder.build(HealthRunInput(id: w.id, start: w.start, seconds: 1800, meters: 5000, sourceName: "Football Buddy",
                                                      locations: [], heartRates: []), heartZones: heartZones))
        log.add(GuidedRunBuilder.build(recording([(1800, 3)]), heartZones: heartZones))
        #expect(log.runs.count == 1 && log.runs.first?.isFromHealth == false)
    }

    @Test func anOwnRunWithoutARecordIsTitledFromTheActivityLog() {
        let entry = ActivityLogEntry(day: now, kind: .easyRun, done: true, workout: .fourByFour, minutes: 38, effort: 8)
        let swim = ActivityLogEntry(day: now, kind: .swimming, done: true, workout: .easySwim, minutes: 30)
        #expect(HealthRunPlanner.workout(on: now, log: [entry, swim], calendar: calendar) == .fourByFour)
        #expect(HealthRunPlanner.workout(on: now.addingTimeInterval(-3 * 86_400), log: [entry], calendar: calendar) == nil)
        let run = GuidedRunBuilder.build(HealthRunInput(id: UUID(), start: now, seconds: 600, meters: 1500, sourceName: "Football Buddy",
                                                        locations: [], heartRates: [], workout: .fourByFour), heartZones: heartZones)
        #expect(run.title == WorkoutID.fourByFour.title() && run.isFromHealth)
    }

    // MARK: Other activities in Sessions

    @Test func theActivityLogIsListedOnceUnderOther() {
        let guided = GuidedRunBuilder.build(recording([(600, 3)]), heartZones: heartZones)
        let log = [
            ActivityLogEntry(day: now, kind: .easyRun, done: true, workout: .easyRun, minutes: 10),
            ActivityLogEntry(day: now.addingTimeInterval(-86_400), kind: .mobility, done: true, minutes: 15,
                             mobility: MobilitySetKey(.hips, .short)),
            ActivityLogEntry(day: now.addingTimeInterval(-2 * 86_400), kind: .swimming, done: true, minutes: 40, effort: 4),
            ActivityLogEntry(day: now.addingTimeInterval(-3 * 86_400), kind: .gymStrength, done: true, minutes: 45,
                             gym: GymEntryTag(template: .heavyLegs, workoutClass: .lowLeg, category: .lowerStrength, includes: [],
                                              session: UUID())),
            ActivityLogEntry(day: now.addingTimeInterval(-4 * 86_400), kind: .cycling, done: false),
        ]
        let rows = SessionListing.otherActivities(log: log, runs: [guided], calendar: calendar)
        #expect(rows.map(\.entry.kind) == [.mobility, .swimming])
        #expect(rows[1].load == 160 && rows[0].load == nil && rows[1].family == .swimming && rows[0].family == .mobility)
        #expect(Set(rows.map(\.id)).count == 2)
        #expect(SessionListing.otherActivities(log: log, runs: [guided], calendar: calendar).map(\.id) == rows.map(\.id))
        let chips = SessionListing.filters(summaries: [], runs: [], gym: [], other: rows)
        #expect(chips.contains(SessionFilterCount(filter: .other, count: 2)))
        #expect(!SessionListing.filters(summaries: [], runs: [], gym: []).map(\.filter).contains(.other))
        #expect(SessionListing.items(summaries: [], runs: [], gym: [], other: rows, filter: .other).count == 2)
        #expect(SessionListing.items(summaries: [], runs: [], gym: [], other: rows, filter: .all).count == 2)
        #expect(SessionListing.items(summaries: [], runs: [], gym: [], other: rows, filter: .run).isEmpty)
    }

    @Test func aRunLoggedByDoneAndImportedFromHealthIsListedOnce() {
        let health = GuidedRunBuilder.build(HealthRunInput(id: UUID(), start: now, seconds: 1800, meters: 5000, sourceName: "Strava",
                                                           locations: [], heartRates: []), heartZones: heartZones)
        let entry = ActivityLogEntry(day: now, kind: .easyRun, done: true, minutes: 30)
        #expect(SessionListing.otherActivities(log: [entry], runs: [health], calendar: calendar).isEmpty)
        // One run stands for one entry.
        #expect(SessionListing.otherActivities(log: [entry, entry], runs: [health], calendar: calendar).count == 1)
    }

    @Test func theWeeklyReviewCountsRunningDistance() {
        let run = GuidedRunBuilder.build(HealthRunInput(id: UUID(), start: now, seconds: 1800, meters: 5000, sourceName: "Strava",
                                                        locations: [], heartRates: []), heartZones: heartZones)
        let totals = WeeklyReview.totals([], runs: [run])
        #expect(totals.runMeters == 5000 && totals.meters == 0 && totals.sessions == 0)
    }

    @Test func twoIdenticalEntriesGetTwoRows() {
        let entry = ActivityLogEntry(day: now, kind: .swimming, done: true, minutes: 30)
        let rows = SessionListing.otherActivities(log: [entry, entry], runs: [], calendar: calendar)
        #expect(rows.count == 2 && Set(rows.map(\.id)).count == 2)
    }

    @Test func aWorkoutAlreadyKeptOrDeletedIsNotReadAgain() {
        let kept = workout(120, minutes: 30), deleted = workout(300, minutes: 30), fresh = workout(500, minutes: 30)
        var log = GuidedRunLog()
        log.add(GuidedRunBuilder.build(HealthRunInput(id: kept.id, start: kept.start, seconds: kept.seconds, meters: 5000,
                                                      sourceName: "Strava", locations: [], heartRates: []), heartZones: heartZones))
        log.add(GuidedRunBuilder.build(HealthRunInput(id: deleted.id, start: deleted.start, seconds: deleted.seconds, meters: 5000,
                                                      sourceName: "Strava", locations: [], heartRates: []), heartZones: heartZones))
        log.remove(deleted.id)
        #expect(log.runs.count == 1 && log.ignoredHealthWorkouts == [deleted.id])
        #expect(HealthRunPlanner.toRead([kept, deleted, fresh], log: log, now: now, calendar: calendar) == [fresh])
        log.remove(deleted.id)
        #expect(log.ignoredHealthWorkouts == [deleted.id])
    }

    @Test func aWorkoutThatOverlapsAGuidedRunOrAnotherWorkoutIsTheSameRun() {
        let guided = GuidedRunBuilder.build(recording([(1800, 3)]), heartZones: heartZones)
        var log = GuidedRunLog()
        log.add(guided)
        let duplicate = HealthWorkoutInfo(id: UUID(), start: guided.start.addingTimeInterval(30), end: guided.start.addingTimeInterval(1700),
                                          sourceBundleID: "com.strava", sourceName: "Strava")
        #expect(HealthRunPlanner.toRead([duplicate], log: log, now: now, calendar: calendar).isEmpty)

        let first = workout(900, minutes: 40), second = workout(890, minutes: 40, bundle: "com.garmin")
        let afterwards = workout(840, minutes: 20, bundle: "com.garmin")
        let read = HealthRunPlanner.toRead([second, first, afterwards], log: GuidedRunLog(), now: now, calendar: calendar)
        #expect(read == [first, afterwards])
    }

    @Test func theBoundariesOfTheLookbackAndTheLength() {
        let edge = HealthWorkoutInfo(id: UUID(), start: HealthRunPlanner.since(now: now, calendar: calendar),
                                     end: HealthRunPlanner.since(now: now, calendar: calendar).addingTimeInterval(600),
                                     sourceBundleID: "a", sourceName: "A")
        let tooOld = HealthWorkoutInfo(id: UUID(), start: edge.start.addingTimeInterval(-1), end: edge.end, sourceBundleID: "a", sourceName: "A")
        let tooShort = workout(60, minutes: 0.5)
        let shortest = workout(30, minutes: 1)
        #expect(HealthRunPlanner.toRead([edge, tooOld, tooShort, shortest], log: GuidedRunLog(), now: now,
                                        calendar: calendar) == [edge, shortest])
    }

    @Test func mergingBackupsKeepsDeletedHealthRunsGone() {
        let w = workout(100, minutes: 30)
        let run = GuidedRunBuilder.build(HealthRunInput(id: w.id, start: w.start, seconds: w.seconds, meters: 5000, sourceName: "S",
                                                        locations: [], heartRates: []), heartZones: heartZones)
        var phone = GuidedRunLog(runs: [run])
        phone.remove(run.id)
        let merged = GuidedRunLog.merged(phone: phone, other: GuidedRunLog(runs: [run]))
        #expect(merged.runs.isEmpty && merged.ignoredHealthWorkouts == [run.id])
        let reverse = GuidedRunLog.merged(phone: GuidedRunLog(runs: [run]), other: phone)
        #expect(reverse.runs.isEmpty)
    }

    @Test func healthRunsAppearInTheSessionListAndTheRecords() throws {
        let input = HealthRunInput(id: UUID(), start: now, seconds: 1200, meters: nil, sourceName: "Strava",
                                   locations: track([(1200, 3.2)]), heartRates: [])
        let run = GuidedRunBuilder.build(input, heartZones: heartZones)
        #expect(SessionListing.items(summaries: [], runs: [run], gym: [], filter: .run).count == 1)
        #expect(SessionListing.items(summaries: [], runs: [run], gym: [], filter: .all).count == 1)
        let records = Trends.records([], runs: [run], calendar: calendar)
        #expect(records.contains { $0.id == "longestRun" && $0.sessionID == run.id })
        #expect(records.contains { $0.id == "fastestKilometer" })
    }

    @Test func theDemoHasOneHealthRunWithZones() throws {
        let runs = DemoData.guidedRuns(now: now, calendar: calendar).runs
        let health = runs.filter(\.isFromHealth)
        #expect(health.count == 1 && health.first?.healthSource == "Workout")
        #expect(runs.filter { !$0.isFromHealth }.allSatisfy { $0.speedZones != nil })
        #expect(health.first?.speedZones?.seconds.filter { $0 > 0 }.count ?? 0 >= 3)
    }
}
