@testable import AppCore
import Foundation
import Testing

/// Mobility and yoga sets (MOBILITY_YOGA.md, docs/MOBILITY.md): catalogue, the §3.1 length formula and every set's
/// minutes, the watch timeline, the day rules (P1, match days, red days), the pain gate and the wording.
struct MobilityTests {
    let calendar: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "UTC")!
        return c
    }()

    /// Tuesday 2026-12-01 plus `offset` days, at `hour` UTC.
    func day(_ offset: Int, hour: Int = 0) -> Date {
        let tuesday = calendar.date(from: DateComponents(year: 2026, month: 12, day: 1))!
        return calendar.date(byAdding: .hour, value: 24 * offset + hour, to: tuesday)!
    }

    func set(_ id: MobilitySetID, _ length: MobilityLength = .short) -> MobilitySet { MobilityCatalog.set(id, length) }

    func context(to: Int? = nil, since: Int? = nil, team: Bool = false, readiness: ReadinessLevel = .green,
                 pain: [BodyRegion: Int] = [:]) -> WorkoutDayContext {
        WorkoutDayContext(day: day(0), daysToMatch: to, daysSinceMatch: since, teamSession: team, readiness: readiness, pain: pain)
    }

    func verdict(_ id: MobilitySetID, _ length: MobilityLength = .short, _ c: WorkoutDayContext,
                 history: WorkoutHistory = WorkoutHistory()) -> MobilityAvailability {
        MobilityRules.evaluate(set(id, length).without(Set(c.soreRegions)), on: c, history: history)
    }

    func logged(_ key: MobilitySetKey, _ offset: Int, minutes: Int? = nil) -> ActivityLogEntry {
        ActivityLogEntry(day: day(offset, hour: 18), kind: .mobility, done: true, minutes: minutes ?? MobilityCatalog.set(key).plannedMinutes,
                         effort: 2, mobility: key)
    }

    func planner(matches: [Int] = [], log: [ActivityLogEntry] = [], pain: [BodyRegion: Int] = [:]) -> WorkoutPlanner {
        WorkoutPlanner(today: day(0, hour: 9), calendar: calendar, matchDays: Set(matches.map { day($0) }),
                       schedule: WeeklySchedule(sessions: []), readiness: .green, pain: pain, log: log)
    }

    // MARK: Catalogue

    @Test func catalogueHasTheResearchExercises() {
        #expect(MobilityCatalog.all.count == 63)
        #expect(Set(MobilityExerciseID.allCases.map(\.code)).count == 63)
        let counts = Dictionary(grouping: MobilityExerciseID.allCases) { String($0.code.prefix(2)) }.mapValues(\.count)
        #expect(counts == ["HP": 8, "GR": 6, "HS": 6, "CA": 6, "QD": 5, "LB": 6, "TS": 4, "SH": 6, "NK": 4, "YF": 8, "BR": 4])
        // §2.0 doses checked against the tables: a sample of every kind.
        #expect(MobilityExerciseID.legSwings.exercise.work.seconds == 15)
        #expect(MobilityExerciseID.hipSwitch9090.exercise.sides == .alternating)
        #expect(MobilityExerciseID.butterflyContractRelax.exercise.work == .pnf(contract: 6, relax: 3, stretch: 20))
        #expect(MobilityExerciseID.neckSideBend.exercise.work == .hold(20))
        #expect(MobilityExerciseID.slowBreathing.exercise.work == .breaths(18, .slow))
        #expect(BreathPattern.slow.seconds == 10)
        #expect(MobilityExerciseID.sunSalutation.exercise.work.seconds == 60)
        // P7: nothing that loads the head and neck.
        #expect(!MobilityExerciseID.allCases.contains { ["headstand", "shoulderStand", "plough", "wheel", "lotus"].contains($0.rawValue) })
    }

    @Test func twoStretchesAreDrawnMoving() {
        #expect(MobilityExerciseID.allCases.filter { $0.animation != nil } == [.kneelingHipFlexor, .gluteBridge])
    }

    /// Box breathing and the body scan are in the catalogue only (§2.11); the roller exercises are in the roller set (C14).
    @Test func setsUseTheCatalogueAndLeaveTheOptionalOnesOut() {
        let used = Set(MobilityCatalog.allSets.flatMap { $0.items.map(\.exercise) })
        #expect(MobilityExerciseID.allCases.filter { !used.contains($0) } == [.boxBreathing, .bodyScan])
        for set in MobilityCatalog.allSets {
            #expect(Set(set.items.map(\.exercise)).count == set.items.count, "\(set.key) repeats an exercise")
        }
    }

    // MARK: Length (§3.1)

    @Test func formulaMatchesTheWorkedExample() {
        let hips = set(.hips)
        #expect(hips.items.map(\.exercise) == [.legSwings, .kneelingHipFlexor, .figureFour, .hipSwitch9090])
        #expect(hips.workSeconds == 182)
        #expect(hips.sideSwitches == 3)
        #expect(hips.moves == 3)
        #expect(hips.plannedSeconds == 5 + 182 + 3 * 5 + 3 * 15)
        #expect(hips.plannedSeconds == 247)
        #expect(hips.plannedMinutes == 4)
        #expect(MobilitySet.countdownSeconds == 5 && MobilitySet.sideSwitchSeconds == 5 && MobilitySet.moveSeconds == 15)
    }

    /// Every set of §3.2 and §3.3: work, side switches, moves, total seconds and the minutes shown.
    static let researchTable: [(MobilitySetID, MobilityLength, work: Int, switches: Int, moves: Int, seconds: Int, minutes: Int)] = [
        (.hips, .short, 182, 3, 3, 247, 4), (.hips, .long, 462, 10, 6, 607, 10),
        (.groin, .short, 156, 2, 3, 216, 4), (.groin, .long, 333, 6, 5, 443, 7),
        (.hamstrings, .short, 122, 1, 2, 162, 3), (.hamstrings, .long, 306, 5, 4, 396, 7),
        (.calvesAnkles, .short, 190, 4, 3, 260, 4), (.calvesAnkles, .long, 370, 10, 4, 485, 8),
        (.quads, .short, 156, 2, 2, 201, 3), (.quads, .long, 336, 7, 3, 421, 7),
        (.lowerBack, .short, 160, 1, 3, 215, 4), (.lowerBack, .long, 325, 3, 6, 435, 7),
        (.thoracic, .short, 156, 3, 2, 206, 3), (.thoracic, .long, 334, 7, 4, 434, 7),
        (.shoulders, .short, 122, 1, 2, 162, 3), (.shoulders, .long, 274, 3, 5, 369, 6),
        (.neck, .short, 132, 1, 3, 187, 3), (.neck, .long, 304, 4, 4, 389, 6),
        (.preTraining, .short, 222, 4, 5, 322, 5), (.preTraining, .long, 356, 5, 8, 506, 8),
        (.recovery, .short, 420, 5, 5, 525, 9), (.recovery, .long, 915, 7, 10, 1105, 18),
        (.morning, .short, 238, 2, 4, 313, 5), (.morning, .long, 478, 6, 6, 603, 10),
        (.evening, .short, 345, 3, 4, 425, 7), (.evening, .long, 865, 3, 8, 1005, 17),
        (.yoga, .short, 925, 8, 14, 1180, 20), (.yoga, .long, 1453, 14, 19, 1813, 30),
        (.roller, .short, 225, 2, 2, 270, 5), (.roller, .long, 300, 2, 2, 345, 6),
        (.breathing, .short, 180, 0, 0, 185, 3), (.breathing, .long, 600, 0, 0, 605, 10), (.breathing, .extended, 900, 0, 0, 905, 15),
    ]

    @Test func everySetHasTheResearchLength() {
        #expect(Self.researchTable.count == MobilityCatalog.allSets.count)
        for row in Self.researchTable {
            let s = set(row.0, row.1)
            #expect(s.workSeconds == row.work, "\(s.key)")
            #expect(s.sideSwitches == row.switches, "\(s.key)")
            #expect(s.moves == row.moves, "\(s.key)")
            #expect(s.plannedSeconds == row.seconds, "\(s.key)")
            #expect(s.plannedMinutes == row.minutes, "\(s.key)")
        }
    }

    @Test func onlyBreathingHasAThirdLength() {
        for id in MobilitySetID.allCases {
            #expect(id.lengths == (id == .breathing ? [.short, .long, .extended] : [.short, .long]))
        }
        #expect(set(.hips, .extended).key.length == .long)
    }

    // MARK: Watch timeline (§5.2)

    @Test func watchTimelineIsExactlyTheFormula() {
        for set in MobilityCatalog.allSets {
            let plan = GuidedPlanner.mobilityPlan(set, created: day(0))
            let blocks = plan.blocks
            #expect(plan.plannedSeconds == set.plannedSeconds, "\(set.key)")
            #expect(plan.plannedMinutes == set.plannedMinutes, "\(set.key)")
            #expect(Int(GuidedRun.countdownSeconds) + blocks.reduce(0) { $0 + ($1.seconds ?? 0) } == set.plannedSeconds, "\(set.key)")
            #expect(blocks.allSatisfy { !$0.isManual }, "\(set.key): every block is timed")
            #expect(!zip(blocks, blocks.dropFirst()).contains { $0.kind == .work && $1.kind == .work }, "\(set.key)")
            let switches = blocks.indices.filter { MobilityFormat.isSwitch($0, in: blocks) }
            #expect(switches.count == set.sideSwitches, "\(set.key)")
            #expect(switches.allSatisfy { blocks[$0].seconds == 5 })
            #expect(blocks.filter { $0.kind == .rest && $0.seconds == 15 }.count == set.moves, "\(set.key)")
            #expect(plan.workBlockCount == set.items.reduce(0) { $0 + $1.blocks })
            #expect(plan.targetEffort == (set.isBreathing ? 1...1 : 2...2))
        }
    }

    @Test func hipsShortRunsSideBySide() {
        let plan = GuidedPlanner.mobilityPlan(set(.hips), created: day(0))
        let blocks = plan.blocks
        #expect(blocks.map(\.kind) == [.work, .rest, .work, .rest, .work, .rest, .work, .rest, .work, .rest, .work, .rest, .work])
        #expect(blocks.map(\.seconds) == [15, 5, 15, 15, 30, 5, 30, 15, 30, 5, 30, 15, 32])
        #expect(blocks.map(\.side) == [1, nil, 2, nil, 1, nil, 2, nil, 1, nil, 2, nil, nil])
        #expect(MobilityFormat.restTitle(after: 1, in: blocks, plan: plan, language: .en) == "Other side")
        #expect(MobilityFormat.restTitle(after: 3, in: blocks, plan: plan, language: .en) == "Kneeling hip flexor stretch")
        #expect(MobilityFormat.next(after: 0, in: blocks, plan: plan, language: .en) == L10n.guided(.en).next("Other side"))
        #expect(MobilityFormat.counter(blocks[4], language: .en) == "Left side")
        #expect(GuidedFormat.name(blocks[4], in: plan, language: .en) == "Kneeling hip flexor stretch")
        #expect(GuidedFormat.title(plan, language: .en) == "Hips · Short")
        #expect(MobilityFormat.liveDose(blocks[0], in: plan, language: .en) == "10×")
        #expect(MobilityFormat.liveDose(blocks[12], in: plan, language: .en) == "8× alternating")
        #expect(MobilityFormat.liveDose(blocks[4], in: plan, language: .en) == nil)
    }

    @Test func roundsCountOnTheWatch() {
        let plan = GuidedPlanner.mobilityPlan(set(.hamstrings, .long), created: day(0))
        let pnf = plan.blocks.filter { $0.kind == .work && plan.steps[$0.step].mobility == .hamstringContractRelax }
        #expect(pnf.count == 6)
        #expect(pnf.allSatisfy { $0.seconds == 29 })
        #expect(MobilityFormat.counter(pnf[2], language: .en) == "Round 2 of 3 · Left side")
        let lines = GuidedFormat.lines(plan, language: .en)
        #expect(lines.last?.title == "Hamstring, contract–relax")
        #expect(lines.last?.dose == "3 rounds: press 6 s, let go 3 s, stretch 20 s per side")
    }

    func phase(_ block: GuidedBlock, _ plan: GuidedPlan, _ elapsed: Double) -> String? {
        MobilityFormat.phase(block, in: plan, elapsed: elapsed).map { "\($0.0) \($0.1)" }
    }

    @Test func breathingAndContractRelaxShowTheirPhase() throws {
        let breathing = GuidedPlanner.mobilityPlan(set(.breathing), created: day(0))
        let block = try #require(breathing.blocks.first)
        #expect(block.seconds == 180)
        #expect(phase(block, breathing, 0) == "breatheIn 4")
        #expect(phase(block, breathing, 4.5) == "breatheOut 6")
        #expect(phase(block, breathing, 13) == "breatheIn 1")
        #expect(MobilityFormat.liveDose(block, in: breathing, language: .en) == "18 breaths")
        let groin = GuidedPlanner.mobilityPlan(set(.groin, .long), created: day(0))
        let pnf = try #require(groin.blocks.first { $0.kind == .work && groin.steps[$0.step].mobility == .butterflyContractRelax })
        #expect(phase(pnf, groin, 0) == "press 6")
        #expect(phase(pnf, groin, 7) == "letGo 2")
        #expect(phase(pnf, groin, 10) == "stretch 19")
        #expect(MobilityFormat.phaseName(.press, language: .cs) == "Lehce tlač")
        let hold = try #require(groin.blocks.first { $0.kind == .work && groin.steps[$0.step].mobility == .lizard })
        #expect(phase(hold, groin, 3) == nil)
    }

    @Test func planTravelsToTheWatchAndBack() throws {
        let plan = GuidedPlanner.mobilityPlan(set(.evening, .long), created: day(0))
        let info = try plan.userInfo()
        let back = try #require(GuidedPlan(userInfo: info))
        #expect(back == plan)
        #expect(back.mobility == MobilitySetKey(.evening, .long))
        #expect(back.blocks == plan.blocks)
        #expect(back.steps.map(\.mobility) == set(.evening, .long).items.map(\.exercise))
        // A plan from a phone without mobility sets decodes as before.
        let old = GuidedPlanner.plan(WorkoutID.mobility.workout, progress: .fresh, permit: nil,
                                     anchors: WorkoutAnchors(maxHeartRate: 190), created: day(0))
        let data = try old.encoded()
        let decoded = try #require(GuidedPlan.decode(data))
        #expect(decoded.mobility == nil)
        #expect(decoded.steps.allSatisfy { $0.mobility == nil })
        #expect(!String(decoding: data, as: UTF8.self).contains("\"mo\""))
    }

    @Test func aNewerPlanReplacesTheSameSetOnly() {
        let hipsOld = GuidedPlanner.mobilityPlan(set(.hips), created: day(-1))
        let evening = GuidedPlanner.mobilityPlan(set(.evening), created: day(-1, hour: 2))
        let m1 = GuidedPlanner.plan(WorkoutID.mobility.workout, progress: .fresh, permit: nil, anchors: WorkoutAnchors(maxHeartRate: 190),
                                    created: day(-1, hour: 1))
        let hipsLong = GuidedPlanner.mobilityPlan(set(.hips, .long), created: day(0))
        let inbox = GuidedPlanInbox.adding(hipsLong, to: [evening, m1, hipsOld])
        #expect(inbox.map(\.id) == [hipsLong.id, evening.id, m1.id])
    }

    // MARK: Day rules (P1, §5.1)

    @Test func onlyMovingSetsAreDynamic() {
        let dynamic = MobilityCatalog.allSets.filter(\.isDynamicOnly).map(\.key)
        #expect(dynamic == [MobilitySetKey(.thoracic, .short), MobilitySetKey(.preTraining, .short), MobilitySetKey(.preTraining, .long)])
        #expect(MobilityCatalog.allSets.filter(\.isDynamicOnly).allSatisfy { $0.items.allSatisfy { $0.work.isDynamic } })
    }

    @Test func matchMinusOneAllowsOnlyDynamicSetsAndBreathing() {
        let c = context(to: 1)
        for set in MobilityCatalog.allSets {
            let result = MobilityRules.evaluate(set, on: c)
            if set.isDynamicOnly || set.isBreathing {
                #expect(result.isAllowed, "\(set.key)")
                #expect(result.notes.contains(.dayLimit(15)))
            } else {
                #expect(result.block == .dynamicOnly, "\(set.key)")
            }
        }
        // At most 15 min in the day: 8 min of warm-up leaves no room for 10 min of breathing.
        let history = WorkoutHistory(today: [logged(MobilitySetKey(.preTraining, .long), 0)])
        #expect(verdict(.breathing, .long, c, history: history).block == .dayLimit(15))
        #expect(verdict(.breathing, .short, c, history: history).isAllowed)
    }

    @Test func matchDayAllowsBreathingAndTheShortEveningSet() {
        for c in [context(to: 0), context(since: 0)] {
            for set in MobilityCatalog.allSets {
                let result = MobilityRules.evaluate(set, on: c)
                if set.isBreathing || set.key == MobilitySetKey(.evening, .short) {
                    #expect(result.notes.contains(.notTraining), "\(set.key)")
                } else {
                    #expect(result.block == .matchDay, "\(set.key)")
                }
            }
        }
    }

    @Test func daysAfterTheMatchKeepTheLongVersionsBack() {
        let md1 = context(since: 1)
        #expect(verdict(.recovery, .long, md1).isAllowed)
        #expect(verdict(.evening, .long, md1).isAllowed)
        #expect(verdict(.yoga, .short, md1).isAllowed)
        #expect(verdict(.hips, .short, md1).isAllowed)
        #expect(verdict(.hips, .long, md1).block == .tooSoonAfterMatch)
        #expect(verdict(.yoga, .long, md1).block == .tooSoonAfterMatch)
        #expect(verdict(.preTraining, .long, md1).block == .tooSoonAfterMatch)
        let md2 = context(since: 2)
        #expect(verdict(.hips, .long, md2).block == .tooSoonAfterMatch)
        #expect(verdict(.yoga, .long, md2).block == .tooSoonAfterMatch)
        #expect(verdict(.preTraining, .long, md2).isAllowed)
        #expect(verdict(.morning, .long, md2).isAllowed)
        for set in MobilityCatalog.allSets {
            #expect(MobilityRules.evaluate(set, on: context(to: 3, since: 4)).isAllowed, "\(set.key)")
        }
    }

    @Test func redReadinessLeavesTheGentleSets() {
        let red = context(to: 4, readiness: .red)
        let allowed = MobilityCatalog.allSets.filter { MobilityRules.evaluate($0, on: red).isAllowed }
        #expect(Set(allowed.map(\.key.set)) == Set(MobilitySetID.areaSets + [.recovery, .evening, .breathing]))
        #expect(allowed.filter { $0.key.set.area != nil }.allSatisfy { $0.key.length == .short })
        #expect(verdict(.yoga, .short, red).block == .gentleOnly)
        #expect(verdict(.preTraining, .short, red).block == .gentleOnly)
        var ill = context(to: 4)
        ill.ill = true
        #expect(MobilityCatalog.allSets.allSatisfy { MobilityRules.evaluate($0, on: ill).block == .ill })
    }

    @Test func teamDaysPutStaticHoldsAfterTheSessionAndKeepFIFA11Plus() {
        let team = context(to: 3, team: true)
        #expect(verdict(.hips, .short, team).notes == [.afterTeam])
        #expect(verdict(.preTraining, .short, team).notes == [.teamWarmUp])
        #expect(verdict(.breathing, .short, team).notes.isEmpty)
        #expect(verdict(.preTraining, .short, context(to: 3)).notes == [.teamWarmUp])
    }

    // MARK: Pain gate (§5.3, P10)

    @Test func anyPainTurnsTheAreaSetOff() {
        for level in 1...3 {
            let c = context(to: 4, pain: [.hip: level])
            #expect(verdict(.hips, .short, c).block == .sore(.hip))
            #expect(verdict(.hips, .long, c).block == .sore(.hip))
            #expect(verdict(.groin, .short, c).isAllowed)
        }
        #expect(verdict(.quads, .short, context(to: 4, pain: [.knee: 2])).block == .sore(.knee))
        #expect(verdict(.calvesAnkles, .short, context(to: 4, pain: [.ankle: 1])).block == .sore(.ankle))
        #expect(verdict(.neck, .short, context(to: 4, pain: [.other: 3])).isAllowed)
    }

    @Test func wholeSetsLeaveTheAreaOutAndRecountTheLength() {
        let c = context(to: 4, pain: [.hip: 2])
        let gated = set(.recovery).without(Set(c.soreRegions))
        #expect(gated.omitted == [.kneelingHipFlexor])
        #expect(gated.omittedRegions == [.hip])
        #expect(gated.plannedSeconds == 525 - 60 - 5 - 15)
        #expect(MobilityFormat.omitted(gated, language: .en) == "Leaves out exercises for areas in the pain log: Hip.")
        #expect(MobilityFormat.omitted(set(.recovery), language: .en) == nil)
        #expect(verdict(.recovery, .short, c).isAllowed)
        // A deep knee bend goes with knee pain, even outside the front-of-thigh exercises.
        let knee = set(.evening).without([.knee])
        #expect(!knee.items.contains { $0.exercise == .childsPose })
    }

    /// The pain log only ever takes exercises away, in their order; it never adds or picks one.
    @Test func painLogNeverAddsAnything() {
        let regions = BodyRegion.allCases
        for set in MobilityCatalog.allSets {
            for region in regions {
                let gated = set.without([region])
                #expect(gated.items.allSatisfy { set.items.contains($0) })
                #expect(gated.items == set.items.filter { gated.items.contains($0) })
                #expect(gated.plannedSeconds <= set.plannedSeconds)
                #expect(gated.items.count + gated.omitted.count == set.items.count)
            }
        }
    }

    @Test func painAtFourKeepsGentleSetsOnlyAndAnEmergencyStopsAll() {
        let stop = context(to: 4, pain: [.ankle: 5])
        #expect(verdict(.yoga, .short, stop).block == .gentleOnly)
        #expect(verdict(.recovery, .short, stop).isAllowed)
        #expect(!set(.recovery).without(Set(stop.soreRegions)).items.contains { $0.exercise == .wallCalfStraight })
        let all = context(to: 4, pain: Dictionary(uniqueKeysWithValues: BodyRegion.allCases.map { ($0, 10) }))
        #expect(MobilityCatalog.allSets.allSatisfy { MobilityRules.evaluate($0.without(Set(all.soreRegions)), on: all).block == .painLogStop })
    }

    // MARK: Weekly limit and logging (decision 4, §5.1)

    @Test func onlySetsOverTenMinutesCountTowardTheWeeklyLimit() {
        let counting = MobilityCatalog.allSets.filter(\.countsTowardWeeklyLimit).map(\.key)
        #expect(counting == [MobilitySetKey(.recovery, .long), MobilitySetKey(.evening, .long), MobilitySetKey(.yoga, .short),
                             MobilitySetKey(.yoga, .long)])
        let short = Array(repeating: logged(MobilitySetKey(.hips, .short), -1), count: 5)
        let quiet = planner(log: short)
        #expect(quiet.availability(.easySpin).isAllowed)
        #expect(quiet.mobilityAvailability(.evening, .long).isAllowed)
        let longOnes = [logged(MobilitySetKey(.yoga, .long), -1), logged(MobilitySetKey(.evening, .long), -1),
                        logged(MobilitySetKey(.recovery, .long), -1)]
        let busy = planner(log: longOnes)
        #expect(busy.availability(.easySpin).block == .weeklyLimit(3))
        #expect(busy.mobilityAvailability(.evening, .long).block == .weeklyLimit(3))
        #expect(busy.mobilityAvailability(.evening, .short).isAllowed)
        #expect(busy.mobilityAvailability(.breathing, .extended).isAllowed)
    }

    @Test func aSetOnceADayAndM1StaysFree() {
        let p = planner(log: [logged(MobilitySetKey(.hips, .short), 0)])
        #expect(p.mobilityAvailability(.hips, .long).block == .alreadyDone)
        #expect(p.mobilityAvailability(.groin, .short).isAllowed)
        #expect(p.availability(.mobility).isAllowed)
    }

    @Test func watchResultIsLoggedAsMobilityOnce() {
        let key = MobilitySetKey(.yoga, .short)
        let result = GuidedResult(planID: UUID(), workout: .mobility, end: day(0, hour: 18), minutes: 21, effort: 2,
                                  completedWork: 30, totalWork: 30, mobility: key)
        let entry = result.logEntry
        #expect(entry.kind == .mobility)
        #expect(entry.workout == nil)
        #expect(entry.mobility == key)
        #expect(entry.minutes == 21 && entry.effort == 2)
        let log = result.adding(to: [], calendar: calendar)
        #expect(result.adding(to: log, calendar: calendar) == log)
        // Done on the phone first: the watch's result for the same set changes nothing.
        let phone = [logged(MobilitySetKey(.yoga, .long), 0)]
        #expect(result.adding(to: phone, calendar: calendar) == phone)
        // A different set the same day is logged.
        #expect(result.adding(to: [logged(MobilitySetKey(.hips, .short), 0)], calendar: calendar).count == 2)
        // It counts in the load like any rated extra: 21 min at effort 2.
        #expect(WorkoutLoad.sessionLoads(log).first?.load == 42)
        let checkpoint = GuidedCheckpoint(planID: UUID(), workout: .mobility, activeSeconds: 300, completedWork: 3, totalWork: 9,
                                          savedAt: day(0), mobility: key)
        #expect(checkpoint.result.logEntry.mobility == key)
    }

    @Test func logEntriesWithASetRoundTripAndOldOnesDecode() throws {
        let entry = logged(MobilitySetKey(.breathing, .extended), 0)
        let back = try JSONDecoder().decode(ActivityLogEntry.self, from: JSONEncoder().encode(entry))
        #expect(back == entry)
        let json = #"[{"day":786240000,"kind":"mobility","done":true}]"#
        let old = try JSONDecoder().decode([ActivityLogEntry].self, from: Data(json.utf8))
        #expect(old.first?.mobility == nil)
        #expect(old.first?.countsTowardWeeklyLimits == true)
        #expect(!entry.countsTowardWeeklyLimits)
    }

    @Test func backupMergeKeepsDifferentSetsOfOneDay() {
        let phone = [logged(MobilitySetKey(.hips, .short), 0)]
        let backup = [logged(MobilitySetKey(.evening, .short), 0), logged(MobilitySetKey(.hips, .long), 0)]
        let merged = BackupMerge.mergeActivityLog(phone: phone, other: backup, calendar: calendar)
        #expect(merged.compactMap(\.mobility).count == 2)
        #expect(Set(merged.compactMap { $0.mobility?.set }) == [.hips, .evening])
    }

    @Test func plannerFindsTheNextDayForCalendarReasonsOnly() {
        // Match tomorrow: the short hips set (static holds) fits again on MD+1.
        let p = planner(matches: [1])
        let option = p.mobilityOption(.hips, .short)
        #expect(option.availability.block == .dynamicOnly)
        #expect(option.nextDay == day(2))
        let sore = planner(matches: [], pain: [.hip: 2]).mobilityOption(.hips, .short)
        #expect(sore.availability.block == .sore(.hip))
        #expect(sore.nextDay == nil)
    }

    // MARK: Wording

    @Test func dosesAndLengthsReadInEnglish() {
        func dose(_ id: MobilitySetID, _ length: MobilityLength, _ exercise: MobilityExerciseID) -> String? {
            set(id, length).items.first { $0.exercise == exercise }.map { MobilityFormat.dose($0, language: .en) }
        }
        #expect(dose(.hips, .short, .kneelingHipFlexor) == "30 s per side")
        #expect(dose(.hips, .long, .kneelingHipFlexor) == "2 × 30 s per side")
        #expect(dose(.hips, .short, .legSwings) == "10× per side")
        #expect(dose(.hamstrings, .short, .straightLegKicks) == "16× alternating")
        #expect(dose(.groin, .long, .butterflyContractRelax) == "3 rounds: press 6 s, let go 3 s, stretch 20 s")
        #expect(dose(.breathing, .short, .slowBreathing) == "18 breaths, 4 s in, 6 s out")
        #expect(dose(.evening, .short, .longExhale) == "10 breaths, 4 s in, 8 s out")
        #expect(dose(.yoga, .short, .finalRelaxation) == "2 min")
        #expect(dose(.morning, .long, .sunSalutation) == "3 × 1 min")
        #expect(MobilityFormat.minutes(.hips, language: .en) == "4 / 10 min")
        #expect(MobilityFormat.minutes(.breathing, language: .en) == "3 / 10 / 15 min")
        #expect(MobilityFormat.picker(MobilitySetKey(.hips, .long), language: .en) == "Long · 10 min")
        #expect(MobilityFormat.picker(MobilitySetKey(.yoga, .long), language: .en) == "30 min")
        #expect(MobilityFormat.title(MobilitySetKey(.yoga, .short), language: .en) == "Yoga · 20 min")
        #expect(MobilityFormat.breakdown(set(.hips), language: .en)
                == "182 s of exercise · 3 × 5 s to switch sides · 3 × 15 s to the next exercise · 5 s countdown")
        #expect(MobilityFormat.breakdown(set(.breathing), language: .en) == "180 s of exercise · 5 s countdown")
        #expect(L10n.mobility(.cs).breaths(5) == "5 dechů")
        #expect(L10n.mobility(.pl).breaths(2) == "2 oddechy")
    }

    /// The pain log's banned words and the claims the app never makes, in every mobility text (§5.3, P6).
    @Test func noTreatmentOrPreventionWordsInAnyLanguage() {
        let table = LocalizationAuditTests.tables.first { $0.name == "MobilityStrings" }!
        func words(_ text: String) -> [String] { text.lowercased().split { !$0.isLetter }.map(String.init) }
        for language in AppLanguage.allCases {
            let texts = LocalizationAuditTests.texts(table, language).values
            #expect(texts.count > 200)
            let starts = (PainLogTests.bannedStarts[language] ?? [])
                + (PainLogTests.bannedStarts[.en] ?? []).filter { language != .en && $0.count > 5 }
            for text in texts {
                for word in words(text) where !PainLogTests.allowedStarts.contains(where: { word.hasPrefix($0) }) {
                    for banned in starts where word.hasPrefix(banned) {
                        Issue.record("\(language): \"\(word)\" in: \(text)")
                    }
                }
                let lower = text.lowercased()
                let phrases = (PainLogTests.bannedPhrases[language] ?? []) + (forbiddenClaimPhrases[language] ?? [])
                for phrase in phrases where lower.contains(phrase) {
                    Issue.record("\(language): \"\(phrase)\" in: \(text)")
                }
                let padded = WorkoutLibraryTests.lower(text)
                for stem in WorkoutLibraryTests.banned[language]! where padded.contains(" " + stem) {
                    Issue.record("\(language): “\(stem)” in: \(text)")
                }
            }
        }
    }

    /// The sets are general fitness: their names, purposes and reasons never mention pain.
    @Test func setsAreNotFramedAroundPain() {
        let pain: [AppLanguage: [String]] = [
            .en: ["pain", "hurt", "sore", "injur"], .cs: ["bol"], .de: ["schmerz", "verletz"],
            .fr: ["douleur", "mal ", "bless"], .es: ["dolor", "lesion"], .pl: ["ból", "bol", "kontuzj"],
        ]
        for language in AppLanguage.allCases {
            let m = L10n.mobility(language)
            let framing = MobilitySetID.allCases.flatMap { [m.setTitle($0), m.setPurpose($0)] }
                + MobilitySetID.wholeSets.map { m.setWhy($0) } + [m.setWhy(.hips), m.sectionTitle, m.byArea, m.wholeSets]
            for text in framing {
                let padded = WorkoutLibraryTests.lower(text)
                for stem in pain[language]! where padded.contains(" " + stem) {
                    // "Muscle soreness" after exercise is a study outcome, not the player's pain.
                    if language == .en && stem == "sore" && text.contains("muscle soreness") { continue }
                    if language == .cs && text.contains("bolest svalů") { continue }
                    if language == .pl && text.contains("bolesności mięśni") { continue }
                    Issue.record("\(language): “\(stem)” in \(text)")
                }
            }
        }
    }

    @Test func frenchSpeaksToThePlayerWithTu() {
        let table = LocalizationAuditTests.tables.first { $0.name == "MobilityStrings" }!
        for text in LocalizationAuditTests.texts(table, .fr).values {
            let padded = WorkoutLibraryTests.lower(text)
            for vous in [" vous ", " votre ", " vos "] where padded.contains(vous) {
                Issue.record("fr uses “\(vous)”: \(text)")
            }
        }
    }
}

// MARK: Review fixes (2026-12-01)

extension MobilityTests {
    /// Decision 4 in the week plan too: short sets and breathing don't fill the "mobility 3× a week" count.
    @Test func weekPlanLeavesShortSetsOutOfTheWeeklyMobilityCount() {
        let weekCalendar = Trends.weekCalendar(timeZone: TimeZone(identifier: "UTC")!)
        func mobilityDays(_ log: [ActivityLogEntry]) -> Int {
            let context = ActivityPlanContext(today: day(3, hour: 8), schedule: WeeklySchedule(sessions: []), fixtures: [],
                                              recordedMatches: [], manualNextMatch: nil, available: [.mobility],
                                              readiness: .green, lastNightHours: 7.5, loadWellAbove: false, log: log)
            return ActivitySuggester.week(context, calendar: weekCalendar, days: 3, language: .en)
                .filter { $0.suggestions.contains { $0.kind == .mobility } }.count
        }
        let breathing = (0..<3).map { logged(MobilitySetKey(.breathing, .short), $0) }
        let shortAreas = (0..<3).map { logged(MobilitySetKey(.hips, .short), $0) }
        let yoga = (0..<3).map { logged(MobilitySetKey(.yoga, .short), $0) }
        #expect(mobilityDays([]) == 3)
        #expect(mobilityDays(breathing) == 3)
        #expect(mobilityDays(shortAreas) == 3)
        #expect(mobilityDays(yoga) == 0)
    }

    /// MD-1: the sets done today and M1 share the 15 minutes; with less left than M1's plan it waits.
    @Test func matchMinusOneM1GetsWhatTheSetsLeft() {
        #expect(planner(matches: [1]).availability(.mobility).permit?.minutesCap == 15)
        let pre = logged(MobilitySetKey(.preTraining, .long), 0)
        // M1 has no continuous part to cut, so with less left than its whole plan it waits (never over the 15 minutes).
        let m1 = WorkoutRules.mobilityPlanMinutes(WorkoutID.mobility.workout, progress: .fresh)
        #expect(m1 > 7 && m1 <= 15)
        #expect(planner(matches: [1], log: [pre]).availability(.mobility).block == .dayLimit(15))
        let small = logged(MobilitySetKey(.breathing, .short), 0, minutes: 15 - m1)
        let fits = planner(matches: [1], log: [small]).availability(.mobility).permit
        #expect(fits?.minutesCap == m1)
        let plan = GuidedPlanner.plan(WorkoutID.mobility.workout, progress: .fresh, permit: fits,
                                      anchors: WorkoutAnchors(maxHeartRate: nil))
        #expect(plan.plannedMinutes <= m1)
        let breathing = logged(MobilitySetKey(.breathing, .short), 0)
        let full = planner(matches: [1], log: [pre, breathing]).availability(.mobility)
        #expect(full.block == .dayLimit(15))
        #expect(WorkoutFormat.block(.dayLimit(15), language: .en) == "Match tomorrow: at most 15 min of mobility today.")
        // A set yesterday leaves today's minutes alone.
        #expect(planner(matches: [1], log: [logged(MobilitySetKey(.preTraining, .long), -1)]).availability(.mobility)
            .permit?.minutesCap == 15)
    }

    /// The effort of a set is fixed, so a result from the watch is never unrated.
    @Test func watchResultsOfASetAlwaysCarryTheFixedEffort() {
        let yoga = MobilitySetKey(.yoga, .short), breathing = MobilitySetKey(.breathing, .long)
        func checkpoint(_ key: MobilitySetKey?) -> GuidedCheckpoint {
            GuidedCheckpoint(planID: UUID(), workout: .mobility, activeSeconds: 300, completedWork: 3, totalWork: 9,
                             savedAt: day(0), mobility: key)
        }
        #expect(checkpoint(yoga).result.effort == 2)
        #expect(checkpoint(breathing).result.effort == 1)
        #expect(checkpoint(nil).result.effort == nil)
        #expect(GuidedResult.effort(nil, mobility: yoga) == 2)
        #expect(GuidedResult.effort(4, mobility: yoga) == 4)
        #expect(GuidedResult.effort(nil, mobility: nil) == nil)
        // A result decoded without an effort is still logged with it.
        var decoded = checkpoint(yoga).result
        decoded.effort = nil
        #expect(decoded.logEntry.effort == 2)
        #expect(WorkoutLoad.sessionLoads([decoded.logEntry]).first?.load == 10)
    }

    /// The watch title, the picker and the list row show the length the pain gate leaves.
    @Test func labelsShowTheLengthAfterThePainGate() {
        let gated = MobilityCatalog.set(.yoga, .short).without([.lowerBack])
        #expect(gated.plannedMinutes < 20)
        let plan = GuidedPlanner.mobilityPlan(gated)
        #expect(GuidedFormat.title(plan, language: .en) == "Yoga · \(gated.plannedMinutes) min")
        #expect(GuidedFormat.title(GuidedPlanner.mobilityPlan(set(.yoga)), language: .en) == "Yoga · 20 min")
        #expect(MobilityFormat.picker(gated.key, minutes: gated.plannedMinutes, language: .en) == "\(gated.plannedMinutes) min")
        let hips = MobilityCatalog.set(.hips, .long).without([.knee])
        #expect(MobilityFormat.picker(hips.key, minutes: hips.plannedMinutes, language: .en) == "Long · \(hips.plannedMinutes) min")
        #expect(MobilityFormat.minutes([set(.hips), hips], language: .en) == "4 / \(hips.plannedMinutes) min")
    }

    /// "Done" on the phone and the watch's result log a set once a day, in any length.
    @Test func aSetIsLoggedOnceADayFromEitherSide() {
        let watch = logged(MobilitySetKey(.yoga, .long), 0)
        #expect(logged(MobilitySetKey(.yoga, .short), 0).isAlreadyLogged(in: [watch], calendar: calendar))
        #expect(!logged(MobilitySetKey(.hips, .short), 0).isAlreadyLogged(in: [watch], calendar: calendar))
        #expect(!logged(MobilitySetKey(.yoga, .short), 1).isAlreadyLogged(in: [watch], calendar: calendar))
        // M1 from the library is not a set.
        let m1 = ActivityLogEntry(day: day(0, hour: 10), kind: .mobility, done: true, workout: .mobility, minutes: 15, effort: 2)
        #expect(!logged(MobilitySetKey(.yoga, .short), 0).isAlreadyLogged(in: [m1], calendar: calendar))
    }
}
