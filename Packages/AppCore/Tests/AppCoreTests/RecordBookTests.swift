import Foundation
import Testing
@testable import AppCore

struct RecordBookTests {
    private let calendar: Calendar = {
        var c = Trends.weekCalendar(timeZone: TimeZone(identifier: "Europe/Prague")!)
        c.locale = Locale(identifier: "en_US_POSIX")
        return c
    }()
    private let now = Date(timeIntervalSince1970: 1_796_000_000)

    private func day(_ back: Int) -> Date { calendar.date(byAdding: .day, value: -back, to: calendar.startOfDay(for: now))! }

    private func records(_ area: RecordArea, summaries: [SessionSummary] = [], runs: [GuidedRunRecord] = [], gym: GymLog = GymLog(),
                         nights: [SleepNight] = []) -> [String: PersonalRecord] {
        let group = RecordBook.groups(summaries: summaries, runs: runs, gym: gym, nights: nights, calendar: calendar, language: .en)
            .first { $0.area == area }
        return Dictionary(uniqueKeysWithValues: (group?.records ?? []).map { ($0.id, $0) })
    }

    @Test func aRecordNamesTheOneItReplacedAndAnEqualValueDoesNotReplaceIt() throws {
        func entry(_ back: Int, _ value: Double) -> RecordBook.Entry { .init(date: day(back), value: value, detail: "") }
        let record = try #require(RecordBook.best("x", "X", [entry(1, 12), entry(9, 10), entry(3, 12), entry(5, 8), entry(2, .nan)]))
        #expect(record.value == 12 && record.date == day(3))
        #expect(record.previous?.value == 10 && record.previous?.date == day(9))
        #expect(RecordBook.best("x", "X", [entry(1, 5)])?.previous == nil)
        #expect(RecordBook.best("x", "X", [entry(1, 0)]) == nil)
    }

    @Test func aRecordThatReadsTheSameAsTheOneBeforeSaysNoBefore() throws {
        func entry(_ back: Int, _ value: Double) -> RecordBook.Entry { .init(date: day(back), value: value, detail: "") }
        let record = try #require(RecordBook.best("x", "X", unit: "m", [entry(9, 14), entry(5, 15.8), entry(1, 16.2)]))
        #expect(record.value == 16.2 && record.date == day(1))
        #expect(record.previous == nil)
        #expect(record.steps.map(\.value) == [14, 16.2])
        #expect(record.steps.last?.date == day(1))
        let finer = try #require(RecordBook.best("x", "X", digits: 1, [entry(5, 15.8), entry(1, 16.2)]))
        #expect(finer.previous?.value == 15.8)
    }

    @Test func theStepsAreTheRecordsInOrderAndOnlyTheNewestAreKept() throws {
        let entries = (1...9).map { RecordBook.Entry(date: day(20 - $0), value: Double($0), detail: "") }
        let record = try #require(RecordBook.best("x", "X", entries + [.init(date: day(1), value: 2, detail: "")]))
        #expect(record.steps.map(\.value) == [4, 5, 6, 7, 8, 9])
        #expect(record.steps.count == RecordBook.maxSteps && record.gain == nil)
    }

    @Test func aTextRecordWordsItsGain() throws {
        func run(_ back: Int, _ meters: Double, _ kmh: Double) -> GuidedRunRecord {
            GuidedRunRecord(id: UUID(), planID: nil, workout: nil, start: day(back), seconds: meters / kmh * 3.6, meters: meters,
                            averageSpeedKmh: kmh, healthSource: "Watch")
        }
        let found = records(.run, runs: [run(30, 10_000, 10), run(2, 6000, 12)])
        #expect(found["runPace"]?.gain == "−1:00 /km")
        #expect(found["runTime"]?.gain == nil)
        #expect(RecordBook.timeGain(3540, 3900, .en) == "+6 min")
    }

    @Test func runsHaveTheirOwnRecordsAndAShortRunHasNoPaceRecord() throws {
        func run(_ back: Int, _ meters: Double, _ kmh: Double) -> GuidedRunRecord {
            GuidedRunRecord(id: UUID(), planID: nil, workout: nil, start: day(back), seconds: meters / kmh * 3.6, meters: meters,
                            averageSpeedKmh: kmh, healthSource: "Watch")
        }
        let runs = [run(1, 3000, 15), run(2, 6000, 12), run(30, 10_000, 10)]
        let found = records(.run, runs: runs)
        #expect(found["longestRun"]?.sessionID == runs[2].id)
        #expect(found["runPace"]?.sessionID == runs[1].id && found["runPace"]?.text == "5:00 /km")
        #expect(found["runPace"]?.previous?.text == "6:00 /km")
        #expect(found["runTime"]?.text == "1 h 0 min")
        #expect(records(.match, runs: runs).isEmpty)
    }

    @Test func theGymListsTheHeaviestWeightWithItsMostReps() throws {
        let exercise = Exercise.allCases[0], hold = Exercise.allCases[1]
        func session(_ back: Int, _ sets: [GymSetLog], _ holds: [GymSetLog] = []) -> GymSessionLog {
            let dose = GymPrescription.secondary
            return GymSessionLog(date: day(back), request: GymSetRequest(part: .legs),
                                 exercises: [GymExerciseLog(exercise: exercise, prescription: dose, sets: sets),
                                             GymExerciseLog(exercise: hold, prescription: dose, sets: holds)], minutes: 75)
        }
        let log = GymLog(sessions: [session(20, [.init(load: 60, reps: 8)], [.init(seconds: 30)]),
                                    session(3, [.init(load: 72.5, reps: 3), .init(load: 72.5, reps: 5), .init(load: 80, reps: 0, target: 3)])])
        let found = records(.gym, gym: log)
        let lift = try #require(found["gym." + exercise.rawValue])
        #expect(lift.value == 72.5 && lift.unit == "kg" && lift.digits == 1 && lift.detail == "5 reps" && lift.exercise == exercise)
        #expect(lift.previous?.value == 60)
        #expect(found["gym." + hold.rawValue]?.unit == "s")
        #expect(found["gymSets"]?.value == 3 && found["gymTime"]?.text == "1 h 15 min")
    }

    @Test func nightsInARowEndAtAShortOrMissingNight() throws {
        func night(_ back: Int, _ hours: Double) -> SleepNight { SleepNight(day: day(back), asleepSeconds: hours * 3600) }
        // 20...12: nine good nights; 11 short; 10...8 good; 7 missing; 6...0 good.
        let nights = (12...20).map { night($0, 7.5) } + [night(11, 5)] + (8...10).map { night($0, 8) } + (0...6).map { night($0, 9) }
        let found = records(.sleep, nights: nights)
        #expect(found["sleepRow"]?.text == "9 nights" && found["sleepRow"]?.date == day(12))
        #expect(found["sleepRow"]?.previous == nil)
        #expect(found["sleepWeek"]?.text == "9 h 0 min" && found["sleepWeek"]?.date == day(0))
        #expect(found["sleepDeep"] == nil)
    }

    @Test func everyAreaOfTheDemoDataHasRecordsInEveryLanguage() {
        for language in AppLanguage.allCases {
            let groups = RecordBook.groups(summaries: [], runs: DemoData.guidedRuns(now: now, calendar: calendar).runs,
                                           gym: DemoData.gymLog(now: now, calendar: calendar),
                                           nights: DemoData.sleepNights(now: now, calendar: calendar), calendar: calendar, language: language)
            #expect(groups.map(\.area) == RecordArea.allCases)
            for group in groups where ![.match, .training].contains(group.area) {
                #expect(group.records.count >= 5)
                #expect(Set(group.records.map(\.id)).count == group.records.count)
            }
        }
    }
}
