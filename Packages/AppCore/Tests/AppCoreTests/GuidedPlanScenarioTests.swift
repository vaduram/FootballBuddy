@testable import AppCore
import Foundation
import Testing

/// Guided watch workouts over every supported workout, level, variant and personal numbers (max heart rate,
/// 30-15 IFT speed): the watch plan must be runnable, carry the same personal numbers as the phone's card,
/// grow with the player's numbers, fit today's length limit and survive the trip to the watch.
struct GuidedPlanScenarioTests {
    static let maxHeartRates: [Double?] = [nil, 160, 190, 215]
    static let viftSpeeds: [Double?] = [nil, 15, 19.5, 23]

    static func variants(_ workout: Workout) -> [(WorkoutVariant, WorkoutProgress, WorkoutPermit?)] {
        var out: [(WorkoutVariant, WorkoutProgress, WorkoutPermit?)] = []
        for level in 0..<workout.levels.count {
            for deload in [false, true] where !deload || level == workout.levels.count - 1 {
                out.append((.standard, WorkoutProgress(level: level, levels: workout.levels.count, exposures: 4, lastDone: nil, step: .start,
                                                       phase: .standard, deloadWeek: deload), nil))
            }
        }
        if workout.id == .acceleration {
            var permit = WorkoutPermit()
            permit.variant = .speedLite
            out.append((.speedLite, .fresh, permit))
        }
        if workout.id == .nordic {
            out.append((.maintenance, WorkoutProgress(level: 2, levels: 3, exposures: 12, lastDone: nil, step: .start, phase: .maintenance,
                                                      deloadWeek: false), nil))
        }
        return out
    }

    static let plans: [(workout: Workout, variant: WorkoutVariant, anchors: WorkoutAnchors, plan: GuidedPlan)] = {
        var out: [(Workout, WorkoutVariant, WorkoutAnchors, GuidedPlan)] = []
        let created = AdviceWorld.now
        for workout in WorkoutCatalog.all where GuidedPlan.supports(workout) {
            for (variant, progress, permit) in variants(workout) {
                for max in maxHeartRates {
                    for vift in viftSpeeds {
                        let anchors = WorkoutAnchors(maxHeartRate: max, viftKmh: vift)
                        let plan = GuidedPlanner.plan(workout, progress: progress, permit: permit, anchors: anchors,
                                                      id: UUID(uuidString: "00000000-0000-0000-0000-000000000001")!, created: created)
                        out.append((workout, variant, anchors, plan))
                    }
                }
            }
        }
        return out
    }()

    @Test func everyPlanIsRunnable() {
        var failures: [String] = []
        var checkedSteps = 0
        func fail(_ message: String) { if failures.count < 12 { failures.append(message) } }
        for (workout, variant, anchors, plan) in Self.plans {
            let label = "\(workout.id.code) \(variant) level \(plan.level.map(String.init) ?? "-") HR \(anchors.maxHeartRate ?? 0) VIFT \(anchors.viftKmh ?? 0)"
            if !plan.steps.contains(where: { $0.part == .main }) { fail("\(label): no main part") }
            if plan.blocks.isEmpty || plan.workBlockCount == 0 { fail("\(label): nothing to do") }
            if plan.plannedMinutes < 1 { fail("\(label): \(plan.plannedMinutes) min") }
            if let level = plan.level, !(1...plan.levels).contains(level) { fail("\(label): level \(level) of \(plan.levels)") }
            if plan.deload && variant != .standard { fail("\(label): deload outside the standard variant") }
            for block in plan.blocks {
                if let seconds = block.seconds, seconds <= 0 { fail("\(label): a \(seconds) s block") }
                if block.set > block.sets || block.bout > block.bouts { fail("\(label): set \(block.set)/\(block.sets) bout \(block.bout)/\(block.bouts)") }
                if block.kind == .rest && block.seconds == nil { fail("\(label): a rest without a length") }
            }
            for step in plan.steps {
                checkedSteps += 1
                if step.sets < 1 || step.bouts < 1 { fail("\(label): \(step.exercise) \(step.sets) × \(step.bouts)") }
                if let hr = step.heartRate {
                    if hr.lowerBound > hr.upperBound { fail("\(label): heart rate \(hr)") }
                    if let max = anchors.maxHeartRate, hr.upperBound > Int(max.rounded()) { fail("\(label): \(hr) above max \(max)") }
                } else if anchors.maxHeartRate != nil, step.exercise == .hardRun || step.exercise == .easyRun || step.exercise == .hardBike {
                    let source = (workout.warmUp + workout.levels.joined() + workout.coolDown).first { $0.exercise == step.exercise }
                    if source?.anchors.contains(where: { if case .heartRate = $0 { true } else { false } }) == true { fail("\(label): heart rate dropped") }
                }
                if let pace = step.paceKmh, pace.lowerBound > pace.upperBound || pace.lowerBound <= 0 { fail("\(label): pace \(pace)") }
                if let meters = step.meters, meters.lowerBound > meters.upperBound || meters.lowerBound <= 0 { fail("\(label): metres \(meters)") }
                if anchors.viftKmh == nil && step.paceKmh != nil { fail("\(label): pace without a fitness test") }
            }
            if plan.usesGPS != (workout.activity == .running) { fail("\(label): GPS flag") }
            if GuidedPlan.decode((try? plan.encoded()) ?? Data()) != plan { fail("\(label): changed on the way to the watch") }
        }
        #expect(failures.isEmpty, "\(failures.joined(separator: "\n"))")
        #expect(checkedSteps > 6105, "the loops reached their check only \(checkedSteps) times")
    }

    /// The watch shows the phone card's numbers: the same bpm for a heart-rate range, the same "below" bpm and
    /// the same metres for VIFT runs, and the pace is the stated percent of the player's VIFT.
    @Test func watchNumbersEqualThePhoneCard() {
        var failures: [String] = []
        var checkedAnchors = 0
        func fail(_ message: String) { if failures.count < 12 { failures.append(message) } }
        for (workout, variant, anchors, plan) in Self.plans where variant == .standard {
            let progressLevel = (plan.level ?? 1) - 1
            let source = workout.warmUp + workout.levels[min(progressLevel, workout.levels.count - 1)] + workout.coolDown
            guard !plan.deload else { continue }
            for (step, guided) in zip(source, plan.steps) where step.exercise == guided.exercise {
                for anchor in step.anchors {
                    checkedAnchors += 1
                    switch anchor {
                    case .heartRate(let percent) where percent.lowerBound < percent.upperBound:
                        if let max = anchors.maxHeartRate, guided.heartRate != WorkoutFormat.beats(percent, max: max) {
                            fail("\(workout.id.code) \(step.exercise): watch \(guided.heartRate.map { "\($0)" } ?? "-") vs card \(WorkoutFormat.beats(percent, max: max))")
                        }
                    case .heartRateBelow(let percent):
                        if let max = anchors.maxHeartRate, guided.heartRate?.upperBound != Int((max * Double(percent) / 100).rounded()) {
                            fail("\(workout.id.code) \(step.exercise): below bpm")
                        }
                    case .vift(let percent, let seconds, let shuttle):
                        guard let vift = anchors.viftKmh else { continue }
                        let card = (percent.lowerBound...percent.upperBound).map { WorkoutFormat.meters(percent: $0, viftKmh: vift, seconds: seconds, shuttle: shuttle) }
                        if guided.meters != (card.min() ?? 0)...(card.max() ?? 0) {
                            fail("\(workout.id.code) \(step.exercise) VIFT \(vift): watch \(guided.meters.map { "\($0)" } ?? "-") vs card \(card.min() ?? 0)...\(card.max() ?? 0)")
                        }
                        if !shuttle {
                            let low = (Double(percent.lowerBound) / 100 * vift * 10).rounded() / 10
                            let high = (Double(percent.upperBound) / 100 * vift * 10).rounded() / 10
                            if guided.paceKmh != low...high { fail("\(workout.id.code): pace \(guided.paceKmh.map { "\($0)" } ?? "-")") }
                        }
                    default:
                        break
                    }
                }
            }
        }
        #expect(failures.isEmpty, "\(failures.joined(separator: "\n"))")
        #expect(checkedAnchors > 2867, "the loops reached their check only \(checkedAnchors) times")
    }

    /// Shuttle distances lose 0.7 s per 40-m turn, so metres need not rise with every percent: the watch must
    /// still show the card's range for every VIFT from 12 to 24 km/h.
    @Test func shuttleMetresMatchTheCardForEverySpeed() {
        var failures: [String] = []
        var checkedSpeeds = 0
        for workout in WorkoutCatalog.all {
            for step in workout.levels.joined() {
                for anchor in step.anchors {
                    guard case .vift(let percent, let seconds, let shuttle) = anchor else { continue }
                    for tenth in 120...240 {
                        checkedSpeeds += 1
                        let vift = Double(tenth) / 10
                        let guided = GuidedPlanner.step(step, part: .main, activity: workout.activity, anchors: WorkoutAnchors(maxHeartRate: nil, viftKmh: vift))
                        let card = (percent.lowerBound...percent.upperBound).map { WorkoutFormat.meters(percent: $0, viftKmh: vift, seconds: seconds, shuttle: shuttle) }
                        if guided.meters != (card.min() ?? 0)...(card.max() ?? 0) && failures.count < 12 {
                            failures.append("\(workout.id.code) \(shuttle ? "shuttle" : "straight") VIFT \(vift): watch \(guided.meters.map { "\($0)" } ?? "-") vs card \(card.min() ?? 0)...\(card.max() ?? 0)")
                        }
                    }
                }
            }
        }
        #expect(failures.isEmpty, "\(failures.joined(separator: "\n"))")
        #expect(checkedSpeeds > 774, "the loops reached their check only \(checkedSpeeds) times")
    }

    /// A fitter player never gets lower targets: heart rate grows with max heart rate, metres and pace with VIFT.
    @Test func personalNumbersGrowWithThePlayer() {
        var failures: [String] = []
        var checkedSteps = 0
        let byKey = Dictionary(grouping: Self.plans) { "\($0.workout.id)-\($0.variant)-\($0.plan.level ?? 0)-\($0.plan.deload)" }
        for (key, group) in byKey {
            for vift in Self.viftSpeeds {
                let series = group.filter { $0.anchors.viftKmh == vift && $0.anchors.maxHeartRate != nil }
                    .sorted { ($0.anchors.maxHeartRate ?? 0) < ($1.anchors.maxHeartRate ?? 0) }
                for (a, b) in zip(series, series.dropFirst()) {
                    for (x, y) in zip(a.plan.steps, b.plan.steps) {
                        checkedSteps += 1
                        if let hx = x.heartRate, let hy = y.heartRate, hy.lowerBound < hx.lowerBound || hy.upperBound < hx.upperBound {
                            failures.append("\(key): heart rate \(hx) → \(hy)")
                        }
                    }
                }
            }
            for max in Self.maxHeartRates {
                let series = group.filter { $0.anchors.maxHeartRate == max && $0.anchors.viftKmh != nil }
                    .sorted { ($0.anchors.viftKmh ?? 0) < ($1.anchors.viftKmh ?? 0) }
                for (a, b) in zip(series, series.dropFirst()) {
                    for (x, y) in zip(a.plan.steps, b.plan.steps) {
                        checkedSteps += 1
                        if let mx = x.meters, let my = y.meters, my.upperBound < mx.upperBound { failures.append("\(key): metres \(mx) → \(my)") }
                        if let px = x.paceKmh, let py = y.paceKmh, py.lowerBound < px.lowerBound { failures.append("\(key): pace \(px) → \(py)") }
                    }
                }
            }
        }
        #expect(failures.isEmpty, "\(failures.prefix(12).joined(separator: "\n"))")
        #expect(checkedSteps > 6105, "the loops reached their check only \(checkedSteps) times")
    }

    /// The catalogue's range (WORKOUTS.md "Duration") spans the planned length of every level, the body-area routines B1–B4 included (G14: 30-s rests).
    @Test func theCatalogueRangeSpansEveryLevelsPlannedLength() {
        var failures: [String] = []
        var checkedPlans = 0
        for (workout, variant, anchors, plan) in Self.plans where variant == .standard && !plan.deload && anchors.maxHeartRate == 190 && anchors.viftKmh == 19.5 {
            checkedPlans += 1
            guard !workout.minutes.contains(plan.plannedMinutes) else { continue }
            failures.append("\(workout.id.code) level \(plan.level.map(String.init) ?? "-"): \(plan.plannedMinutes) min planned, catalogue \(workout.minutes)")
        }
        #expect(failures.isEmpty, "\(failures.prefix(12).joined(separator: "\n"))")
        #expect(checkedPlans > 60, "the loops reached their check only \(checkedPlans) times")
    }

    /// The library card, the workout page and the watch's plan screen state the same minutes: the plan's timeline at
    /// the player's level, after today's limit.
    @Test func theCardThePageAndTheWatchShowTheSameMinutes() {
        var failures: [String] = []
        var checkedPermits = 0
        var capped = WorkoutPermit()
        capped.minutesCap = 25
        var shorter = WorkoutPermit()
        shorter.minutesScale = 0.8
        let anchors = WorkoutAnchors(maxHeartRate: 190, viftKmh: 19.5)
        for workout in WorkoutCatalog.all where GuidedPlan.supports(workout) {
            for level in 0..<workout.levels.count {
                let progress = WorkoutProgress(level: level, levels: workout.levels.count, exposures: 4, lastDone: nil, step: .start,
                                               phase: .standard, deloadWeek: false)
                for permit in [nil, WorkoutPermit(), capped, shorter] {
                    checkedPermits += 1
                    let plan = GuidedPlanner.plan(workout, progress: progress, permit: permit, anchors: anchors)
                    let minutes = plan.plannedMinutes
                    let card = WorkoutDuration.minutes(workout, progress: progress, permit: permit, anchors: anchors)
                    let page = WorkoutFormat.detail(workout, permit: permit, progress: progress, anchors: anchors, language: .en).minutes
                    let watch = GuidedFormat.subtitle(plan, language: .en)
                    if card != minutes...minutes || page != "\(minutes) min" || !watch.hasSuffix("about \(minutes) min") {
                        failures.append("\(workout.id.code) level \(level + 1): plan \(minutes), card \(card), page \(page), watch \(watch)")
                    }
                }
            }
        }
        #expect(failures.isEmpty, "\(failures.prefix(12).joined(separator: "\n"))")
        #expect(checkedPermits > 240, "the loops reached their check only \(checkedPermits) times")
    }

    /// Today's limit (MD-1 mobility 15 min, MD-2 easy 30, the spin the day after 25, a light-fatigue or high-load
    /// day shorter) shortens the continuous part of the watch plan to fit.
    @Test func watchPlanFitsTodaysLimit() {
        let day = AdviceWorld.now
        let limits: [(WorkoutID, WorkoutDayContext)] = [
            (.mobility, WorkoutDayContext(day: day, daysToMatch: 1, daysSinceMatch: 6)),
            (.easyRun, WorkoutDayContext(day: day, daysToMatch: 2, daysSinceMatch: 5)),
            (.easySpin, WorkoutDayContext(day: day, daysToMatch: 6, daysSinceMatch: 1)),
            (.easySpin, WorkoutDayContext(day: day, daysToMatch: 5, daysSinceMatch: 4, restCeiling: .light)),
            (.easyRun, WorkoutDayContext(day: day, daysToMatch: 5, daysSinceMatch: 4, loadRatio: 1.6)),
            (.easySwim, WorkoutDayContext(day: day, daysToMatch: 6, daysSinceMatch: 1)),
        ]
        for (id, context) in limits {
            let workout = WorkoutCatalog.workout(id)
            for level in 0..<workout.levels.count {
                let progress = WorkoutProgress(level: level, levels: workout.levels.count, exposures: 4, lastDone: nil, step: .start,
                                               phase: .standard, deloadWeek: false)
                guard let permit = WorkoutRules.evaluate(workout, on: context, progress: progress).permit else {
                    Issue.record("\(id.code) blocked: \(context)")
                    continue
                }
                guard GuidedPlan.supports(workout) else { continue }
                let plan = GuidedPlanner.plan(workout, progress: progress, permit: permit, anchors: WorkoutAnchors(maxHeartRate: 190))
                let limit = permit.minutes(for: workout).upperBound
                let flexible = plan.steps.filter { $0.part == .main && $0.sets * $0.bouts == 1 && ($0.seconds ?? 0) >= 300 }
                let atFloor = !flexible.isEmpty && flexible.allSatisfy { $0.seconds == 300 }
                #expect(plan.plannedMinutes <= limit || atFloor, "\(id.code) level \(level + 1): \(plan.plannedMinutes) min, limit \(limit)")
            }
        }
    }
}
