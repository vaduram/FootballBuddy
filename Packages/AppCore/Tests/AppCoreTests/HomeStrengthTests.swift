@testable import AppCore
import Foundation
import Testing

/// Home strength by area (docs/research/HOME_STRENGTH.md): the builder, the swaps, the placement and the progression.
struct HomeStrengthTests {
    static let areas = HomeStrength.areas
    static let equipments: [Set<HomeEquipment>] = (0..<8).map { bits in
        Set(HomeEquipment.allCases.enumerated().filter { bits & (1 << $0.offset) != 0 }.map(\.element))
    }
    static let bands: Set<HomeEquipment> = [.longBand, .miniBand]
    static let window = 900...1200

    func routine(_ areas: [BodyRegion], _ equipment: Set<HomeEquipment> = [], level: Int = 1,
                 swaps: [String: HomeTrack] = [:]) -> HomeRoutine {
        HomeStrength.routine(areas, equipment: equipment, levels: Dictionary(uniqueKeysWithValues: areas.map { ($0, level) }),
                             swaps: swaps)!
    }

    // MARK: Length

    @Test func everySingleAreaTakesFifteenToTwentyMinutes() {
        for area in Self.areas {
            for level in 1...3 {
                for equipment in Self.equipments {
                    let seconds = routine([area], equipment, level: level).plannedSeconds
                    #expect(Self.window.contains(seconds), "\(area) L\(level) \(equipment): \(seconds)")
                }
            }
        }
    }

    /// The research's §3 tables, second by second: own weight, band, things at home.
    @Test func theLengthsAreTheResearchTables() {
        let tables: [BodyRegion: [[Int]]] = [
            .ankle: [[921, 951, 921], [1056, 1101, 1056], [1164, 1185, 1164]],
            .knee: [[924, 924, 934], [1101, 1101, 1086], [1191, 1191, 1186]],
            .groin: [[920, 960, 920], [1120, 1120, 1120], [1180, 1180, 1000]],
            .hamstring: [[914, 904, 914], [1056, 1092, 1068], [1128, 1164, 1134]],
            .calf: [[931, 931, 979], [1150, 1150, 1165], [1156, 1156, 1131]],
            .hip: [[904, 904, 904], [1064, 1064, 1064], [1136, 1136, 1136]],
            .lowerBack: [[945, 945, 919], [1026, 1026, 1030], [1077, 1077, 1111]],
        ]
        for (area, levels) in tables {
            for (n, expected) in levels.enumerated() {
                let got = [[], Self.bands, [.household]].map { routine([area], $0, level: n + 1).plannedSeconds }
                #expect(got == expected, "\(area) L\(n + 1)")
            }
        }
    }

    @Test func everyPairAtEveryLevelTakesFifteenToTwentyMinutes() {
        var failures: [String] = []
        for first in Self.areas {
            for second in Self.areas where second != first {
                for a in 1...3 {
                    for b in 1...3 {
                        for equipment in Self.equipments {
                            let r = HomeStrength.routine([first, second], equipment: equipment, levels: [first: a, second: b])!
                            if !Self.window.contains(r.plannedSeconds) { failures.append("\(first) \(a) \(second) \(b) \(equipment): \(r.plannedSeconds)") }
                            let exercises = r.items.map(\.dose.exercise)
                            #expect((4...6).contains(r.items.count) && Set(exercises).count == exercises.count)
                            #expect(r.items.allSatisfy { $0.dose.sets <= 2 })
                            #expect(Set(r.items.map(\.slot.area)) == [first, second])
                        }
                    }
                }
            }
        }
        #expect(failures.isEmpty, "\(failures.count): \(failures.prefix(10))")
    }

    @Test func theResearchPairExample() {
        let r = routine([.groin, .hamstring], level: 2)
        #expect(r.items.map(\.slot) == [.groinAdduction, .groinSqueeze, .hamstringBridge, .hamstringCurl, .groinOuterHip])
        #expect(r.plannedSeconds == 998)
    }

    /// Any swap, in any mix, keeps a single-area session inside the window.
    @Test func everySwapMixKeepsTheLength() {
        for area in Self.areas {
            for level in 1...3 {
                for equipment in Self.equipments {
                    var mixes: [[String: HomeTrack]] = [[:]]
                    for slot in HomeStrength.slots(area) {
                        mixes = mixes.flatMap { mix in
                            HomeTrack.allCases.map { track in mix.merging([slot.rawValue: track]) { _, new in new } }
                        }
                    }
                    for swaps in mixes {
                        let seconds = routine([area], equipment, level: level, swaps: swaps).plannedSeconds
                        #expect(Self.window.contains(seconds), "\(area) L\(level) \(equipment) \(swaps): \(seconds)")
                    }
                }
            }
        }
    }

    @Test func threeAreasNeverShareASession() {
        let r = HomeStrength.routine([.ankle, .knee, .hip])!
        #expect(r.areas == [.ankle, .knee])
        #expect(HomeStrength.routine([]) == nil)
        #expect(HomeStrength.routine([.other]) == nil)
    }

    // MARK: Equipment and swaps

    /// Written out here, apart from the slot table: what each move needs.
    static func needs(_ dose: HomeDose, _ equipment: Set<HomeEquipment>) -> Bool {
        let long = equipment.contains(.longBand), any = long || equipment.contains(.miniBand)
        let home = equipment.contains(.household)
        switch dose.load {
        case .band: return dose.exercise == .gluteBridge ? any : long
        case .backpack, .heelsOnChair: return home
        case .ownWeight: break
        }
        switch dose.exercise {
        case .bandAdduction, .pallofPress: return long
        case .ankleEversionBand, .bandSideWalk, .bandLegCurl: return any
        case .wallSit, .stepCalfRaise, .oneLegStanceCushion, .stepDown, .stepUp, .splitSquatRearFoot, .copenhagenShort,
             .slidingLegCurl, .seatedCalfRaise: return home
        default: return true
        }
    }

    @Test func nothingAsksForEquipmentThePlayerLacks() {
        for area in Self.areas {
            for level in 1...3 {
                for equipment in Self.equipments {
                    for item in routine([area], equipment, level: level).items {
                        for dose in [item.dose] + item.alternatives.map(\.dose) {
                            #expect(Self.needs(dose, equipment), "\(item.slot) L\(level) \(equipment): \(dose.exercise) \(dose.load)")
                        }
                    }
                }
            }
        }
    }

    @Test func everyBandExerciseHasAChoiceWithoutABand() {
        var bandMoves = 0
        for area in Self.areas {
            for level in 1...3 {
                for equipment in Self.equipments {
                    for item in routine([area], equipment, level: level).items where item.track == .band {
                        bandMoves += 1
                        #expect(item.alternatives.contains { Self.needs($0.dose, equipment.subtracting(Self.bands)) }, "\(item.slot) L\(level)")
                    }
                }
            }
        }
        #expect(bandMoves > 0)
    }

    @Test func aSlotWithNothingElseSaysSo() {
        let knee = routine([.knee], [.longBand, .household])
        #expect(knee.items.first { $0.slot == .kneeBridge }?.hasAlternative == false)
        #expect(knee.items.first { $0.slot == .kneeSquat }?.hasAlternative == true)
        #expect(routine([.groin]).items.allSatisfy { !$0.hasAlternative })
        for level in 1...3 {
            #expect(routine([.calf], level: level).items.first { $0.slot == .calfSpring }?.hasAlternative == false)
        }
    }

    @Test func aSwapKeepsTheSlotsDose() throws {
        let equipment: Set<HomeEquipment> = [.longBand, .household]
        let plain = try #require(routine([.lowerBack], equipment, level: 2).items.first { $0.slot == .trunkFront })
        #expect(plain.dose.exercise == .frontPlank && plain.dose.seconds == 30)
        let swapped = try #require(routine([.lowerBack], equipment, level: 2, swaps: ["trunkFront": .ownWeight])
            .items.first { $0.slot == .trunkFront })
        #expect(swapped.dose.exercise == .deadBug && swapped.dose.sets == 2 && swapped.dose.reps == 8)
        #expect(swapped.alternatives.map(\.dose.exercise) == [.frontPlank])
        // A swap to equipment the player no longer has falls back.
        let gone = routine([.groin], [], swaps: ["groinAdduction": .band])
        #expect(gone.items.first?.dose.exercise == .sideLyingAdduction)
    }

    @Test func aMiniLoopAloneDoesNotReachTheAnchoredRows() {
        let trunk = routine([.lowerBack], [.miniBand])
        #expect(trunk.items.first { $0.slot == .trunkRotation }?.dose.exercise == .birdDog)
        #expect(routine([.groin], [.miniBand]).items.first?.dose.exercise == .sideLyingAdduction)
        // A long loop folds for the mini-loop rows.
        #expect(routine([.hip], [.longBand]).items.first?.dose.exercise == .bandSideWalk)
    }

    @Test func theNewExercisesAreInTheTable() {
        #expect(HomeStrength.newExercises.count == 9)
        let used = Set(Self.areas.flatMap { area in
            (1...3).flatMap { level in
                Self.equipments.flatMap { routine([area], $0, level: level).items.flatMap { [$0.dose] + $0.alternatives.map(\.dose) } }
            }
        }.map(\.exercise))
        #expect(used.isSuperset(of: HomeStrength.newExercises))
        for exercise in used { #expect(!HomeStrength.loads(exercise).isEmpty || [.deadBug, .pallofPress].contains(exercise), "\(exercise)") }
    }

    // MARK: The watch plan

    @Test func thePlanCarriesTheLoadTheAreasAndTheWalk() throws {
        let plan = routine([.knee], [.household], level: 2).guidedPlan(created: .distantPast)
        #expect(plan.workout == .homeRoutine && plan.level == 2 && plan.levels == 3)
        #expect(plan.home == HomeStrengthTag(areas: [.knee], levels: [2]))
        #expect(plan.steps.first?.part == .warmUp && plan.steps.first?.seconds == 120)
        #expect(plan.steps.contains { $0.exercise == .splitSquat && $0.load == .backpack })
        let back = try #require(GuidedPlan.decode(try plan.encoded()))
        #expect(back == plan)
        let lines = GuidedFormat.lines(back, language: .en)
        #expect(lines.contains { $0.details.contains("Backpack on your back.") })
        let walkouts = routine([.hamstring]).guidedPlan(created: .distantPast)
        #expect(GuidedFormat.lines(walkouts, language: .en).contains { $0.details.contains("about 6 s each") })
        #expect(try #require(GuidedPlan.decode(try walkouts.encoded())) == walkouts)
    }

    @Test func theRoutineIsNotALibraryWorkout() {
        #expect(!WorkoutCatalog.all.contains { $0.id == .homeRoutine })
        #expect(WorkoutID.homeRoutine.workout.category == .bodyArea && !WorkoutID.homeRoutine.workout.workoutClass.isHard)
    }

    @Test func theResultReachesTheLogWithItsAreas() throws {
        let plan = routine([.groin], [.household], level: 3).guidedPlan(created: .distantPast)
        var run = GuidedRun(blocks: plan.blocks)
        var now = 0.0
        while !run.isFinished && now < 4000 {
            _ = run.tick(at: now)
            if run.current?.isManual == true { _ = run.complete(at: now) }
            now += 1
        }
        let parts = try #require(GuidedResultPart.split(plan: plan, run: run, starts: [:], minutes: 17))
        let result = GuidedResult(planID: plan.id, workout: plan.workout, end: AdviceWorld.now, minutes: 17, effort: 4,
                                  completedWork: run.completedWork, totalWork: run.totalWork, parts: parts)
        let sent = try #require(GuidedResult(userInfo: try result.userInfo()))
        let entry = try #require(sent.logEntries.first)
        #expect(sent.logEntries.count == 1 && entry.workout == .homeRoutine && entry.partial == nil && entry.session == nil)
        #expect(entry.home == HomeStrengthTag(areas: [.groin], levels: [3], copenhagen: true))
        // Another area the same day is its own entry; the same one is not logged twice.
        let knee = ActivityLogEntry(day: entry.day, kind: .gymUpperCore, done: true, workout: .homeRoutine, minutes: 16, effort: 4,
                                    home: HomeStrengthTag(areas: [.knee], levels: [1]))
        let log = sent.adding(to: [knee])
        #expect(log.count == 2 && sent.adding(to: log).count == 2)
        #expect(BackupMerge.mergeActivityLog(phone: [knee], other: [entry]).count == 2)
    }

    // MARK: Settings

    @Test func oldSettingsLoadWithTheFeatureOff() throws {
        let old = try JSONDecoder().decode(AppSettings.self, from: Data(#"{"onboardingDone":true,"club":"FK"}"#.utf8))
        #expect(!old.homeStrength.isOn && old.homeStrength == HomeStrengthSettings() && old.club == "FK")
    }

    @Test func choicesSurviveAndUnknownOnesAreLeftOut() throws {
        var settings = AppSettings()
        settings.homeStrength = HomeStrengthSettings(areas: [.knee, .ankle], equipment: [.miniBand], reminder: true)
        settings.homeStrength.swap(.kneeSquat, to: .household)
        let back = try JSONDecoder().decode(AppSettings.self, from: JSONEncoder().encode(settings))
        #expect(back.homeStrength == settings.homeStrength)
        let newer = #"{"club":"FK","homeStrength":{"areas":["knee","neck"],"equipment":["rings","longBand"],"swaps":{"kneeSquat":"cable"}}}"#
        let read = try JSONDecoder().decode(AppSettings.self, from: Data(newer.utf8))
        #expect(read.club == "FK" && read.homeStrength == HomeStrengthSettings(areas: [.knee], equipment: [.longBand]))
    }

    @Test func anOlderBackupKeepsThePhonesPicks() {
        var phone = AppSettings()
        phone.homeStrength.areas = [.hip]
        func restore(_ backup: AppSettings) -> HomeStrengthSettings {
            BackupMerge.merge(BackupContents(createdAt: AdviceWorld.now, appVersion: "1", settings: backup), existingSessionIDs: [],
                         settings: phone, wellness: [], morningHRV: [], fixtures: [], warmUps: [], settingsChoice: .replace)
                .settings.homeStrength
        }
        #expect(restore(AppSettings()).areas == [.hip])
        var newer = AppSettings()
        newer.homeStrength.areas = [.calf]
        #expect(restore(newer).areas == [.calf])
    }

    // MARK: Words

    /// General strength and balance: nothing about treating, protecting or a spot being wrong (§5).
    @Test func noTextPromisesOrDiagnoses() {
        let forbidden: [AppLanguage: [String]] = [
            .en: ["diagnos", "treat", "rehab", "prevent", "protects", "weak", "problem", "injur", "for pain", "sprain"],
            .cs: ["diagnó", "léčb", "léči", "rehabil", "prevenc", "chrání", "slab", "problém", "zraněn", "výron"],
            .de: ["diagnos", "behandl", "reha", "präven", "schützt", "schwach", "problem", "verletz", "verstauch"],
            .fr: ["diagnos", "traitement contre", "rééducation", "préven", "protège", "faible", "problème", "blessure", "entorse"],
            .es: ["diagnós", "tratamiento", "rehabilitación", "preven", "protege", "débil", "problema", "lesión", "lesiones", "esguince"],
            .pl: ["diagnoz", "leczeni", "rehabilitac", "prewenc", "zapobieg", "chroni", "słab", "problem", "kontuzj", "uraz", "skręcen"],
        ]
        let table = LocalizationAuditTests.tables.first { $0.name == "HomeStrengthStrings" }!
        for language in AppLanguage.allCases {
            let w = L10n.workouts(language), g = L10n.guided(language)
            var texts = Array(LocalizationAuditTests.texts(table, language).values) + w.workout(.homeRoutine).all
            texts += HomeStrength.newExercises.flatMap { [w.exercise($0), g.shortExercise($0)] }
            for text in texts {
                for word in forbidden[language]! + forbiddenClaimPhrases[language]! {
                    #expect(!text.lowercased().contains(word), "\(language) \(word): \(text)")
                }
                #expect(!text.contains("—"), "\(language): \(text)")
            }
        }
    }
}
