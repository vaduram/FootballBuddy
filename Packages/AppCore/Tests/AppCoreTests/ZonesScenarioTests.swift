@testable import AppCore
import Foundation
import Testing

/// SplitMix64 with a fixed seed: every sweep below sees the same values on every run.
private struct SeededValues {
    var state: UInt64

    init(seed: UInt64) { state = seed }

    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }

    mutating func double(_ range: ClosedRange<Double>) -> Double {
        range.lowerBound + Double(next() >> 11) / Double(UInt64(1) << 53) * (range.upperBound - range.lowerBound)
    }

    mutating func int(_ range: ClosedRange<Int>) -> Int {
        range.lowerBound + Int(next() % UInt64(range.count))
    }
}

/// Personal speed zones (MAS from the 30-15 IFT, sprint from the robust MSS), the camera MSS rule
/// and heart-rate zones across many values, and the sentences that explain them
/// (docs/research/algorithms/FITNESS.md §2.3–2.5, §2.9; docs/VIDEO_TESTS.md "Top speed and MSS").
struct ZonesScenarioTests {
    let now = Date(timeIntervalSince1970: 1_795_608_000)

    func summary(daysAgo: Double, topKmh: Double? = nil, vift: Double? = nil) -> SessionSummary {
        let record = SessionRecord(kind: .training, startDate: now.addingTimeInterval(-daysAgo * 86_400))
        var s = SessionSummary(record: record, analysis: SessionAnalysis(record: record, settings: AppSettings(),
                                                                         context: AnalysisContext(currentYear: 2026)))
        s.sustainedTopSpeed = topKmh.map { $0 / 3.6 }
        if let vift { s.fitnessTest = FitnessTestOutcome(kind: .ift3015, viftKmh: vift, complete: true) }
        return s
    }

    // MARK: Thresholds

    @Test func personalThresholdsFollowTheRulesForAnyAnchors() {
        var values = SeededValues(seed: 31)
        for _ in 0..<2000 {
            let mas: Double? = values.int(0...4) == 0 ? nil : values.double(4...24)
            let mss: Double? = values.int(0...4) == 0 ? nil : values.double(8...40)
            let t = SpeedThresholds.personal(mssKmh: mss, masKmh: mas)
            #expect(t.sprintKmh > t.highSpeedKmh, "mas \(String(describing: mas)) mss \(String(describing: mss))")
            if let mas, mas >= 10 {
                #expect(t.highSpeedKmh == mas)
                #expect(t.highSpeedSource == .aerobicSpeed)
            } else {
                #expect(t.highSpeedKmh == SpeedThresholds.standardHighSpeedKmh)
                #expect(t.highSpeedSource == .standard)
            }
            let hsr = t.highSpeedKmh
            if let mss {
                #expect(t.sprintSource == .sprintSpeed)
                let gap = min(max(0.3 * max(mss - hsr, 0), 0.1), 1.0)
                #expect(isClose(t.sprintKmh, max(0.8 * mss, hsr + gap)))
            } else {
                #expect(t.sprintSource == .standard)
                #expect(t.sprintKmh == (SpeedThresholds.standardSprintKmh > hsr ? SpeedThresholds.standardSprintKmh : hsr + 1))
            }
            let zones = ZoneScale.speed(t)
            let bounds = zones.bands.map(\.lowerBound)
            #expect(zip(bounds, bounds.dropFirst()).allSatisfy { $0 < $1 })
            #expect(bounds[1] == SpeedThresholds.jogKmh)
            #expect(bounds[3] == t.highSpeedKmh)
            #expect(bounds[4] == max(t.sprintKmh, t.highSpeedKmh + 0.1))
        }
    }

    @Test func nonFiniteOrMissingAnchorsKeepTheStandardZones() {
        for bad in [Double.nan, .infinity, -.infinity, 0, -5] {
            let t = SpeedThresholds.personal(mssKmh: bad, masKmh: bad)
            #expect(t.highSpeedKmh == SpeedThresholds.standardHighSpeedKmh)
            #expect(t.sprintKmh == SpeedThresholds.standardSprintKmh)
            #expect(t.isStandard)
        }
        var settings = AppSettings()
        settings.speedZoneMode = .personal
        let t = settings.speedThresholds(personalTopSpeedKmh: 0, aerobicSpeedKmh: nil)
        #expect(t.isStandard)
    }

    /// Within each rule a faster player never gets a lower sprint entry, and a higher MAS never a lower high-speed entry.
    @Test func fasterAnchorsNeverLowerAThresholdWithinARule() {
        for mas in stride(from: 10.0, through: 20.0, by: 0.5) {
            var previous: SpeedThresholds?
            for step in 0...300 {
                let mss = (mas + 1) / 0.8 + 1e-9 + Double(step) * 0.05
                let t = SpeedThresholds.personal(mssKmh: mss, masKmh: mas)
                if let previous { #expect(t.sprintKmh >= previous.sprintKmh) }
                previous = t
            }
            var reserve: SpeedThresholds?
            for step in 1..<100 {
                let mss = mas + Double(step) * ((mas + 1) / 0.8 - mas) / 100
                let t = SpeedThresholds.personal(mssKmh: mss, masKmh: mas)
                if let reserve { #expect(t.sprintKmh >= reserve.sprintKmh) }
                reserve = t
            }
        }
        var previous = 0.0
        for step in 0...200 {
            let mas = 10 + Double(step) * 0.05
            let t = SpeedThresholds.personal(mssKmh: 30, masKmh: mas)
            #expect(t.highSpeedKmh >= previous)
            previous = t.highSpeedKmh
        }
    }

    /// Decision Z1 (4 Dec 2026): the sprint entry rises smoothly with the MSS and with the fast-running entry, so a faster
    /// player never gets a lower one. Before: 25.99 km/h gave 21.66, 26.05 gave 20.84 (FITNESS.md §2.3).
    @Test func aFasterPlayerNeverGetsALowerSprintEntry() {
        let table: [(mss: Double, sprint: Double)] = [(19.0, 19.9), (19.8, 19.9), (20.0, 19.9), (20.2, 19.92), (22.0, 20.46),
                                                      (23.0, 20.76), (24.0, 20.8), (25.99, 20.8), (26.0, 20.8), (26.05, 20.84),
                                                      (28.0, 22.4)]
        for row in table {
            let t = SpeedThresholds.personal(mssKmh: row.mss, masKmh: nil)
            #expect(isClose(t.sprintKmh, row.sprint), "MSS \(row.mss): \(t.sprintKmh)")
        }
        let rules = [19.0, 22.0, 25.99, 26.05].map { SpeedThresholds.sprintEntry(mssKmh: $0, highSpeedKmh: 19.8).rule }
        #expect(rules == [.gapAboveHighSpeed(0.1), .reserveShare, .gapAboveHighSpeed(1.0), .shareOfTopSpeed])
        for mas in [nil, 10, 12, 14, 16, 18, 20, 22] as [Double?] {
            var previous = -Double.infinity
            for step in 0...1750 {
                let mss = 5 + Double(step) * 0.02
                let sprint = SpeedThresholds.personal(mssKmh: mss, masKmh: mas).sprintKmh
                #expect(sprint >= previous - 1e-12, "MAS \(String(describing: mas)) MSS \(mss)")
                if previous.isFinite { #expect(sprint - previous <= 0.8 * 0.02 + 1e-9, "jump at MSS \(mss)") }
                previous = sprint
            }
        }
        for mss in [20.0, 24, 26, 30] {
            var previous = -Double.infinity
            for step in 0...700 {
                let mas = 10 + Double(step) * 0.02
                let sprint = SpeedThresholds.personal(mssKmh: mss, masKmh: mas).sprintKmh
                #expect(sprint >= previous - 1e-12, "MSS \(mss) MAS \(mas)")
                if previous.isFinite { #expect(sprint - previous <= 0.02 + 1e-9, "jump at MAS \(mas)") }
                previous = sprint
            }
        }
    }

    // MARK: MSS and MAS

    @Test func robustTopSpeedNeverExceedsTheSecondBestOrFollowsOneSpike() throws {
        var values = SeededValues(seed: 32)
        for _ in 0..<500 {
            let count = values.int(1...40)
            var tops = (0..<count).map { _ in values.double(18...32) }
            let robust = try #require(PersonalSpeeds.robustTopSpeed(tops))
            let sorted = tops.sorted()
            #expect(robust <= sorted.last!)
            #expect(robust >= sorted.first!)
            if sorted.count >= 2 { #expect(robust <= sorted[sorted.count - 2] + 1e-12) }
            let previousBest = sorted.last!
            tops.append(values.double(35...60))
            let withSpike = try #require(PersonalSpeeds.robustTopSpeed(tops))
            #expect(withSpike <= previousBest + 1e-12)
            tops.append(.nan)
            tops.append(.infinity)
            let withJunk = try #require(PersonalSpeeds.robustTopSpeed(tops))
            #expect(withJunk == withSpike)
        }
        let empty = PersonalSpeeds.robustTopSpeed([.nan, .infinity])
        #expect(empty == nil)
    }

    @Test func personalSpeedsUseOnlyTheWindowsTheTextNames() throws {
        var values = SeededValues(seed: 33)
        for _ in 0..<150 {
            let inYear = values.int(0...12)
            let old = values.int(0...4)
            var summaries = (0..<inYear).map { _ in summary(daysAgo: values.double(0.1...364), topKmh: values.double(20...30)) }
            summaries += (0..<old).map { _ in summary(daysAgo: values.double(366...700), topKmh: values.double(40...45)) }
            let testAge = values.double(1...200)
            let vift = values.double(10...21)
            summaries.append(summary(daysAgo: testAge, vift: vift))
            let speeds = PersonalSpeeds(summaries: summaries, now: now)
            #expect(speeds.mssSessions == inYear)
            if let mss = speeds.mssKmh { #expect(mss <= 30) }
            #expect((speeds.calibratedMSSKmh != nil) == (inYear >= PersonalSpeeds.mssMinimumSessions))
            if vift < PersonalSpeeds.minimumPlausibleViftKmh {
                #expect(speeds.viftKmh == nil)
                #expect(speeds.masKmh == nil)
            } else if testAge > Double(PersonalSpeeds.masMaximumAgeDays) {
                #expect(speeds.viftStale)
                #expect(speeds.masKmh == nil)
            } else {
                let mas = try #require(speeds.masKmh)
                #expect(isClose(mas, vift - 2))
            }
        }
    }

    // MARK: Camera top speed

    @Test func cameraTopSpeedCountsExactlyWithinNinetyToOneHundredEightPercent() {
        var values = SeededValues(seed: 34)
        for _ in 0..<1000 {
            let sessions = values.int(0...8)
            let gps = (0..<sessions).map { _ in values.double(22...31) }
            let ratio = values.double(0.6...1.4)
            let robust = PersonalSpeeds.robustTopSpeed(gps) ?? 0
            let video = robust * ratio
            let decision = VideoSprintMSSRule.decide(videoKmh: video, gpsTopSpeedsKmh: gps)
            guard sessions >= VideoSprintMSSRule.minimumGPSSessions else {
                #expect(decision == .needsGPS(sessions: sessions))
                continue
            }
            let actual = video / robust
            switch decision {
            case .counts:
                #expect(actual >= 0.9 && actual <= 1.08)
            case .slowerThanGPS(let percent):
                #expect(actual < 0.9)
                // The sentence beside the 90–108 % rule must not quote a percentage inside it.
                #expect(percent < 90, "\(actual) shown as \(percent) %")
                #expect(Double(percent) <= actual * 100 + 1e-9 && Double(percent) > actual * 100 - 1)
            case .fasterThanGPS(let percent):
                #expect(actual > 1.08)
                #expect(percent > 108, "\(actual) shown as \(percent) %")
                #expect(Double(percent) >= actual * 100 - 1e-9 && Double(percent) < actual * 100 + 1)
            case .needsGPS:
                Issue.record("Enough GPS sessions, yet asked for more")
            }
        }
    }

    @Test func boundaryCameraSpeedsReadOutsideTheRule() {
        let gps = [27.0, 27.0, 27.0]
        #expect(VideoSprintMSSRule.decide(videoKmh: 27 * 0.8951, gpsTopSpeedsKmh: gps) == .slowerThanGPS(percent: 89))
        #expect(VideoSprintMSSRule.decide(videoKmh: 27 * 1.0849, gpsTopSpeedsKmh: gps) == .fasterThanGPS(percent: 109))
        #expect(VideoSprintMSSRule.decide(videoKmh: 27 * 0.9001, gpsTopSpeedsKmh: gps) == .counts)
        #expect(VideoSprintMSSRule.decide(videoKmh: 27 * 1.0799, gpsTopSpeedsKmh: gps) == .counts)
        for language in AppLanguage.allCases {
            let s = L10n.video(language)
            let rule = s.mssRule
            #expect(rule.contains("90") && rule.contains("108"), "\(language): \(rule)")
            #expect(s.mss(.slowerThanGPS(percent: 89)).contains("89"))
            #expect(s.mss(.fasterThanGPS(percent: 109)).contains("109"))
            #expect(s.mss(.needsGPS(sessions: 1)).contains("\(VideoSprintMSSRule.minimumGPSSessions)"))
        }
    }

    /// One camera test agreeing with the GPS calibrates the MSS but never sets it alone.
    @Test func aCountedCameraSprintJoinsTheGpsValuesAsOneMore() throws {
        var values = SeededValues(seed: 35)
        for _ in 0..<100 {
            let gps = (0..<values.int(3...6)).map { _ in values.double(24...30) }
            let summaries = gps.map { summary(daysAgo: values.double(1...300), topKmh: $0) }
            let robust = try #require(PersonalSpeeds.robustTopSpeed(gps))
            let camera = robust * values.double(0.9...1.08)
            let speeds = PersonalSpeeds(summaries: summaries, now: now,
                                        guidedSprints: [GuidedSprintSpeed(date: now.addingTimeInterval(-86_400), kmh: camera)])
            #expect(speeds.guidedSprints == 1)
            #expect(speeds.calibratedMSSKmh != nil)
            let mss = try #require(speeds.mssKmh)
            let expected = try #require(PersonalSpeeds.robustTopSpeed(gps + [camera]))
            #expect(isClose(mss, expected))
            #expect(mss <= max(camera, gps.max()!))
        }
    }

    // MARK: Text

    func lines(mss: Double?, sessions: Int, vift: Double?, language: AppLanguage = .en) -> (SpeedThresholds, [String]) {
        var speeds = PersonalSpeeds(mssKmh: mss, mssSessions: sessions, viftKmh: vift, viftDate: vift == nil ? nil : now)
        speeds.guidedSprints = 0
        let thresholds = SpeedThresholds.personal(mssKmh: speeds.calibratedMSSKmh, masKmh: speeds.masKmh)
        return (thresholds, L10n.metrics(language).personalZoneLines(speeds: speeds, thresholds: thresholds, testDate: "2 Nov",
                                                                     language: language))
    }

    @Test func zoneLinesQuoteTheThresholdsInUse() {
        var values = SeededValues(seed: 36)
        for _ in 0..<300 {
            let mss: Double? = values.int(0...3) == 0 ? nil : values.double(20...33)
            let vift: Double? = values.int(0...2) == 0 ? nil : values.double(12...21)
            let sessions = values.int(0...10)
            for language in AppLanguage.allCases {
                let (t, text) = lines(mss: mss, sessions: sessions, vift: vift, language: language)
                let joined = text.joined(separator: " ")
                #expect(text.count == 2)
                if t.highSpeedSource == .aerobicSpeed {
                    #expect(joined.contains(MetricStrings.kmh(t.highSpeedKmh, language)), "\(language): \(joined)")
                    #expect(joined.contains(MetricStrings.kmh(vift ?? 0, language)), "\(language): \(joined)")
                }
                if t.sprintSource == .sprintSpeed {
                    #expect(joined.contains(MetricStrings.kmh(t.sprintKmh, language)), "\(language): \(joined)")
                    #expect(joined.contains(MetricStrings.kmh(mss ?? 0, language)), "\(language): \(joined)")
                } else {
                    #expect(joined.contains("25,2") || joined.contains("25.2"), "\(language): \(joined)")
                    #expect(joined.contains("\(sessions)"), "\(language): \(joined)")
                }
            }
        }
    }

    /// Without a 30-15 test fast running stays at 19.8 km/h; the reserve rule's sentence must not
    /// then speak of an aerobic speed the app does not know.
    @Test func theReserveSentenceNamesAnAerobicSpeedOnlyWhenThereIsOne() {
        let (standard, english) = lines(mss: 22, sessions: 8, vift: nil)
        #expect(standard.highSpeedSource == .standard)
        #expect(isClose(standard.sprintKmh, 19.8 + 0.3 * (22 - 19.8)))
        #expect(!english[1].contains("aerobic"), "\(english[1])")
        let (_, czech) = lines(mss: 22, sessions: 8, vift: nil, language: .cs)
        #expect(!czech[1].contains("aerobní"), "\(czech[1])")
        let (_, german) = lines(mss: 22, sessions: 8, vift: nil, language: .de)
        #expect(!german[1].contains("aerob"), "\(german[1])")
        let (_, french) = lines(mss: 22, sessions: 8, vift: nil, language: .fr)
        #expect(!french[1].contains("aérobie"), "\(french[1])")
        let (_, spanish) = lines(mss: 22, sessions: 8, vift: nil, language: .es)
        #expect(!spanish[1].contains("aeróbica"), "\(spanish[1])")
        let (_, polish) = lines(mss: 22, sessions: 8, vift: nil, language: .pl)
        #expect(!polish[1].contains("tlenow"), "\(polish[1])")
    }

    /// Each rule has its sentence (decision Z1): 80 %, 30 % of the reserve, or a step above fast running.
    @Test func theSprintSentenceNamesTheRuleThatSetTheEntry() {
        let s = L10n.metrics(.en)
        let (share, shareText) = lines(mss: 28, sessions: 8, vift: nil)
        #expect(shareText[1] == s.sprintFromTopSpeed(MetricStrings.kmh(share.sprintKmh, .en), MetricStrings.kmh(28, .en)))
        let (reserve, reserveText) = lines(mss: 22, sessions: 8, vift: nil)
        #expect(reserveText[1] == s.sprintFromReserve(MetricStrings.kmh(reserve.sprintKmh, .en), MetricStrings.kmh(22, .en)))
        let (gap, gapText) = lines(mss: 24, sessions: 8, vift: nil)
        #expect(isClose(gap.sprintKmh, 20.8))
        #expect(gapText[1] == "Sprinting from 20.8 km/h: 80 % of your top speed of 24.0 km/h would sit too close to fast running, so sprinting starts 1.0 km/h above fast running.")
        let (_, floorText) = lines(mss: 19.9, sessions: 8, vift: nil)
        #expect(floorText[1].contains("starts 0.1 km/h above fast running"), "\(floorText[1])")
    }

    // MARK: Heart rate

    @Test func heartRateZonesRiseAndSitWhereTheTextSays() {
        var values = SeededValues(seed: 37)
        for _ in 0..<500 {
            let maximum = values.double(150...215)
            let rest = values.double(35...90)
            let byMax = ZoneScale.heartRate(maxHeartRate: maximum).bands.map(\.lowerBound)
            #expect(zip(byMax, byMax.dropFirst()).allSatisfy { $0 < $1 })
            for (bound, share) in zip(byMax.dropFirst(), [0.6, 0.7, 0.8, 0.9]) { #expect(isClose(bound, share * maximum)) }
            var settings = AppSettings()
            settings.heartRateZoneMode = .reserve
            let zones = settings.heartRateZones(maxHeartRate: maximum, restingHeartRate: rest).bands.map(\.lowerBound)
            #expect(zip(zones, zones.dropFirst()).allSatisfy { $0 < $1 })
            if rest < maximum - 20 {
                for (bound, share) in zip(zones.dropFirst(), [0.6, 0.7, 0.8, 0.9]) {
                    #expect(isClose(bound, rest + share * (maximum - rest)))
                    #expect(bound <= share * maximum + rest)
                }
            } else {
                #expect(zones == byMax)
            }
            let none = settings.heartRateZones(maxHeartRate: maximum, restingHeartRate: nil).bands.map(\.lowerBound)
            #expect(none == byMax)
        }
    }

    @Test func restingHeartRateNeedsSevenMorningsInThirtyDays() {
        var values = SeededValues(seed: 38)
        for _ in 0..<300 {
            let count = values.int(0...20)
            let days = (0..<count).map { _ in
                DailyValue(day: now.addingTimeInterval(-values.double(0...45) * 86_400), value: values.int(0...9) == 0 ? 0 : values.double(40...75))
            }
            let usable = days.filter { $0.day > now.addingTimeInterval(-30 * 86_400) && $0.value > 0 }.map(\.value).sorted()
            let baseline = RestingHeartRateBaseline.value(days, now: now)
            if usable.count < 7 {
                #expect(baseline == nil)
            } else {
                let median = usable.count % 2 == 0 ? (usable[usable.count / 2 - 1] + usable[usable.count / 2]) / 2 : usable[usable.count / 2]
                #expect(baseline == median)
            }
        }
    }

    @Test func maximumHeartRateLabelMatchesItsSource() {
        for year in [1960, 1985, 2000, 2010] {
            var settings = AppSettings()
            settings.birthYear = year
            let estimate = settings.estimatedMaxHeartRate(currentYear: 2026)
            #expect(isClose(estimate, 208 - 0.7 * Double(2026 - year)))
            #expect(settings.maxHeartRateBasis(currentYear: 2026, measured: nil) == .ageEstimate)
            #expect(settings.maxHeartRateBasis(currentYear: 2026, measured: estimate + 5) == .measured)
            #expect(settings.maxHeartRateBasis(currentYear: 2026, measured: estimate - 5) == .ageEstimate)
        }
        for language in AppLanguage.allCases {
            let note = L10n.metrics(language).maxHeartRateNote(.ageEstimate, source: .automatic) ?? ""
            #expect(note.contains("±\(MaxHeartRateBasis.ageEstimateErrorBpm)"), "\(language): \(note)")
            let measured = L10n.metrics(language).maxHeartRateNote(.measured, source: .automatic)
            #expect(measured == nil)
        }
    }

    // MARK: Maximum heart rate note

    /// "A hard match or a test that reaches your real maximum makes them exact" was untrue: the estimate source
    /// never uses a measured value, and the automatic one keeps the estimate when the measured maximum is lower.
    /// Only the automatic source says how it leaves the estimate.
    @Test func theMaxHeartRateNotePromisesOnlyWhatTheSourceDoes() {
        var settings = AppSettings()
        settings.birthYear = 1996
        let estimate = settings.estimatedMaxHeartRate(currentYear: 2026)
        settings.maxHeartRateSource = .estimate
        #expect(settings.maxHeartRateBasis(currentYear: 2026, measured: estimate + 8) == .ageEstimate)
        #expect(settings.maxHeartRate(currentYear: 2026, measured: estimate + 8) == estimate)
        settings.maxHeartRateSource = .automatic
        #expect(settings.maxHeartRateBasis(currentYear: 2026, measured: estimate - 6) == .ageEstimate)
        #expect(settings.maxHeartRateBasis(currentYear: 2026, measured: estimate + 8) == .measured)

        let error = MaxHeartRateBasis.ageEstimateErrorBpm
        for language in AppLanguage.allCases {
            let s = L10n.metrics(language)
            #expect(s.maxHeartRateNote(.ageEstimate, source: .estimate) == s.maxEstimated(error), "\(language)")
            #expect(s.maxHeartRateNote(.ageEstimate, source: .measured) == s.maxEstimated(error))
            #expect(s.maxHeartRateNote(.ageEstimate, source: .automatic) == s.maxEstimated(error) + " " + s.maxEstimateRises)
            #expect(s.maxEstimateRises.contains("12") && s.maxEstimateRises.contains("3"), "\(language)")
            #expect(s.maxHeartRateNote(.fallback, source: .automatic) == s.maxFallback)
            let custom = s.maxHeartRateNote(.custom, source: .custom(185))
            #expect(custom == nil)
        }
        #expect(!L10n.metrics(.en).maxEstimated(error).contains("exact"))
    }
}
