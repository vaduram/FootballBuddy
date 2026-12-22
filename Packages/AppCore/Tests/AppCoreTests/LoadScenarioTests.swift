@testable import AppCore
import Foundation
import Testing

// Scenario and property sweeps for the session load channels (docs/research/algorithms/LOAD.md 3.1,
// IMPLEMENTED_LOAD.md 2): effort × minutes, the per-second Banister TRIMP, the mechanical channel and
// the intensity classes. Seeded generators keep every run identical.

/// SplitMix64 with a fixed seed: the same sweep on every run and platform.
struct LoadScenarioRandom {
    var state: UInt64

    init(_ seed: UInt64) { state = seed }

    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }

    mutating func unit() -> Double { Double(next() >> 11) / Double(UInt64(1) << 53) }
    mutating func double(_ range: ClosedRange<Double>) -> Double { range.lowerBound + unit() * (range.upperBound - range.lowerBound) }
    mutating func int(_ range: ClosedRange<Int>) -> Int { range.lowerBound + Int(next() % UInt64(range.count)) }
    mutating func chance(_ p: Double) -> Bool { unit() < p }
    mutating func pick<T>(_ items: [T]) -> T { items[int(0...(items.count - 1))] }
}

/// Builders shared by the load, fatigue, hard-day and weekly-load sweeps.
enum LoadScenario {
    static func calendar(_ zone: String = "UTC") -> Calendar {
        var c = Trends.weekCalendar(timeZone: TimeZone(identifier: zone)!)
        c.locale = Locale(identifier: "en_US")
        return c
    }

    /// Saturday 2026-11-28, 10:00 UTC.
    static let now = Date(timeIntervalSince1970: 1_795_860_000)

    /// One summary built through the real analysis; copies change only what the load channels read.
    static let template: SessionSummary = {
        var record = SessionRecord(kind: .training, startDate: now)
        record.details.effort = 5
        record.intervals = [ActiveInterval(period: 0, start: 0, end: 600)]
        return SessionSummary(record: record, analysis: SessionAnalysis(record: record, settings: AppSettings(),
                                                                       context: AnalysisContext(currentYear: 2026)))
    }()

    static func summary(start: Date, kind: SessionKind = .training, effort: Int? = 6, minutes: Double = 75,
                        meters: Double = 0, highSpeed: Double = 0, accelerations: Int? = nil,
                        profile: HeartRateProfile? = nil) -> SessionSummary {
        var s = template
        s.id = UUID()
        s.kind = kind
        s.startDate = start
        s.activeSeconds = minutes * 60
        // No end of its own: the whole recorded session is the active time, exactly (`SessionSummary.recordedSeconds`).
        s.endDate = nil
        s.effort = effort
        s.load = effort.map { Double($0) * minutes }
        s.meters = meters
        s.highSpeedMeters = highSpeed
        s.standardHighSpeedMeters = highSpeed
        s.accelerations = accelerations
        s.decelerations = accelerations.map { _ in 0 }
        s.heartRateProfile = profile
        s.averageHeartRate = profile.map { _ in 150 }
        return s
    }

    static func load(end: Date, load: Double, intensity: IntensityClass, minutes: Double = 60, kind: SessionKind = .training,
                     source: LoadSource = .rated, effort: Int? = nil, mechanical: Double? = nil,
                     heartRate: HeartRateLoad? = nil) -> SessionLoad {
        SessionLoad(id: UUID(), kind: kind, start: end.addingTimeInterval(-minutes * 60), end: end, activeMinutes: minutes,
                    load: load, source: source, effort: effort, heartRate: heartRate, mechanical: mechanical,
                    highSpeedShare: mechanical, intensity: intensity)
    }

    /// A profile holding one heart rate for `seconds`.
    static func steady(_ bpm: Int, seconds: Int, gap: Int = 0) -> HeartRateProfile {
        HeartRateProfile(firstBpm: bpm, seconds: [seconds], gapSeconds: gap, sensor: .strap)
    }

    /// Every number in a text, decimal commas read as points, in order.
    static func numbers(_ text: String) -> [String] {
        var result: [String] = []
        var current = ""
        let characters = Array(text)
        for (i, c) in characters.enumerated() {
            if c.isASCII && c.isNumber {
                current.append(c)
            } else if (c == "." || c == ","), !current.isEmpty, i + 1 < characters.count,
                      characters[i + 1].isASCII && characters[i + 1].isNumber {
                current.append(".")
            } else if !current.isEmpty {
                result.append(current)
                current = ""
            }
        }
        if !current.isEmpty { result.append(current) }
        return result
    }

    /// The same numbers in every language, compared with English.
    static func sameNumbers(_ text: (AppLanguage) -> String, _ what: String, sourceLocation: SourceLocation = #_sourceLocation) {
        let english = numbers(text(.en))
        for language in AppLanguage.allCases where language != .en {
            let other = numbers(text(language))
            #expect(other.sorted() == english.sorted(), "\(what): \(language) quotes \(other), English \(english)",
                    sourceLocation: sourceLocation)
        }
    }

    static func rank(_ c: IntensityClass) -> Int {
        switch c {
        case .easy: 0
        case .moderate: 1
        case .hard: 2
        }
    }
}

struct LoadScenarioTests {
    let calendar = LoadScenario.calendar()

    // MARK: Banister weighting

    @Test func trimpWeightRisesWithTheHeartRateReserve() {
        for weighting in [TRIMPWeighting.men, .women] {
            var previous = -1.0
            for step in 0...1000 {
                let weight = BanisterTRIMP.perMinute(reserve: Double(step) / 1000, weighting: weighting)
                #expect(weight.isFinite)
                #expect(weight >= previous, "\(weighting) falls at \(step)")
                previous = weight
            }
            let zero = BanisterTRIMP.perMinute(reserve: 0, weighting: weighting)
            #expect(zero == 0)
        }
        // LOAD.md section 0: a minute at 90 % of reserve weighs 3.9 minutes at 50 % and 9.5 at 30 %.
        let ninety = BanisterTRIMP.perMinute(reserve: 0.9)
        #expect(abs(ninety / BanisterTRIMP.perMinute(reserve: 0.5) - 3.9) < 0.05)
        #expect(abs(ninety / BanisterTRIMP.perMinute(reserve: 0.3) - 9.5) < 0.1)
    }

    /// One heart rate held for a random time, with random resting and maximum heart rates: the TRIMP is
    /// minutes × the weight, the blocks add up to the minutes and the hard share stays in 0…1.
    @Test func steadyHeartRateSweep() throws {
        var r = LoadScenarioRandom(101)
        for _ in 0..<400 {
            let resting = r.double(40...80)
            let maximum = r.double(165...210)
            let bpm = r.int(35...Int(maximum))
            let seconds = r.int(60...10_800)
            let load = try #require(BanisterTRIMP.load(LoadScenario.steady(bpm, seconds: seconds), restingHeartRate: resting,
                                                       maxHeartRate: maximum))
            let x = min(1, max(0, (Double(bpm) - resting) / (maximum - resting)))
            let minutes = Double(seconds) / 60
            #expect(abs(load.trimp - minutes * BanisterTRIMP.perMinute(reserve: x)) <= 1e-9 * max(1, load.trimp))
            #expect(abs(load.easyMinutes + load.moderateMinutes + load.hardMinutes - minutes) < 1e-9)
            #expect(load.hardMinutes == (x >= BanisterTRIMP.hardReserve ? minutes : 0))
            #expect(load.hardShare >= 0 && load.hardShare <= 1)
            #expect(load.trimp >= 0)
            #expect(load.trimpPerMinute <= BanisterTRIMP.perMinute(reserve: 1) + 1e-12)
        }
    }

    func randomProfile(_ r: inout LoadScenarioRandom, top: Int) -> HeartRateProfile {
        let first = r.int(70...(top - 30))
        let seconds = (first...r.int((first + 5)...top)).map { _ in r.chance(0.3) ? 0 : r.int(1...240) }
        var profile = HeartRateProfile(firstBpm: first, seconds: seconds, gapSeconds: 0, sensor: .optical)
        if profile.coveredSeconds < 60 { profile.seconds[0] += 60 }
        return profile
    }

    /// More time or a higher heart rate never lowers the heart-rate load or the hard minutes; a higher
    /// resting or maximum heart rate never raises them.
    @Test func heartRateLoadIsMonotonic() throws {
        var r = LoadScenarioRandom(202)
        for _ in 0..<300 {
            let resting = r.double(45...75)
            let maximum = r.double(180...205)
            let profile = randomProfile(&r, top: Int(maximum) - 10)
            let base = try #require(BanisterTRIMP.load(profile, restingHeartRate: resting, maxHeartRate: maximum))

            var faster = profile
            faster.firstBpm += r.int(1...10)
            let up = try #require(BanisterTRIMP.load(faster, restingHeartRate: resting, maxHeartRate: maximum))
            #expect(up.trimp >= base.trimp - 1e-9)
            #expect(up.hardMinutes >= base.hardMinutes - 1e-9)

            var longer = profile
            longer.seconds[r.int(0...(profile.seconds.count - 1))] += r.int(1...600)
            let more = try #require(BanisterTRIMP.load(longer, restingHeartRate: resting, maxHeartRate: maximum))
            #expect(more.trimp >= base.trimp - 1e-9)
            #expect(more.hardMinutes >= base.hardMinutes - 1e-9)
            #expect(more.minutes > base.minutes)

            let restingUp = try #require(BanisterTRIMP.load(profile, restingHeartRate: resting + r.double(1...10), maxHeartRate: maximum))
            #expect(restingUp.trimp <= base.trimp + 1e-9)
            #expect(restingUp.hardMinutes <= base.hardMinutes + 1e-9)
            let maximumUp = try #require(BanisterTRIMP.load(profile, restingHeartRate: resting, maxHeartRate: maximum + r.double(1...15)))
            #expect(maximumUp.trimp <= base.trimp + 1e-9)
            #expect(maximumUp.hardMinutes <= base.hardMinutes + 1e-9)
        }
    }

    func seconds(_ profile: HeartRateProfile, at bpm: Int) -> Int {
        let i = bpm - profile.firstBpm
        return profile.seconds.indices.contains(i) ? profile.seconds[i] : 0
    }

    /// Per-second summation is linear: two halves of a session add up to the whole (LOAD.md 2.3).
    @Test func heartRateLoadAddsUpOverParts() throws {
        var r = LoadScenarioRandom(303)
        for _ in 0..<200 {
            let a = randomProfile(&r, top: 185)
            let b = randomProfile(&r, top: 185)
            let low = min(a.firstBpm, b.firstBpm)
            let high = max(a.firstBpm + a.seconds.count, b.firstBpm + b.seconds.count) - 1
            let merged = HeartRateProfile(firstBpm: low, seconds: (low...high).map { bpm in
                seconds(a, at: bpm) + seconds(b, at: bpm)
            }, gapSeconds: 0, sensor: .optical)
            let la = try #require(BanisterTRIMP.load(a, restingHeartRate: 60, maxHeartRate: 190))
            let lb = try #require(BanisterTRIMP.load(b, restingHeartRate: 60, maxHeartRate: 190))
            let whole = try #require(BanisterTRIMP.load(merged, restingHeartRate: 60, maxHeartRate: 190))
            #expect(abs(whole.trimp - la.trimp - lb.trimp) < 1e-6)
            #expect(abs(whole.hardMinutes - la.hardMinutes - lb.hardMinutes) < 1e-9)
        }
    }

    // MARK: Quality gate edges (LOAD.md 3.1)

    @Test func qualityGateEdges() {
        func load(_ p: HeartRateProfile, resting: Double = 60, maximum: Double = 190) -> HeartRateLoad? {
            BanisterTRIMP.load(p, restingHeartRate: resting, maxHeartRate: maximum)
        }
        // Gaps under 20 % of the active time pass; exactly 20 % does not.
        let under = load(LoadScenario.steady(150, seconds: 801, gap: 199))
        let atLimit = load(LoadScenario.steady(150, seconds: 800, gap: 200))
        #expect(under != nil)
        #expect(atLimit == nil)
        // Up to 2 % of the covered time above maximum + 5 is tolerated; more fails.
        let spikes = HeartRateProfile(firstBpm: 150, seconds: [980] + Array(repeating: 0, count: 45) + [20], gapSeconds: 0, sensor: .optical)
        let tooMany = HeartRateProfile(firstBpm: 150, seconds: [979] + Array(repeating: 0, count: 45) + [21], gapSeconds: 0, sensor: .optical)
        #expect(spikes.firstBpm + spikes.seconds.count - 1 == 196)
        let tolerated = load(spikes)
        let rejected = load(tooMany)
        #expect(tolerated != nil)
        #expect(rejected == nil)
        // Exactly maximum + 5 is not an artifact.
        let edge = load(HeartRateProfile(firstBpm: 150, seconds: [500] + Array(repeating: 0, count: 44) + [500], gapSeconds: 0, sensor: .optical))
        #expect(edge != nil)
        // At least a minute of heart rate and a 40-beat reserve.
        let short = load(LoadScenario.steady(150, seconds: 59))
        let minute = load(LoadScenario.steady(150, seconds: 60))
        #expect(short == nil)
        #expect(minute != nil)
        let narrow = load(LoadScenario.steady(150, seconds: 600), resting: 150.1, maximum: 190)
        let wide = load(LoadScenario.steady(150, seconds: 600), resting: 150, maximum: 190)
        #expect(narrow == nil)
        #expect(wide != nil)
        // Unknown resting or maximum heart rate gives no load rather than a wrong one.
        let nanResting = load(LoadScenario.steady(150, seconds: 600), resting: .nan)
        let nanMaximum = load(LoadScenario.steady(150, seconds: 600), maximum: .nan)
        #expect(nanResting == nil)
        #expect(nanMaximum == nil)
    }

    // MARK: Building the profile

    /// Random optical and strap recordings over random active intervals: every active second is either
    /// covered or a gap, bins stay within the samples' range and the order of the samples does not matter.
    @Test func profileAccountsForEveryActiveSecond() throws {
        var r = LoadScenarioRandom(404)
        for _ in 0..<150 {
            var samples: [HeartRateSample] = []
            var t = Double(r.int(0...20))
            let step = r.chance(0.5) ? 1.0 : 5.0
            let count = r.int(1...400)
            for _ in 0..<count {
                samples.append(HeartRateSample(time: t, bpm: Double(r.int(60...200))))
                t += r.chance(0.05) ? Double(r.int(11...90)) : step
            }
            var intervals: [ActiveInterval] = []
            var start = Double(r.int(0...30))
            for period in 0..<r.int(1...3) {
                let end = start + Double(r.int(30...1200))
                intervals.append(ActiveInterval(period: period, start: start, end: end))
                start = end + Double(r.int(0...300))
            }
            let total = intervals.reduce(0) { $0 + Int($1.end - $1.start) }
            guard let profile = HeartRateProfile.build(samples: samples, intervals: intervals) else {
                // No heart rate at all in the active time: every sample lies outside the intervals.
                let near = samples.contains { s in intervals.contains { s.time >= $0.start - 5 && s.time <= $0.end + 5 } }
                #expect(!near)
                continue
            }
            #expect(profile.coveredSeconds + profile.gapSeconds == total)
            #expect(profile.seconds.allSatisfy { $0 >= 0 })
            let low = samples.map(\.bpm).min() ?? 0, high = samples.map(\.bpm).max() ?? 0
            #expect(Double(profile.firstBpm) >= low.rounded())
            #expect(Double(profile.firstBpm + profile.seconds.count - 1) <= high.rounded())
            var shuffled = samples
            for i in shuffled.indices.reversed() { shuffled.swapAt(i, r.int(0...i)) }
            let again = HeartRateProfile.build(samples: shuffled, intervals: intervals.reversed())
            #expect(again == profile)
            if count >= 50 { #expect(profile.sensor == (step == 1 ? .strap : .optical)) }
        }
    }

    @Test func implausibleSamplesAreIgnored() throws {
        let interval = [ActiveInterval(period: 0, start: 0, end: 600)]
        let clean = (0..<600).map { HeartRateSample(time: Double($0), bpm: 140) }
        let noise = [Double.nan, .infinity, -.infinity, 0, -5, 24.9, 250.1, 400].enumerated().map {
            HeartRateSample(time: Double($0.offset) * 70 + 0.5, bpm: $0.element)
        }
        let profile = HeartRateProfile.build(samples: clean + noise, intervals: interval)
        #expect(profile == HeartRateProfile.build(samples: clean, intervals: interval))
        let onlyNoise = HeartRateProfile.build(samples: noise, intervals: interval)
        #expect(onlyNoise == nil)
        let empty = HeartRateProfile.build(samples: [], intervals: interval)
        #expect(empty == nil)
        // One sample stands for 5 s on each side; the rest of the hour is a gap, so no heart-rate load.
        let one = try #require(HeartRateProfile.build(samples: [HeartRateSample(time: 1800, bpm: 150)],
                                                      intervals: [ActiveInterval(period: 0, start: 0, end: 3600)]))
        #expect(one.coveredSeconds == 10)
        #expect(one.gapSeconds == 3590)
        let oneLoad = BanisterTRIMP.load(one, restingHeartRate: 60, maxHeartRate: 190)
        #expect(oneLoad == nil)
    }

    // MARK: Session load (LOAD.md 3.1 a)

    /// Rated beats heart rate beats duration, for random sessions; the load is never negative.
    @Test func headlineLoadFollowsTheSourceOrder() {
        var r = LoadScenarioRandom(505)
        let calibration = LoadCalibration(restingHeartRate: 60, restingIsDefault: false, maxHeartRate: 190,
                                          ratio: 2.7, ratioSessions: 5, loadPerMinute: [.training: 5.5, .match: 7.5])
        for _ in 0..<400 {
            let kind: SessionKind = r.chance(0.3) ? .match : .training
            let minutes = r.chance(0.05) ? 0 : r.double(1...180)
            let effort: Int? = r.chance(0.5) ? r.int(1...10) : nil
            let profile: HeartRateProfile? = switch r.int(0...2) {
            case 0: nil
            case 1: LoadScenario.steady(r.int(90...185), seconds: max(60, Int(minutes * 60)))
            default: LoadScenario.steady(150, seconds: 600, gap: 600)
            }
            let session = LoadScenario.summary(start: LoadScenario.now, kind: kind, effort: effort, minutes: minutes, profile: profile)
            let load = calibration.load(session)
            #expect(load.load >= 0 && load.load.isFinite)
            #expect(load.isEstimated == (load.source != .rated))
            #expect(abs(load.activeMinutes - minutes) < 1e-9)
            #expect(abs(load.end.timeIntervalSince(load.start) - minutes * 60) < 1e-6)
            let heartRate = calibration.heartRate(session)
            if let effort, minutes > 0 {
                #expect(load.source == .rated)
                #expect(abs(load.load - Double(effort) * minutes) < 1e-9)
            } else if let heartRate {
                #expect(load.source == .heartRate)
                #expect(abs(load.load - heartRate.trimp * 2.7) < 1e-9)
            } else {
                #expect(load.source == .duration)
                #expect(abs(load.load - (kind == .match ? 7.5 : 5.5) * minutes) < 1e-9)
            }
        }
    }

    /// A rated session's load rises with effort and minutes; an estimate rises with minutes.
    @Test func loadRisesWithEffortAndMinutes() {
        let calibration = LoadCalibration()
        var previousByEffort: [Int: Double] = [:]
        for minutes in stride(from: 0.0, through: 200, by: 5) {
            var previous = -1.0
            for effort in 1...10 {
                let load = calibration.load(LoadScenario.summary(start: LoadScenario.now, effort: effort, minutes: minutes)).load
                #expect(load >= previous)
                #expect(load >= (previousByEffort[effort] ?? 0))
                previous = load
                previousByEffort[effort] = load
            }
            let estimate = calibration.load(LoadScenario.summary(start: LoadScenario.now, effort: nil, minutes: minutes))
            #expect(estimate.load == 6 * minutes)
        }
    }

    // MARK: Mechanical channel (LOAD.md 3.1 c)

    @Test func mechanicalLoadSweep() {
        var r = LoadScenarioRandom(606)
        for _ in 0..<300 {
            var calibration = LoadCalibration()
            calibration.match.highSpeedMeters = r.double(100...900)
            let accelerationsReference: Double? = r.chance(0.5) ? r.double(10...80) : nil
            calibration.match.accelerations = accelerationsReference
            let meters = r.chance(0.2) ? 0 : r.double(100...12_000)
            let highSpeed = r.double(0...2000)
            let accelerations: Int? = r.chance(0.7) ? r.int(0...120) : nil
            let session = LoadScenario.summary(start: LoadScenario.now, meters: meters, highSpeed: highSpeed, accelerations: accelerations)
            let load = calibration.load(session)
            guard meters > 0 else {
                #expect(load.mechanical == nil)
                #expect(load.highSpeedShare == nil)
                continue
            }
            let share = highSpeed / calibration.match.highSpeedMeters
            #expect(abs((load.highSpeedShare ?? -1) - share) < 1e-9)
            let mechanical = load.mechanical ?? -1
            #expect(mechanical >= 0 && mechanical.isFinite)
            if let reference = accelerationsReference, let accelerations {
                #expect(abs(mechanical - (0.6 * share + 0.4 * Double(accelerations) / reference)) < 1e-9)
            } else {
                #expect(abs(mechanical - share) < 1e-9)
            }
            // More high-speed running never lowers the mechanical load.
            let faster = calibration.load(LoadScenario.summary(start: LoadScenario.now, meters: meters, highSpeed: highSpeed + 50,
                                                               accelerations: accelerations))
            #expect((faster.mechanical ?? 0) > mechanical)
            // Goalkeepers: the channel is off.
            calibration.mechanicalEnabled = false
            #expect(calibration.load(session).mechanical == nil)
        }
    }

    /// The typical match is the median of the last ≤ 8 own matches of 60 minutes or more, once there are 3;
    /// later or shorter matches never count.
    @Test func matchReferenceSweep() {
        var r = LoadScenarioRandom(707)
        for _ in 0..<150 {
            var sessions: [SessionSummary] = []
            for i in 0..<r.int(0...14) {
                let start = LoadScenario.now.addingTimeInterval(-Double(i * 7 + r.int(0...6)) * 86_400 - 3600)
                let minutes = r.chance(0.25) ? r.double(10...59) : r.double(60...95)
                let effort: Int? = r.chance(0.8) ? r.int(4...10) : nil
                sessions.append(LoadScenario.summary(start: start, kind: .match, effort: effort, minutes: minutes,
                                                     meters: 9000, highSpeed: r.double(100...900)))
            }
            // A future match and a long training must not move the reference.
            sessions.append(LoadScenario.summary(start: LoadScenario.now.addingTimeInterval(86_400), kind: .match, effort: 10, minutes: 90,
                                                 meters: 9000, highSpeed: 5000))
            sessions.append(LoadScenario.summary(start: LoadScenario.now.addingTimeInterval(-86_400), effort: 10, minutes: 120,
                                                 meters: 9000, highSpeed: 5000))
            let reference = MatchReference.learn(sessions, now: LoadScenario.now)
            let qualifying = sessions.filter { $0.kind == .match && $0.startDate <= LoadScenario.now && $0.activeSeconds >= 3600 }
                .sorted { $0.startDate > $1.startDate }
            let rated = Array(qualifying.compactMap(\.load).prefix(8))
            if rated.count >= 3 {
                #expect(reference.load == Stats.median(rated))
                #expect(reference.loadMatches == rated.count)
            } else {
                #expect(reference.load == MatchReference.defaultLoad)
                #expect(reference.loadMatches == 0)
            }
            let fast = Array(qualifying.prefix(8)).map(\.highSpeedMeters)
            let expected = fast.count >= 3 ? Stats.median(fast) ?? 0 : MatchReference.defaultHighSpeedMeters
            #expect(reference.highSpeedMeters == expected)
            #expect(reference.highSpeedMeters > 0)
        }
    }

    // MARK: Intensity class (LOAD.md 3.6)

    func heartRate(hard: Double, perMinute: Double) -> HeartRateLoad {
        HeartRateLoad(trimp: perMinute * 60, minutes: 60, easyMinutes: 0, moderateMinutes: 60 - hard, hardMinutes: hard,
                      hardShare: 0, sensor: .strap)
    }

    /// Every combination of effort, heart rate, kind and duration: a rating of 7+ is always hard, a rating
    /// is never made easier by the wrist, a higher rating never gives an easier class, and only sessions
    /// up to 120 minutes are easy.
    @Test func intensityClassSweep() {
        let efforts: [Int?] = [nil] + Array(0...10)
        let heartRates: [HeartRateLoad?] = [nil] + [0, 5, 14.9, 15, 30].flatMap { hard in
            [0.5, 0.84, 0.85, 1.2, 1.69, 1.7, 2.5].map { heartRate(hard: hard, perMinute: $0) }
        }
        let durations = [0.5, 10, 30, 44.9, 45, 60, 90, 120, 120.1, 180]
        for kind in SessionKind.allCases {
            for minutes in durations {
                for heartRate in heartRates {
                    var previous = -1
                    for effort in efforts {
                        let c = LoadCalibration.intensity(effort: effort, heartRate: heartRate, kind: kind, minutes: minutes)
                        let rank = LoadScenario.rank(c)
                        if let effort {
                            if effort >= 7 { #expect(c == .hard) }
                            #expect(rank >= previous, "effort \(effort) easier than \(effort - 1)")
                            previous = rank
                            let withoutHeartRate = LoadCalibration.intensity(effort: effort, heartRate: nil, kind: kind, minutes: minutes)
                            #expect(rank >= LoadScenario.rank(withoutHeartRate))
                        }
                        if let heartRate, heartRate.hardMinutes >= 15 || heartRate.trimpPerMinute >= 1.7 { #expect(c == .hard) }
                        if c == .easy { #expect(minutes <= LoadCalibration.longEasyMinutes) }
                        if effort == nil && heartRate == nil {
                            #expect(c == (kind == .match && minutes >= HardDays.matchMinutes ? .hard : .moderate))
                        }
                    }
                }
            }
        }
    }

    /// Unrated sessions with heart rate: more hard minutes or a higher TRIMP per minute never give an easier class.
    @Test func unratedIntensityRisesWithHeartRate() {
        for kind in SessionKind.allCases {
            for minutes in [30.0, 90, 150] {
                var previousByHard: [Double: Int] = [:]
                for perMinute in stride(from: 0.0, through: 3, by: 0.05) {
                    var previous = -1
                    for hard in stride(from: 0.0, through: 40, by: 1) {
                        let rank = LoadScenario.rank(LoadCalibration.intensity(effort: nil, heartRate: heartRate(hard: hard, perMinute: perMinute),
                                                                              kind: kind, minutes: minutes))
                        #expect(rank >= previous)
                        #expect(rank >= (previousByHard[hard] ?? -1))
                        previous = rank
                        previousByHard[hard] = rank
                    }
                }
            }
        }
    }

    // MARK: What the session detail says

    /// The quoted estimate, hard minutes and share are the computed values after the same rounding, in all
    /// six languages; "no hard minutes" only when they round to zero.
    @Test func sessionLinesQuoteTheComputedNumbers() {
        var r = LoadScenarioRandom(808)
        for _ in 0..<120 {
            var calibration = LoadCalibration(restingHeartRate: 60, restingIsDefault: r.chance(0.5), maxHeartRate: 190)
            calibration.match.highSpeedMatches = r.chance(0.5) ? 3 : 0
            let minutes = r.double(10...100)
            let easy = r.int(60...Int(minutes * 30))
            let hardSeconds = r.chance(0.3) ? r.int(0...40) : r.int(0...Int(minutes * 30))
            let profile = HeartRateProfile(firstBpm: 120, seconds: [easy] + Array(repeating: 0, count: 50) + [hardSeconds],
                                           gapSeconds: 0, sensor: r.chance(0.5) ? .optical : .strap)
            let session = LoadScenario.summary(start: LoadScenario.now, effort: r.chance(0.3) ? r.int(1...10) : nil, minutes: minutes,
                                               meters: r.chance(0.5) ? 5000 : 0, highSpeed: r.double(0...800), profile: profile)
            let load = calibration.load(session)
            let lines = load.lines(calibration: calibration, language: .en)
            switch load.source {
            case .rated, .estimatedEffort:
                #expect(lines.first == "Load \(Int(load.load.rounded())): effort \(load.effort ?? -1) × \(Int(minutes.rounded())) min.")
            case .heartRate, .duration:
                let rounded = Int((load.load / 10).rounded()) * 10
                #expect(LoadScenario.numbers(lines.first ?? "").first == "\(rounded)")
            }
            if let heartRate = load.heartRate {
                let hard = Int(heartRate.hardMinutes.rounded())
                let share = Int((heartRate.hardShare * 100).rounded())
                let line = hard > 0 ? "\(hard) hard minutes made up \(share) % of the heart-rate load." : "No hard minutes by heart rate."
                #expect(lines.contains(line))
                #expect(share >= 0 && share <= 100)
                #expect(lines.contains("Heart-rate load from the wrist sensor is approximate: the sensor is less exact at high intensity.") == (heartRate.sensor == .optical))
                #expect(lines.contains { $0.hasPrefix("Resting heart rate is taken as 60") } == calibration.restingIsDefault)
            }
            if let share = load.highSpeedShare {
                let text = Format.number(share, digits: 1, language: .en)
                #expect(lines.contains { $0.contains(text) })
                #expect(lines.contains { $0.contains("amateur match") } == (calibration.match.highSpeedMatches < 3))
            }
            LoadScenario.sameNumbers({ load.lines(calibration: calibration, language: $0).joined(separator: " | ") }, "session lines")
        }
    }
}
