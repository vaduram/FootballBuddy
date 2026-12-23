@testable import AppCore
import Foundation
import Testing

struct FormatAuditTests {
    @Test func durationRoundsAndNeverGoesNegative() {
        let values = [0, 59.4, 59.5, 3599.6, 3600, 3661, -5].map(Format.duration)
        #expect(values == ["0:00", "0:59", "1:00", "1:00:00", "1:00:00", "1:01:01", "0:00"])
    }

    @Test func heartRateIsAWholeNumber() {
        #expect(Format.bpm(151.5) == "152 bpm")
        #expect(Format.bpm(0) == "0 bpm")
    }

    @Test func everyLanguageButEnglishWritesADecimalComma() {
        for language in AppLanguage.allCases {
            #expect(Format.number(1.75, digits: 1, language: language) == (language == .en ? "1.8" : "1,8"))
            #expect(Format.kilometers(12_345, language: language).hasSuffix(" km"))
        }
    }
}

struct SettingsAuditTests {
    @Test func maxHeartRateFallsBackStepByStep() {
        var settings = AppSettings()
        settings.birthYear = 1996
        settings.maxHeartRateSource = .custom(0)
        let customZero = settings.maxHeartRate(currentYear: 2026, measured: 201)
        settings.maxHeartRateSource = .custom(185)
        let custom = settings.maxHeartRate(currentYear: 2026, measured: 201)
        settings.maxHeartRateSource = .measured
        let measured = settings.maxHeartRate(currentYear: 2026, measured: 201)
        let notMeasuredYet = settings.maxHeartRate(currentYear: 2026, measured: nil)
        settings.birthYear = nil
        let noAge = settings.maxHeartRate(currentYear: 2026, measured: nil)
        settings.birthYear = 2030
        let futureBirth = settings.maxHeartRate(currentYear: 2026, measured: 0)

        #expect(customZero == 187)
        #expect(custom == 185)
        #expect(measured == 201)
        #expect(notMeasuredYet == 187)
        #expect(noAge == AppSettings.fallbackMaxHeartRate)
        #expect(futureBirth == AppSettings.fallbackMaxHeartRate)
    }

    @Test func personalSpeedZonesNeedATopSpeed() {
        var settings = AppSettings()
        settings.speedZoneMode = .personal
        let none = settings.speedZones(personalTopSpeedKmh: nil)
        let zero = settings.speedZones(personalTopSpeedKmh: 0)
        let personal = settings.speedZones(personalTopSpeedKmh: 30)
        #expect(none == .footballSpeedKmh)
        #expect(zero == .footballSpeedKmh)
        // Without a 30-15 IFT only the sprint entry is personal: 80 % of 30 km/h.
        #expect(personal.bands.map { ($0.lowerBound * 10).rounded() / 10 } == [0, 7.2, 14.4, 19.8, 24])
        #expect(isClose(settings.sprintRule(personalTopSpeedKmh: 30).thresholdKmh, 24))
    }

    @Test func zonesStayValidForEveryMaxHeartRateTheSettingsCanGive() {
        var settings = AppSettings()
        for year in [1900, 1950, 2010, 2026, 2100] {
            settings.birthYear = year
            let max = settings.maxHeartRate(currentYear: 2026, measured: nil)
            #expect(max > 0, "\(year)")
            _ = ZoneScale.heartRate(maxHeartRate: max)
        }
    }

    @Test func settingsFromAnOlderVersionLoad() throws {
        let old = Data(#"{"onboardingDone":true,"birthYear":1990,"trainingDays":[3,5],"extraActivities":["gymStrength","unknownSport"]}"#.utf8)
        let settings = try JSONDecoder().decode(AppSettings.self, from: old)
        #expect(settings.onboardingDone)
        #expect(settings.defaultHalfMinutes == 45)
        #expect(settings.schedule.weekdays == [3, 5])
        #expect(settings.extraActivities == [.gymStrength])
        #expect(settings.sleepSource == .automatic)
    }

    @Test func settingsSurviveARoundTrip() throws {
        var settings = AppSettings()
        settings.maxHeartRateSource = .custom(193)
        settings.teamSessions = [TeamSession(weekday: 3, startMinutes: 1080)]
        settings.sleepSource = .source("com.ouraring.oura")
        settings.fixtureSource = .manual
        let back = try JSONDecoder().decode(AppSettings.self, from: JSONEncoder().encode(settings))
        #expect(back == settings)
    }
}

struct WatchSettingsAuditTests {
    @Test func applicationContextRoundTrip() throws {
        var app = AppSettings()
        app.defaultHalfMinutes = 35
        app.collectKickData = true
        app.teamSessions = [TeamSession(weekday: 2, startMinutes: 1110)]
        let match = WatchMatch(kickoff: Date(timeIntervalSince1970: 1_796_000_000), label: "vs FK Dubina")
        var settings = WatchSettings(settings: app, maxHeartRate: 188, upcomingMatches: [match])
        settings.healthAsked = true

        let back = WatchSettings(context: try settings.context())

        #expect(back == settings)
        #expect(back?.healthAsked == true)
        #expect(back?.halfMinutes == 35)
        #expect(back?.teamSessions?.first?.startMinutes == 1110)
    }

    /// H16: with reserve zones the watch shows the zone the iPhone will show: 160 bpm at max 190 and rest 55 is zone 3 of the
    /// reserve, zone 4 of the maximum.
    @Test func theWatchShowsTheHeartRateZoneThePhoneShows() throws {
        var app = AppSettings()
        app.heartRateZoneMode = .reserve
        let sent = WatchSettings(settings: app, maxHeartRate: 190, analysis: AnalysisContext(currentYear: 2026, restingHeartRate: 55))
        let received = try #require(WatchSettings(context: try sent.context()))
        #expect(received == sent)
        #expect(received.heartRateZones == app.heartRateZones(maxHeartRate: 190, restingHeartRate: 55))
        let reserveZone = received.heartRateZones.bandIndex(for: 160), maximumZone = ZoneScale.heartRate(maxHeartRate: 190).bandIndex(for: 160)
        let three: Int? = 2, four: Int? = 3
        #expect(reserveZone == three)
        #expect(maximumZone == four)
    }

    /// An older phone, no resting heart rate yet, the maximum mode or a mode from a newer phone: shares of the maximum.
    @Test func otherwiseTheWatchKeepsZonesOfTheMaximum() throws {
        let maximum = ZoneScale.heartRate(maxHeartRate: 190)
        let older = try #require(WatchSettings(context: [WatchSettings.contextKey: Data(#"{"maxHeartRate":190,"halfMinutes":45}"#.utf8)]))
        #expect(older.heartRateZones == maximum)
        var app = AppSettings()
        app.heartRateZoneMode = .reserve
        #expect(WatchSettings(settings: app, maxHeartRate: 190, analysis: AnalysisContext(currentYear: 2026)).heartRateZones == maximum)
        app.heartRateZoneMode = .maximum
        #expect(WatchSettings(settings: app, maxHeartRate: 190, analysis: AnalysisContext(currentYear: 2026, restingHeartRate: 55))
            .heartRateZones == maximum)
        var json = try #require(try JSONSerialization.jsonObject(with: JSONEncoder().encode(older)) as? [String: Any])
        json["heartRateZoneMode"] = "lactate"
        json["restingHeartRate"] = 55
        let newer = try #require(WatchSettings(context: [WatchSettings.contextKey: try JSONSerialization.data(withJSONObject: json)]))
        let noMode: HeartRateZoneMode? = nil, rest: Double? = 55
        #expect(newer.heartRateZoneMode == noMode)
        #expect(newer.restingHeartRate == rest)
        #expect(newer.maxHeartRate == 190)
        #expect(newer.heartRateZones == maximum)
    }

    @Test func olderPhoneOrBrokenContextIsHandled() throws {
        let olderPhone = Data(#"{"maxHeartRate":190,"halfMinutes":45}"#.utf8)
        let decoded = WatchSettings(context: [WatchSettings.contextKey: olderPhone])
        #expect(decoded == WatchSettings(maxHeartRate: 190, halfMinutes: 45))
        #expect(WatchSettings(context: [:]) == nil)
        #expect(WatchSettings(context: [WatchSettings.contextKey: Data("{".utf8)]) == nil)
        #expect(WatchSettings(context: [WatchSettings.contextKey: "not data"]) == nil)
    }

    /// The watch app can be older than the phone's: a value it does not know (a new zone mode) or a field whose shape
    /// changed loses only that field, not the half length, the zones, the team's week and the matches with it.
    @Test func aValueFromANewerPhoneLosesOnlyThatField() throws {
        var app = AppSettings()
        app.defaultHalfMinutes = 35
        app.speedZoneMode = .personal
        app.sprintMinDuration = 3
        app.teamSessions = [TeamSession(weekday: 2, startMinutes: 1110)]
        let match = WatchMatch(kickoff: Date(timeIntervalSinceReferenceDate: 816_000_000), label: "vs FK Dubina")
        let sent = WatchSettings(settings: app, maxHeartRate: 188, upcomingMatches: [match])
        var json = try #require(try JSONSerialization.jsonObject(with: JSONEncoder().encode(sent)) as? [String: Any])
        json["speedZoneMode"] = "adaptive"
        json["pitches"] = "a newer shape"
        json["somethingNew"] = ["x": 1]
        let data = try JSONSerialization.data(withJSONObject: json)

        let decoded = try #require(WatchSettings(context: [WatchSettings.contextKey: data]))

        #expect(decoded.speedZoneMode == nil)
        #expect(decoded.pitches == nil)
        #expect(decoded.maxHeartRate == 188)
        #expect(decoded.halfMinutes == 35)
        #expect(decoded.sprintMinDuration == 3)
        #expect(decoded.teamSessions == sent.teamSessions)
        #expect(decoded.upcomingMatches == [match])
        // Without the mode the watch counts sprints on the standard zones, as with an older phone.
        #expect(decoded.sprintRule == SprintRule(thresholdKmh: SpeedThresholds.standardSprintKmh, minDuration: 3))
    }

    /// The phone can run in another language than the watch (a per-app language on the iPhone): the start screen and
    /// the match prompt word the match in the watch's language, from the opponent and the side.
    @Test func theWatchWordsTheMatchInItsOwnLanguage() throws {
        let kickoff = Date(timeIntervalSince1970: 1_796_000_000)
        let fromCzechPhone = WatchMatch(kickoff: kickoff, label: "doma proti FK Dubina", opponent: "FK Dubina", isHome: true)
        let sent = WatchSettings(settings: AppSettings(), maxHeartRate: 188, upcomingMatches: [fromCzechPhone])

        let received = try #require(WatchSettings(context: try sent.context())?.upcomingMatches?.first)

        let english = received.title(.en), german = received.title(.de), polish = received.title(.pl)
        let expectedEnglish = "vs FK Dubina", expectedGerman = "zu Hause gegen FK Dubina", expectedPolish = "u siebie z FK Dubina"
        #expect(english == expectedEnglish)
        #expect(german == expectedGerman)
        #expect(polish == expectedPolish)
        let prompts = TrainingPrompts.plan(now: kickoff.addingTimeInterval(-3600), sessions: [], matches: [received],
                                           calendar: Calendar(identifier: .gregorian), language: .en)
        #expect(prompts.map(\.title) == ["Match vs FK Dubina"])
    }

    @Test func awayOrUnknownSideAndAPhoneFixture() {
        let kickoff = Date(timeIntervalSince1970: 1_796_000_000)
        let away = WatchMatch(kickoff: kickoff, label: "at FK Meteor", opponent: "FK Meteor", isHome: false).title(.fr)
        let unknown = WatchMatch(kickoff: kickoff, label: "FK Meteor", opponent: "FK Meteor", isHome: nil).title(.cs)
        let expectedAway = "à l’extérieur contre FK Meteor", expectedUnknown = "FK Meteor"
        #expect(away == expectedAway)
        #expect(unknown == expectedUnknown)

        let fixture = AppCore.Fixture(kickoff: kickoff, opponent: "FK Dubina", isHome: true)
        let match = WatchMatch(fixture)
        #expect(match.kickoff == kickoff)
        #expect(match.opponent == fixture.opponent)
        #expect(match.isHome == fixture.isHome)
        #expect(match.label == fixture.label)
    }

    /// An older phone sends only its own words, and the watch keeps settings it stored before this version:
    /// both still decode, and the label shows as sent.
    @Test func aMatchFromAnOlderPhoneKeepsItsLabel() throws {
        let olderPhone = Data(#"{"maxHeartRate":190,"halfMinutes":45,"upcomingMatches":[{"kickoff":816000000,"label":"doma proti FK Dubina"},{"kickoff":816100000}]}"#.utf8)

        let decoded = try #require(WatchSettings(context: [WatchSettings.contextKey: olderPhone]))
        let stored = try JSONDecoder().decode(WatchSettings.self, from: olderPhone)

        let titles = (decoded.upcomingMatches ?? []).map { $0.title(.en) }
        let expected: [String?] = ["doma proti FK Dubina", nil]
        #expect(titles == expected)
        #expect(stored == decoded)
    }
}

struct PlayerProfileAuditTests {
    func summary(top: Double, sustainedTop: Double?, maxHR: Double?, sustainedHR: Double?) -> SessionSummary {
        let record = SessionRecord(kind: .training, startDate: Date(timeIntervalSince1970: 1_795_860_000))
        var s = SessionSummary(record: record, analysis: SessionAnalysis(record: record, settings: AppSettings(),
                                                                         context: AnalysisContext(currentYear: 2026)))
        s.topSpeed = top
        s.sustainedTopSpeed = sustainedTop
        s.maxHeartRate = maxHR
        s.sustainedMaxHeartRate = sustainedHR
        return s
    }

    @Test func learnsFromTheRobustValues() {
        let profile = PlayerProfile([
            summary(top: 11, sustainedTop: 8, maxHR: 230, sustainedHR: 192),
            summary(top: 9, sustainedTop: nil, maxHR: 188, sustainedHR: nil),
        ], now: Date(timeIntervalSince1970: 1_795_900_000), ageEstimate: 195)
        #expect(profile.sessions == 2)
        #expect(isClose(profile.topSpeedKmh ?? 0, 9 * 3.6))
        #expect(profile.maxHeartRate == 192)
    }

    @Test func nothingLearnedWithoutData() {
        let now = Date(timeIntervalSince1970: 1_795_900_000)
        let empty = PlayerProfile([], now: now)
        let still = PlayerProfile([summary(top: 0, sustainedTop: 0, maxHR: nil, sustainedHR: nil)], now: now)
        #expect(empty.topSpeedKmh == nil && empty.maxHeartRate == nil)
        #expect(still.topSpeedKmh == nil)
    }
}

struct TrackSegmenterAuditTests {
    func fix(_ t: Double, _ meters: Double, accuracy: Double? = 5) -> LocationSample {
        LocationSample(time: t, coordinate: Fixture.north(meters), horizontalAccuracy: accuracy)
    }

    @Test func dropsBadFixesAndKeepsMeasuringFromTheLastGoodOne() {
        var segmenter = TrackSegmenter()
        let results = [
            fix(0, 0),
            fix(1, 4, accuracy: -1),   // invalid accuracy
            fix(1, 4, accuracy: 30),   // too inaccurate
            fix(1, 4),
            fix(1, 5),                 // same time
            fix(2, 200),               // GPS jump
            fix(3, 12),
            fix(20, 20),               // after a gap: new track
            fix(21, 24),
        ].map { segmenter.add($0)?.meters }

        #expect(results.map { $0.map { Int($0.rounded()) } } == [nil, nil, nil, 4, nil, nil, 8, nil, 4])
    }

    @Test func resetStartsANewTrack() {
        var segmenter = TrackSegmenter()
        _ = segmenter.add(fix(0, 0))
        segmenter.reset()
        #expect(segmenter.add(fix(1, 3)) == nil)
        #expect(segmenter.add(fix(2, 6)) != nil)
    }
}

struct HeartRateAuditTests {
    let zones = ZoneScale.heartRate(maxHeartRate: 200)

    @Test func singleSampleIsItsOwnAverage() {
        let summary = HeartRateAnalyzer.summarize([HeartRateSample(time: 5, bpm: 140)], zones: zones)
        #expect(summary?.average == 140)
        #expect(summary?.maximum == 140)
        #expect(summary?.sustainedMaximum == nil)
        #expect(summary?.zones.allSatisfy { $0.seconds == 0 } == true)
    }

    @Test func dropoutHoldsAtMostThirtySecondsAndOrderDoesNotMatter() {
        let samples = [HeartRateSample(time: 600, bpm: 180), HeartRateSample(time: 0, bpm: 120), HeartRateSample(time: 10, bpm: 160)]
        let summary = HeartRateAnalyzer.summarize(samples, zones: zones)
        #expect(summary.map { isClose($0.average, (120 * 10 + 160 * 30) / 40.0) } == true)
        #expect(summary?.zones.reduce(0) { $0 + $1.seconds } == 40)
    }

    @Test func noSamplesNoSummary() {
        #expect(HeartRateAnalyzer.summarize([], zones: zones) == nil)
    }
}

struct TrendsAuditTests {
    let calendar = Trends.weekCalendar(timeZone: TimeZone(identifier: "Europe/Prague")!)

    func summary(_ date: Date, kind: SessionKind = .training, load: Double? = nil, meters: Double = 0) -> SessionSummary {
        let record = SessionRecord(kind: kind, startDate: date)
        var s = SessionSummary(record: record, analysis: SessionAnalysis(record: record, settings: AppSettings(),
                                                                         context: AnalysisContext(currentYear: 2026)))
        s.load = load
        s.meters = meters
        return s
    }

    func date(_ month: Int, _ day: Int, _ hour: Int) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: month, day: day, hour: hour))!
    }

    /// The week of 23–29 March 2026 has only 167 hours; a Sunday-evening session still belongs to it.
    @Test func weekWithAClockChangeKeepsItsSundayEvening() {
        let sessions = [summary(date(3, 29, 22), load: 300), summary(date(3, 30, 0), kind: .match, load: 500),
                        summary(date(3, 23, 0), load: 100)]
        let weeks = Trends.weekly(sessions, weeks: 2, now: date(4, 1, 12), calendar: calendar) { $0.load }
        #expect(weeks.map(\.training) == [400, 0])
        #expect(weeks.map(\.match) == [0, 500])
    }

    @Test func recordsIgnoreEmptyValuesAndFindTheHeaviestWeek() {
        let sessions = [summary(date(11, 2, 18), load: 300, meters: 6000), summary(date(11, 4, 18), load: 400),
                        summary(date(11, 10, 18), load: 650, meters: 9000)]
        let records = Trends.records(sessions, calendar: calendar)
        let byID = Dictionary(uniqueKeysWithValues: records.map { ($0.id, $0) })
        #expect(byID["topSpeed"] == nil)
        #expect(byID["distance"]?.value == 9)
        #expect(byID["weeklyLoad"]?.value == 700)
        #expect(byID["weeklyLoad"]?.date == calendar.dateInterval(of: .weekOfYear, for: date(11, 2, 18))?.start)
    }

    @Test func noWeeksAskedNoWeeksGiven() {
        #expect(Trends.weekly([], weeks: 0, now: Date(), calendar: calendar) { _ in 1 }.isEmpty)
    }

    @Test func comparisonLeavesOutRowsOneSessionLacks() {
        var a = summary(date(11, 2, 18), meters: 6000)
        let b = summary(date(11, 4, 18), meters: 5000)
        a.averageHeartRate = 150
        a.effort = 7
        let rows = Trends.compare(a, b)
        #expect(rows.count == 4)
        #expect(isClose(rows[0].delta, 1))
    }
}

struct SessionRecordAuditTests {
    let match: SessionRecord = {
        var r = SessionRecord(kind: .match, startDate: Date(timeIntervalSince1970: 1_795_860_000), plannedPeriods: 2, plannedPeriodMinutes: 45)
        r.intervals = [ActiveInterval(period: 0, start: 0, end: 1200), ActiveInterval(period: 0, start: 1500, end: 3000),
                       ActiveInterval(period: 1, start: 3900, end: 6600)]
        return r
    }()

    @Test func pausesAndHalfTimeAreNotPlayingTime() {
        #expect(match.activeSeconds == 5400)
        #expect(match.periodCount == 2)
        #expect(match.period(at: 1300) == nil)
        #expect(match.period(at: 3600) == nil)
        #expect(match.activeTime(at: 1300) == 1200)
        #expect(match.activeTime(at: 9999) == 5400)
    }

    @Test func secondHalfClockStartsAtTheHalfLength() {
        #expect(match.matchClock(at: 3900) == 2700)
        #expect(match.matchClock(at: 4500) == 3300)
        #expect(match.matchClock(at: 3000) == 2700)
    }

    @Test func intervalWithEndBeforeStartCountsAsNothing() {
        #expect(ActiveInterval(period: 0, start: 10, end: 5).duration == 0)
    }

    @Test func newerSchemaIsRefusedOlderLoads() throws {
        var json = try JSONSerialization.jsonObject(with: SessionCodec.encode(match)) as! [String: Any]
        json["schemaVersion"] = SessionRecord.currentSchemaVersion + 1
        let newer = try JSONSerialization.data(withJSONObject: json)
        #expect(throws: SessionCodecError.unsupportedSchema(SessionRecord.currentSchemaVersion + 1)) { try SessionCodec.decode(newer) }
        #expect(throws: (any Error).self) { try SessionCodec.decode(Data("FBS1".utf8)) }
        #expect(throws: (any Error).self) { try SessionCodec.decode(Data()) }
        #expect(try SessionCodec.decode(SessionCodec.encode(match)) == match)
    }
}

struct HeartRateVariabilityAuditTests {
    let steady = (0..<60).map { $0 % 2 == 0 ? 0.8 : 0.85 }

    /// The first intervals after a strap connects are often an extra or a missed beat.
    @Test func oddFirstBeatDoesNotDiscardTheMeasurement() throws {
        let extraBeat = try #require(HeartRateVariability.rmssd([0.4] + steady))
        let missedBeat = try #require(HeartRateVariability.rmssd([1.65] + steady))
        #expect(abs(extraBeat - 50) < 1e-6)
        #expect(abs(missedBeat - 50) < 1e-6)
    }

    @Test func implausibleIntervalsNeverCount() {
        #expect(HeartRateVariability.clean([0.1, 2.5, -1, 0, .nan, 0.8]) == [0.8])
        #expect(HeartRateVariability.clean([]) == [])
    }

    @Test func measurementParsesBytesFromAnyStrap() throws {
        let contactLost = try #require(HeartRateMeasurement(Data([0x04, 0])))
        let rrWithOddByte = try #require(HeartRateMeasurement(Data([0x10, 60, 0x00, 0x04, 0x01])))
        let energyCutShort = try #require(HeartRateMeasurement(Data([0x18, 70, 0x01])))
        #expect(contactLost.sensorContact == false && contactLost.bpm == 0)
        #expect(rrWithOddByte.rrIntervals == [1])
        #expect(energyCutShort.rrIntervals.isEmpty)
    }
}

struct FixtureTitleAuditTests {
    /// Czech and Slovak results carry the half-time score in brackets: "2:1 (1:0)".
    @Test func halfTimeScoreInBracketsIsNotTheResult() throws {
        let title = "TJ Sokol Lipová - FK Dubina 2:1 (1:0)"
        let score = try #require(FixtureTitle.score(title))
        let teams = try #require(FixtureTitle.teams(title))
        #expect(score == FixtureScore(home: 2, away: 1))
        #expect(teams.away == "FK Dubina")
    }

    @Test func scoreAloneOrInBracketsStillReads() {
        #expect(FixtureTitle.score("Sokol Lipová – FK Dubina (0:3)") == FixtureScore(home: 0, away: 3))
        #expect(FixtureTitle.score("Sokol Lipová - FK Dubina 2-2") == FixtureScore(home: 2, away: 2))
        #expect(FixtureTitle.score("Sokol Lipová - FK Dubina") == nil)
        #expect(FixtureTitle.score("Training 2:1") == nil)
    }
}

struct PitchEstimateAuditTests {
    /// 1 Hz fixes spread over a 100 × 60 m pitch.
    func pitchTrack(seconds: Int) -> [LocationSample] {
        let projection = LocalProjection(origin: Fixture.origin)
        return (0..<seconds).map { t in
            let x = Double((t * 37) % 101) - 50, y = Double((t * 17) % 61) - 30
            return LocationSample(time: Double(t), coordinate: projection.coordinate(x: x, y: y), horizontalAccuracy: 5)
        }
    }

    @Test func tooFewOrTooTightFixesGiveNoEstimate() {
        #expect(PitchFinder.estimatedCorners(from: Array(pitchTrack(seconds: 2))) == nil)
        let standing = (0..<50).map { LocationSample(time: Double($0), coordinate: Fixture.origin) }
        #expect(PitchFinder.estimatedCorners(from: standing) == nil)
    }
}

struct FollowGraphAuditTests {
    let a = UUID(), b = UUID(), c = UUID()
    let now = Date(timeIntervalSince1970: 1_795_860_000)

    @Test func withdrawingRemovingAndUnblocking() throws {
        var g = FollowGraph()
        _ = try g.request(from: a, to: b, targetAccepts: true, now: now)
        g.unfollow(follower: a, target: b)
        #expect(g.outgoing(a).isEmpty && g.incoming(b).isEmpty)

        let request = try g.request(from: a, to: b, targetAccepts: true, now: now)
        try g.respond(request.id, by: b, accept: true)
        #expect(throws: FollowError.alreadyFollowing) { try g.request(from: a, to: b, targetAccepts: true, now: now) }
        g.removeFollower(a, of: b)
        #expect(g.followers(b).isEmpty)

        g.block(a, by: b)
        g.block(a, by: b)
        #expect(g.blocks.count == 1)
        g.unblock(a, by: a)
        #expect(throws: FollowError.blocked) { try g.request(from: a, to: b, targetAccepts: true, now: now) }
        g.unblock(a, by: b)
        #expect(throws: Never.self) { try g.request(from: a, to: b, targetAccepts: true, now: now) }
    }

    @Test func requestListsShowTheNewestFirstAndSurviveSync() throws {
        var g = FollowGraph()
        _ = try g.request(from: a, to: c, targetAccepts: true, now: now)
        _ = try g.request(from: b, to: c, targetAccepts: true, now: now.addingTimeInterval(60))
        #expect(g.incoming(c).map(\.from) == [b, a])
        #expect(g.outgoing(a).map(\.to) == [c])

        let back = try JSONDecoder().decode(FollowGraph.self, from: JSONEncoder().encode(g))
        #expect(back == g)
    }
}
