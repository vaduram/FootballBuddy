@testable import AppCore
import Foundation
import Testing

/// What the session screens, records and achievements say must quote the numbers they are built
/// from, after the same rounding, in all six languages.
struct SessionTextScenarioTests {
    typealias Sim = SessionSim

    static let prague: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Europe/Prague")!
        calendar.firstWeekday = 2
        calendar.minimumDaysInFirstWeek = 4
        return calendar
    }()

    static func date(_ y: Int, _ m: Int, _ d: Int, _ h: Int = 18, _ min: Int = 0) -> Date {
        prague.date(from: DateComponents(year: y, month: m, day: d, hour: h, minute: min))!
    }

    /// A summary with the session values the texts read.
    static func session(_ start: Date, kind: SessionKind = .training, top: Double = 0, sprint: Double = 0,
                        sprints: Int = 0, meters: Double = 6000) -> SessionSummary {
        let record = SessionRecord(kind: kind, startDate: start)
        var s = SessionSummary(record: record, analysis: SessionAnalysis(record: record, settings: AppSettings(),
                                                                         context: AnalysisContext(currentYear: 2026)))
        s.activeSeconds = 5400
        s.meters = meters
        s.topSpeed = top
        s.sustainedTopSpeed = top
        s.longestSprintMeters = sprint
        s.sprints = sprints
        return s
    }

    // MARK: Pitch zones

    /// The sentence names the third with the biggest share and quotes that share rounded; it says
    /// left or right only when the channels differ by 8 points or more.
    @Test func zoneSentenceQuotesTheBusiestThird() throws {
        var random = Sim.Random(seed: 11)
        let words: [PitchZoneTotals.Third: String] = [.defensive: "defensive", .middle: "middle", .attacking: "attacking"]
        for _ in 0..<80 {
            var totals = PitchZoneTotals()
            totals.seconds = (0..<9).map { _ in random.chance(0.25) ? 0 : random.uniform(0...400) }
            totals.meters = (0..<9).map { _ in random.chance(0.25) ? 0 : random.uniform(0...900) }
            for metric in [PitchZoneTotals.Metric.time, .distance] {
                let shares = PitchZoneTotals.Third.allCases.map { totals.share(third: $0, metric) }
                guard totals.total(metric) > 0 else {
                    #expect(PitchZones.sentence(totals, metric) == nil)
                    continue
                }
                let busiest = PitchZoneTotals.Third.allCases[shares.firstIndex(of: shares.max()!)!]
                let percent = Int((shares.max()! * 100).rounded())
                #expect(percent >= 33 && percent <= 100)
                let lean = totals.share(channel: .left, metric) - totals.share(channel: .right, metric)
                for language in AppLanguage.allCases {
                    let sentence = try #require(PitchZones.sentence(totals, metric, strings: L10n.motivation(language)))
                    #expect(sentence.contains("\(percent) %"), "\(language): \(sentence)")
                }
                let english = try #require(PitchZones.sentence(totals, metric, strings: L10n.motivation(.en)))
                #expect(english.contains(words[busiest]!), "\(english) for \(shares)")
                #expect(english.contains("left") == (lean >= PitchZones.sideMargin), "\(english)")
                #expect(english.contains("right") == (-lean >= PitchZones.sideMargin), "\(english)")
                #expect(english.contains("evenly") == (abs(lean) < PitchZones.sideMargin), "\(english)")
            }
        }
    }

    // MARK: Match context

    /// "You ran 104 m/min. Amateur midfielders in one study ran 92–120 m/min." quotes metres per
    /// minute played, rounded, and shows nothing for appearances under 60 minutes, goalkeepers or no position.
    @Test func matchContextQuotesMetresPerMinutePlayed() {
        let published: [PlayingPosition: String] = [.defender: "91–111 m/min", .midfielder: "92–120 m/min", .forward: "102–120 m/min"]
        var random = Sim.Random(seed: 12)
        var shown = 0
        for _ in 0..<150 {
            let meters = random.chance(0.1) ? 0 : random.uniform(0...14_000)
            let seconds = random.uniform(0...7200)
            let position = random.chance(0.15) ? nil : PlayingPosition.allCases[random.int(0...3)]
            let shows = seconds >= 60 * 60 && meters > 0 && position.flatMap { published[$0] } != nil
            for language in AppLanguage.allCases {
                let line = LiteratureBenchmarks.matchContext(position: position, meters: meters, activeSeconds: seconds, language: language)
                #expect((line != nil) == shows, "\(language) \(meters) m in \(seconds) s as \(String(describing: position))")
                guard let line, let position, let range = published[position] else { continue }
                shown += 1
                #expect(line.contains("\(Int((meters / (seconds / 60)).rounded())) m/min"), "\(language): \(line)")
                #expect(line.contains(range), "\(language): \(line)")
            }
        }
        #expect(shown > 100)
    }

    /// Three players with hand-worked numbers: 9 900 m in 90 min is 110 m/min, and so on.
    @Test func matchContextForKnownPlayers() throws {
        let midfielder = try #require(LiteratureBenchmarks.matchContext(position: .midfielder, meters: 9900, activeSeconds: 90 * 60, language: .en))
        #expect(midfielder.contains("110 m/min") && midfielder.contains("92–120 m/min"), "\(midfielder)")
        let defender = try #require(LiteratureBenchmarks.matchContext(position: .defender, meters: 6000, activeSeconds: 60 * 60, language: .en))
        #expect(defender.contains("100 m/min") && defender.contains("91–111 m/min"), "\(defender)")
        let forward = try #require(LiteratureBenchmarks.matchContext(position: .forward, meters: 6060, activeSeconds: 60 * 60, language: .en))
        #expect(forward.contains("101 m/min") && forward.contains("102–120 m/min"), "\(forward)")
        #expect(LiteratureBenchmarks.matchContext(position: .midfielder, meters: 6000, activeSeconds: 59 * 60 + 59, language: .en) == nil)
        #expect(LiteratureBenchmarks.matchContext(position: .goalkeeper, meters: 5000, activeSeconds: 90 * 60, language: .en) == nil)
        #expect(LiteratureBenchmarks.matchContext(position: nil, meters: 9900, activeSeconds: 90 * 60, language: .en) == nil)
    }

    /// The season line pools matches of 60+ minutes (decision C16): total metres over total minutes. Which sessions count is set when
    /// the session is built, not recomputed from its numbers.
    @Test func seasonContextPoolsOnlyRealAppearances() throws {
        var random = Sim.Random(seed: 13)
        var withLine = 0
        for _ in 0..<40 {
            var counted: [SessionSummary] = []
            let matches = (0..<random.int(1...8)).map { i -> SessionSummary in
                let isMatch = random.chance(0.8), isShort = random.chance(0.3)
                var s = Self.session(Self.date(2026, 9, 1 + i), kind: isMatch ? .match : .training, meters: random.uniform(1000...12_000))
                s.activeSeconds = (isShort ? random.uniform(10...59) : random.uniform(60...95)) * 60
                if isMatch && !isShort { counted.append(s) }
                return s
            }
            let line = LiteratureBenchmarks.seasonContext(position: .defender, matches: matches, language: .cs)
            #expect((line != nil) == !counted.isEmpty)
            guard let line else { continue }
            withLine += 1
            let pace = counted.reduce(0) { $0 + $1.meters } / (counted.reduce(0) { $0 + $1.activeSeconds } / 60)
            #expect(line.contains("\(Int(pace.rounded())) m/min"), "\(line)")
            #expect(line.contains("\(counted.count) "), "\(line)")
        }
        #expect(withLine > 10)
    }

    @Test func seasonContextForKnownMatches() throws {
        func match(_ day: Int, kind: SessionKind, meters: Double, minutes: Double) -> SessionSummary {
            var s = Self.session(Self.date(2026, 9, day), kind: kind, meters: meters)
            s.activeSeconds = minutes * 60
            return s
        }
        let matches = [match(1, kind: .match, meters: 9900, minutes: 90), match(8, kind: .match, meters: 10_800, minutes: 90),
                       match(15, kind: .match, meters: 3000, minutes: 20), match(16, kind: .training, meters: 8000, minutes: 60)]
        let line = try #require(LiteratureBenchmarks.seasonContext(position: .defender, matches: matches, language: .en))
        #expect(line.contains("115 m/min") && line.contains("91–111 m/min") && line.contains("2 "), "\(line)")
    }

    // MARK: Zone thresholds

    /// Any MSS and MAS, sensible or not: valid zones, a sprint entry above the fast-running entry, the
    /// session line quoting both as the zones use them, and nothing personal from NaN or infinity.
    @Test func thresholdsLineQuotesTheZonesInUse() {
        var random = Sim.Random(seed: 14)
        let odd: [Double?] = [nil, .nan, .infinity, -.infinity, -5, 0, 0.001, 1e9]
        for i in 0..<200 {
            let mss = i < 64 ? odd[i % 8] : random.uniform(15...38)
            let mas = i < 64 ? odd[i / 8] : (random.chance(0.3) ? nil : random.uniform(8...22))
            let thresholds = SpeedThresholds.personal(mssKmh: mss, masKmh: mas)
            let zones = ZoneScale.speed(thresholds)
            #expect(thresholds.sprintKmh > thresholds.highSpeedKmh)
            #expect(thresholds.sprintKmh.isFinite && thresholds.highSpeedKmh.isFinite)
            if !(mss?.isFinite ?? false) { #expect(thresholds.sprintSource == .standard) }
            if !(mas?.isFinite ?? false) { #expect(thresholds.highSpeedSource == .standard) }
            // The zone edges the bars use are the entries the line quotes (the sprint zone keeps 0.1 km/h above
            // fast running when MSS is barely above MAS).
            let hsrEdge = zones.bands.first { $0.id == "hsr" }?.lowerBound ?? -1
            let sprintEdge = zones.bands.first { $0.id == "sprint" }?.lowerBound ?? -1
            #expect(hsrEdge == thresholds.highSpeedKmh)
            #expect(abs(sprintEdge - thresholds.sprintKmh) <= 0.1 + 1e-9)
            for language in AppLanguage.allCases {
                let line = L10n.metrics(language).thresholdsLine(thresholds, language: language)
                for value in [thresholds.highSpeedKmh, thresholds.sprintKmh] {
                    #expect(line.contains(Format.number(value, digits: 1, language: language) + " km/h"), "\(language): \(line)")
                }
            }
        }
    }

    // MARK: Records and achievements

    /// The rules state the margins the code uses, in every language.
    @Test func personalBestRulesStateTheirMargins() {
        let kmh = Int((Achievements.topSpeedMargin * 3.6).rounded())
        for language in AppLanguage.allCases {
            let strings = L10n.motivation(language)
            #expect(strings.rule(.topSpeed).contains("\(kmh) km/h"), "\(language)")
            #expect(strings.rule(.longestSprint).contains("\(Int(Achievements.sprintMargin)) m"), "\(language)")
            for kind in [AchievementKind.topSpeed, .longestSprint] {
                #expect(strings.rule(kind).contains("\(Achievements.personalBestHistory)"), "\(language) \(kind)")
            }
        }
    }

    /// Random careers: a top speed record is the latest session that beat every earlier one by the margin
    /// after 5 sessions; the status quotes the best as the session screen rounds it; the week's highlight
    /// appears only in the week of a record.
    @Test func personalBestsAndHighlightsFollowTheData() throws {
        var random = Sim.Random(seed: 15)
        for career in 0..<40 {
            let count = random.int(1...14)
            var sessions: [SessionSummary] = []
            var top = random.uniform(6...7.5)
            for i in 0..<count {
                top += random.chance(0.3) ? random.uniform(0...0.6) : -random.uniform(0...0.4)
                sessions.append(Self.session(Self.date(2026, 3, 2 + 3 * i, 19), top: random.chance(0.1) ? 0 : top,
                                             sprint: random.uniform(10...60)))
            }
            let today = Self.date(2026, 3, 2 + 3 * count, 12)
            let week = WeeklyReview.reviewedWeek(now: today, calendar: Self.prague)
            // Brute force: the rule as the achievement text states it, over what the review can see.
            func personalBest(_ list: [SessionSummary]) -> (best: Double?, counted: Int, record: Date?) {
                var best: Double?, counted = 0, record: Date?
                for s in list where s.robustTopSpeed > 0 {
                    if let b = best, counted >= Achievements.personalBestHistory, s.robustTopSpeed >= b + Achievements.topSpeedMargin {
                        record = s.startDate
                    }
                    best = max(best ?? 0, s.robustTopSpeed)
                    counted += 1
                }
                return (best, counted, record)
            }
            let (best, counted, record) = personalBest(sessions)
            let reviewed = personalBest(sessions.filter { $0.startDate < week.end })
            var generator = SeededGenerator(seed: UInt64(career) + 1)
            let report = Achievements.evaluate(AchievementInput(today: today, sessions: sessions.shuffled(using: &generator)), calendar: Self.prague)
            let achievement = try #require(report.achievement(.topSpeed))
            #expect(achievement.earnedOn == record, "career \(career), shuffle seed \(career + 1)")
            #expect(achievement.best == best, "career \(career), shuffle seed \(career + 1)")
            for language in AppLanguage.allCases {
                let status = achievement.status(L10n.motivation(language), language: language)
                if let best, counted >= Achievements.personalBestHistory {
                    #expect((status ?? "").contains(Format.speedKmh(best, language: language)), "\(language): \(String(describing: status))")
                } else {
                    #expect(!(status ?? "").contains("km/h"), "\(language): \(String(describing: status))")
                }
            }

            let review = WeeklyReview.build(WeeklyReviewInput(now: today, sessions: sessions), calendar: Self.prague, language: .en)
            #expect(review.week == week)
            let highlight = review.highlights.first { if case .topSpeed = $0 { true } else { false } }
            let recordInWeek = reviewed.record.map { $0 >= week.start } ?? false
            #expect((highlight != nil) == recordInWeek, "career \(career)")
            if let highlight, let best = reviewed.best {
                #expect(highlight == .topSpeed(best))
                #expect(highlight.text(in: .de).contains(Format.speedKmh(best, language: .de)))
            }
        }
    }

    /// Records name the session with the best value, in the units and rounding the record row shows.
    @Test func recordsPointAtTheBestSession() throws {
        var random = Sim.Random(seed: 16)
        for _ in 0..<40 {
            let sessions = (0..<random.int(1...12)).map { i in
                Self.session(Self.date(2026, 4, 1 + i), top: random.chance(0.2) ? 0 : random.uniform(5...9),
                             sprint: random.chance(0.2) ? 0 : random.uniform(10...70), sprints: random.int(0...15),
                             meters: random.uniform(2000...12_000))
            }
            let records = Trends.records(sessions, calendar: Self.prague)
            func check(_ id: String, _ value: (SessionSummary) -> Double) throws {
                let best = sessions.map(value).max() ?? 0
                let row = records.first { $0.id == id }
                guard best > 0 else {
                    #expect(row == nil, "\(id)")
                    return
                }
                let found = try #require(row, "\(id)")
                #expect(isClose(found.value, best, tolerance: 1e-9), "\(id)")
                let named = try #require(sessions.first { $0.id == found.sessionID })
                #expect(value(named) == best, "\(id)")
            }
            try check("topSpeed") { $0.robustTopSpeed * 3.6 }
            try check("longestSprint") { $0.longestSprintMeters }
            try check("sprints") { Double($0.sprints) }
            try check("distance") { $0.meters / 1000 }
        }
    }

    /// A weekly session late on Sunday evening, through both daylight saving changes in Prague: the
    /// active-weeks streak keeps counting and every session lands in its own week.
    @Test func streaksAndWeeksSurviveDaylightSavingInPrague() throws {
        for (month, day) in [(3, 1), (10, 4)] {
            let first = Self.date(2026, month, day, 23, 30)
            let sessions = (0..<8).map { week in
                Self.session(Self.prague.date(byAdding: .day, value: 7 * week, to: first)!, top: 7)
            }
            let today = Self.prague.date(byAdding: .day, value: 1, to: sessions.last!.startDate)!
            let report = Achievements.evaluate(AchievementInput(today: today, sessions: sessions), calendar: Self.prague)
            let streak = try #require(report.achievement(.activeWeeks4))
            #expect(streak.currentStreak == 8, "\(month)/\(day)")
            let weeks = Set(sessions.map { Self.prague.dateInterval(of: .weekOfYear, for: $0.startDate)!.start })
            #expect(weeks.count == 8)
            let totals = Trends.weekly(sessions, weeks: 8, now: sessions.last!.startDate, calendar: Self.prague) { $0.meters }
            #expect(totals.map(\.total) == Array(repeating: 6000, count: 8), "\(month)/\(day)")
        }
    }
}
