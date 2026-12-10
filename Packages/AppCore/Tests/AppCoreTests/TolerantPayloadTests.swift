@testable import AppCore
import Foundation
import Testing

/// The activity log, gym diary, video tests and settings sit in the store as one JSON payload each. A value a
/// newer or older version wrote in a shape this one does not know must cost that entry, never the whole payload.
struct TolerantPayloadTests {
    private let day = Date(timeIntervalSinceReferenceDate: 800_000_000)

    private func mutated(_ value: some Encodable, _ change: (inout [[String: Any]]) -> Void) throws -> Data {
        let data = try JSONEncoder().encode(value)
        var items = try #require(JSONSerialization.jsonObject(with: data) as? [[String: Any]])
        change(&items)
        return try JSONSerialization.data(withJSONObject: items)
    }

    private func mutatedObject(_ value: some Encodable, _ change: (inout [String: Any]) -> Void) throws -> Data {
        var object = try #require(JSONSerialization.jsonObject(with: JSONEncoder().encode(value)) as? [String: Any])
        change(&object)
        return try JSONSerialization.data(withJSONObject: object)
    }

    @Test func activityLogKeepsTheReadableEntries() throws {
        let log = [
            ActivityLogEntry(day: day, kind: .swimming, done: true),
            ActivityLogEntry(day: day, kind: .gymStrength, done: true, workout: .allCases.first),
            ActivityLogEntry(day: day, kind: .cycling, done: false),
        ]
        let data = try mutated(log) { $0[1]["workout"] = "unknownWorkout" }

        let read = try #require(LenientPayload.decodeList(ActivityLogEntry.self, from: data))

        #expect(read.values == [log[0], log[2]])
        #expect(read.dropped == 1)
        #expect(try JSONDecoder().decode([ActivityLogEntry].self, from: JSONEncoder().encode(log)) == log)
    }

    @Test func aPayloadThatIsNotAListIsReportedNotEmptied() {
        #expect(LenientPayload.decodeList(ActivityLogEntry.self, from: Data("{\"a\":1}".utf8)) == nil)
        #expect(LenientPayload.decodeList(ActivityLogEntry.self, from: Data("garbage".utf8)) == nil)
        let empty = LenientPayload.decodeList(ActivityLogEntry.self, from: Data("[]".utf8))
        #expect(empty?.values.isEmpty == true && empty?.dropped == 0)
    }

    @Test func settingsWithAnUnknownZoneModeKeepTheRest() throws {
        var settings = AppSettings()
        settings.onboardingDone = true
        settings.club = "TJ Sokol Lipová"
        settings.position = .midfielder
        let data = try mutatedObject(settings) {
            $0["speedZoneMode"] = "aNewZoneMode"
            $0["position"] = "libero"
            $0["foot"] = "both-and-more"
            $0["maxHeartRateSource"] = "somethingNew"
            $0["pitches"] = [["nonsense": 1]]
            $0["teamSessions"] = "nope"
        }

        let read = try JSONDecoder().decode(AppSettings.self, from: data)

        #expect(read.onboardingDone)
        #expect(read.club == "TJ Sokol Lipová")
        #expect(read.speedZoneMode == AppSettings().speedZoneMode)
        #expect(read.position == nil)
        #expect(read.maxHeartRateSource == .estimate)
        #expect(read.pitches.isEmpty)
        #expect(read.teamSessions.isEmpty)
    }

    @Test func gymLogLeavesOutOnlyTheSessionOrExerciseItCannotRead() throws {
        var log = GymLog()
        log.add(GymSessionLog(date: day, request: GymSetRequest(part: .legs), exercises: [
            GymExerciseLog(exercise: .backSquat, prescription: .primary, sets: [GymSetLog(load: 60, reps: 8, rating: .right, suggested: 60, target: 4)]),
            GymExerciseLog(exercise: .backSquat, prescription: .primary),
        ]))
        log.add(GymSessionLog(date: day.addingTimeInterval(86_400), request: GymSetRequest(part: .legs), exercises: []))
        var object = try #require(JSONSerialization.jsonObject(with: JSONEncoder().encode(log)) as? [String: Any])
        var sessions = try #require(object["sessions"] as? [[String: Any]])
        var exercises = try #require(sessions[0]["exercises"] as? [[String: Any]])
        exercises[1]["exercise"] = "removedExercise"
        sessions[0]["exercises"] = exercises
        sessions.append(["broken": true])
        object["sessions"] = sessions
        object["disliked"] = ["backSquat", "removedExercise"]
        let data = try JSONSerialization.data(withJSONObject: object)

        let read = try JSONDecoder().decode(GymLog.self, from: data)

        #expect(read.sessions.count == 2)
        #expect(read.sessions[0].exercises.count == 1)
        #expect(read.disliked == [.backSquat])
    }

    @Test func videoTestLogRoundTripsAndToleratesAnUnreadableTest() throws {
        let log = VideoTestLog(jumps: [JumpTest(date: day, trials: [JumpTrial(takeOffFrame: 0, landingFrame: 120, fps: 240, source: .automatic)])])
        let encoded = try JSONEncoder().encode(log)
        #expect(try JSONDecoder().decode(VideoTestLog.self, from: encoded) == log)
        var object = try #require(JSONSerialization.jsonObject(with: encoded) as? [String: Any])
        object["jumps"] = (object["jumps"] as? [Any] ?? []) + [["junk": 1]]
        let data = try JSONSerialization.data(withJSONObject: object)
        #expect(try JSONDecoder().decode(VideoTestLog.self, from: data) == log)
    }
}
