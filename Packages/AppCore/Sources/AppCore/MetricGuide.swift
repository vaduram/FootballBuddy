import Foundation

/// Plain-language explanation of one metric, so a player knows what it is, why it matters and
/// what it cannot tell. Wording follows docs/research/SPORTS_SCIENCE.md (chapter 3.4 and 9.1:
/// describe, never predict injuries or diagnose).
public struct MetricExplanation: Sendable, Identifiable, Hashable {
    public let id: String
    public let title: String
    /// One line under the title.
    public let summary: String
    public let what: String
    public let why: String
    public let howItWorks: String
    public let whatToDo: String
    public let limits: String
    public let evidence: String
}

public enum MetricGuide {
    static func hours(_ value: Double) -> String {
        value == value.rounded() ? String(Int(value)) : String(format: "%.1f", value)
    }

    static func percent(_ ratio: Double) -> String {
        "\(Int((ratio * 100).rounded())) %"
    }

    /// 0.5 as "0,5" in languages with a decimal comma.
    static func decimal(_ value: Double, comma: Bool) -> String {
        let text = value == value.rounded() ? String(Int(value)) : String(value)
        return comma ? text.replacingOccurrences(of: ".", with: ",") : text
    }

    static func english() -> [MetricExplanation] {
        let readiness = MetricExplanation(
            id: "readiness",
            title: "Readiness",
            summary: "How well you have recovered, from up to four signs compared with your own normal.",
            what: "A traffic light built from your morning check-in, last night's sleep, your resting heart rate and, if you use a chest strap, your morning HRV. Every sign is compared with your own usual values, never with other players.",
            why: "Fatigue builds up quietly: you often notice it only when you play badly. These signs tend to change a day or two after a hard match, a short night or a stressful week, so they help you choose how hard to train today.",
            howItWorks: "Ready (green): no sign is off. Go easier (orange): one sign is off. Easy day (red): two or more are off. A sign counts only after the app has learned your usual values; until then it shows Learning. There is no hidden score: each sign shows its own numbers.",
            whatToDo: "Green: train as planned. Orange: keep the plan, one step easier. Red: keep it easy or rest, and check again tomorrow. How you feel still matters more than any number.",
            limits: "It describes your recovery. It does not predict injuries or illness and it is not a medical assessment. No brand's readiness score has been properly validated for amateur players. If something hurts or you feel ill, ask a professional.",
            evidence: "Comparing several signs with your own normal is common in sports science. The rule \"two or more signs off\" is a simple, open convention (Apple Vitals uses the same idea), not a validated model."
        )

        let checkIn = MetricExplanation(
            id: "checkIn",
            title: "Morning check-in",
            summary: "Five questions about how you feel: the most sensitive sign of fatigue in team sports.",
            what: "Every morning you rate fatigue, sleep quality, muscle soreness, stress and mood from 1 to 5, where 5 is the best. Together that is 5 to 25 points.",
            why: "In team sports, how you feel in the morning reacts to training and matches more clearly than heart rate data. In a Premier League team, morning fatigue, sleep quality and soreness were 35–40 % worse the day after a match and improved over the following days, while heart rate signs hardly moved.",
            howItWorks: "Today's total is compared with your average over the last \(ReadinessCalculator.wellnessWindowDays) days, once you have at least \(ReadinessCalculator.wellnessMinEntries) check-ins. If it is clearly below your usual (about one standard deviation, the normal day-to-day spread), the sign is off and the app names your lowest answer.",
            whatToDo: "Answer at the same time every morning, before you look at anything else, and be honest: it is only for you. A low score the day after a match is normal; several low days in a row are a good reason for a lighter week.",
            limits: "It is only as good as your honesty and regularity. It measures how you feel, not what is happening inside your muscles.",
            evidence: "Strong: a review of 56 studies found subjective measures more sensitive to training load than objective ones."
        )

        let sleep = MetricExplanation(
            id: "sleep",
            title: "Sleep",
            summary: "Total sleep last night: the main time your body recovers.",
            what: "How long you slept last night, from Apple Watch or another device that writes sleep to Apple Health (for example a smart ring).",
            why: "Sleep is when your body repairs and your brain recovers. In a large analysis of studies, sleeping 6 hours or less lowered sports performance by about 7.6 % on average, most of all in afternoon and evening sessions.",
            howItWorks: "The sign is off when you slept less than \(hours(ReadinessCalculator.shortNightHours)) hours, or more than \(hours(ReadinessCalculator.personalSleepMarginHours)) hour below your usual night (the middle value of your last \(ReadinessCalculator.sleepWindowNights) nights; needs at least \(ReadinessCalculator.sleepMinNights)). After a night under \(hours(DayPlanner.veryShortNightHours)) hours, today's suggestion also becomes shorter and easier.",
            whatToDo: "One short night is no reason to skip training: keep it shorter and less intense. After several short nights, protect your sleep before adding more training. Wear the watch at night with Sleep turned on, or nights are missing.",
            limits: "Watches measure total sleep well but sleep stages (deep, REM) poorly, so the app ignores stages. For adults, a link between sleep and injuries is not proven.",
            evidence: "Strong for performance; weak for injuries in adults."
        )

        let restingHeartRate = MetricExplanation(
            id: "restingHeartRate",
            title: "Resting heart rate",
            summary: "Your heart rate at rest: it often rises a few beats when you are run down.",
            what: "Your heart rate while at rest, which Apple Watch estimates every day and saves to Apple Health. The app looks at the average of the last \(ReadinessCalculator.restingRecentDays) days.",
            why: "When you are tired, poorly recovered or getting ill, resting heart rate often rises by a few beats. Over months of training it tends to fall as your fitness improves.",
            howItWorks: "The \(ReadinessCalculator.restingRecentDays)-day average is compared with your average of the \(ReadinessCalculator.restingBaselineDays) days before (needs at least \(ReadinessCalculator.restingBaselineMin) days). If it is more than one standard deviation above your usual, the sign is off.",
            whatToDo: "A rise together with a low check-in or a short night is a good reason for an easier day. A rise on its own after heat, alcohol, caffeine or a stressful day is common and nothing to worry about.",
            limits: "It changes slowly and is affected by heat, alcohol, caffeine, stress and illness alike, so it cannot tell which one it is. In a Premier League team it barely changed during the match week while players' feelings did. It is not a diagnosis.",
            evidence: "Apple Watch measures resting heart rate well (average error about 6 %). As a daily fatigue sign it is moderate."
        )

        let hrv = MetricExplanation(
            id: "hrv",
            title: "Morning HRV (chest strap)",
            summary: "How much the time between heartbeats varies: higher than usual often means well recovered.",
            what: "Heart rate variability: the small changes in time between heartbeats. You measure it for 2.5 minutes right after waking with a chest strap. The app uses RMSSD on a log scale, the measure sports scientists recommend for field use.",
            why: "A rested nervous system usually shows more variability. A drop that lasts several days can mean you are not recovering well from training, illness or stress.",
            howItWorks: "The app takes your average of the last \(ReadinessCalculator.hrvRecentDays) days (at least \(ReadinessCalculator.hrvRecentMin) measurements) and compares it with your usual range from the \(ReadinessCalculator.hrvBaselineDays) days before (at least \(ReadinessCalculator.hrvBaselineMin) measurements): your average ± \(ReadinessCalculator.hrvBandSD) standard deviation. Below that range, the sign is off.",
            whatToDo: "Measure every morning at the same time and lying the same way, before coffee. Single days jump around; the weekly trend is what counts. Low HRV together with feeling tired is a reason to go easier.",
            limits: "Day-to-day changes of 10–20 % are normal noise. In studies, training guided by HRV gave at most small benefits over a fixed plan. The app does not use Apple Watch's own HRV: in an independent study it was off from a chest strap by about 29 % on average.",
            evidence: "Moderate as a weekly trend, weak as a daily verdict. The width of the usual range is a practice convention, not a tested threshold."
        )

        let load = MetricExplanation(
            id: "load",
            title: "Training load",
            summary: "Effort × minutes: how much training your week contained.",
            what: "After each session you rate your effort from 1 to 10. The load of the session is effort × minutes; your weekly load adds up the sessions of the last 7 days, today included. Sessions without a rating are left out, and the app says how many.",
            why: "Effort × minutes is the best-tested way to measure training load. It works for any session, even one without the watch, and it shows how a week compares with what your body is used to.",
            howItWorks: "The last 7 days are compared with your usual week, the average week of the four weeks before them. Above \(percent(ReadinessCalculator.wellAboveUsualLoad)) of your usual week, the app says so and today's suggestion avoids an extra hard session.",
            whatToDo: "Rate the whole session about 30 minutes after it ends, not just the last drill. Raise your weekly load step by step rather than in big jumps.",
            limits: "Load ratios do not predict injuries for an individual player, so the app only describes your week. Your usual week appears after four weeks of sessions with an effort rating.",
            evidence: "Strong for effort × minutes as a measure of load; weak for any injury threshold."
        )

        let dayAdvice = MetricExplanation(
            id: "dayAdvice",
            title: "Suggested today",
            summary: "The type of session that fits today, planned around your matches.",
            what: "A suggested session type: match day, recovery, activation, light, moderate or main training day, with every reason that led to it.",
            why: "Matches are the hardest load of an amateur week, and recovery after one takes 48–72 hours or more. Teams therefore plan the week around matches: recovery right after, the hardest session three to four days before the next match, and only a short activation the day before.",
            howItWorks: "The suggestion starts from the days since your last match and until the next one (set its date on the Today tab). It steps down when a readiness sign is off, after a night under \(hours(DayPlanner.veryShortNightHours)) hours, when your load over the last 7 days is well above usual, or when two matches are \(DayPlanner.congestedMatchDays) days or less apart.",
            whatToDo: "Use it as a guide: your coach's plan and how you feel come first.",
            limits: "No validated model exists for amateur players. These are open rules drawn from research on professional teams.",
            evidence: "Low to moderate: the match-week structure is well described; the exact rules are the app's own."
        )

        let warmUp = MetricExplanation(
            id: "warmUp",
            title: "FIFA 11+ warm-up",
            summary: "A 20-minute warm-up that cut injuries in amateur football.",
            what: "A 20-minute warm-up in three parts: running exercises, then strength, jumping and balance, then faster running. Before a match only the running parts.",
            why: "In randomised trials in recreational and lower-level football, teams doing FIFA 11+ had about 39 % fewer injuries. Nordic hamstring curls, part of it, reduced hamstring injuries in amateur players.",
            howItWorks: "The app counts the warm-ups you mark as done this week; the aim is \(FIFA11Plus.sessionsPerWeek). With the reminder on, it reminds you on your training days until you reach that.",
            whatToDo: "Do it at least twice a week, ideally at the start of training. Choose the level for part 2 that you can do with good form.",
            limits: "It helps only when done regularly and well; the app cannot check your technique. The FIFA 11+ manual shows each exercise.",
            evidence: "Strong: a meta-analysis of randomised trials in amateur football."
        )
        return [readiness, checkIn, sleep, restingHeartRate, hrv, load, dayAdvice, warmUp]
    }

    public static func all(in language: AppLanguage) -> [MetricExplanation] {
        let load = L10n.load(language)
        return L10n.strings(language).metrics().map { e in
            guard e.id == "dayAdvice" else { return e }
            return MetricExplanation(id: e.id, title: e.title, summary: e.summary, what: e.what, why: e.why,
                                     howItWorks: e.howItWorks + " " + load.dayAdviceAddendum, whatToDo: e.whatToDo,
                                     limits: e.limits, evidence: e.evidence)
        }.map(L10n.planning(language).adjust) + L10n.planning(language).metrics() + load.metrics()
    }

    public static var all: [MetricExplanation] { all(in: .current) }

    private static func find(_ id: String) -> MetricExplanation {
        all.first { $0.id == id }!
    }

    public static var readiness: MetricExplanation { find("readiness") }
    public static var checkIn: MetricExplanation { find("checkIn") }
    public static var sleep: MetricExplanation { find("sleep") }
    public static var restingHeartRate: MetricExplanation { find("restingHeartRate") }
    public static var hrv: MetricExplanation { find("hrv") }
    public static var load: MetricExplanation { find("load") }
    public static var dayAdvice: MetricExplanation { find("dayAdvice") }
    public static var warmUp: MetricExplanation { find("warmUp") }
    public static var heartRateLoad: MetricExplanation { find("heartRateLoad") }
    public static var freshness: MetricExplanation { find("freshness") }
    public static var hardDays: MetricExplanation { find("hardDays") }
    public static var trainingPlan: MetricExplanation { find("trainingPlan") }

    /// The explanation for a `ReadinessComponent.id`.
    public static func explanation(forComponent id: String, language: AppLanguage = .current) -> MetricExplanation? {
        let key: String? = switch id {
        case "wellness": "checkIn"
        case "sleep": "sleep"
        case "restingHR": "restingHeartRate"
        case "hrv": "hrv"
        default: nil
        }
        return key.flatMap { key in all(in: language).first { $0.id == key } }
    }
}
