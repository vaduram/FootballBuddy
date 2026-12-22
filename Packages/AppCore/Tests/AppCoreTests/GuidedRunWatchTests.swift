@testable import AppCore
import Foundation
import Testing

/// What the watch shows during and after a guided run: the running distance, the phase haptics, the cadence and the summary.
struct GuidedRunWatchTests {
    let zones = ZoneScale.heartRate(maxHeartRate: 190)

    /// A straight track north, one fix a second, `speed` m/s.
    func track(seconds: Int, speed: Double = 3, accuracy: Double = 5, from start: Double = 0) -> [LocationSample] {
        (0...seconds).map { second in
            LocationSample(time: start + Double(second),
                           coordinate: GeoCoordinate(latitude: 49 + Double(second) * speed / 111_195, longitude: 16),
                           horizontalAccuracy: accuracy)
        }
    }

    func running(_ fixes: [LocationSample]) -> Double {
        var tracker = RunDistanceTracker()
        fixes.forEach { tracker.add($0) }
        return tracker.meters
    }

    // MARK: Distance

    /// The running total lags the whole-track number by the newest fix only.
    @Test func theRunningDistanceAgreesWithTheWholeTrackWithoutItsNewestFix() {
        let fixes = track(seconds: 600)
        let whole = MovementAnalyzer.segments(fixes).reduce(0) { $0 + $1.meters }
        let live = running(fixes)
        #expect(abs(whole - 1800) < 5)
        #expect(abs(whole - live - 3) < 0.5, "one second of 3 m/s")
        #expect(abs(running(fixes + [LocationSample(time: 601, coordinate: fixes[600].coordinate)]) - whole) < 3.5)
    }

    @Test func theRunningDistanceFiltersLikeTheTrackAnalyzer() {
        var fixes = track(seconds: 300)
        // A jump out and back, a poor fix, a gap that splits the track, and a fix going back in time.
        fixes[100].coordinate.latitude += 0.0005
        fixes[150].horizontalAccuracy = 60
        fixes[200].horizontalAccuracy = -1
        fixes.removeSubrange(220..<240)
        let whole = MovementAnalyzer.segments(fixes).reduce(0) { $0 + $1.meters }
        let live = running(fixes)
        #expect(abs(whole - live) < 7, "whole \(whole) live \(live)")
        #expect(live < 900 && live > 800)
    }

    @Test func aTrackWithAFewFixesIsNotCountedBeforeItHasSegments() {
        #expect(running([]) == 0)
        #expect(running(track(seconds: 0)) == 0)
        #expect(running(Array(track(seconds: 1))) == 0)
    }

    @Test func theDistanceReadsInKilometresWithTheLanguagesDecimalSign() {
        #expect(RunDistanceFormat.text(meters: 2340, language: .en) == "2.34 km")
        #expect(RunDistanceFormat.text(meters: 2340, language: .cs) == "2,34 km")
        #expect(RunDistanceFormat.text(meters: 0, language: .en) == "0.00 km")
        #expect(RunDistanceFormat.text(meters: -5, language: .en) == "0.00 km")
    }

    // MARK: Phase haptics

    func ms(_ steps: [HapticStep]) -> [Int] { steps.map { Int(($0.offset * 1000).rounded()) } }

    @Test func workStartIsThreeNotificationsAndRestStartTwoThenDown() {
        #expect(ms(GuidedHaptics.workStart) == [0, 600, 1200])
        #expect(GuidedHaptics.workStart.allSatisfy { $0.atom == .notification })
        #expect(GuidedHaptics.restStart.map(\.atom) == [.notification, .notification, .directionDown])
        #expect(ms(GuidedHaptics.restStart) == [0, 600, 1200])
        #expect(GuidedHaptics.finished.map(\.atom) == [.success, .notification, .notification])
    }

    /// Apple: a haptic that cuts a running one waits 100 ms; the pulses of a phase change keep at least 0.3 s.
    @Test func thePulsesOfAPhaseChangeKeepTheirDistance() {
        for steps in [GuidedHaptics.workStart, GuidedHaptics.restStart, GuidedHaptics.finished] {
            let offsets = steps.map(\.offset)
            #expect(zip(offsets, offsets.dropFirst()).allSatisfy { $1 - $0 >= 0.3 })
            #expect(GuidedHaptics.duration(steps) <= 2.5)
        }
    }

    @Test func eachEventGetsItsPatternAndTheCountdownTicksStrong() {
        #expect(GuidedHaptics.pattern(.started(.work)) == GuidedHaptics.workStart)
        #expect(GuidedHaptics.pattern(.started(.rest)) == GuidedHaptics.restStart)
        #expect(GuidedHaptics.pattern(.finished) == GuidedHaptics.finished)
        #expect(GuidedHaptics.pattern(.countdown(2)).map(\.atom) == [.strong])
        // A mobility set stays calm: one haptic a phase.
        #expect(GuidedHaptics.pattern(.started(.work), calm: true).count == 1)
        #expect(GuidedHaptics.pattern(.started(.rest), calm: true).map(\.atom) == [.stop])
    }

    // MARK: Cadence and the summary

    func recording(steps: Int?, seconds: Int = 600) -> GuidedRunRecording {
        GuidedRunRecording(planID: UUID(), workout: .easyRun, start: Date(timeIntervalSince1970: 1_797_000_000),
                           seconds: Double(seconds), effort: nil, locations: track(seconds: seconds), heartRates: [], blocks: [],
                           steps: steps)
    }

    @Test func cadenceIsStepsPerMinuteOverTheTrackedSeconds() {
        let run = GuidedRunBuilder.build(recording(steps: 1_700), heartZones: zones)
        #expect(abs((run.averageCadence ?? 0) - 170) < 0.5)
        #expect(GuidedRunBuilder.build(recording(steps: nil), heartZones: zones).averageCadence == nil)
        #expect(GuidedRunBuilder.build(recording(steps: 0), heartZones: zones).averageCadence == nil)
    }

    @Test func aRecordingWithoutStepsStillDecodes() throws {
        let data = try recording(steps: nil).encoded()
        #expect(GuidedRunRecording.decode(data)?.steps == nil)
        let counted = try recording(steps: 900).encoded()
        #expect(GuidedRunRecording.decode(counted)?.steps == 900)
        let json = try #require(String(data: data, encoding: .utf8))
        #expect(!json.contains("\"steps\""), "an absent step count writes nothing, so older phones read it")
    }

    @Test func repsOnTargetCountTheRepsThatHadATarget() {
        var run = GuidedRunRecord(id: UUID(), planID: UUID(), workout: .fourByFour, start: Date(), seconds: 100)
        #expect(run.repsOnTarget == nil)
        run.reps = [GuidedRunRep(seconds: 60, targetMet: true), GuidedRunRep(seconds: 60, targetMet: false),
                    GuidedRunRep(seconds: 60, targetMet: nil), GuidedRunRep(seconds: 60, targetMet: true)]
        let counted = run.repsOnTarget
        #expect(counted?.met == 2)
        #expect(counted?.judged == 3)
    }
}
