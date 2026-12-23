import Foundation

/// Deterministic synthetic sessions for previews, the simulator demo mode and CI screenshots.
public enum DemoData {
    public static let durationSeconds = 600
    public static let maxHeartRate = 190.0
    public static let sprintEvery = 90
    public static let sprintLength = 5

    // MARK: Short lap session (unit tests, simple previews)

    /// Ten minutes of laps around a 100 x 60 m rectangle, 1 Hz GPS, a sprint every 90 s.
    public static var report: SessionReport {
        SessionReport(locations: locations(), heartRates: heartRates(), maxHeartRate: maxHeartRate)
    }

    public static func locations() -> [LocationSample] {
        let origin = GeoCoordinate(latitude: 50, longitude: 15)
        let projection = Offsetter(origin: origin)
        var along = 0.0
        return (0...durationSeconds).map { second in
            if second > 0 {
                along += speedKmh(at: second - 1) / 3.6
            }
            let (x, y) = pointOnLap(along)
            return LocationSample(time: Double(second), coordinate: projection.coordinate(x: x, y: y), horizontalAccuracy: 5)
        }
    }

    public static func heartRates() -> [HeartRateSample] {
        stride(from: 0, through: durationSeconds, by: 5).map { second in
            let t = Double(second)
            let afterSprint = second % sprintEvery
            let boost = second >= sprintEvery && afterSprint < 25 ? 15.0 : 0
            return HeartRateSample(time: t, bpm: 125 + 30 * t / Double(durationSeconds) + 8 * sin(t / 50) + boost)
        }
    }

    static func speedKmh(at second: Int) -> Double {
        if second >= sprintEvery && second % sprintEvery < sprintLength {
            return 27
        }
        return 9 + 5 * sin(Double(second) / 40)
    }

    static func pointOnLap(_ along: Double) -> (x: Double, y: Double) {
        let s = along.truncatingRemainder(dividingBy: 320)
        switch s {
        case ..<100: return (s, 0)
        case ..<160: return (100, s - 100)
        case ..<260: return (260 - s, 60)
        default: return (0, 320 - s)
        }
    }

    // MARK: Realistic sessions (demo library)

    public static let pitchOrigin = GeoCoordinate(latitude: 49.2, longitude: 16.6)

    /// A 105 x 68 m pitch with its length running east.
    public static var pitch: PitchCalibration {
        let o = Offsetter(origin: pitchOrigin)
        return PitchCalibration(
            id: UUID(uuidString: "6F1D8E2A-3C41-4B7E-9A55-0D2C7B1E9F01")!,
            name: "Home ground",
            corners: [o.coordinate(x: 0, y: 0), o.coordinate(x: 105, y: 0), o.coordinate(x: 105, y: 68), o.coordinate(x: 0, y: 68)]
        )
    }

    /// The training pitch 130 m north of the home ground, where the library's trainings are played;
    /// named from its street, as the app names a pitch the map does not know.
    public static var trainingPitch: PitchCalibration {
        let o = Offsetter(origin: Offsetter(origin: pitchOrigin).coordinate(x: 0, y: trainingPitchNorth))
        return PitchCalibration(
            id: UUID(uuidString: "6F1D8E2A-3C41-4B7E-9A55-0D2C7B1E9F02")!,
            name: PitchStrings.current.pitchAt("Polní"),
            corners: [o.coordinate(x: 0, y: 0), o.coordinate(x: 105, y: 0), o.coordinate(x: 105, y: 68), o.coordinate(x: 0, y: 68)],
            source: .manual,
            namedAutomatically: true
        )
    }

    /// Both demo pitches, as the pitch list shows them.
    public static var pitches: [PitchCalibration] { [pitch, trainingPitch] }

    static let trainingPitchNorth = 130.0

    public static let club = "TJ Sokol Lipová"
    public static let competition = "I. A třída, skupina B"

    /// A made-up regional season: past fixtures on the days of the library's matches, then weekly.
    public static func fixtures(now: Date, calendar: Calendar = Trends.weekCalendar()) -> [Fixture] {
        let plan: [(day: Int, hour: Int, minute: Int, opponent: String, home: Bool)] = [
            (-31, 10, 0, "TJ Start Lhota", false), (-24, 10, 0, "FK Dubina", true), (-17, 10, 0, "SK Olšany", false),
            (-5, 10, 0, "TJ Slavoj Krásná", true), (0, 10, 0, "FC Viktorie Brod", false), (4, 15, 30, "TJ Družstevník Podhradí", true),
            (11, 15, 0, "FK Meteor Vranov", false), (18, 14, 30, "SK Javorník B", true), (25, 14, 30, "FK Spartak Doubrava", false),
        ] + olderFixtures
        let today = calendar.startOfDay(for: now)
        return plan.enumerated().compactMap { index, entry in
            guard let day = calendar.date(byAdding: .day, value: entry.day, to: today),
                  let kickoff = calendar.date(bySettingHour: entry.hour, minute: entry.minute, second: 0, of: day) else { return nil }
            return Fixture(id: "demo-fixture-\(index)", kickoff: kickoff, opponent: entry.opponent, isHome: entry.home,
                           competition: competition, venue: entry.home ? "Sportovní areál Lipová" : nil, source: .calendarLink)
        }
    }

    /// The sessions over the `historyDays` before `now`: the older weeks (`olderPlan`) and the last four weeks.
    static let libraryPlan: [(daysAgo: Int, kind: SessionKind, effort: Int, seed: UInt64)] = olderPlan + [
        (26, .training, 5, 11), (24, .match, 7, 12), (19, .training, 6, 13), (17, .match, 8, 14),
        (12, .training, 5, 15), (10, .training, 6, 16), (5, .match, 8, 17), (0, .match, 7, 18),
    ]

    /// Days before `now` with a match in the library, plus the older fixture a week before the first.
    static var matchDaysAgo: Set<Int> {
        Set(libraryPlan.filter { $0.kind == .match }.map(\.daysAgo)).union([31])
    }

    /// What the player entered after the library's matches (days ago → opponent, score, diary), as in
    /// `fixtures`; the latest match still waits for its diary.
    static let diaryPlan: [Int: (opponent: String, goalsFor: Int, goalsAgainst: Int, diary: MatchDiary)] = [
        24: ("FK Dubina", 2, 1, MatchDiary(minutesPlayed: 90, position: .midfielder, goals: 1, assists: 0, rating: 7, isHome: true)),
        17: ("SK Olšany", 0, 2, MatchDiary(minutesPlayed: 64, position: .midfielder, goals: 0, assists: 0, rating: 5, isHome: false,
                                           shotsOnTarget: 1, wentWell: DiaryAnswer(tags: ["effort"]))),
        5: ("TJ Slavoj Krásná", 3, 3, MatchDiary(minutesPlayed: 90, position: .forward, goals: 1, assists: 2, rating: 8, isHome: true,
                                                 shotsOnTarget: 3, wentWell: DiaryAnswer(tags: ["positioning", "shooting"],
                                                                                         text: "Made the runs behind early."),
                                                 nextTime: DiaryAnswer(tags: ["communication"], text: "Call for the ball more."))),
    ]

    public static func library(now: Date, calendar: Calendar = Trends.weekCalendar()) -> [SessionRecord] {
        let today = calendar.startOfDay(for: now)
        return libraryPlan.compactMap { entry in
            guard let day = calendar.date(byAdding: .day, value: -entry.daysAgo, to: today),
                  let start = calendar.date(byAdding: .hour, value: entry.kind == .match ? 10 : 18, to: day) else { return nil }
            var record = session(kind: entry.kind, startDate: start, effort: entry.effort, seed: entry.seed)
            if entry.kind == .training {
                let shift = Offsetter(origin: pitchOrigin).coordinate(x: 0, y: trainingPitchNorth).latitude - pitchOrigin.latitude
                record.locations = record.locations.map { sample in
                    var moved = sample
                    moved.coordinate = GeoCoordinate(latitude: sample.coordinate.latitude + shift, longitude: sample.coordinate.longitude)
                    return moved
                }
                record.details.pitchID = trainingPitch.id
            }
            record.details.weather = weather(for: record, temperatureC: 8 + Double(entry.seed % 7), humidity: 62 + Double(entry.seed % 5) * 6)
            // The player noted drinks during the match with weigh-ins five days ago (the Body screen's sweat line).
            if entry.daysAgo == 5 { record.details.drankLitres = 0.6 }
            if entry.daysAgo == weakGPSDaysAgo { dropFixes(&record) }
            if let diary = diaryPlan[entry.daysAgo] ?? olderDiaryPlan[entry.daysAgo] {
                record.details.opponent = diary.opponent
                record.details.goalsFor = diary.goalsFor
                record.details.goalsAgainst = diary.goalsAgainst
                record.details.diary = diary.diary
            }
            return record
        }
    }

    /// Eleven more matches with a result and a rating, for the season screen's rating by result and the format note: five
    /// wins and five losses of 11 a side, and an indoor friendly won 4:2 (screen `seasonmirror`). With the library's own
    /// twelve results (see `olderDiaryPlan`) that is eleven wins, ten losses and two draws, so the draw group stays hidden.
    public static func mirrorMatches(now: Date, calendar: Calendar = Trends.weekCalendar()) -> [SessionRecord] {
        let today = calendar.startOfDay(for: now)
        let plan: [(score: (Int, Int), rating: Int, format: MatchFormat)] = [
            ((2, 0), 8, .elevenASide), ((0, 1), 4, .elevenASide), ((3, 1), 7, .elevenASide), ((1, 2), 5, .elevenASide),
            ((2, 1), 8, .elevenASide), ((0, 2), 3, .elevenASide), ((1, 0), 9, .elevenASide), ((1, 3), 5, .elevenASide),
            ((4, 2), 9, .fiveASide), ((2, 0), 7, .elevenASide), ((0, 3), 4, .elevenASide),
        ]
        return plan.enumerated().compactMap { index, entry in
            guard let day = calendar.date(byAdding: .day, value: -(34 + 7 * index), to: today),
                  let start = calendar.date(byAdding: .hour, value: 10, to: day) else { return nil }
            var record = session(kind: .match, startDate: start, effort: 6 + index % 3, seed: UInt64(30 + index))
            record.details.opponent = "Demo \(index + 1)"
            record.details.goalsFor = entry.score.0
            record.details.goalsAgainst = entry.score.1
            record.details.diary = MatchDiary(minutesPlayed: 90, position: .midfielder, rating: entry.rating, isHome: index % 2 == 0,
                                              format: entry.format, type: entry.format == .fiveASide ? .friendly : .league)
            return record
        }
    }

    /// A full session: 2 × 45 min match or a 70 min training, recorded like the watch does.
    public static func session(kind: SessionKind, startDate: Date, effort: Int, seed: UInt64) -> SessionRecord {
        var random = DemoRandom(seed: seed)
        let periods = kind == .match ? 2 : 1
        let periodSeconds = kind == .match ? 45 * 60 : 70 * 60
        let breakSeconds = 15 * 60
        var recorder = SessionRecorder(
            id: DemoRandom.uuid(seed: seed),
            kind: kind,
            startDate: startDate,
            plannedPeriods: periods,
            plannedPeriodMinutes: kind == .match ? 45 : nil,
            capabilities: DeviceCapabilities(heartRate: true, gps: true, highRateMotion: false)
        )
        let offsetter = Offsetter(origin: pitchOrigin)
        var time = 0.0
        var heartRate = 110.0
        var x = 52.0, y = 34.0, heading = random.next() * 2 * .pi
        var fastEffort: [Double] = []
        // The samples go straight into the record: the recorder's live distance and sprint counters cost about 40 ms per
        // 1000 fixes, and the demo holds 34 recordings.
        var locations: [LocationSample] = []
        var heartRates: [HeartRateSample] = []
        locations.reserveCapacity(periods * periodSeconds)
        // Phases of walking and running last minutes, as in a real game.
        let wavePeriod = 35 + random.next() * 10

        for period in 0..<periods {
            if period == 0 {
                recorder.start(at: time)
            } else {
                recorder.startNextPeriod(at: time)
            }
            // Teams change ends at half-time: the player's zone moves to the other half.
            let home: (x: Double, y: Double) = period % 2 == 0 ? (60, 44) : (45, 24)
            for second in 0..<periodSeconds {
                // Fast efforts: most stay at 19.8–25.2 km/h, about a third are short sprints above
                // 25.2 km/h, so fast running and sprint distance split roughly as in amateur matches.
                // A second of run-up and run-out keeps the speed steps physically plausible.
                if fastEffort.isEmpty && random.next() < (kind == .match ? 0.006 : 0.009) {
                    let sprint = random.next() < 0.35
                    let peak = sprint ? 25.8 + random.next() * 2.6 : 20.4 + random.next() * 4.2
                    let held = sprint ? 2 : 3 + Int(random.next() * 3)
                    fastEffort = [peak - 8] + Array(repeating: peak, count: held) + [peak - 10]
                }
                let speedKmh: Double
                if !fastEffort.isEmpty {
                    speedKmh = fastEffort.removeFirst() + (random.next() - 0.5) * 0.6
                } else {
                    let wave = 0.5 + 0.5 * sin(Double(second) / wavePeriod)
                    speedKmh = random.next() < 0.12 ? random.next() * 3 : 2 + wave * 7 + random.next() * 3
                }
                heading += (random.next() - 0.5) * 0.7
                let pull = atan2(home.y - y, home.x - x)
                heading += 0.15 * sin(pull - heading)
                let step = speedKmh / 3.6
                x = min(104, max(1, x + cos(heading) * step))
                y = min(67, max(1, y + sin(heading) * step))
                if x <= 1 || x >= 104 || y <= 1 || y >= 67 {
                    heading += .pi / 2
                }

                let target = 128 + speedKmh * 3 + Double(second) / Double(periodSeconds) * 10
                heartRate += (target - heartRate) * 0.04 + (random.next() - 0.5) * 1.5
                // GPS error drifts slowly; independent noise every second would inflate speed.
                let jitter = 0.8 * sin(time / 23 + Double(seed))
                locations.append(LocationSample(
                    time: time,
                    coordinate: offsetter.coordinate(x: x + jitter, y: y + jitter),
                    horizontalAccuracy: 4 + random.next() * 4
                ))
                if second % 5 == 0 {
                    heartRates.append(HeartRateSample(time: time, bpm: min(196, heartRate)))
                }
                time += 1
            }
            if period < periods - 1 {
                recorder.endPeriod(at: time)
                time += Double(breakSeconds)
            }
        }
        var record = recorder.finish(at: time) ?? recorder.record
        record.locations = locations
        record.heartRates = heartRates
        record.details = SessionDetails(
            name: kind == .match ? "Friendly match" : "Training",
            goalsFor: kind == .match ? Int(random.next() * 4) : nil,
            goalsAgainst: kind == .match ? Int(random.next() * 3) : nil,
            effort: effort,
            pitchID: pitch.id
        )
        return record
    }
}

extension DemoData {
    /// Ninety days of morning check-ins (a few older mornings are missing), the optional habit answers (a drink or two
    /// after matches and on the evenings in `demoDrinkEvenings`) and two illnesses. Today's is a bit below the player's
    /// usual. Matches change no check-in item. The one habit with a built-in difference is the evening with a drink: the
    /// next morning's heart rate (`morningHeartRate`, the tested pattern) and HRV (`morningHRV`), and a slightly shorter night.
    public static func wellness(now: Date, calendar: Calendar = Calendar(identifier: .gregorian)) -> [WellnessEntry] {
        var random = DemoRandom(seed: 99)
        // Chosen from a scan of seeds: they leave the caffeine and the stress habit with no difference ("no clear difference").
        var habits = DemoRandom(seed: 1095)
        var missing = DemoRandom(seed: 91)
        let today = calendar.startOfDay(for: now)
        let matches = matchDaysAgo
        return (0..<historyDays).compactMap { offset in
            guard let day = calendar.date(byAdding: .day, value: -offset, to: today) else { return nil }
            func item() -> Int { offset == 0 ? 3 : 3 + Int(random.next() * 2.2) }
            var entry = WellnessEntry(day: day, fatigue: offset == 0 ? 2 : item(), sleepQuality: item(), soreness: item(),
                                      stress: item(), mood: item())
            entry.alcohol = matches.contains(offset + 1) ? (offset == 16 ? .threeOrMore : .oneOrTwo)
                : demoDrinkEvenings.contains(offset) ? .oneOrTwo : .zero
            entry.lateCaffeine = habits.next() < 0.3
            entry.outsideStress = 1 + Int(habits.next() * 4.99)
            if let level = demoIllDays[offset] {
                entry = WellnessEntry(day: day, fatigue: 2, sleepQuality: 2, soreness: level == .wholeBody ? 2 : 3, stress: 3, mood: 2,
                                      alcohol: AlcoholAmount.zero, lateCaffeine: false, outsideStress: 3, ill: true, illness: level)
            } else if offset >= demoRecentDays, missing.next() < 0.12 {
                return nil
            }
            return entry
        }
    }

    /// Evenings with a drink that are not after a match: the next morning's heart rate is a little higher and the HRV lower
    /// (READINESS.md 1.5: after high alcohol intake rMSSD -12 %, HR +6 %), so the habit card has mornings to compare.
    static let demoDrinkEvenings: Set<Int> = [3, 10, 14, 21, 26, 29, 34, 39, 41, 47, 53, 56, 60, 62, 68, 71, 74, 76, 81, 83, 88]

    /// Mornings the player ticked "I feel ill": a cold, and a day with the whole body.
    static let demoIllDays: [Int: IllnessLevel] = [57: .cold, 58: .cold, 85: .wholeBody]

    /// Work-day mornings around 6:50, weekend mornings around 8:15.
    static func demoWakeMinutes(weekend: Bool, _ random: inout DemoRandom) -> Int {
        weekend ? 480 + Int(random.next() * 30) : 400 + Int(random.next() * 20)
    }

    public static func sleepNights(now: Date, calendar: Calendar = Calendar(identifier: .gregorian)) -> [SleepNight] {
        var random = DemoRandom(seed: 98)
        var wakes = DemoRandom(seed: 94)
        var stageDraws = DemoRandom(seed: 92)
        var missing = DemoRandom(seed: 90)
        let today = calendar.startOfDay(for: now)
        return (0..<historyDays).compactMap { offset in
            guard let day = calendar.date(byAdding: .day, value: -offset, to: today) else { return nil }
            let draw = offset == 0 ? 0 : random.next()
            let drink = demoDrinkEvenings.contains(offset)
            let hours = offset == 0 ? 7.4 : 7.2 + draw * 1.3 - (drink ? 0.15 : 0)
            let wake = demoWakeMinutes(weekend: calendar.isDateInWeekend(day), &wakes)
            let stages = demoStages(asleepMinutes: hours * 60, lastNight: offset == 0, alcohol: drink, &stageDraws)
            if offset >= demoRecentDays, missing.next() < 0.08 { return nil }
            let endedAt = calendar.date(byAdding: .minute, value: wake, to: day)
            var night = SleepNight(day: day, asleepSeconds: hours * 3600, endedAt: endedAt, stages: stages)
            night.startedAt = endedAt?.addingTimeInterval(-hours * 3600 - 15 * 60)
            night.stagesOSMajor = offset >= 18 ? 26 : 27
            return night
        }
    }

    /// Blood oxygen the demo player measured by hand: once a morning on most days, today at 9:40 or shortly before `now`.
    public static func daytimeOxygen(now: Date, todayPercent: Double? = nil, calendar: Calendar = Calendar(identifier: .gregorian)) -> [HealthValueSample] {
        let watch = HealthSource(id: "demo.watch", name: "Apple Watch", isAppleWatch: true)
        var random = DemoRandom(seed: 86)
        let today = calendar.startOfDay(for: now)
        return (0..<20).compactMap { offset in
            let value = (96 + random.next() * 2.4).rounded()
            guard offset % 4 != 3, let day = calendar.date(byAdding: .day, value: -offset, to: today) else { return nil }
            let morning = day.addingTimeInterval(9 * 3600 + 40 * 60)
            return HealthValueSample(source: watch, date: offset == 0 ? min(morning, now.addingTimeInterval(-600)) : morning,
                                     value: offset == 0 ? todayPercent ?? value : value)
        }
    }

    /// What the watch measured inside each demo night's sleep window: four samples a night per quantity, a few nights without
    /// one. Values are round the usual of a healthy young player (SLEEP_CHARTS.md); the night after a drink has a lower HRV.
    public static func sleepMeasurements(now: Date, calendar: Calendar = Calendar(identifier: .gregorian)) -> [SleepMetric: [HealthValueSample]] {
        let watch = HealthSource(id: "demo.watch", name: "Apple Watch", isAppleWatch: true)
        var random = DemoRandom(seed: 88)
        var result: [SleepMetric: [HealthValueSample]] = [:]
        for night in sleepNights(now: now, calendar: calendar) {
            guard let end = night.endedAt, let start = night.startedAt else { continue }
            let offset = calendar.dateComponents([.day], from: night.day, to: calendar.startOfDay(for: now)).day ?? 0
            let drink = demoDrinkEvenings.contains(offset)
            let base: [SleepMetric: Double] = [
                .heartRateVariability: 52 + random.next() * 14 - (drink ? 11 : 0),
                .respiratoryRate: 14.1 + random.next() * 1.3 + (drink ? 0.5 : 0),
                .wristTemperature: 35.6 + random.next() * 0.5 + (drink ? 0.25 : 0),
                .oxygenSaturation: 95.5 + random.next() * 2.4,
            ]
            // Falls through the night, as it does in a real one; higher after a drink.
            if offset % 11 != 6 {
                let usual = 50.0 + Double(offset * 7 % 5) + (drink ? 5 : 0)
                for index in 0..<24 {
                    let at = start.addingTimeInterval((end.timeIntervalSince(start) - 600) * (Double(index) + 0.5) / 24)
                    result[.heartRate, default: []].append(
                        HealthValueSample(source: watch, date: at, value: usual + 5 - Double(index) * 10 / 23))
                }
            }
            for metric in SleepMetric.allCases where offset % 11 != 6 {
                guard let mean = base[metric] else { continue }
                for index in 0..<4 {
                    let at = start.addingTimeInterval((end.timeIntervalSince(start) - 600) * (Double(index) + 0.5) / 4)
                    let wobble = (random.next() - 0.5) * (metric == .heartRateVariability ? 14 : metric == .respiratoryRate ? 0.8 : 0.3)
                    result[metric, default: []].append(HealthValueSample(source: watch, date: at, value: mean + wobble))
                }
            }
        }
        return result
    }

    /// Last night's stages in time for the demo: five cycles of core, deep, core and REM, deep sleep early and REM late, with
    /// the awake minutes in three bouts, ending at the wake-up. The runs add up to the night's stage minutes.
    public static func hypnogram(of night: SleepNight) -> SleepHypnogram? {
        guard let stages = night.stages, let wake = night.endedAt else { return nil }
        let deepShare = [0.45, 0.35, 0.15, 0.05, 0.0], remShare = [0.08, 0.14, 0.22, 0.26, 0.30], awakeAfter = [1: 0.3, 2: 0.2, 3: 0.5]
        var runs: [(SleepStage, Double)] = []
        for cycle in 0..<5 {
            let core = stages.coreSeconds / 5 / 2
            runs.append((.core, core))
            if deepShare[cycle] > 0 { runs.append((.deep, stages.deepSeconds * deepShare[cycle])) }
            runs.append((.core, core))
            runs.append((.rem, stages.remSeconds * remShare[cycle]))
            if let share = awakeAfter[cycle], cycle < 4 { runs.append((.awake, stages.awakeSeconds * share)) }
        }
        let total = runs.map(\.1).reduce(0, +)
        var cursor = wake.addingTimeInterval(-total)
        let segments = runs.map { stage, seconds -> SleepHypnogram.Segment in
            defer { cursor = cursor.addingTimeInterval(seconds) }
            return SleepHypnogram.Segment(stage: stage, start: cursor, end: cursor.addingTimeInterval(seconds))
        }
        return SleepHypnogram(segments: segments)
    }

    /// Stages that add up to the night, with no difference between kinds of nights: a night with a drink is a little more
    /// restless; last night, before a match, was restless.
    static func demoStages(asleepMinutes: Double, lastNight: Bool, alcohol: Bool, _ random: inout DemoRandom) -> SleepStageBreakdown {
        let a = random.next(), b = random.next(), c = random.next()
        let deep = 62 + a * 16
        let rem = asleepMinutes * 0.23 + (b - 0.5) * 12
        let awake = lastNight ? 44 : 13 + c * 10 + (alcohol ? 9 : 0)
        let core = asleepMinutes - deep - rem
        return SleepStageBreakdown(awakeSeconds: awake * 60, remSeconds: rem * 60, coreSeconds: core * 60, deepSeconds: deep * 60,
                                   deepFirstHalfSeconds: deep * 60 * (0.72 + a * 0.12), remFirstHalfSeconds: rem * 60 * (0.26 + b * 0.1))
    }

    /// FIFA 11+ before most library sessions (not before the older trainings whose seed ends in 0 or 5), so the warm-up
    /// streak has progress to show.
    public static func warmUps(now: Date, calendar: Calendar = Trends.weekCalendar()) -> [Date] {
        let today = calendar.startOfDay(for: now)
        return libraryPlan.filter { $0.daysAgo > 0 && !($0.daysAgo >= demoRecentDays && $0.kind == .training && $0.seed % 5 == 0) }.compactMap { entry in
            guard let day = calendar.date(byAdding: .day, value: -entry.daysAgo, to: today) else { return nil }
            return calendar.date(byAdding: .minute, value: entry.kind == .match ? 9 * 60 + 30 : 17 * 60 + 30, to: day)
        }
    }

    /// Three past months of challenges for the history (one month complete), and a year of counted
    /// check-ins and nights from before the demo data starts, so the levels show silver and gold.
    public static func achievementLedger(now: Date, calendar: Calendar = Trends.weekCalendar()) -> AchievementLedger {
        let today = Days.day(now, calendar)
        let current = MonthlyChallenges.key(day: today)
        func done(_ month: Int, _ day: Int) -> Date {
            Days.date(MonthlyChallenges.Month(key: month).firstDay + day - 1, calendar).addingTimeInterval(8 * 3600)
        }
        func record(_ kind: ChallengeKind, _ target: Int, _ progress: Int, _ month: Int, _ day: Int?) -> ChallengeRecord {
            ChallengeRecord(kind: kind.rawValue, target: target, progress: progress, countedTarget: target,
                            completedOn: day.map { done(month, $0) })
        }
        let months = [
            ChallengeMonth(month: current - 3, challenges: [
                record(.checkIns, 12, 12, current - 3, 19), record(.restWeeks, 4, 3, current - 3, nil),
                record(.warmUpWeeks, 3, 3, current - 3, 24),
            ]),
            ChallengeMonth(month: current - 2, challenges: [
                record(.hrvMornings, 14, 14, current - 2, 22), record(.goodNights, 16, 16, current - 2, 27),
                record(.ratedSessions, 8, 8, current - 2, 25),
            ]),
            ChallengeMonth(month: current - 1, challenges: [
                record(.checkIns, 20, 17, current - 1, nil), record(.recoveryAfterMatches, 2, 2, current - 1, 15),
                record(.warmUpWeeks, 3, 3, current - 1, 23),
            ]),
        ]
        let earlier = (today - 400)...(today - 60)
        return AchievementLedger(counted: [
            LadderKind.checkIns.rawValue: IntRanges(earlier.filter { $0 % 5 != 0 }),
            LadderKind.goodNights.rawValue: IntRanges(earlier.filter { $0 % 3 != 0 }),
            LadderKind.warmUps.rawValue: IntRanges(earlier.filter { $0 % 7 == 2 || $0 % 7 == 4 }),
            LadderKind.mobility.rawValue: IntRanges(earlier.filter { $0 % 9 == 0 }),
        ], challengeMonths: months)
    }

    /// Morning lnRMSSD from a strap, measured on most days, with a day-to-day variation of about 10 % (READINESS.md 1.1); 12 %
    /// lower after an evening with a drink (1.5) and 10 % lower when ill.
    public static func morningHRV(now: Date, calendar: Calendar = Calendar(identifier: .gregorian)) -> [DailyValue] {
        var random = DemoRandom(seed: 96)
        let today = calendar.startOfDay(for: now)
        return (0..<historyDays).compactMap { offset in
            guard random.next() < 0.8 || offset < 4,
                  let day = calendar.date(byAdding: .day, value: -offset, to: today) else { return nil }
            let lowest = demoIllDays[offset] != nil ? 46.0 : demoDrinkEvenings.contains(offset) ? 44 : 52
            return DailyValue(day: day, value: log(lowest + random.next() * 22))
        }
    }

    /// Apple's daily resting heart rate, 50 to 59 bpm with a day-to-day spread of about 2.6 bpm (READINESS.md 1.2: SD 3.03).
    public static func restingHeartRate(now: Date, calendar: Calendar = Calendar(identifier: .gregorian)) -> [DailyValue] {
        var random = DemoRandom(seed: 97)
        let today = calendar.startOfDay(for: now)
        return (0..<historyDays).compactMap { offset in
            guard let day = calendar.date(byAdding: .day, value: -offset, to: today) else { return nil }
            return DailyValue(day: day, value: ((demoIllDays[offset] != nil ? 54 : 50) + random.next() * 9).rounded())
        }
    }

    /// Mean heart rate of the morning strap recordings, on the same mornings as `morningHRV`. The tested difference built into
    /// the demo: 3 bpm higher after an evening with a drink (+6 % of about 50 bpm, READINESS.md 1.5) against a morning-to-
    /// morning spread of about 3 bpm (READINESS.md 1.2, Quer 2020), so the two groups lie about 1 SD apart.
    public static func morningHeartRate(now: Date, calendar: Calendar = Calendar(identifier: .gregorian)) -> [DailyValue] {
        // Chosen from a scan of seeds: the sample of this noise shows the built-in difference as clear on every weekday.
        var random = DemoRandom(seed: 27093)
        let today = calendar.startOfDay(for: now)
        return morningHRV(now: now, calendar: calendar).map { value in
            let offset = calendar.dateComponents([.day], from: value.day, to: today).day ?? 0
            let raised = demoDrinkEvenings.contains(offset) ? 3.0 : demoIllDays[offset] != nil ? 3 : 0
            return DailyValue(day: value.day, value: (44 + raised + random.next() * 10).rounded())
        }
    }
}

/// Small deterministic generator so demo data is identical on every platform.
struct DemoRandom {
    private var state: UInt64

    init(seed: UInt64) {
        state = seed &* 0x9E3779B97F4A7C15 | 1
    }

    mutating func next() -> Double {
        state = state &* 6364136223846793005 &+ 1442695040888963407
        return Double(state >> 11) / Double(UInt64(1) << 53)
    }

    static func uuid(seed: UInt64) -> UUID {
        let hex = String(seed, radix: 16)
        let padded = String(repeating: "0", count: max(0, 12 - hex.count)) + hex
        return UUID(uuidString: "D3E0B5C1-0000-4000-8000-\(padded.suffix(12))")!
    }
}

/// Meters east/north of an origin to coordinates.
struct Offsetter {
    let origin: GeoCoordinate
    private let metersPerDegree = Geo.earthRadiusMeters * .pi / 180

    init(origin: GeoCoordinate) {
        self.origin = origin
    }

    func coordinate(x: Double, y: Double) -> GeoCoordinate {
        GeoCoordinate(
            latitude: origin.latitude + y / metersPerDegree,
            longitude: origin.longitude + x / (metersPerDegree * cos(origin.latitude * .pi / 180))
        )
    }
}
