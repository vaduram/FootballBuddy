import Foundation

/// The player's own speed anchors, learned from their sessions and fitness tests
/// (docs/research/algorithms/FITNESS.md §2.3, §2.9):
/// - maximal sprint speed (MSS): the second-best 2-s sustained session top speed of the last
///   12 months, or the 95th percentile when that is lower (from about 20 sessions on), so one GPS
///   jump never sets it;
/// - maximal aerobic speed (MAS): the end speed of the latest 30-15 IFT (VIFT) minus 2.0 km/h
///   [Cheng 2025, pilot study, limits of agreement 0.4–3.6 km/h], from a test in the last 12 weeks.
public struct PersonalSpeeds: Sendable, Hashable {
    public static let mssWindowDays = 365
    /// Below this many sessions with a top speed the MSS is shown but does not move the zones.
    public static let mssMinimumSessions = 5
    public static let masOffsetKmh = 2.0
    /// About ±1.6 km/h: half the width of the limits of agreement in Cheng 2025.
    public static let masUncertaintyKmh = 1.6
    /// A 30-15 IFT older than this no longer sets the high-speed zone; the app asks for a re-test.
    public static let masMaximumAgeDays = 84
    /// A VIFT below this would put the aerobic zone under jogging speed; treated as a failed test.
    public static let minimumPlausibleViftKmh = 12.0

    /// km/h; `nil` without any session with a sustained top speed in the window.
    public var mssKmh: Double?
    /// Sessions with a sustained top speed in the window.
    public var mssSessions: Int
    /// km/h, the latest 30-15 IFT in the window (stale or not).
    public var viftKmh: Double?
    public var viftDate: Date?
    /// The latest test is older than `masMaximumAgeDays`.
    public var viftStale: Bool
    /// Video sprint tests that agreed with the GPS and joined the MSS (`VideoSprintMSSRule`).
    public var guidedSprints: Int = 0

    public init(mssKmh: Double? = nil, mssSessions: Int = 0, viftKmh: Double? = nil, viftDate: Date? = nil, viftStale: Bool = false) {
        self.mssKmh = mssKmh
        self.mssSessions = mssSessions
        self.viftKmh = viftKmh
        self.viftDate = viftDate
        self.viftStale = viftStale
    }

    public init(summaries: [SessionSummary], now: Date, guidedSprints: [GuidedSprintSpeed] = []) {
        let since = now.addingTimeInterval(-Double(Self.mssWindowDays) * 86_400)
        let window = summaries.filter { $0.startDate > since && $0.startDate <= now }
        let gpsTops = window.compactMap(\.sustainedTopSpeed).filter { $0 > 0 }.map { $0 * 3.6 }
        let counted = guidedSprints.filter { $0.date > since && $0.date <= now && $0.kmh.isFinite }
            .filter { VideoSprintMSSRule.decide(videoKmh: $0.kmh, gpsTopSpeedsKmh: gpsTops) == .counts }
        let tops = gpsTops + counted.map(\.kmh)
        mssKmh = Self.robustTopSpeed(tops)
        mssSessions = gpsTops.count
        self.guidedSprints = counted.count
        let latestTest = window
            .filter { $0.fitnessTest?.kind == .ift3015 && ($0.fitnessTest?.viftKmh ?? 0) >= Self.minimumPlausibleViftKmh }
            .max { $0.startDate < $1.startDate }
        viftKmh = latestTest?.fitnessTest?.viftKmh
        viftDate = latestTest?.startDate
        viftStale = latestTest.map { now.timeIntervalSince($0.startDate) > Double(Self.masMaximumAgeDays) * 86_400 } ?? false
    }

    /// The MSS once enough sessions back it.
    public var calibratedMSSKmh: Double? {
        mssSessions >= Self.mssMinimumSessions || guidedSprints > 0 ? mssKmh : nil
    }

    /// VIFT − 2.0 km/h from a test that is recent enough.
    public var masKmh: Double? {
        guard !viftStale, let viftKmh else { return nil }
        return viftKmh - Self.masOffsetKmh
    }

    /// Second best, or the 95th percentile when that is lower; the only value when there is one.
    public static func robustTopSpeed(_ values: [Double]) -> Double? {
        let sorted = values.filter(\.isFinite).sorted()
        guard let best = sorted.last else { return nil }
        guard sorted.count >= 2 else { return best }
        let secondBest = sorted[sorted.count - 2]
        return min(secondBest, percentile(sorted, 0.95))
    }

    /// Linear interpolation between closest ranks of an ascending array.
    static func percentile(_ sorted: [Double], _ p: Double) -> Double {
        guard sorted.count > 1 else { return sorted.first ?? 0 }
        let position = p * Double(sorted.count - 1)
        let lower = Int(position.rounded(.down))
        let upper = min(lower + 1, sorted.count - 1)
        return sorted[lower] + (sorted[upper] - sorted[lower]) * (position - Double(lower))
    }
}

/// Where a zone threshold comes from.
public enum ThresholdSource: String, Codable, Sendable, Hashable {
    /// The absolute value most football GPS providers use.
    case standard
    /// From the player's maximal aerobic speed (30-15 IFT).
    case aerobicSpeed
    /// From the player's maximal sprint speed.
    case sprintSpeed
}

/// Which rule set a personal sprint entry (FITNESS.md §2.3; decision Z1, 4 Dec 2026).
public enum SprintEntryRule: Sendable, Hashable {
    /// 80 % of the MSS [Silva 2024; Gualtieri 2023].
    case shareOfTopSpeed
    /// 30 % of the way from the fast-running entry to the MSS [Rago 2020].
    case reserveShare
    /// A fixed step above the fast-running entry, km/h: 1.0 where 30 % of the reserve is more, 0.1 where it is less.
    case gapAboveHighSpeed(Double)
}

/// The two thresholds that matter for high-speed running and sprints, stored with every session
/// so the player sees which ones a number used.
public struct SpeedThresholds: Codable, Sendable, Hashable {
    public static let standardHighSpeedKmh = 19.8
    public static let standardSprintKmh = 25.2
    /// Sprint entry as a share of MSS [Silva 2024; Gualtieri 2023].
    public static let sprintShareOfMSS = 0.80
    /// Moderate running starts at this share of MAS [Rago 2020].
    public static let runShareOfMAS = 0.80
    /// When 80 % of MSS sits less than this above the high-speed entry, the sprint entry moves to
    /// 30 % of the anaerobic speed reserve instead, as in Rago 2020.
    public static let minimumSprintGapKmh = 1.0
    public static let reserveShareForSprint = 0.30
    /// The narrowest sprint band: the sprint entry stays at least this far above fast running (also `ZoneScale.speed`).
    public static let minimumSprintBandKmh = 0.1
    /// The standard jog entry; personal zones keep it.
    public static let jogKmh = 7.2
    /// 4 m/s: the standard run band, the one a personal high-speed entry leaves alone until it comes closer.
    public static let standardRunKmh = 14.4

    public var highSpeedKmh: Double
    public var sprintKmh: Double
    public var highSpeedSource: ThresholdSource
    public var sprintSource: ThresholdSource

    public init(highSpeedKmh: Double, sprintKmh: Double, highSpeedSource: ThresholdSource, sprintSource: ThresholdSource) {
        self.highSpeedKmh = highSpeedKmh
        self.sprintKmh = sprintKmh
        self.highSpeedSource = highSpeedSource
        self.sprintSource = sprintSource
    }

    public static let standard = SpeedThresholds(highSpeedKmh: standardHighSpeedKmh, sprintKmh: standardSprintKmh,
                                                 highSpeedSource: .standard, sprintSource: .standard)

    /// The standard entries of `values` (men: 19.8 and 25.2, women: 19.0 and 23.0 km/h).
    public static func standard(for values: ReferenceValues) -> SpeedThresholds {
        SpeedThresholds(highSpeedKmh: values.standardHighSpeedKmh, sprintKmh: values.standardSprintKmh,
                        highSpeedSource: .standard, sprintSource: .standard)
    }

    public var isStandard: Bool { highSpeedSource == .standard && sprintSource == .standard }

    /// The fast-running entry a personal sprint entry is worked out against: the player's own when MAS sets it, otherwise the
    /// men's standard one whatever the choice in `ReferenceValues` (see `personal`).
    public var sprintEntryReferenceKmh: Double {
        highSpeedSource == .aerobicSpeed ? highSpeedKmh : Self.standardHighSpeedKmh
    }

    /// The men's standard bands, which the load model and the community always use, and the season's per-90 numbers and the
    /// card with men's values (`SessionAnalysis.standardHighSpeedMeters`); another standard pair does not count.
    public var isMenStandard: Bool {
        isStandard && highSpeedKmh == Self.standardHighSpeedKmh && sprintKmh == Self.standardSprintKmh
    }

    /// High-speed running from MAS, sprint from `sprintEntry`; each falls back to the standard value of `values`
    /// while its anchor is missing. `mssKmh` and `masKmh` in km/h. A personal entry does not depend on `values`: the sprint
    /// entry from the top speed is worked out against the men's standard fast-running entry when MAS is missing, as it
    /// always was (package D12b: "a personal entry wins exactly as today").
    public static func personal(mssKmh: Double?, masKmh: Double?, values: ReferenceValues = .men) -> SpeedThresholds {
        var result = standard(for: values)
        if let mas = masKmh, mas.isFinite, mas >= minimumPlausibleMAS {
            result.highSpeedKmh = mas
            result.highSpeedSource = .aerobicSpeed
        }
        if let mss = mssKmh, mss.isFinite, mss > 0 {
            result.sprintKmh = sprintEntry(mssKmh: mss, highSpeedKmh: result.sprintEntryReferenceKmh).kmh
            result.sprintSource = .sprintSpeed
        }
        if result.sprintKmh <= result.highSpeedKmh { result.sprintKmh = result.highSpeedKmh + minimumSprintGapKmh }
        return result
    }

    /// The sprint entry for an MSS above zero (decision Z1, 4 Dec 2026): the larger of 80 % of the MSS and the fast-running
    /// entry + 30 % of the reserve, that step kept between `minimumSprintBandKmh` and `minimumSprintGapKmh`. Both parts
    /// rise with the MSS and with the fast-running entry, so a faster player never gets a lower entry and nothing jumps
    /// where the rules meet (MSS 25.99 → 20.80, 26.05 → 20.84 km/h with the standard 19.8).
    public static func sprintEntry(mssKmh mss: Double, highSpeedKmh hsr: Double) -> (kmh: Double, rule: SprintEntryRule) {
        let share = sprintShareOfMSS * mss
        let reserve = reserveShareForSprint * max(mss - hsr, 0)
        let gap = min(max(reserve, minimumSprintBandKmh), minimumSprintGapKmh)
        if share >= hsr + gap { return (share, .shareOfTopSpeed) }
        return (hsr + gap, gap == reserve ? .reserveShare : .gapAboveHighSpeed(gap))
    }

    /// MAS below this cannot sit above the jog entry with a moderate band in between.
    static let minimumPlausibleMAS = PersonalSpeeds.minimumPlausibleViftKmh - PersonalSpeeds.masOffsetKmh
}

extension ZoneScale {
    /// Walk, jog, run, high-speed run and sprint. Standard thresholds give `footballSpeedKmh`;
    /// with a personal high-speed entry (MAS) the run band starts at 80 % of it [Rago 2020].
    public static func speed(_ thresholds: SpeedThresholds) -> ZoneScale {
        if thresholds.isMenStandard { return .footballSpeedKmh }
        let hsr = thresholds.highSpeedKmh
        let run = thresholds.highSpeedSource == .aerobicSpeed
            ? min(max(SpeedThresholds.runShareOfMAS * hsr, SpeedThresholds.jogKmh + 0.1), hsr - 0.1)
            : min(SpeedThresholds.standardRunKmh, hsr - 0.1)
        let sprint = max(thresholds.sprintKmh, hsr + SpeedThresholds.minimumSprintBandKmh)
        let bounds: [String: Double] = ["walk": 0, "jog": SpeedThresholds.jogKmh, "run": run,
                                        ZoneBand.highSpeedID: hsr, ZoneBand.sprintID: sprint]
        return ZoneScale(bands: footballSpeedKmh.bands.map { band in
            ZoneBand(id: band.id, title: band.title, lowerBound: bounds[band.id] ?? band.lowerBound)
        })
    }

    /// Five zones as a share of heart-rate reserve (Karvonen 1957): rest + share × (max − rest).
    public static func heartRateReserve(maxHeartRate: Double, restingHeartRate: Double) -> ZoneScale {
        let shares: [Double] = [0, 0.6, 0.7, 0.8, 0.9]
        let reserve = max(maxHeartRate - restingHeartRate, 1)
        return ZoneScale(bands: shares.enumerated().map { index, share in
            ZoneBand(id: "z\(index + 1)", title: L10n.s.heartRateZone(index + 1),
                     lowerBound: index == 0 ? 0 : restingHeartRate + share * reserve)
        })
    }
}

/// How the heart-rate zone edges are set.
public enum HeartRateZoneMode: String, Codable, Sendable, CaseIterable {
    /// Shares of maximum heart rate (the default, as football studies report).
    case maximum
    /// Shares of heart-rate reserve; needs a resting heart rate.
    case reserve
}

/// Where the maximum heart rate the zones use comes from, for the uncertainty label.
public enum MaxHeartRateBasis: Sendable, Hashable {
    /// 208 − 0.7 × age; individual maxima miss it by about 11 bpm [Nes 2013, SEE 10.8 bpm].
    case ageEstimate
    /// No year of birth: the app's fallback of 190 bpm.
    case fallback
    case measured
    case custom

    /// The standard error of age-predicted maximum heart rate [Nes 2013].
    public static let ageEstimateErrorBpm = 11

    public var isEstimated: Bool { self == .ageEstimate || self == .fallback }
}

extension AppSettings {
    /// High-speed and sprint entries for the zone mode in use.
    public func speedThresholds(personalTopSpeedKmh: Double?, aerobicSpeedKmh: Double? = nil) -> SpeedThresholds {
        guard speedZoneMode == .personal else { return .standard(for: referenceValues) }
        return .personal(mssKmh: personalTopSpeedKmh.flatMap { $0 > 0 ? $0 : nil }, masKmh: aerobicSpeedKmh, values: referenceValues)
    }

    /// Where `maxHeartRate(currentYear:measured:)` got its value.
    public func maxHeartRateBasis(currentYear: Int, measured: Double?) -> MaxHeartRateBasis {
        if case .custom(let value) = maxHeartRateSource, value > 0 { return .custom }
        let used = maxHeartRate(currentYear: currentYear, measured: measured)
        if let measured, measured > 0, abs(used - measured) < 0.5 { return .measured }
        guard let birthYear, currentYear > birthYear else { return .fallback }
        return .ageEstimate
    }

    /// The heart-rate zones for the chosen mode; reserve mode needs a resting heart rate and
    /// otherwise falls back to shares of the maximum.
    public func heartRateZones(maxHeartRate: Double, restingHeartRate: Double?) -> ZoneScale {
        if heartRateZoneMode == .reserve, let rest = restingHeartRate, rest > 0, rest < maxHeartRate - 20 {
            return .heartRateReserve(maxHeartRate: maxHeartRate, restingHeartRate: rest)
        }
        return .heartRate(maxHeartRate: maxHeartRate)
    }
}

/// Resting heart rate for heart-rate-reserve zones: the median of the last 30 days once at least
/// 7 mornings are known (FITNESS.md §2.4).
public enum RestingHeartRateBaseline {
    public static let windowDays = 30
    public static let minimumDays = 7

    public static func value(_ days: [DailyValue], now: Date) -> Double? {
        let since = now.addingTimeInterval(-Double(windowDays) * 86_400)
        let values = days.filter { $0.day > since && $0.day <= now && $0.value > 0 }.map(\.value).sorted()
        guard values.count >= minimumDays else { return nil }
        let mid = values.count / 2
        return values.count % 2 == 0 ? (values[mid - 1] + values[mid]) / 2 : values[mid]
    }
}
