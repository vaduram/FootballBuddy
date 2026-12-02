@testable import AppCore
import Foundation
import Testing

/// The rep counter on clean and synthetic sets, the catalogue gate, the trust rule and the recordings.
struct RepCounterTests {
    /// A clean vertical set: `reps` moves of `depth` metres away from the start and back.
    func cleanSet(reps: Int, depth: Double, direction: Double, go: Double = 1, back: Double = 1, hold: Double = 0.3,
                  extra: (inout RepSynth) -> Void = { _ in }) -> [RepMotionSample] {
        var s = RepSynth()
        s.hold(2)
        for _ in 0..<reps {
            s.move(go, dz: depth * direction)
            s.hold(0.1)
            s.move(back, dz: -depth * direction)
            s.hold(hold)
        }
        extra(&s)
        s.hold(1.5)
        var random = RepRandom(seed: 1)
        return s.samples(RepSynth.Options(noise: 0.005, leakDegrees: 0.5, leakPerRotation: 0, jitter: 0, dropShare: 0), random: &random)
    }

    @Test func countsACleanSetExactly() {
        for reps in [1, 3, 8, 15] {
            let squats = cleanSet(reps: reps, depth: 0.4, direction: -1)
            #expect(RepCounter.count(squats, profile: .profile(.lowerBodyDown)) == reps, "squat \(reps)")
            let presses = cleanSet(reps: reps, depth: 0.45, direction: 1, go: 0.8, back: 1.5)
            #expect(RepCounter.count(presses, profile: .profile(.armsUp)) == reps, "press \(reps)")
        }
    }

    /// A minute without moving, with the benchmark's noise and a wandering gravity error of 1°. Its white noise is
    /// harsher at low frequencies than a still wrist: twice integrated, 0.02 g already wanders by ±6 cm.
    @Test func aStillWatchCountsNothing() {
        var s = RepSynth()
        s.hold(60)
        for seed in 1...5 {
            var random = RepRandom(seed: UInt64(seed))
            let samples = s.samples(RepSynth.Options(leakDegrees: 1), random: &random)
            for profile in RepCountingCatalog.validated {
                #expect(RepCounter.count(samples, profile: .profile(profile)) == 0, "\(profile) seed \(seed)")
            }
        }
    }

    @Test func aLongBreakInTheSetAddsNoRep() {
        let samples = cleanSet(reps: 6, depth: 0.4, direction: -1) { s in
            s.hold(12)
            for _ in 0..<3 {
                s.move(1, dz: -0.4)
                s.move(1, dz: 0.4)
                s.hold(0.3)
            }
        }
        #expect(RepCounter.count(samples, profile: .profile(.lowerBodyDown)) == 9)
    }

    /// A paused bottom gives two pushes in the acceleration (stopping, then starting up): still one rep.
    @Test func aPausedBottomIsOneRep() {
        var s = RepSynth()
        s.hold(2)
        for _ in 0..<6 {
            s.move(1.5, dz: -0.4)
            s.hold(2)
            s.move(1, dz: 0.4)
            s.hold(0.5)
        }
        s.hold(2)
        var random = RepRandom(seed: 3)
        let samples = s.samples(random: &random)
        #expect(RepCounter.count(samples, profile: .profile(.lowerBodyDown)) == 6)
    }

    @Test func theCountGrowsDuringTheSet() {
        let samples = cleanSet(reps: 5, depth: 0.4, direction: -1)
        var counter = RepCounter(.lowerBodyDown)
        var seen: [Int] = []
        for sample in samples {
            counter.add(sample)
            if seen.last != counter.count { seen.append(counter.count) }
        }
        #expect(seen == [0, 1, 2, 3, 4, 5])
    }

    /// Standing still for 2–3 s after the last split squat, then raising the wrist to tap Done: the filters settling
    /// look like a shallow bottom, which is not a rep. A last rep right before Done still counts.
    @Test func aStillMomentBeforeDoneAddsNoBottom() {
        for still in [0.0, 2.0, 3.0] {
            let samples = cleanSet(reps: 8, depth: 0.4, direction: -1) { s in
                s.hold(still)
                s.move(0.6, dz: 0.2, dx: 0.1, roll: 1.2)
            }
            #expect(RepCounter.count(samples, profile: .profile(.lowerBodyDown)) == 8, "still \(still) s")
        }
        var exact = 0
        for seed in 1...10 {
            var s = RepSynth()
            s.hold(2)
            for _ in 0..<8 {
                s.move(1.5, dz: -0.35)
                s.hold(0.2)
                s.move(1.0, dz: 0.35)
                s.hold(0.4)
            }
            s.hold(seed.isMultiple(of: 2) ? 2 : 3)
            s.move(0.6, dz: 0.2, dx: 0.1, roll: 1.2)
            s.hold(1)
            var random = RepRandom(seed: UInt64(seed))
            if RepCounter.count(s.samples(random: &random), profile: .profile(.lowerBodyDown)) == 8 { exact += 1 }
        }
        #expect(exact >= 9, "\(exact) of 10 exact")
    }

    /// Samples out of order or without gravity are skipped, not fatal.
    @Test func badSamplesAreSkipped() {
        var counter = RepCounter(.armsUp)
        counter.add(RepMotionSample(time: 1, acceleration: .zero, gravity: .zero))
        counter.add(RepMotionSample(time: .nan, acceleration: .zero, gravity: MotionVector(0, 0, -1)))
        counter.add(RepMotionSample(time: 2, acceleration: .zero, gravity: MotionVector(0, 0, -1)))
        counter.add(RepMotionSample(time: 1.5, acceleration: MotionVector(5, 5, 5), gravity: MotionVector(0, 0, -1)))
        #expect(counter.count == 0)
        #expect(counter.candidates.isEmpty)
    }

    // MARK: Catalogue

    @Test func onlyCountableExercisesOfValidatedClassesAreCounted() {
        for exercise in Exercise.allCases {
            guard let profile = RepCountingCatalog.profile(for: exercise) else { continue }
            let entry = RepCountingCatalog.entry(exercise)
            #expect(entry?.countability == .countable, "\(exercise)")
            #expect(RepCountingCatalog.validated.contains(profile.id), "\(exercise)")
        }
        let counted = Set(Exercise.allCases.filter { RepCountingCatalog.profile(for: $0) != nil })
        #expect(counted == [.splitSquat, .splitSquatRearFoot, .stepUp, .overheadPress, .countermovementJump, .squatJump,
                            .broadJump, .lateralBound, .singleLegHop])
        // The library's row may be a cable or an inverted row, where the wrist does not go up and down.
        for exercise: Exercise in [.squat, .benchPress, .chinUp, .row, .nordic, .standingCalfRaise, .copenhagenShort, .frontPlank,
                                   .pogoHops, .pallofPress, .rollout] {
            #expect(RepCountingCatalog.profile(for: exercise) == nil, "\(exercise)")
        }
    }

    @Test func theWatchCountsStrengthSetsOfTheLibraryOnly() throws {
        let anchors = WorkoutAnchors(maxHeartRate: 190, maxHeartRateBasis: .measured, viftKmh: 19)
        func plan(_ id: WorkoutID) -> GuidedPlan {
            let progress = WorkoutProgress(level: 0, levels: id.workout.levels.count, exposures: 3, lastDone: nil, step: .repeatLevel,
                                           phase: .standard, deloadWeek: false)
            return GuidedPlanner.plan(id.workout, progress: progress, permit: nil, anchors: anchors)
        }
        var countedSomewhere: Set<Exercise> = []
        for id in WorkoutID.allCases {
            let p = plan(id)
            for step in p.steps where RepCountingCatalog.counts(step, in: p) {
                #expect(step.part == .main && step.reps != nil && step.seconds == nil && !step.grouped, "\(id) \(step.exercise)")
                #expect(p.activity == .gym || p.activity == .core, "\(id)")
                countedSomewhere.insert(step.exercise)
            }
        }
        #expect(countedSomewhere.isSuperset(of: [.splitSquatRearFoot, .stepUp, .countermovementJump, .overheadPress]))
        #expect(!countedSomewhere.contains(.squat))
        #expect(!countedSomewhere.contains(.nordic))
    }

    @Test func aOneSidedSetCountsBothSides() {
        var step = GuidedStep(part: .main, exercise: .splitSquat)
        step.reps = 6...8
        #expect(RepCountingCatalog.target(step) == 8)
        step.side = .perLeg
        #expect(RepCountingCatalog.target(step) == 16)
    }

    // MARK: Trust

    @Test func countingTurnsOffAfterThreeBigCorrectionsInFive() {
        var trust = RepCountTrust()
        let profile = RepProfile.profile(.lowerBodyDown)
        let pairs = [(8, 8), (8, 6), (7, 8), (10, 7), (6, 6)]
        for (counted, confirmed) in pairs { trust.record(.splitSquat, profile: profile, counted: counted, confirmed: confirmed) }
        #expect(trust.allows(.splitSquat, profile: profile), "two misses by 2 or more")
        trust.record(.splitSquat, profile: profile, counted: 4, confirmed: 8)
        #expect(!trust.allows(.splitSquat, profile: profile))
        #expect(trust.allows(.stepUp, profile: .profile(.lowerBodyUp)), "other exercises keep counting")
        var retuned = profile
        retuned.version += 1
        #expect(trust.allows(.splitSquat, profile: retuned), "a new counter version starts afresh")
        let decoded = RepCountTrust.decode(trust.encoded())
        #expect(decoded == trust)
        #expect(RepCountTrust.decode(nil) == RepCountTrust())
    }

    @Test func onlyTheLastFiveSetsCount() {
        var trust = RepCountTrust()
        let profile = RepProfile.profile(.armsUp)
        for _ in 0..<3 { trust.record(.row, profile: profile, counted: 5, confirmed: 8) }
        #expect(!trust.allows(.row, profile: profile))
        for _ in 0..<3 { trust.record(.row, profile: profile, counted: 8, confirmed: 8) }
        #expect(trust.allows(.row, profile: profile))
    }

    // MARK: Recordings

    @Test func aRecordingKeepsTheMotionAndTheLabel() throws {
        let samples = cleanSet(reps: 6, depth: 0.4, direction: -1)
        let profile = RepProfile.profile(.lowerBodyDown)
        let counted = RepCounter.count(samples, profile: profile)
        let recording = RepSetRecording(date: Date(timeIntervalSince1970: 1_796_000_000), exercise: Exercise.splitSquat.rawValue,
                                        profile: profile, counted: counted, confirmed: 7, target: 8, bothSides: false,
                                        wrist: "left", motion: samples)
        let batch = RepRecordingBatch(planID: UUID(), workout: WorkoutID.singleLeg.rawValue, created: recording.date, sets: [recording])
        let decoded = try #require(RepRecordingBatch.decode(try batch.encoded()))
        #expect(decoded == batch)
        let motion = try decoded.sets[0].motion()
        #expect(motion.count == samples.count)
        let first = try #require(motion.first)
        let last = try #require(motion.last)
        #expect(abs(first.gravity.z - samples[0].gravity.z) < 0.0001)
        #expect(abs((last.time - first.time) - (samples[samples.count - 1].time - samples[0].time)) < 0.0002)
        #expect(RepCounter.count(motion, profile: profile) == counted, "the stored motion counts the same")
        #expect(decoded.sets[0].confirmed == 7)
        // Under 20 bytes a sample: a 40-s set at 50 Hz stays under 40 kB, base64 in the JSON file included.
        #expect(recording.samples.count < samples.count * 20)
        #expect(batch.fileName.hasPrefix("FootballBuddy-reps-2026-"))
        #expect(batch.fileName.hasSuffix(".json"))
    }

    @Test func watchSettingsCarryTheRecordingSwitch() throws {
        var app = AppSettings()
        #expect(!app.collectRepMotion, "off by default: Martin's decision 10 (GYM.md §6.6) is pending")
        app.collectRepMotion = true
        let settings = WatchSettings(settings: app, maxHeartRate: 190)
        let decoded = try #require(WatchSettings(context: try settings.context()))
        #expect(decoded.collectRepMotion == true)
        let old = try JSONDecoder().decode(AppSettings.self, from: Data("{}".utf8))
        #expect(!old.collectRepMotion)
    }
}
