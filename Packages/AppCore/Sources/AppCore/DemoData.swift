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
        ]
        let today = calendar.startOfDay(for: now)
        return plan.enumerated().compactMap { index, entry in
            guard let day = calendar.date(byAdding: .day, value: entry.day, to: today),
                  let kickoff = calendar.date(bySettingHour: entry.hour, minute: entry.minute, second: 0, of: day) else { return nil }
            return Fixture(id: "demo-fixture-\(index)", kickoff: kickoff, opponent: entry.opponent, isHome: entry.home,
                           competition: competition, venue: entry.home ? "Sportovní areál Lipová" : nil, source: .calendarLink)
        }
    }

    /// Eight sessions over the four weeks before `now`: trainings on Tuesday and Thursday, matches on Saturday.
    static let libraryPlan: [(daysAgo: Int, kind: SessionKind, effort: Int, seed: UInt64)] = [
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
        17: ("SK Olšany", 0, 2, MatchDiary(minutesPlayed: 64, position: .midfielder, goals: 0, assists: 0, rating: 5, isHome: false)),
        5: ("TJ Slavoj Krásná", 3, 3, MatchDiary(minutesPlayed: 90, position: .forward, goals: 1, assists: 2, rating: 8, isHome: true)),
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
            if let diary = diaryPlan[entry.daysAgo] {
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
    /// three results that is seven wins, six losses and one draw, so the draw group stays hidden.
    public static func mirrorMatches(now: Date, calendar: Calendar = Trends.weekCalendar()) -> [SessionRecord] {
        let today = calendar.startOfDay(for: now)
        let plan: [(score: (Int, Int), rating: Int, format: MatchFormat)] = [
            ((2, 0), 8, .elevenASide), ((0, 1), 4, .elevenASide), ((3, 1), 7, .elevenASide), ((1, 2), 5, .elevenASide),
            ((2, 1), 8, .elevenASide), ((0, 2), 3, .elevenASide), ((1, 0), 9, .elevenASide), ((1, 3), 5, .elevenASide),
            ((4, 2), 9, .fiveASide), ((2, 0), 7, .elevenASide), ((0, 3), 4, .elevenASide),
        ]
        return plan.enumerated().compactMap { index, entry in
            guard let day = calendar.date(byAdding: .day, value: -(33 + 7 * index), to: today),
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
                recorder.add(location: LocationSample(
                    time: time,
                    coordinate: offsetter.coordinate(x: x + jitter, y: y + jitter),
                    horizontalAccuracy: 4 + random.next() * 4
                ))
                if second % 5 == 0 {
                    recorder.add(heartRate: HeartRateSample(time: time, bpm: min(196, heartRate)))
                }
                time += 1
            }
            if period < periods - 1 {
                recorder.endPeriod(at: time)
                time += Double(breakSeconds)
            }
        }
        var record = recorder.finish(at: time) ?? recorder.record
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
    /// Five weeks of morning check-ins; today's is a bit below the player's usual, and the mornings
    /// after matches dip and recover over two days, so the personal insights have patterns to find.
    /// The optional habit answers: a drink or two after matches and on two other evenings.
    public static func wellness(now: Date, calendar: Calendar = Calendar(identifier: .gregorian)) -> [WellnessEntry] {
        var random = DemoRandom(seed: 99)
        var habits = DemoRandom(seed: 95)
        let today = calendar.startOfDay(for: now)
        let matches = matchDaysAgo
        return (0..<35).compactMap { offset in
            guard let day = calendar.date(byAdding: .day, value: -offset, to: today) else { return nil }
            func item() -> Int { offset == 0 ? 3 : 3 + Int(random.next() * 2.2) }
            var entry: WellnessEntry
            if matches.contains(offset + 1) {
                entry = WellnessEntry(day: day, fatigue: 2, sleepQuality: 3, soreness: 2, stress: item(), mood: 3)
            } else if matches.contains(offset + 2) {
                entry = WellnessEntry(day: day, fatigue: 3, sleepQuality: item(), soreness: 3, stress: item(), mood: item())
            } else {
                entry = WellnessEntry(day: day, fatigue: offset == 0 ? 2 : item(), sleepQuality: item(), soreness: item(),
                                      stress: item(), mood: item())
            }
            entry.alcohol = matches.contains(offset + 1) ? (offset == 16 ? .threeOrMore : .oneOrTwo)
                : demoDrinkEvenings.contains(offset) ? .oneOrTwo : .zero
            entry.lateCaffeine = habits.next() < 0.3
            entry.outsideStress = 1 + Int(habits.next() * 4.99)
            return entry
        }
    }

    /// Evenings with a drink that are not after a match: their nights are a little shorter and the
    /// next morning's HRV lower, so the habit cards have five mornings to compare.
    static let demoDrinkEvenings: Set<Int> = [3, 10, 14, 21, 26, 29]

    /// Work-day mornings around 6:50, weekend mornings around 8:15.
    static func demoWakeMinutes(weekend: Bool, _ random: inout DemoRandom) -> Int {
        weekend ? 480 + Int(random.next() * 30) : 400 + Int(random.next() * 20)
    }

    public static func sleepNights(now: Date, calendar: Calendar = Calendar(identifier: .gregorian)) -> [SleepNight] {
        var random = DemoRandom(seed: 98)
        var wakes = DemoRandom(seed: 94)
        var stageDraws = DemoRandom(seed: 92)
        let today = calendar.startOfDay(for: now)
        let lateCaffeine = Set(wellness(now: now, calendar: calendar).filter { $0.lateCaffeine == true }.compactMap {
            calendar.dateComponents([.day], from: calendar.startOfDay(for: $0.day), to: today).day
        })
        return (0..<35).compactMap { offset in
            guard let day = calendar.date(byAdding: .day, value: -offset, to: today) else { return nil }
            let beforeMatch = matchDaysAgo.contains(offset) && offset != 0
            let afterMatch = matchDaysAgo.contains(offset + 1)
            let draw = offset == 0 ? 0 : random.next()
            let drink = demoDrinkEvenings.contains(offset)
            let hours = offset == 0 ? 7.4 : beforeMatch ? 6.5 + draw * 0.4 : afterMatch || drink ? 6.9 + draw * 0.4 : 7.2 + draw * 1.3
            let wake = demoWakeMinutes(weekend: calendar.isDateInWeekend(day), &wakes)
            let stages = demoStages(asleepMinutes: hours * 60, lastNight: offset == 0, alcohol: drink || afterMatch,
                                    afterMatch: afterMatch, lateCaffeine: lateCaffeine.contains(offset), &stageDraws)
            let endedAt = calendar.date(byAdding: .minute, value: wake, to: day)
            var night = SleepNight(day: day, asleepSeconds: hours * 3600, endedAt: endedAt, stages: stages)
            night.startedAt = endedAt?.addingTimeInterval(-hours * 3600 - 15 * 60)
            night.stagesOSMajor = offset >= 18 ? 26 : 27
            return night
        }
    }

    /// Stages that add up to the night: REM shorter after alcohol, deep sleep shorter after late
    /// caffeine and a little longer after matches, so the stage patterns have something to find; last
    /// night, before a match, was restless.
    static func demoStages(asleepMinutes: Double, lastNight: Bool, alcohol: Bool, afterMatch: Bool, lateCaffeine: Bool,
                           _ random: inout DemoRandom) -> SleepStageBreakdown {
        let a = random.next(), b = random.next(), c = random.next()
        let deep = 62 + a * 16 + (afterMatch ? 8 : 0) - (lateCaffeine ? 15 : 0)
        let rem = asleepMinutes * 0.23 + (b - 0.5) * 12 - (alcohol ? 24 : 0)
        let awake = lastNight ? 44 : 13 + c * 10 + (alcohol ? 9 : 0)
        let core = asleepMinutes - deep - rem
        return SleepStageBreakdown(awakeSeconds: awake * 60, remSeconds: rem * 60, coreSeconds: core * 60, deepSeconds: deep * 60,
                                   deepFirstHalfSeconds: deep * 60 * (0.72 + a * 0.12), remFirstHalfSeconds: rem * 60 * (0.26 + b * 0.1))
    }

    /// FIFA 11+ before most library sessions, so the warm-up streak has progress to show.
    public static func warmUps(now: Date, calendar: Calendar = Trends.weekCalendar()) -> [Date] {
        let today = calendar.startOfDay(for: now)
        return libraryPlan.filter { $0.daysAgo > 0 }.compactMap { entry in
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

    /// Morning lnRMSSD from a strap, measured on most days.
    public static func morningHRV(now: Date, calendar: Calendar = Calendar(identifier: .gregorian)) -> [DailyValue] {
        var random = DemoRandom(seed: 96)
        let today = calendar.startOfDay(for: now)
        return (0..<40).compactMap { offset in
            guard random.next() < 0.75 || offset < 4,
                  let day = calendar.date(byAdding: .day, value: -offset, to: today) else { return nil }
            let afterMatch = matchDaysAgo.contains(offset + 1)
            let drink = demoDrinkEvenings.contains(offset)
            return DailyValue(day: day, value: log((afterMatch ? 50 : drink ? 52 : 58) + random.next() * 12))
        }
    }

    public static func restingHeartRate(now: Date, calendar: Calendar = Calendar(identifier: .gregorian)) -> [DailyValue] {
        var random = DemoRandom(seed: 97)
        let today = calendar.startOfDay(for: now)
        return (0..<40).compactMap { offset in
            guard let day = calendar.date(byAdding: .day, value: -offset, to: today) else { return nil }
            let afterMatch = matchDaysAgo.contains(offset + 1)
            return DailyValue(day: day, value: ((afterMatch ? 55 : 52) + random.next() * 4).rounded())
        }
    }

    /// Mean heart rate of the morning strap recordings, on the same mornings as `morningHRV`.
    public static func morningHeartRate(now: Date, calendar: Calendar = Calendar(identifier: .gregorian)) -> [DailyValue] {
        var random = DemoRandom(seed: 93)
        let today = calendar.startOfDay(for: now)
        return morningHRV(now: now, calendar: calendar).map { value in
            let offset = calendar.dateComponents([.day], from: value.day, to: today).day ?? 0
            let raised = matchDaysAgo.contains(offset + 1) || demoDrinkEvenings.contains(offset)
            return DailyValue(day: value.day, value: ((raised ? 51 : 47) + random.next() * 4).rounded())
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
