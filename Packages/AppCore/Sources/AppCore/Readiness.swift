import Foundation

// Readiness follows docs/research/algorithms/READINESS.md (what is live and which numbers are our
// own choice: docs/research/algorithms/IMPLEMENTED_READINESS.md). It shows the components and simple
// rules, never a single opaque score, and it never talks about injury risk.

/// Morning check-in, five items on 1...5 where 5 is the best state
/// (fatigue, sleep quality, muscle soreness, stress, mood).
public struct WellnessEntry: Codable, Sendable, Hashable {
    public var day: Date
    public var fatigue: Int
    public var sleepQuality: Int
    public var soreness: Int
    public var stress: Int
    public var mood: Int
    /// Optional habit questions (Settings, off by default). They stay on the device and in backups.
    public var alcohol: AlcoholAmount?
    /// Coffee, energy drink or cola within about 9 hours of bedtime the day before.
    public var lateCaffeine: Bool?
    /// Stress outside football (work, school, home), 1...5 where 5 is calm like the other items.
    public var outsideStress: Int?
    /// "I feel ill" (cold, fever, stomach): the day stays out of every usual value and readiness says rest.
    public var ill: Bool?
    /// The level picked with "I feel ill" (IllnessReturn.swift); `nil` on days saved before the two levels.
    public var illness: IllnessLevel?
    /// Yesterday evening: ice bath, cold tub or cold plunge (not a cold shower). `nil` = not asked, never "no" (EveningContext.swift).
    public var coldWater: Bool?
    /// Yesterday evening: sauna. `nil` = not asked.
    public var sauna: Bool?
    /// The player tapped "My cycle affects me today". Only this tap is kept: no dates, no phase. `nil` = not tapped.
    public var cycleAffects: Bool?

    public init(day: Date, fatigue: Int, sleepQuality: Int, soreness: Int, stress: Int, mood: Int,
                alcohol: AlcoholAmount? = nil, lateCaffeine: Bool? = nil, outsideStress: Int? = nil, ill: Bool? = nil,
                illness: IllnessLevel? = nil, coldWater: Bool? = nil, sauna: Bool? = nil, cycleAffects: Bool? = nil) {
        self.day = day
        self.fatigue = fatigue
        self.sleepQuality = sleepQuality
        self.soreness = soreness
        self.stress = stress
        self.mood = mood
        self.alcohol = alcohol
        self.lateCaffeine = lateCaffeine
        self.outsideStress = outsideStress
        self.ill = ill
        self.illness = illness
        self.coldWater = coldWater
        self.sauna = sauna
        self.cycleAffects = cycleAffects
    }

    public var total: Int { fatigue + sleepQuality + soreness + stress + mood }

    var items: [Int] { [fatigue, sleepQuality, soreness, stress, mood] }
}

/// Total sleep time of the night that ended on `day`.
public struct SleepNight: Codable, Sendable, Hashable {
    public var day: Date
    /// Everything slept in the 24 hours up to the wake-up: the night plus naps since the previous one.
    public var asleepSeconds: Double
    /// The device that recorded the night; `nil` for demo data.
    public var source: HealthSource?
    /// When the last sleep interval of the night ended: the usual wake-up time comes from it.
    public var endedAt: Date?
    /// Stages of the main sleep; `nil` when the source wrote none (SleepStages.swift).
    public var stages: SleepStageBreakdown?
    /// The device the stages came from, when it is not the one whose sleep the night counts (decision Z10); `nil` without
    /// stages and in nights built before it existed.
    public var stageSource: HealthSource?
    /// When the first sleep of the night began: the fall-asleep time of the regularity comes from it. Not stored: nights are built
    /// from Health each time.
    public var startedAt: Date?
    /// The major version of the operating system that wrote the stages (`HealthSleepSample.osMajor`); the usual range of the stages
    /// starts a new series at each major version (SLEEP_STAGES.md 6.7). `nil` when Health does not tell.
    public var stagesOSMajor: Int?

    public init(day: Date, asleepSeconds: Double, source: HealthSource? = nil, endedAt: Date? = nil,
                stages: SleepStageBreakdown? = nil, stageSource: HealthSource? = nil, startedAt: Date? = nil,
                stagesOSMajor: Int? = nil) {
        self.day = day
        self.asleepSeconds = asleepSeconds
        self.source = source
        self.endedAt = endedAt
        self.stages = stages
        self.stageSource = stageSource
        self.startedAt = startedAt
        self.stagesOSMajor = stagesOSMajor
    }

    /// The device whose stages the night carries: `stageSource`, else the night's own source; `nil` without stages.
    public var stagesFrom: HealthSource? { stages == nil ? nil : stageSource ?? source }

    public var hours: Double { asleepSeconds / 3600 }

    var isUsable: Bool { asleepSeconds.isFinite && asleepSeconds >= 0 }

    /// Under 3 hours is a nap or a broken recording, not a night: the sleep need and the stages leave it out too.
    public var countsAsNight: Bool { isUsable && hours >= SleepPlanner.shortestCountedHours }
}

public struct DailyValue: Codable, Sendable, Hashable {
    public var day: Date
    public var value: Double

    public init(day: Date, value: Double) {
        self.day = day
        self.value = value
    }

    /// A value that is not a number would crash the screens that print it; such days are left out.
    var isUsable: Bool { value.isFinite }
}

public enum ComponentStatus: Sendable, Equatable {
    case normal
    /// Outside the everyday range but inside the player's own range for a known context, such as
    /// the day after a match. Counted as normal and shown with its reason.
    case expected
    case deviation
    case insufficientData
}

/// Which rule of a sign fired; the wording is in `ReadinessComponent.detail`.
public enum SignFinding: String, Sendable, Equatable {
    /// Check-in total, 7-day HRV or a night clearly below the player's usual.
    case belowUsual
    /// One check-in answer of 1–2 that is 2 points under its usual.
    case focalItem
    /// The day after a match, lower than the player's usual post-match dip.
    case belowPostMatch
    /// Inside the player's own range for the day after a match or the night after an evening match.
    case expectedAfterMatch
    /// 6 hours or less.
    case shortNight
    /// Three nights at least 3 hours short of the need.
    case sleepDebt
    /// HRV today and yesterday both well below the usual.
    case sharpDrop
    /// HRV above the usual range: shown, not counted.
    case aboveUsual
    /// Resting heart rate high on 2 of the last 3 days.
    case acuteRise
    /// 7-day resting heart rate above the usual range.
    case sustainedRise
}

public struct ReadinessComponent: Sendable, Equatable, Identifiable {
    public var id: String
    public var title: String
    public var status: ComponentStatus
    public var detail: String
    public var findings: [SignFinding]
    /// Shown with its values and the word "affected", without a colour, and not counted: the morning is marked (EveningContext.swift).
    public var affected: Bool

    public init(id: String, title: String, status: ComponentStatus, detail: String, findings: [SignFinding] = [],
                affected: Bool = false) {
        self.id = id
        self.title = title
        self.status = status
        self.detail = detail
        self.findings = findings
        self.affected = affected
    }

    public var hasVerdict: Bool { status != .insufficientData && !affected }
}

public enum ReadinessLevel: String, Sendable, Equatable {
    case green, orange, red, unknown
}

public struct Readiness: Sendable, Equatable {
    public var level: ReadinessLevel
    public var components: [ReadinessComponent]
    /// No check-in today: the colour stands on the other signs only.
    public var provisional: Bool
    /// The player marked today as ill: rest, whatever the signs say.
    public var ill: Bool
    /// Lines under the light: rest when ill, the likely shared cause, signs off for days, provisional, basis.
    public var notes: [String]

    public init(level: ReadinessLevel, components: [ReadinessComponent], provisional: Bool = false, ill: Bool = false,
                notes: [String] = []) {
        self.level = level
        self.components = components
        self.provisional = provisional
        self.ill = ill
        self.notes = notes
    }

    public var deviations: Int { components.filter { $0.status == .deviation }.count }
    /// Signs with a verdict, for "based on 3 of 4 signs".
    public var judged: Int { components.filter(\.hasVerdict).count }
}

/// Why the load card shows its numbers without "lighter", "usual" or "well above" (LOAD.md 3.2 pitfalls).
public enum LoadPause: Sendable, Equatable {
    /// Back after `days` (10 or more) without a session: the break pulled the usual week down, so the first weeks back
    /// would read as heavy. The comparison returns `daysLeft` days from today (14 days after the first session back).
    case afterBreak(days: Int, daysLeft: Int)
    /// The last session was `days` days ago, with 10 or more full days since: the break is still running, so the empty
    /// last week is not "lighter than usual" and the comparison returns two weeks after the return.
    case onBreak(days: Int)
    /// Every load of the usual weeks is an estimate: rate the sessions to compare (the completeness gate).
    case unratedUsual
}

/// The return after a break as a share of the player's usual week before it (research Dec 2026, topic 03, decision C8):
/// where the player is, not a prediction and not a limit.
public struct ReturnShare: Sendable, Equatable {
    /// The load of the last 7 days as a whole percent of `usualBefore`.
    public var percent: Int
    /// The mean 7-day load of the weeks before the break (`ReadinessCalculator.returnShare`).
    public var usualBefore: Double
}

/// The session load of the last 7 days compared with the player's usual 7 days. Descriptive only.
/// Rolling, not a calendar week, so Monday does not start again from zero.
public struct LoadTrend: Sendable, Equatable {
    /// Load of the last 7 days, today included: rated and estimated sessions and logged extras with an effort.
    public var lastSevenDays: Double
    /// Mean 7-day load of the 4 weeks before (days 8–35 back, not overlapping the last 7 days);
    /// `nil` until the history reaches that far.
    public var usual: Double?
    /// Sessions of the last 7 days whose load is an estimate (heart rate or duration, `LoadSource`): they count, and the
    /// card says "including estimate" (decision Z6, 4 Dec 2026).
    public var estimated: Int
    /// The same in the usual weeks (days 8–35 back).
    public var estimatedInUsual: Int
    /// Why the comparison is left out although the history is long enough (LOAD.md 3.2); `nil` when it is shown.
    public var pause: LoadPause?
    /// Sessions of the last 7 days whose rating was entered long after the session (`LateRating`): they count in full.
    public var lateRated: Int
    /// While the comparison pauses after a break: the last 7 days against the usual week before the break. Information only.
    public var returnShare: ReturnShare?

    public init(lastSevenDays: Double, usual: Double?, estimated: Int = 0, estimatedInUsual: Int = 0, pause: LoadPause? = nil,
                lateRated: Int = 0, returnShare: ReturnShare? = nil) {
        self.lastSevenDays = lastSevenDays
        self.usual = usual
        self.estimated = estimated
        self.estimatedInUsual = estimatedInUsual
        self.pause = pause
        self.lateRated = lateRated
        self.returnShare = returnShare
    }

    /// An estimate is inside a number the card shows: the last 7 days, or the usual week when there is one.
    public var includesEstimate: Bool { estimated > 0 || (usual != nil && estimatedInUsual > 0) }

    /// `nil` while learning, without a usual load and while the comparison pauses: nothing acts on it then.
    public var ratio: Double? {
        guard pause == nil, let usual, usual > 0 else { return nil }
        return lastSevenDays / usual
    }

    /// The usual week the rules may compare with (the day's budget, under-load); `nil` while the comparison pauses.
    public var comparableUsual: Double? { pause == nil ? usual : nil }

    /// Weeks until the usual week appears (`usual == nil`): the history has to reach back 28 days.
    public var learningWeeksLeft: Int?

    /// The ratio as the whole percent the screens show.
    public var percent: Int? {
        ratio.map { Int(($0 * 100).rounded()) }
    }

    public var isWellAbove: Bool { Self.isWellAbove(ratio: ratio) }

    /// Below the lighter-week band, on the whole percent shown.
    public var isWellBelow: Bool {
        guard let ratio else { return false }
        return (ratio * 100).rounded() < (ReadinessCalculator.wellBelowUsualLoad * 100).rounded()
    }

    /// What the load card says instead of the comparison while it pauses; `nil` when it does not pause.
    public func pauseSentence(language: AppLanguage = .current) -> String? {
        let t = L10n.insights(language)
        return switch pause {
        case .afterBreak(let days, let left)?:
            [t.ldAfterBreak(days, left), returnShare.map { L10n.srpe(language).returnShare($0.percent) }]
                .compactMap { $0 }.joined(separator: " ")
        case .onBreak(let days)?: t.ldOnBreak(days)
        case .unratedUsual?: t.ldUnratedUsual
        case nil: nil
        }
    }

    /// Judged on the whole percent the player reads, so "130 %" is never called well above "more than 130 %".
    public static func isWellAbove(ratio: Double?) -> Bool {
        guard let ratio else { return false }
        return (ratio * 100).rounded() > (ReadinessCalculator.wellAboveUsualLoad * 100).rounded()
    }
}

public enum ReadinessCalculator {
    // Check-in (READINESS.md 3.4)
    public static let wellnessWindowDays = 28
    public static let wellnessMinEntries = 10
    /// App default: the baseline covers at least two weekly cycles.
    public static let wellnessMinSpanDays = 14
    /// One standard deviation below the usual: where elite teams saw 3.5–8.9 % lower training output.
    public static let wellnessDeviationZ = -1.0
    /// App default (docs/research/algorithms/READINESS.md §3.4): a check-in is low only when it is at
    /// least this many points of the 5–25 total below the usual. It is also the floor of the standard
    /// deviation, so identical answers (SD 0) neither divide by zero nor make a drop impossible to flag.
    public static let wellnessMinimumDrop = 2.0
    /// App default: one item at this answer or lower, at least `wellnessMinimumDrop` under its own
    /// usual, is low on its own (soreness 1 with everything else as usual).
    public static let wellnessLowItem = 2
    /// The two days after a match have their own usual values.
    public static let postMatchDays = 2
    /// Earlier matches with a check-in on the same day after the match, before the post-match range counts.
    public static let postMatchMinMatches = 3

    // Sleep (3.3)
    public static let sleepWindowNights = 28
    public static let sleepMinNights = 14
    /// Consensus line for habitual sleep: shown as a trend, not judged night by night.
    public static let shortNightHours = 7.0
    /// 6 hours or less in 24 h: the acute sleep-loss definition of Craven 2022.
    public static let acuteShortNightHours = 6.0

    /// The one short-night rule for the sign, the day advice, the week plan and the library: 6 hours or less on the
    /// minutes the sentence shows (a night shown as "6 h 0 min" counts). Under 3 hours is no night at all.
    public static func isShortNight(_ hours: Double) -> Bool {
        hours >= SleepPlanner.shortestCountedHours && (hours * 60).rounded() <= acuteShortNightHours * 60
    }

    /// "Below usual": under 7 h and more than an hour under the median, both on the minutes the sentence shows, so a night
    /// shown as "7 h 0 min" is never called under 7 hours.
    public static func isBelowUsualNight(_ hours: Double, median: Double) -> Bool {
        let minutes = (hours * 60).rounded()
        return minutes < shortNightHours * 60 && minutes < (median * 60).rounded() - personalSleepMarginHours * 60
    }

    /// The hours of the night that ended on `day`; `nil` when there is none or only a nap or fragment under 3 hours.
    public static func lastNightHours(_ nights: [SleepNight], on day: Date, calendar: Calendar) -> Double? {
        nights.first { calendar.isStoredDay($0.day, sameDayAs: day) && $0.countsAsNight }?.hours
    }
    /// App default; studies give no personal threshold.
    public static let personalSleepMarginHours = 1.0
    public static let debtNights = 3
    /// App default: about 1 hour a night over three nights.
    public static let debtHours = 3.0
    /// Nights averaged for the habitual-sleep message.
    public static let habitualNights = 14
    public static let habitualMinNights = 10
    /// Earlier nights after evening matches before "a shorter night is usual for you" counts.
    public static let eveningMatchMinNights = 3
    /// App default: the smallest worthwhile change in sleep, 20 minutes.
    public static let sleepSWCHours = 1.0 / 3

    // Resting heart rate (3.2)
    public static let restingRecentDays = 7
    public static let restingRecentMin = 3
    public static let restingBaselineDays = 30
    public static let restingBaselineMin = 14
    /// The baseline ends this many days before today (days −37…−8).
    static let restingBaselineEnd = 8
    /// The 7-day average is off above median + max(1 spread, 3 bpm).
    public static let restingBandSD = 1.0
    public static let restingSustainedFloor = 3.0
    /// Quer 2020: an episode is more than 2 SD above the usual; 2 of the last 3 days must be.
    public static let restingAcuteSD = 2.0
    public static let restingAcuteDays = 3
    public static let restingAcuteHits = 2
    /// Apple's daily value is built from the day's inactive moments: today's counts only from 14:00.
    public static let appleRestingTodayHour = 14

    // HRV (3.1)
    public static let hrvRecentDays = 7
    public static let hrvRecentMin = 3
    /// Five days reflect the weekly mean (Flatt & Esco 2015).
    public static let hrvReliableMin = 5
    /// Baseline days −60…−8.
    public static let hrvBaselineDays = 60
    static let hrvBaselineEnd = 8
    public static let hrvBaselineMin = 14
    public static let hrvBaselineSpanDays = 21
    /// Normal band mean ± max(0.5 SD, 0.03 ln), as in the HRV-guided training trials.
    public static let hrvBandSD = 0.5
    public static let hrvBandFloor = 0.03
    /// Sharp drop: today and yesterday below mean − max(1 SD, 0.06 ln), adapted from Kiviniemi 2007.
    public static let hrvAcuteSD = 1.0
    public static let hrvAcuteFloor = 0.06

    /// App default for "well above your usual week"; a description of training, not a risk zone.
    public static let wellAboveUsualLoad = 1.3
    /// App default for "lighter than usual".
    public static let wellBelowUsualLoad = 0.7
    public static let loadRecentDays = 7
    /// The usual 7 days are the mean of this many weeks before the last 7 days.
    public static let loadUsualWeeks = 4

    // MARK: Check-in

    public static func wellness(today: Date, entries: [WellnessEntry], calendar: Calendar) -> ReadinessComponent {
        wellness(today: today, entries: entries, context: ReadinessContext(wellness: entries, calendar: calendar), calendar: calendar)
    }

    public static func wellness(today: Date, entries: [WellnessEntry], context: ReadinessContext,
                                calendar: Calendar, language: AppLanguage = .current) -> ReadinessComponent {
        let s = L10n.strings(language), r = L10n.readiness(language)
        let day = calendar.startOfDay(for: today)
        func component(_ status: ComponentStatus, _ detail: String, _ findings: [SignFinding] = []) -> ReadinessComponent {
            ReadinessComponent(id: "wellness", title: s.signCheckIn, status: status, detail: detail, findings: findings)
        }
        guard let entry = entries.first(where: { calendar.isStoredDay($0.day, sameDayAs: day) }) else {
            return component(.insufficientData, s.checkInMissing)
        }
        let baseline = wellnessBaselineEntries(day: day, entries: entries, context: context, calendar: calendar)
        let span = spanDays(baseline.map { Days.noon($0.day) }, calendar: calendar)
        guard baseline.count >= wellnessMinEntries, span >= wellnessMinSpanDays,
              let stats = Stats(baseline.map { Double($0.total) }) else {
            let detail = baseline.count < wellnessMinEntries
                ? s.checkInLearning(entry.total, baseline.count, wellnessMinEntries)
                : r.checkInLearningSpan(entry.total, span, wellnessMinSpanDays)
            return component(.insufficientData, detail)
        }
        let total = Double(entry.total)
        let usual = Int(stats.mean.rounded())
        let belowUsual = total - stats.mean <= -wellnessDropMargin(stats.sd)

        if let offset = context.daysAfterMatch(day, calendar: calendar) {
            let history = postMatchTotals(offset: offset, before: day, entries: entries, context: context, calendar: calendar)
            if history.count >= postMatchMinMatches, let past = Stats(history) {
                let margin = wellnessDropMargin(past.sd)
                // Totals are whole points: the range quoted is the totals that count as expected, so a total
                // below it never reads as inside it.
                let floor = past.mean - margin - 1e-9, ceiling = past.mean + margin + 1e-9
                let low = max(5, Int(floor.rounded(.up))), high = min(25, Int(ceiling.rounded(.down)))
                if !belowUsual {
                    return component(.normal, s.checkInDetail(entry.total, usual, nil))
                }
                if total >= floor {
                    return component(.expected, r.checkInExpectedAfterMatch(entry.total, low, high, offset), [.expectedAfterMatch])
                }
                return component(.deviation, r.checkInBelowPostMatch(entry.total, low, high, offset) + lowestNote(entry, language),
                                 [.belowPostMatch])
            }
            let detail = s.checkInDetail(entry.total, usual, belowUsual ? worstItem(entry, language) : nil) + " " + r.playedDaysAgo(offset)
            return component(belowUsual ? .deviation : .normal, detail, belowUsual ? [.belowUsual] : [])
        }

        if belowUsual {
            return component(.deviation, s.checkInDetail(entry.total, usual, worstItem(entry, language)), [.belowUsual])
        }
        if let focal = focalItem(entry, baseline: baseline, language: language) {
            return component(.deviation, r.checkInFocal(focal.name, focal.value, focal.usual), [.focalItem])
        }
        return component(.normal, s.checkInDetail(entry.total, usual, nil))
    }

    /// The drop that counts: at least one standard deviation and at least 2 points.
    static func wellnessDropMargin(_ sd: Double) -> Double {
        max(-wellnessDeviationZ * sd, wellnessMinimumDrop)
    }

    /// Totals on the same day after earlier matches, ill mornings left out. Oldest match first: the set's own order
    /// changes with each launch's hash seed and would move the last digits of the mean and SD (PERFORMANCE.md V7).
    static func postMatchTotals(offset: Int, before day: Date, entries: [WellnessEntry], context: ReadinessContext,
                                calendar: Calendar) -> [Double] {
        let byDay = Dictionary(entries.map { (calendar.storedDay($0.day), $0) }, uniquingKeysWith: { a, _ in a })
        return context.matchDays.sorted().compactMap { match -> Double? in
            guard let morning = calendar.date(byAdding: .day, value: offset, to: match), morning < day,
                  let entry = byDay[morning], entry.ill != true else { return nil }
            return Double(entry.total)
        }
    }

    /// An answer of 1–2 that is at least 2 points under that answer's usual (median).
    private static func focalItem(_ entry: WellnessEntry, baseline: [WellnessEntry],
                                  language: AppLanguage) -> (name: String, value: Int, usual: Int)? {
        let names = itemNames(language)
        let candidates = entry.items.indices.compactMap { index -> (name: String, value: Int, usual: Int, gap: Double)? in
            let value = entry.items[index]
            guard value <= wellnessLowItem, let median = Stats.median(baseline.map { Double($0.items[index]) }),
                  median - Double(value) >= wellnessMinimumDrop else { return nil }
            return (names[index], value, Int(median.rounded()), median - Double(value))
        }
        return candidates.max { $0.gap < $1.gap }.map { ($0.name, $0.value, $0.usual) }
    }

    // MARK: Sleep

    public static func sleep(today: Date, nights: [SleepNight], calendar: Calendar) -> ReadinessComponent {
        sleep(today: today, nights: nights, wellness: [], context: .none, calendar: calendar)
    }

    public static func sleep(today: Date, nights: [SleepNight], wellness: [WellnessEntry], context: ReadinessContext,
                             calendar: Calendar, language: AppLanguage = .current) -> ReadinessComponent {
        let s = L10n.strings(language), r = L10n.readiness(language)
        let day = calendar.startOfDay(for: today)
        let nights = nights.filter(\.countsAsNight)
        guard let night = nights.first(where: { calendar.isStoredDay($0.day, sameDayAs: day) }) else {
            return ReadinessComponent(id: "sleep", title: s.signSleep, status: .insufficientData, detail: s.sleepMissing)
        }
        // A night the player marked stays out of the usual values and is not compared with them; 6 hours or less is still a
        // short night and the hours it lacked still count (SLEEP_STAGES.md 6.8).
        let marked = context.isUnusualNight(night.day, calendar: calendar)
        let verdict = sleepVerdict(day: day, nights: nights, wellness: wellness, context: context, calendar: calendar)
        let hoursText = { (hours: Double) in Self.hoursText(hours, language: language) }
        let last = hoursText(night.hours)
        let usual = marked ? nil : verdict.median.map { hoursText($0) }
        var detail: String
        let evening = verdict.eveningRange.map { (hoursText($0.lowerBound), hoursText($0.upperBound)) } ?? (last, last)
        switch verdict.status {
        case .expected:
            detail = r.sleepExpectedAfterEveningMatch(last, evening.0, evening.1)
        case .deviation where verdict.findings.contains(.expectedAfterMatch):
            detail = r.sleepExpectedAfterEveningMatch(last, evening.0, evening.1) + " "
                + r.sleepDebtAfterEveningMatch(hoursText(verdict.debt), hoursText(verdict.need))
        case .deviation where verdict.findings.contains(.shortNight):
            detail = r.sleepShortNight(last, usual)
        case .deviation where verdict.findings.contains(.belowUsual):
            detail = s.sleepDetail(last, usual)
        case .deviation:
            detail = r.sleepDebt(last, hoursText(verdict.debt), hoursText(verdict.need))
        default:
            detail = s.sleepDetail(last, usual)
        }
        if marked { detail += " " + L10n.sleepProfile(language).markedNight }
        return ReadinessComponent(id: "sleep", title: s.signSleep, status: verdict.status,
                                  detail: withSource(detail.singleFullStops, night.source, language: language), findings: verdict.findings)
    }

    struct SleepVerdict {
        var status: ComponentStatus
        var findings: [SignFinding]
        var median: Double?
        var need: Double
        var debt: Double
        var eveningRange: ClosedRange<Double>?
    }

    /// The same rules for the Today verdict and the Recovery chart.
    static func sleepVerdict(day: Date, nights: [SleepNight], wellness: [WellnessEntry], context: ReadinessContext,
                             calendar: Calendar) -> SleepVerdict {
        let nights = nights.filter(\.countsAsNight)
        let byDay = Dictionary(nights.map { (calendar.storedDay($0.day), $0.hours) }, uniquingKeysWith: max)
        let hours = byDay[day] ?? 0
        let median = sleepMedian(day: day, nights: nights, context: context, calendar: calendar)
        let need = SleepPlanner.need(nights: nights, wellness: wellness, today: day, calendar: calendar, context: context).hours
        let debt = (0..<debtNights).reduce(0.0) { sum, back in
            guard let date = calendar.date(byAdding: .day, value: -back, to: day), let tst = byDay[date] else { return sum }
            return sum + max(0, need - tst)
        }
        var findings: [SignFinding] = []
        // On the minutes the sentence shows: a night shown as "6 h 0 min" is 6 hours or less.
        if isShortNight(hours) { findings.append(.shortNight) }
        // A night the player marked is not compared with the usual nights (decision P22).
        if let median, !context.isUnusualNight(day, calendar: calendar), isBelowUsualNight(hours, median: median) {
            findings.append(.belowUsual)
        }
        if debt >= debtHours - 1e-9 { findings.append(.sleepDebt) }
        guard !findings.isEmpty else {
            return SleepVerdict(status: .normal, findings: [], median: median, need: need, debt: debt)
        }
        if context.followsEveningMatch(day, calendar: calendar) {
            let earlier = nights.filter {
                let d = calendar.storedDay($0.day)
                return d < day && context.followsEveningMatch(d, calendar: calendar) && !context.illDays.contains(d)
                    && !context.isUnusualNight(d, calendar: calendar)
            }.map(\.hours)
            if earlier.count >= eveningMatchMinNights, let stats = Stats(earlier) {
                let margin = max(stats.sd, sleepSWCHours)
                if hours >= stats.mean - margin {
                    let range = (stats.mean - margin)...(stats.mean + margin)
                    // The evening match explains last night, not the nights before it: the 3-night debt still counts (Z2).
                    if findings.contains(.sleepDebt) {
                        return SleepVerdict(status: .deviation, findings: [.expectedAfterMatch, .sleepDebt], median: median, need: need,
                                            debt: debt, eveningRange: range)
                    }
                    return SleepVerdict(status: .expected, findings: [.expectedAfterMatch], median: median, need: need, debt: debt,
                                        eveningRange: range)
                }
            }
        }
        return SleepVerdict(status: .deviation, findings: findings, median: median, need: need, debt: debt)
    }

    /// "Last night 7 h 24 min (source: Oura)." when the night is not from Apple Watch.
    static func withSource(_ sentence: String, _ source: HealthSource?, language: AppLanguage = .current) -> String {
        guard let source, !source.isAppleWatch else { return sentence }
        let note = "(\(L10n.strings(language).healthSource(source.name)))"
        guard sentence.hasSuffix(".") else { return sentence + " " + note }
        return String(sentence.dropLast()) + " " + note + "."
    }

    // MARK: Resting heart rate

    public static func restingHeartRate(today: Date, days: [DailyValue], calendar: Calendar) -> ReadinessComponent {
        restingHeartRate(today: today, apple: days, strap: [], context: .none, calendar: calendar)
    }

    /// The strap's morning heart rate when the player measures it, otherwise Apple Health's daily value;
    /// the two never share a baseline.
    public static func restingHeartRate(today: Date, apple: [DailyValue], strap: [DailyValue], context: ReadinessContext,
                                        calendar: Calendar, language: AppLanguage = .current,
                                        withCause: Bool = true) -> ReadinessComponent {
        let s = L10n.strings(language), r = L10n.readiness(language)
        let source = restingSource(today: today, apple: apple, strap: strap, context: context, calendar: calendar)
        let day = calendar.startOfDay(for: today)
        guard let verdict = restingVerdict(day: day, values: source.values, context: context, calendar: calendar) else {
            return ReadinessComponent(id: "restingHR", title: s.signRestingHeartRate, status: .insufficientData,
                                      detail: s.restingLearning)
        }
        var detail: String
        if verdict.findings.contains(.acuteRise) {
            let q = quote([verdict.acutePeak ?? verdict.latest], against: verdict.band, language: language)
            detail = r.restingAcute(q.values[0], verdict.acuteHits, q.low, q.high)
            if withCause { detail += " " + r.restingAcuteCause }
        } else {
            let q = quote([verdict.mean], against: verdict.band, language: language)
            detail = verdict.findings.contains(.sustainedRise) ? r.restingSustained(q.values[0], q.low, q.high)
                : r.restingNormal(q.values[0], q.low, q.high)
        }
        if source.isStrap { detail += " " + r.restingFromStrap }
        return ReadinessComponent(id: "restingHR", title: s.signRestingHeartRate,
                                  status: verdict.findings.isEmpty ? .normal : .deviation, detail: detail, findings: verdict.findings)
    }

    struct RestingSource {
        var values: [DailyValue]
        var isStrap: Bool
    }

    /// Apple's value for today only from 14:00: before that it rests on a few morning readings.
    static func appleRestingUsable(_ values: [DailyValue], now: Date, calendar: Calendar) -> [DailyValue] {
        guard calendar.component(.hour, from: now) < appleRestingTodayHour else { return values }
        let today = calendar.startOfDay(for: now)
        return values.filter { calendar.storedDay($0.day) != today }
    }

    static func restingSource(today: Date, apple: [DailyValue], strap: [DailyValue], context: ReadinessContext,
                              calendar: Calendar) -> RestingSource {
        let day = calendar.startOfDay(for: today)
        if !strap.isEmpty, restingVerdict(day: day, values: strap, context: context, calendar: calendar) != nil {
            return RestingSource(values: strap, isStrap: true)
        }
        return RestingSource(values: appleRestingUsable(apple, now: today, calendar: calendar), isStrap: false)
    }

    struct RestingVerdict {
        var mean: Double
        var median: Double
        var spread: Double
        var latest: Double
        var acuteHits: Int
        var findings: [SignFinding]
        /// The highest of the days above the acute line.
        var acutePeak: Double?

        var band: ClosedRange<Double> { ReadinessCalculator.restingBand(median: median, spread: spread) }

        /// The acute rule's line: median + max(2 spreads, 3 bpm).
        var acuteLine: Double {
            median + max(ReadinessCalculator.restingAcuteSD * spread, ReadinessCalculator.restingSustainedFloor)
        }
    }

    /// The sustained rule's band: median ± max(1 spread, 3 bpm).
    static func restingBand(median: Double, spread: Double) -> ClosedRange<Double> {
        let margin = max(restingBandSD * spread, restingSustainedFloor)
        return (median - margin)...(median + margin)
    }

    static func restingVerdict(day: Date, values: [DailyValue], context: ReadinessContext, calendar: Calendar) -> RestingVerdict? {
        let windows = restingWindows(day: day, days: values, context: context, calendar: calendar)
        guard windows.recent.count >= restingRecentMin, windows.baseline.count >= restingBaselineMin,
              let mean = Stats(windows.recent.map(\.value))?.mean, let median = Stats.median(windows.baseline),
              let latest = windows.recent.max(by: { $0.day < $1.day }) else { return nil }
        let spread = Stats.robustSpread(windows.baseline)
        var verdict = RestingVerdict(mean: mean, median: median, spread: spread, latest: latest.value, acuteHits: 0, findings: [])
        let end = calendar.storedDay(latest.day)
        let acuteStart = calendar.date(byAdding: .day, value: -(restingAcuteDays - 1), to: end) ?? end
        let acute = windows.recent.filter { Days.noon($0.day) >= acuteStart && $0.value > verdict.acuteLine }
        verdict.acuteHits = acute.count
        verdict.acutePeak = acute.map(\.value).max()
        if verdict.acuteHits >= restingAcuteHits { verdict.findings.append(.acuteRise) }
        if mean > verdict.band.upperBound { verdict.findings.append(.sustainedRise) }
        return verdict
    }

    // MARK: HRV

    /// Morning lnRMSSD from a chest strap. `nil` for players who never measure, so the
    /// component only appears for those who do.
    public static func hrv(today: Date, values: [DailyValue], calendar: Calendar) -> ReadinessComponent? {
        hrv(today: today, values: values, context: .none, calendar: calendar)
    }

    public static func hrv(today: Date, values: [DailyValue], context: ReadinessContext, calendar: Calendar,
                           language: AppLanguage = .current) -> ReadinessComponent? {
        guard !values.isEmpty else { return nil }
        let s = L10n.strings(language), r = L10n.readiness(language)
        let day = calendar.startOfDay(for: today)
        func component(_ status: ComponentStatus, _ detail: String, _ findings: [SignFinding] = []) -> ReadinessComponent {
            ReadinessComponent(id: "hrv", title: s.signHRV, status: status, detail: detail, findings: findings)
        }
        let windows = hrvWindows(day: day, values: values, context: context, calendar: calendar)
        guard let usual = hrvBaseline(windows.baseline, calendar: calendar) else {
            let span = spanDays(windows.baseline.map { Days.noon($0.day) }, calendar: calendar)
            let detail = windows.baseline.count >= hrvBaselineMin
                ? r.hrvLearningSpan(span, hrvBaselineSpanDays)
                : s.hrvLearning(windows.recent.count, hrvRecentMin, windows.baseline.count, hrvBaselineMin)
            return component(.insufficientData, detail)
        }
        let ms = { (ln: Double) in Int(exp(ln).rounded()) }
        guard windows.recent.count >= hrvRecentMin, let now = Stats(windows.recent.map(\.value)) else {
            let last = values.filter { calendar.storedDay($0.day) <= day }.max { $0.day < $1.day }
            return component(.insufficientData, r.hrvNotEnoughThisWeek(windows.recent.count, hrvRecentMin, last.map { ms($0.value) }))
        }
        let verdict = hrvVerdict(day: day, mean: now.mean, recent: windows.recent, usual: usual, calendar: calendar)
        let band = exp(usual.band.lowerBound)...exp(usual.band.upperBound)
        var detail: String
        if verdict.findings.contains(.sharpDrop) && !verdict.findings.contains(.belowUsual),
           let today = verdict.today, let yesterday = verdict.yesterday {
            let q = quote([exp(today), exp(yesterday)], against: band, language: language)
            detail = r.hrvSharpDrop(q.values[0], q.values[1], q.low, q.high)
        } else {
            let q = quote([exp(now.mean)], against: band, language: language)
            if verdict.findings.contains(.belowUsual) {
                detail = r.hrvLow(q.values[0], q.low, q.high)
                if verdict.findings.contains(.sharpDrop) { detail += " " + r.hrvAlsoSharpDrop }
            } else if verdict.findings.contains(.aboveUsual) {
                detail = r.hrvHigh(q.values[0], q.low, q.high)
            } else {
                detail = r.hrvNormal(q.values[0], q.low, q.high)
            }
        }
        if windows.recent.count < hrvReliableMin { detail += " " + r.hrvFewThisWeek(windows.recent.count, hrvReliableMin) }
        let off = verdict.findings.contains(.belowUsual) || verdict.findings.contains(.sharpDrop)
        return component(off ? .deviation : .normal, detail, verdict.findings)
    }

    struct HRVBaseline {
        var mean: Double
        var sd: Double

        var halfBand: Double { max(ReadinessCalculator.hrvBandSD * sd, ReadinessCalculator.hrvBandFloor) }
        var band: ClosedRange<Double> { (mean - halfBand)...(mean + halfBand) }
        var acuteLine: Double { mean - max(ReadinessCalculator.hrvAcuteSD * sd, ReadinessCalculator.hrvAcuteFloor) }
    }

    /// Mean and SD once there are 14 values spanning 21 days.
    static func hrvBaseline(_ values: [DailyValue], calendar: Calendar) -> HRVBaseline? {
        guard values.count >= hrvBaselineMin, spanDays(values.map { Days.noon($0.day) }, calendar: calendar) >= hrvBaselineSpanDays,
              let stats = Stats(values.map(\.value)) else { return nil }
        return HRVBaseline(mean: stats.mean, sd: stats.sd)
    }

    struct HRVVerdict {
        var findings: [SignFinding]
        var today: Double?
        var yesterday: Double?
    }

    static func hrvVerdict(day: Date, mean: Double, recent: [DailyValue], usual: HRVBaseline, calendar: Calendar) -> HRVVerdict {
        let byDay = Dictionary(recent.map { (calendar.storedDay($0.day), $0.value) }, uniquingKeysWith: { a, _ in a })
        let today = byDay[day]
        let yesterday = calendar.date(byAdding: .day, value: -1, to: day).flatMap { byDay[$0] }
        var findings: [SignFinding] = []
        if mean < usual.band.lowerBound { findings.append(.belowUsual) }
        if let today, let yesterday, today < usual.acuteLine, yesterday < usual.acuteLine { findings.append(.sharpDrop) }
        if mean > usual.band.upperBound { findings.append(.aboveUsual) }
        return HRVVerdict(findings: findings, today: today, yesterday: yesterday)
    }

    // MARK: Baseline windows, shared with RecoveryTrends and PersonalInsights so they agree with the verdict.

    static func wellnessBaseline(day: Date, entries: [WellnessEntry], context: ReadinessContext? = nil, calendar: Calendar) -> [Double] {
        wellnessBaselineEntries(day: day, entries: entries, context: context ?? ReadinessContext(wellness: entries, calendar: calendar),
                                calendar: calendar).map { Double($0.total) }
    }

    /// The check-ins the usual is computed from: the last 28 days without the two days after a
    /// match and without ill days. PersonalInsights also reads their single items.
    static func wellnessBaselineEntries(day: Date, entries: [WellnessEntry], context: ReadinessContext,
                                        calendar: Calendar) -> [WellnessEntry] {
        let windowStart = calendar.date(byAdding: .day, value: -wellnessWindowDays, to: day) ?? day
        return entries.filter {
            let noon = Days.noon($0.day)
            return noon >= windowStart && noon < day && $0.ill != true && context.daysAfterMatch(noon, calendar: calendar) == nil
        }
    }

    /// Median of the previous nights without ill nights, once there are enough of them.
    static func sleepMedian(day: Date, nights: [SleepNight], context: ReadinessContext = .none, calendar: Calendar) -> Double? {
        let windowStart = calendar.date(byAdding: .day, value: -sleepWindowNights, to: day) ?? day
        let baseline = nights.filter {
            let noon = Days.noon($0.day)
            return $0.countsAsNight && noon >= windowStart && noon < day && !context.isIll(noon, calendar: calendar)
                && !context.isUnusualNight(noon, calendar: calendar)
        }.map(\.hours)
        return baseline.count >= sleepMinNights ? Stats.median(baseline) : nil
    }

    /// The last 7 days up to `day` and the baseline days −37…−8 without ill days.
    static func restingWindows(day: Date, days: [DailyValue], context: ReadinessContext = .none,
                               calendar: Calendar) -> (recent: [DailyValue], baseline: [Double]) {
        let w = restingWindowsChecked(day: day, days: days, context: context, calendar: calendar)
        return (w.recent, w.baseline.map(\.value))
    }

    static func restingWindowsChecked(day: Date, days: [DailyValue], context: ReadinessContext,
                                      calendar: Calendar) -> (recent: [DailyValue], baseline: [DailyValue], guardKeptMarked: Bool) {
        windows(day: day, values: days, recentDays: restingRecentDays, baselineEnd: restingBaselineEnd,
                baselineDays: restingBaselineDays, context: context, calendar: calendar) { $0.count >= restingBaselineMin }
    }

    /// The last 7 days up to `day` and the baseline days −60…−8 without ill days.
    static func hrvWindows(day: Date, values: [DailyValue], context: ReadinessContext = .none,
                           calendar: Calendar) -> (recent: [DailyValue], baseline: [DailyValue]) {
        let w = hrvWindowsChecked(day: day, values: values, context: context, calendar: calendar)
        return (w.recent, w.baseline)
    }

    static func hrvWindowsChecked(day: Date, values: [DailyValue], context: ReadinessContext,
                                  calendar: Calendar) -> (recent: [DailyValue], baseline: [DailyValue], guardKeptMarked: Bool) {
        windows(day: day, values: values, recentDays: hrvRecentDays, baselineEnd: hrvBaselineEnd,
                baselineDays: hrvBaselineDays - hrvBaselineEnd + 1, context: context, calendar: calendar) {
            $0.count >= hrvBaselineMin && spanDays($0.map { Days.noon($0.day) }, calendar: calendar) >= hrvBaselineSpanDays
        }
    }

    /// The baseline leaves out ill days and marked mornings (`ReadinessContext.affectedDays`). The guard: when leaving the
    /// marked mornings out would drop the baseline below what `reachesUsual` asks, they stay in (`guardKeptMarked`).
    private static func windows(day: Date, values: [DailyValue], recentDays: Int, baselineEnd: Int, baselineDays: Int,
                                context: ReadinessContext, calendar: Calendar, reachesUsual: ([DailyValue]) -> Bool)
        -> (recent: [DailyValue], baseline: [DailyValue], guardKeptMarked: Bool) {
        guard let recentStart = calendar.date(byAdding: .day, value: -(recentDays - 1), to: day),
              let end = calendar.date(byAdding: .day, value: 1, to: day),
              let last = calendar.date(byAdding: .day, value: -baselineEnd, to: day),
              let lastEnd = calendar.date(byAdding: .day, value: 1, to: last),
              let first = calendar.date(byAdding: .day, value: -(baselineDays - 1), to: last) else { return ([], [], false) }
        let recent = values.filter { Days.noon($0.day) >= recentStart && Days.noon($0.day) < end }
        let wellDays = values.filter {
            let noon = Days.noon($0.day)
            return noon >= first && noon < lastEnd && !context.isIll(noon, calendar: calendar)
        }
        guard !context.affectedDays.isEmpty else { return (recent, wellDays, false) }
        let unmarked = wellDays.filter { !context.isAffected(Days.noon($0.day), calendar: calendar) }
        guard unmarked.count < wellDays.count, reachesUsual(wellDays), !reachesUsual(unmarked) else { return (recent, unmarked, false) }
        return (recent, wellDays, true)
    }

    /// Days from the first to the last date, both included.
    static func spanDays(_ days: [Date], calendar: Calendar) -> Int {
        guard let first = days.min(), let last = days.max() else { return 0 }
        return (calendar.dateComponents([.day], from: calendar.startOfDay(for: first), to: calendar.startOfDay(for: last)).day ?? 0) + 1
    }

    // MARK: Light

    /// Green with no deviation, orange with one, red with two or more; only components with data count.
    /// `evaluate` adds the context lines and the ill-day rule.
    public static func readiness(_ components: [ReadinessComponent]) -> Readiness {
        let known = components.filter(\.hasVerdict)
        let level: ReadinessLevel
        if known.isEmpty {
            level = .unknown
        } else {
            switch known.filter({ $0.status == .deviation }).count {
            case 0: level = .green
            case 1: level = .orange
            default: level = .red
            }
        }
        return Readiness(level: level, components: components)
    }

    /// The load card (LOAD.md 3.2 D(day), 3.7; decision Z6, 4 Dec 2026): the last 7 days (today included) against the mean
    /// 7-day load of days 8–35 back, from every session in its channels, rated or estimated (`LoadCalibration.load`), and
    /// every logged extra with an effort, each on the day it started. These are the loads the under-load check reads
    /// (`TrainingMemory.loads`), so the card and the advice quote the same numbers. `activity` dates every logged session,
    /// extras without an effort included: the learning weeks and the break pause read it (decision Z7).
    public static func loadTrend(loads: [SessionLoad], activity: [Date], now: Date,
                                 calendar: Calendar = Trends.weekCalendar()) -> LoadTrend {
        let today = calendar.startOfDay(for: now)
        guard let recentStart = calendar.date(byAdding: .day, value: -(loadRecentDays - 1), to: today),
              let recentEnd = calendar.date(byAdding: .day, value: 1, to: today),
              let usualStart = calendar.date(byAdding: .day, value: -7 * loadUsualWeeks, to: recentStart),
              let firstUsualWeekEnd = calendar.date(byAdding: .day, value: 7, to: usualStart) else {
            return LoadTrend(lastSevenDays: 0, usual: nil)
        }
        let recent = loads.filter { $0.start >= recentStart && $0.start < recentEnd }
        let lastSevenDays = recent.reduce(0) { $0 + $1.load }
        let estimated = recent.filter(\.isEstimated).count
        let lateRated = recent.filter(\.ratedLate).count
        // The usual needs history in all four weeks, the first one included.
        guard let first = activity.min(), first < firstUsualWeekEnd else {
            var learning = LoadTrend(lastSevenDays: lastSevenDays, usual: nil, estimated: estimated, lateRated: lateRated)
            let firstDay = activity.min().map { calendar.startOfDay(for: $0) } ?? today
            let daysLeft = (calendar.dateComponents([.day], from: today, to: firstDay).day ?? 0) + 7 * loadUsualWeeks
            learning.learningWeeksLeft = max(1, (daysLeft + 6) / 7)
            return learning
        }
        let inUsualWeeks = loads.filter { $0.start >= usualStart && $0.start < recentStart }
        let usualLoad = inUsualWeeks.reduce(0) { $0 + $1.load }
        let detail = loadPauseDetail(activity.filter { $0 < recentEnd }, today: today, calendar: calendar)
        var pause = detail?.pause
        if pause == nil && !inUsualWeeks.isEmpty && inUsualWeeks.allSatisfy(\.isEstimated) { pause = .unratedUsual }
        var share: ReturnShare?
        if case .afterBreak? = pause, let before = detail?.dayBeforeBreak {
            share = returnShare(loads: loads, activity: activity, dayBeforeBreak: before, lastSevenDays: lastSevenDays, calendar: calendar)
        }
        return LoadTrend(lastSevenDays: lastSevenDays, usual: usualLoad / Double(loadUsualWeeks), estimated: estimated,
                         estimatedInUsual: inUsualWeeks.filter(\.isEstimated).count, pause: pause, lateRated: lateRated,
                         returnShare: share)
    }

    /// Weeks of the player's usual week before a break, at most (as the usual week of the load card, `loadUsualWeeks`).
    static let returnWeeks = loadUsualWeeks
    /// Days of history before the break needed for a usual week to show a share: our choice, two full weeks.
    static let returnMinimumDays = 14

    /// The last 7 days as a share of the mean 7-day load over the (at most) four weeks ending on `dayBeforeBreak`; `nil`
    /// with less than `returnMinimumDays` of history before the break or no load in it.
    static func returnShare(loads: [SessionLoad], activity: [Date], dayBeforeBreak: Date, lastSevenDays: Double,
                            calendar: Calendar) -> ReturnShare? {
        guard let first = activity.min(), let end = calendar.date(byAdding: .day, value: 1, to: dayBeforeBreak) else { return nil }
        let history = (calendar.dateComponents([.day], from: calendar.startOfDay(for: first), to: end).day ?? 0)
        let days = min(7 * returnWeeks, history)
        guard days >= returnMinimumDays, let start = calendar.date(byAdding: .day, value: -days, to: end) else { return nil }
        let total = loads.filter { $0.start >= start && $0.start < end }.reduce(0) { $0 + $1.load }
        let usual = total / Double(days) * 7
        guard usual > 0 else { return nil }
        return ReturnShare(percent: Int((lastSevenDays / usual * 100).rounded()), usualBefore: usual)
    }

    /// The same from summaries and the activity log: each recent summary in its channels with `calibration`, the extras
    /// through `WorkoutLoad.sessionLoads`. The weekly teaser and the plan anchor use it.
    public static func loadTrend(_ summaries: [SessionSummary], calibration: LoadCalibration, extras: [ActivityLogEntry],
                                 now: Date, calendar: Calendar = Trends.weekCalendar()) -> LoadTrend {
        let since = now.addingTimeInterval(-40 * 86_400)
        let extraLoads = WorkoutLoad.sessionLoads(extras)
        let activity = summaries.map(\.startDate) + extras.filter(\.done).map { $0.day(in: calendar) }
        let trend = loadTrend(loads: summaries.filter { $0.startDate >= since }.map(calibration.load) + extraLoads,
                              activity: activity, now: now, calendar: calendar)
        // The weeks before a break lie further back than the window: the share needs them.
        guard case .afterBreak? = trend.pause else { return trend }
        return loadTrend(loads: summaries.map(calibration.load) + extraLoads, activity: activity, now: now, calendar: calendar)
    }

    /// The typical calibration and no extras: for inputs without the app's calibration (the load insight built from
    /// sessions only, tests).
    static func loadTrend(_ summaries: [SessionSummary], now: Date, calendar: Calendar = Trends.weekCalendar()) -> LoadTrend {
        loadTrend(summaries, calibration: LoadCalibration(), extras: [], now: now, calendar: calendar)
    }

    /// LOAD.md 3.2 pitfall (inferred there): a gap of this many days without a session pulls the usual week down ...
    public static let loadBreakDays = 10
    /// ... so the wording is left out for this many days after the first session back.
    public static let loadAfterBreakDays = 14

    /// The break still running after 10+ full days without a session; or the last return after one, while it is less
    /// than 14 days ago.
    static func loadPause(_ activity: [Date], today: Date, calendar: Calendar) -> LoadPause? {
        loadPauseDetail(activity, today: today, calendar: calendar)?.pause
    }

    /// `loadPause` and, after a break, the last day with a session before it.
    static func loadPauseDetail(_ activity: [Date], today: Date, calendar: Calendar) -> (pause: LoadPause, dayBeforeBreak: Date?)? {
        let days = Set(activity.map { calendar.startOfDay(for: $0) }).sorted()
        func count(_ from: Date, _ to: Date) -> Int { calendar.dateComponents([.day], from: from, to: to).day ?? 0 }
        guard let last = days.last else { return nil }
        let idle = count(last, today)
        // Today is not over: it starts counting once a session today would come back after the same gap, so the card
        // does not switch from the break to "lighter than usual" when that session arrives.
        if idle - 1 >= loadBreakDays { return (.onBreak(days: idle), nil) }
        var i = days.count - 1
        while i > 0 {
            let back = days[i]
            let since = count(back, today)
            guard since < loadAfterBreakDays else { break }
            let gap = count(days[i - 1], back) - 1
            if gap >= loadBreakDays { return (.afterBreak(days: gap, daysLeft: loadAfterBreakDays - since), days[i - 1]) }
            i -= 1
        }
        return nil
    }

    static func itemNames(_ language: AppLanguage) -> [String] {
        let s = L10n.strings(language)
        return [s.itemFatigue, s.itemSleepQuality, s.itemSoreness, s.itemStress, s.itemMood]
    }

    private static func worstItem(_ e: WellnessEntry, _ language: AppLanguage) -> String {
        let items = e.items
        guard let index = items.indices.min(by: { items[$0] < items[$1] }) else { return "" }
        return itemNames(language)[index]
    }

    private static func lowestNote(_ e: WellnessEntry, _ language: AppLanguage) -> String {
        let items = e.items
        guard let index = items.indices.min(by: { items[$0] < items[$1] }) else { return "" }
        return " " + L10n.readiness(language).checkInLowestItem(itemNames(language)[index], items[index])
    }

    /// Values and the usual range as a sentence quotes them: whole numbers, or one decimal when whole
    /// numbers would put a value on the other side of the range than the verdict does (an average of 57.4
    /// above a range ending at 57.2 must not read "57, above your usual 51–57"). Closer than that, two
    /// decimals rounded away from the bound, so the order always shows. The values lie on one side.
    static func quote(_ values: [Double], against band: ClosedRange<Double>,
                      language: AppLanguage) -> (values: [String], low: String, high: String) {
        let q = quoteNumbers(values, against: band)
        let text = { (value: Double) in q.digits == 0 ? "\(Int(value))" : Format.number(value, digits: q.digits, language: language) }
        return (q.values.map(text), text(q.band.lowerBound), text(q.band.upperBound))
    }

    /// The numbers behind `quote`, already rounded to `digits` decimals: from `minimumDigits` up to one
    /// decimal, else two rounded away from the bound.
    static func quoteNumbers(_ values: [Double], against band: ClosedRange<Double>,
                             minimumDigits: Int = 0) -> (values: [Double], band: ClosedRange<Double>, digits: Int) {
        func side(_ value: Double, _ low: Double, _ high: Double) -> Int { value < low ? -1 : value > high ? 1 : 0 }
        func range(_ low: Double, _ high: Double) -> ClosedRange<Double> { low...max(low, high) }
        let sides = values.map { side($0, band.lowerBound, band.upperBound) }
        for digits in minimumDigits...max(minimumDigits, 1) {
            let scale = pow(10, Double(digits))
            let round = { (value: Double) in (value * scale).rounded() / scale }
            guard zip(values, sides).allSatisfy({ side(round($0), round(band.lowerBound), round(band.upperBound)) == $1 }) else { continue }
            return (values.map(round), range(round(band.lowerBound), round(band.upperBound)), digits)
        }
        let round = { (value: Double, rule: FloatingPointRoundingRule) in (value * 100).rounded(rule) / 100 }
        let below = sides.contains(-1), above = sides.contains(1)
        return (zip(values, sides).map { round($0, $1 < 0 ? .down : $1 > 0 ? .up : .toNearestOrAwayFromZero) },
                range(round(band.lowerBound, below ? .up : .toNearestOrAwayFromZero),
                      round(band.upperBound, above ? .down : .toNearestOrAwayFromZero)), 2)
    }

    static func hoursText(_ hours: Double, language: AppLanguage = .current) -> String {
        L10n.strings(language).hours(Int((hours * 60).rounded()))
    }
}

struct Stats {
    let mean: Double
    let sd: Double

    init?(_ values: [Double]) {
        guard !values.isEmpty else { return nil }
        let average = values.reduce(0, +) / Double(values.count)
        let variance = values.count > 1
            ? values.reduce(0) { $0 + ($1 - average) * ($1 - average) } / Double(values.count - 1)
            : 0
        mean = average
        sd = variance.squareRoot()
    }

    static func median(_ values: [Double]) -> Double? {
        guard !values.isEmpty else { return nil }
        let sorted = values.sorted()
        let mid = sorted.count / 2
        return sorted.count % 2 == 0 ? (sorted[mid - 1] + sorted[mid]) / 2 : sorted[mid]
    }

    /// 1.4826 × median absolute deviation: an SD that a week of flu does not inflate.
    static func robustSpread(_ values: [Double]) -> Double {
        guard let center = median(values), let mad = median(values.map { abs($0 - center) }) else { return 0 }
        return 1.4826 * mad
    }

    /// Linear interpolation between order statistics, `p` in 0...1.
    static func percentile(_ values: [Double], _ p: Double) -> Double? {
        guard !values.isEmpty else { return nil }
        let sorted = values.sorted()
        let position = p * Double(sorted.count - 1)
        let lower = Int(position.rounded(.down)), upper = Int(position.rounded(.up))
        return sorted[lower] + (sorted[upper] - sorted[lower]) * (position - Double(lower))
    }
}
