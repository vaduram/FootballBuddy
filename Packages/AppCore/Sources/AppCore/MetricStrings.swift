import Foundation

/// Text for personal speed zones, heart-rate zone notes and running trends, in the six app
/// languages. Same rule as `Strings`: a missing translation does not compile.
public struct MetricStrings: Sendable {
    // Speed zones
    public let modeStandard: String
    public let modePersonal: String
    public let standardExplanation: String
    public let personalExplanation: String
    /// Fast-running entry, VIFT, date of the test.
    public let highSpeedFromTest: @Sendable (String, String, String) -> String
    public let highSpeedNoTest: String
    /// Date of the stale test.
    public let highSpeedStaleTest: @Sendable (String) -> String
    /// Sprint entry, top speed.
    public let sprintFromTopSpeed: @Sendable (String, String) -> String
    public let sprintFromReserve: @Sendable (String, String) -> String
    /// Sprint entry, top speed, the step above fast running (all formatted km/h).
    public let sprintAboveFastRunning: @Sendable (String, String, String) -> String
    /// Sessions with a top speed so far, sessions needed.
    public let sprintLearning: @Sendable (Int, Int) -> String
    public let standardComparison: String
    /// Fast-running entry, sprint entry.
    public let thresholdsPersonal: @Sendable (String, String) -> String
    public let thresholdsStandard: String
    /// Speed gain (km/h) and window (s), both formatted: the badge on the accelerations card.
    public let accelerationBadgeText: @Sendable (String, String) -> String
    /// Speed gain (km/h), window (s) and share of top speed (percent), all formatted: what counts as an acceleration.
    public let accelerationRuleText: @Sendable (String, String, String) -> String

    // Heart rate
    public let hrModeMaximum: String
    public let hrModeReserve: String
    public let hrMaximumNote: String
    /// Resting heart rate in bpm.
    public let hrReserveNote: @Sendable (Int) -> String
    /// Mornings with a resting heart rate so far, mornings needed.
    public let hrReserveMissing: @Sendable (Int, Int) -> String
    /// Typical error in bpm.
    public let maxEstimated: @Sendable (Int) -> String
    /// How the automatic maximum leaves the age estimate (`PlayerProfile`).
    public let maxEstimateRises: String
    public let maxFallback: String
    /// Share of maximum in percent: "Above 85 % of max".
    public let aboveShare: @Sendable (Int) -> String
    public let above90Rough: String

    // Trends
    public let trendHighSpeedTitle: String
    public let trendSprintsTitle: String
    /// Matches so far, matches needed.
    public let trendLearning: @Sendable (Int, Int) -> String
    /// Recent mean, lowest, highest (all formatted), noise threshold in percent.
    public let trendSteady: @Sendable (String, String, String, Int) -> String
    /// Recent mean, change in percent, noise threshold in percent.
    public let trendUp: @Sendable (String, Int, Int) -> String
    public let trendDown: @Sendable (String, Int, Int) -> String
    public let trendZonesPersonal: String
    public let trendZonesStandard: String
    public let trendNote: String
    /// Heading over the bands: "Last 4 matches".
    public let trendRecent: String
    /// How to read a band.
    public let trendBandNote: String
}

extension L10n {
    public static var metrics: MetricStrings { metrics(.current) }

    public static func metrics(_ language: AppLanguage) -> MetricStrings {
        switch language {
        case .en: .en
        case .cs: .cs
        case .de: .de
        case .fr: .fr
        case .es: .es
        case .pl: .pl
        }
    }
}

extension MetricStrings {
    static func kmh(_ value: Double, _ language: AppLanguage) -> String {
        Format.number(value, digits: 1, language: language) + " km/h"
    }

    /// The lines that explain the personal zones: where fast running and sprinting start, and why.
    /// `testDate` is the formatted date of the latest 30-15 IFT.
    public func personalZoneLines(speeds: PersonalSpeeds, thresholds: SpeedThresholds, testDate: String?,
                                  language: AppLanguage = .current) -> [String] {
        var lines: [String] = []
        if thresholds.highSpeedSource == .aerobicSpeed, let vift = speeds.viftKmh {
            lines.append(highSpeedFromTest(Self.kmh(thresholds.highSpeedKmh, language), Self.kmh(vift, language), testDate ?? "–"))
        } else if speeds.viftStale {
            lines.append(standardEntries(highSpeedStaleTest(testDate ?? "–"), thresholds, language))
        } else {
            lines.append(standardEntries(highSpeedNoTest, thresholds, language))
        }
        if thresholds.sprintSource == .sprintSpeed, let mss = speeds.calibratedMSSKmh {
            let sprint = Self.kmh(thresholds.sprintKmh, language), top = Self.kmh(mss, language)
            switch SpeedThresholds.sprintEntry(mssKmh: mss, highSpeedKmh: thresholds.sprintEntryReferenceKmh).rule {
            case .shareOfTopSpeed: lines.append(sprintFromTopSpeed(sprint, top))
            case .reserveShare: lines.append(sprintFromReserve(sprint, top))
            case .gapAboveHighSpeed(let gap): lines.append(sprintAboveFastRunning(sprint, top, Self.kmh(gap, language)))
            }
        } else {
            lines.append(standardEntries(sprintLearning(speeds.mssSessions, PersonalSpeeds.mssMinimumSessions), thresholds, language))
        }
        return lines
    }

    /// The explanation under "Standard": for the men's entries the table's own text, for another set (`ReferenceValues`) the text
    /// that names the entries in use and where they come from.
    public func standardExplanationText(for thresholds: SpeedThresholds, language: AppLanguage = .current) -> String {
        guard !thresholds.isMenStandard else { return standardExplanation }
        return ValuesStrings.strings(language).standardZonesWomen(Self.wholeOrTenth(thresholds.highSpeedKmh, language),
                                                                   Self.wholeOrTenth(thresholds.sprintKmh, language))
    }

    /// The footer under the zones: with women's values the card and the season use the women's standard zones, and what is shared
    /// with other players stays on the men's.
    public func standardComparisonText(for values: ReferenceValues, language: AppLanguage = .current) -> String {
        guard values == .women else { return standardComparison }
        return ValuesStrings.strings(language).standardComparisonWomen(
            Self.wholeOrTenth(values.standardHighSpeedKmh, language), Self.wholeOrTenth(values.standardSprintKmh, language),
            Self.wholeOrTenth(SpeedThresholds.standardHighSpeedKmh, language), Self.wholeOrTenth(SpeedThresholds.standardSprintKmh, language))
    }

    /// The tables print the men's standard entries (19.8 and 25.2 km/h); a text that names one prints the entry in use instead.
    private func standardEntries(_ text: String, _ thresholds: SpeedThresholds, _ language: AppLanguage) -> String {
        func replace(_ text: String, men: Double, inUse: Double) -> String {
            guard inUse != men else { return text }
            let shown = Self.wholeOrTenth(inUse, language)
            return text.replacingOccurrences(of: Format.number(men, digits: 1, language: language), with: shown)
        }
        let high = replace(text, men: SpeedThresholds.standardHighSpeedKmh, inUse: thresholds.highSpeedKmh)
        return replace(high, men: SpeedThresholds.standardSprintKmh, inUse: thresholds.sprintKmh)
    }

    /// One line for a session: which entries its fast running and sprints used.
    public func thresholdsLine(_ thresholds: SpeedThresholds, language: AppLanguage = .current) -> String {
        thresholds.isStandard
            ? standardEntries(thresholdsStandard, thresholds, language)
            : thresholdsPersonal(Self.kmh(thresholds.highSpeedKmh, language), Self.kmh(thresholds.sprintKmh, language))
    }

    /// The uncertainty label while the maximum heart rate is not measured; `nil` otherwise. Only the automatic
    /// source replaces the estimate by itself, so only it says how.
    public func maxHeartRateNote(_ basis: MaxHeartRateBasis, source: MaxHeartRateSource) -> String? {
        switch basis {
        case .ageEstimate:
            let estimate = maxEstimated(MaxHeartRateBasis.ageEstimateErrorBpm)
            return source == .automatic ? estimate + " " + maxEstimateRises : estimate
        case .fallback: return maxFallback
        case .measured, .custom: return nil
        }
    }

    /// "Last 4 matches: 410 m per 90 …".
    /// A per-90 value as the trends write it.
    public func trendValue(_ value: Double, _ metric: RunningTrend.Metric, language: AppLanguage = .current) -> String {
        metric == .highSpeed ? "\(Int(value.rounded())) m" : Format.number(value, digits: 1, language: language)
    }

    public func trendText(_ trend: RunningTrend, language: AppLanguage = .current) -> String {
        guard let verdict = trend.verdict else {
            return trendLearning(trend.matches, RunningTrendCalculator.minimumMatches)
        }
        func value(_ v: Double) -> String { trendValue(v, trend.metric, language: language) }
        // A change beyond the noise must read larger than it: 14.2 % against 14.1 % would round to "14 % … (14 %)".
        let threshold = Int(trend.thresholdPercent.rounded(.down))
        let change = max(Int(abs(trend.changePercent ?? 0).rounded()), threshold + 1)
        switch verdict {
        case .steady: return trendSteady(value(trend.recentMean), value(trend.recentLow), value(trend.recentHigh), threshold)
        case .up: return trendUp(value(trend.recentMean), change, threshold)
        case .down: return trendDown(value(trend.recentMean), change, threshold)
        }
    }

    /// "9+ km/h within 3 s", from the rule the analysis counts with.
    public func accelerationBadge(_ rule: SpeedChangeRule = SpeedChangeRule(), language: AppLanguage = .current) -> String {
        accelerationBadgeText(Self.wholeOrTenth(rule.minGain * 3.6, language), Self.wholeOrTenth(rule.windowSeconds, language))
    }

    public func accelerationRule(_ rule: SpeedChangeRule = SpeedChangeRule(), language: AppLanguage = .current) -> String {
        accelerationRuleText(Self.wholeOrTenth(rule.minGain * 3.6, language), Self.wholeOrTenth(rule.windowSeconds, language),
                             String(Int((rule.reachShare * 100).rounded())))
    }

    static func wholeOrTenth(_ value: Double, _ language: AppLanguage) -> String {
        abs(value - value.rounded()) < 0.05 ? String(Int(value.rounded())) : Format.number(value, digits: 1, language: language)
    }

    public func trendTitle(_ metric: RunningTrend.Metric) -> String {
        metric == .highSpeed ? trendHighSpeedTitle : trendSprintsTitle
    }
}

extension MetricStrings {
    static let en = MetricStrings(
        modeStandard: "Standard",
        modePersonal: "Personal",
        standardExplanation: "The thresholds most football GPS systems use: fast running from 19.8 km/h, sprints from 25.2 km/h. They come from professional football, so amateurs reach the top zones less often.",
        personalExplanation: "Fast running starts at your aerobic speed and sprinting at 80 % of your top speed, so the zones fit your own legs. Each threshold stays standard until the app knows it.",
        highSpeedFromTest: { k, v, d in "Fast running from \(k): your aerobic speed, from your 30-15 test on \(d) (\(v) minus 2 km/h, about ±1.6 km/h)." },
        highSpeedNoTest: "Fast running stays at the standard 19.8 km/h until you run a 30-15 test.",
        highSpeedStaleTest: { d in "Your last 30-15 test (\(d)) is older than 12 weeks: run it again to set fast running from your aerobic speed. Until then the standard 19.8 km/h applies." },
        sprintFromTopSpeed: { k, t in "Sprinting from \(k): 80 % of your top speed of \(t) (second best of the last 12 months, held for 2 s)." },
        sprintFromReserve: { k, t in "Sprinting from \(k): 80 % of your top speed of \(t) would sit too close to fast running, so it starts 30 % of the way from the start of fast running to your top speed." },
        sprintAboveFastRunning: { k, t, g in "Sprinting from \(k): 80 % of your top speed of \(t) would sit too close to fast running, so sprinting starts \(g) above fast running." },
        sprintLearning: { have, need in "Sprinting stays at the standard 25.2 km/h until \(need) \(need == 1 ? "session shows" : "sessions show") your top speed (\(have) so far)." },
        standardComparison: "Comparisons with other players, the player card and the season's per-90 numbers always use the standard zones (19.8 / 25.2 km/h), the ones professional studies use.",
        thresholdsPersonal: { h, s in "Personal zones: fast running from \(h), sprints from \(s)." },
        thresholdsStandard: "Standard zones: fast running from 19.8 km/h, sprints from 25.2 km/h.",
        accelerationBadgeText: { g, w in "\(g)+ km/h within \(w) s" },
        accelerationRuleText: { g, w, p in "Speed-ups of \(g) km/h or more within \(w) s, to at least \(p) % of your top speed. Counted from watch GPS once a second, so compare only with your own sessions: football GPS vests count differently." },
        hrModeMaximum: "% of maximum",
        hrModeReserve: "% of reserve",
        hrMaximumNote: "Zones as a share of your maximum heart rate, the way football studies report them.",
        hrReserveNote: { r in "Zones as a share of your heart-rate reserve (Karvonen), with a resting heart rate of \(r) bpm from the last 30 days. It does not clearly beat % of maximum for football; it is here if you prefer it." },
        hrReserveMissing: { have, need in "Heart-rate reserve needs a resting heart rate on \(need) mornings in the last 30 days (\(have) so far). Until then the zones use % of maximum." },
        maxEstimated: { _ in "Estimated from your age: zone edges are usually within ±10 bpm, for some players up to ±20 bpm." },
        maxEstimateRises: "The estimate rises to your measured maximum once two sessions of the last 12 months measure more, within 3 bpm of each other.",
        maxFallback: "No year of birth, so 190 bpm is assumed: treat the zones as a rough guide.",
        aboveShare: { p in "Above \(p) % of max" },
        above90Rough: "Your maximum heart rate is still an estimate, so the time above 90 % is rough.",
        trendHighSpeedTitle: "Fast running",
        trendSprintsTitle: "Sprints",
        trendLearning: { have, need in "A trend needs \(need) matches of at least 30 minutes (\(have) so far)." },
        trendSteady: { m, l, h, t in "Last 4 matches: \(m) per 90 minutes (\(l)–\(h)), within your normal range. Changes under \(t) % are match-to-match noise." },
        trendUp: { m, c, t in "Last 4 matches: \(m) per 90 minutes, \(c) % more than the 4 before, beyond match-to-match noise (\(t) %)." },
        trendDown: { m, c, t in "Last 4 matches: \(m) per 90 minutes, \(c) % less than the 4 before, beyond match-to-match noise (\(t) %). Position, tactics and the score line change this a lot." },
        trendZonesPersonal: "personal zones",
        trendZonesStandard: "standard zones",
        trendNote: "Watch GPS reads short fast efforts low, and position, tactics and the score line move these numbers a lot: compare yourself with yourself.",
        trendRecent: "Last 4 matches",
        trendBandNote: "The green band is your usual swing around the 4 matches before; the dot is the last 4."
    )

    static let cs = MetricStrings(
        modeStandard: "Standardní",
        modePersonal: "Osobní",
        standardExplanation: "Prahy, které používá většina fotbalových GPS systémů: rychlý běh od 19,8 km/h, sprint od 25,2 km/h. Pocházejí z profesionálního fotbalu, takže amatéři se do horních zón dostanou méně často.",
        personalExplanation: "Rychlý běh začíná na tvé aerobní rychlosti a sprint na 80 % tvé maximální rychlosti, takže zóny sedí tvým nohám. Každý práh zůstává standardní, dokud ho aplikace nezná.",
        highSpeedFromTest: { k, v, d in "Rychlý běh od \(k): tvoje aerobní rychlost z testu 30-15 ze dne \(d) (\(v) minus 2 km/h, zhruba ±1,6 km/h)." },
        highSpeedNoTest: "Rychlý běh zůstává na standardních 19,8 km/h, dokud neuběhneš test 30-15.",
        highSpeedStaleTest: { d in "Tvůj poslední test 30-15 (\(d)) je starší než 12 týdnů: zopakuj ho a rychlý běh se nastaví podle tvé aerobní rychlosti. Do té doby platí standardních 19,8 km/h." },
        sprintFromTopSpeed: { k, t in "Sprint od \(k): 80 % tvé maximální rychlosti \(t) (druhá nejlepší za posledních 12 měsíců, držená 2 s)." },
        sprintFromReserve: { k, t in "Sprint od \(k): 80 % tvé maximální rychlosti \(t) by bylo příliš blízko rychlému běhu, proto začíná ve 30 % cesty od začátku rychlého běhu k maximální rychlosti." },
        sprintAboveFastRunning: { k, t, g in "Sprint od \(k): 80 % tvé maximální rychlosti \(t) by bylo příliš blízko rychlému běhu, proto sprint začíná \(g) nad začátkem rychlého běhu." },
        sprintLearning: { have, need in
            let word = czechPlural(need, one: "záznam", few: "záznamy", many: "záznamů")
            return "Sprint zůstává na standardních 25,2 km/h, dokud tvoji maximální rychlost neukáže \(need) \(word) (zatím \(have))."
        },
        standardComparison: "Srovnání s ostatními hráči, karta hráče i čísla sezóny na 90 minut vždy používají standardní zóny (19,8 / 25,2 km/h), stejné jako studie profesionálů.",
        thresholdsPersonal: { h, s in "Osobní zóny: rychlý běh od \(h), sprint od \(s)." },
        thresholdsStandard: "Standardní zóny: rychlý běh od 19,8 km/h, sprint od 25,2 km/h.",
        accelerationBadgeText: { g, w in "\(g)+ km/h do \(w) s" },
        accelerationRuleText: { g, w, p in "Zrychlení aspoň o \(g) km/h během \(w) s na alespoň \(p) % tvé maximální rychlosti. Počítá se z GPS hodinek jednou za sekundu, porovnávej proto jen se svými vlastními jednotkami: fotbalové GPS vesty počítají jinak." },
        hrModeMaximum: "% maxima",
        hrModeReserve: "% rezervy",
        hrMaximumNote: "Zóny jako podíl maximální tepové frekvence, tak jak je uvádějí fotbalové studie.",
        hrReserveNote: { r in "Zóny jako podíl tepové rezervy (Karvonen) s klidovým tepem \(r) tepů/min za posledních 30 dní. Pro fotbal není jasně lepší než % maxima, je tu pro ty, kdo ji chtějí." },
        hrReserveMissing: { have, need in "Tepová rezerva potřebuje klidový tep z \(need) rán za posledních 30 dní (zatím \(have)). Do té doby zóny počítají s % maxima." },
        maxEstimated: { _ in "Odhad podle věku: hranice zón se obvykle liší do ±10 tepů/min, u někoho až o ±20 tepů/min." },
        maxEstimateRises: "Odhad se zvedne na tvoje naměřené maximum, jakmile dva záznamy za posledních 12 měsíců naměří víc, nejvýš 3 tepy/min od sebe.",
        maxFallback: "Bez roku narození se počítá se 190 tepy/min: zóny ber jen jako hrubé vodítko.",
        aboveShare: { p in "Nad \(p) % maxima" },
        above90Rough: "Maximální tep je zatím odhad, čas nad 90 % je proto jen přibližný.",
        trendHighSpeedTitle: "Rychlý běh",
        trendSprintsTitle: "Sprinty",
        trendLearning: { have, need in
            "Trend potřebuje \(need) \(czechPlural(need, one: "zápas", few: "zápasy", many: "zápasů")) aspoň po 30 minutách (zatím \(have))."
        },
        trendSteady: { m, l, h, t in "Poslední 4 zápasy: \(m) na 90 minut (\(l)–\(h)), v tvém běžném rozmezí. Změny pod \(t) % jsou běžné kolísání mezi zápasy." },
        trendUp: { m, c, t in "Poslední 4 zápasy: \(m) na 90 minut, o \(c) % víc než 4 předchozí, víc než běžné kolísání (\(t) %)." },
        trendDown: { m, c, t in "Poslední 4 zápasy: \(m) na 90 minut, o \(c) % míň než 4 předchozí, víc než běžné kolísání (\(t) %). Pozice, taktika i stav zápasu tohle číslo silně mění." },
        trendZonesPersonal: "osobní zóny",
        trendZonesStandard: "standardní zóny",
        trendNote: "GPS v hodinkách krátké rychlé úseky podhodnocuje a pozice, taktika i stav zápasu tato čísla silně mění: porovnávej se sám se sebou.",
        trendRecent: "Poslední 4 zápasy",
        trendBandNote: "Zelené pásmo je tvoje běžné kolísání kolem 4 předchozích zápasů; tečka jsou poslední 4."
    )

    static let de = MetricStrings(
        modeStandard: "Standard",
        modePersonal: "Persönlich",
        standardExplanation: "Die Schwellen der meisten Fußball-GPS-Systeme: schnelles Laufen ab 19,8 km/h, Sprints ab 25,2 km/h. Sie stammen aus dem Profifußball, Amateure erreichen die oberen Zonen daher seltener.",
        personalExplanation: "Schnelles Laufen beginnt bei deiner aeroben Geschwindigkeit, Sprinten bei 80 % deines Höchsttempos, so passen die Zonen zu deinen Beinen. Jede Schwelle bleibt Standard, bis die App sie kennt.",
        highSpeedFromTest: { k, v, d in "Schnelles Laufen ab \(k): deine aerobe Geschwindigkeit aus dem 30-15-Test vom \(d) (\(v) minus 2 km/h, etwa ±1,6 km/h)." },
        highSpeedNoTest: "Schnelles Laufen bleibt bei den Standard-19,8 km/h, bis du einen 30-15-Test läufst.",
        highSpeedStaleTest: { d in "Dein letzter 30-15-Test (\(d)) ist älter als 12 Wochen: Lauf ihn noch einmal, damit schnelles Laufen bei deiner aeroben Geschwindigkeit beginnt. Bis dahin gelten die Standard-19,8 km/h." },
        sprintFromTopSpeed: { k, t in "Sprinten ab \(k): 80 % deines Höchsttempos von \(t) (zweitbester Wert der letzten 12 Monate, 2 s gehalten)." },
        sprintFromReserve: { k, t in "Sprinten ab \(k): 80 % deines Höchsttempos von \(t) lägen zu nah am schnellen Laufen, daher beginnt es bei 30 % des Wegs vom Beginn des schnellen Laufens zum Höchsttempo." },
        sprintAboveFastRunning: { k, t, g in "Sprinten ab \(k): 80 % deines Höchsttempos von \(t) lägen zu nah am schnellen Laufen, daher beginnt Sprinten \(g) über dem Beginn des schnellen Laufens." },
        sprintLearning: { have, need in "Sprinten bleibt bei den Standard-25,2 km/h, bis \(need) \(need == 1 ? "Einheit dein Höchsttempo zeigt" : "Einheiten dein Höchsttempo zeigen") (bisher \(have))." },
        standardComparison: "Vergleiche mit anderen Spielern, die Spielerkarte und die Saisonwerte pro 90 Minuten nutzen immer die Standardzonen (19,8 / 25,2 km/h), wie Studien mit Profis.",
        thresholdsPersonal: { h, s in "Persönliche Zonen: schnelles Laufen ab \(h), Sprints ab \(s)." },
        thresholdsStandard: "Standardzonen: schnelles Laufen ab 19,8 km/h, Sprints ab 25,2 km/h.",
        accelerationBadgeText: { g, w in "\(g)+ km/h in \(w) s" },
        accelerationRuleText: { g, w, p in "Tempozunahmen um \(g) km/h oder mehr innerhalb von \(w) s auf mindestens \(p) % deines Höchsttempos. Aus dem GPS der Watch einmal pro Sekunde gezählt, vergleiche also nur mit deinen eigenen Einheiten: GPS-Westen im Fußball zählen anders." },
        hrModeMaximum: "% des Maximums",
        hrModeReserve: "% der Reserve",
        hrMaximumNote: "Zonen als Anteil deiner maximalen Herzfrequenz, so wie Fußballstudien sie angeben.",
        hrReserveNote: { r in "Zonen als Anteil deiner Herzfrequenzreserve (Karvonen) mit einem Ruhepuls von \(r) bpm aus den letzten 30 Tagen. Für Fußball ist sie nicht klar besser als % des Maximums; sie ist da, falls du sie bevorzugst." },
        hrReserveMissing: { have, need in "Die Herzfrequenzreserve braucht einen Ruhepuls an \(need) Morgen der letzten 30 Tage (bisher \(have)). Bis dahin nutzen die Zonen % des Maximums." },
        maxEstimated: { _ in "Aus deinem Alter geschätzt: Die Zonengrenzen weichen meist um bis zu ±10 bpm ab, bei manchen um bis zu ±20 bpm." },
        maxEstimateRises: "Die Schätzung steigt auf dein gemessenes Maximum, sobald zwei Einheiten der letzten 12 Monate mehr messen, höchstens 3 bpm auseinander.",
        maxFallback: "Kein Geburtsjahr, daher werden 190 bpm angenommen: Nimm die Zonen nur als grobe Orientierung.",
        aboveShare: { p in "Über \(p) % des Maximums" },
        above90Rough: "Deine maximale Herzfrequenz ist noch geschätzt, die Zeit über 90 % ist daher ungefähr.",
        trendHighSpeedTitle: "Schnelles Laufen",
        trendSprintsTitle: "Sprints",
        trendLearning: { have, need in "Ein Trend braucht \(need) Spiele mit mindestens 30 Minuten (bisher \(have))." },
        trendSteady: { m, l, h, t in "Letzte 4 Spiele: \(m) pro 90 Minuten (\(l)–\(h)), im normalen Bereich. Änderungen unter \(t) % sind normales Schwanken von Spiel zu Spiel." },
        trendUp: { m, c, t in "Letzte 4 Spiele: \(m) pro 90 Minuten, \(c) % mehr als die 4 davor, mehr als normales Schwanken (\(t) %)." },
        trendDown: { m, c, t in "Letzte 4 Spiele: \(m) pro 90 Minuten, \(c) % weniger als die 4 davor, mehr als normales Schwanken (\(t) %). Position, Taktik und Spielstand verändern diesen Wert stark." },
        trendZonesPersonal: "persönliche Zonen",
        trendZonesStandard: "Standardzonen",
        trendNote: "Uhr-GPS misst kurze schnelle Antritte zu niedrig, und Position, Taktik und Spielstand bewegen diese Werte stark: Vergleiche dich mit dir selbst.",
        trendRecent: "Letzte 4 Spiele",
        trendBandNote: "Das grüne Band ist dein normales Schwanken um die 4 Spiele davor; der Punkt sind die letzten 4."
    )

    static let fr = MetricStrings(
        modeStandard: "Standard",
        modePersonal: "Personnel",
        standardExplanation: "Les seuils de la plupart des systèmes GPS de football : course rapide dès 19,8 km/h, sprint dès 25,2 km/h. Ils viennent du football professionnel, les amateurs atteignent donc moins souvent les zones hautes.",
        personalExplanation: "La course rapide commence à ta vitesse aérobie et le sprint à 80 % de ta vitesse maximale : les zones collent à tes jambes. Chaque seuil reste standard tant que l’app ne le connaît pas.",
        highSpeedFromTest: { k, v, d in "Course rapide dès \(k) : ta vitesse aérobie, d’après ton test 30-15 du \(d) (\(v) moins 2 km/h, environ ±1,6 km/h)." },
        highSpeedNoTest: "La course rapide reste au standard de 19,8 km/h tant que tu n’as pas fait de test 30-15.",
        highSpeedStaleTest: { d in "Ton dernier test 30-15 (\(d)) date de plus de 12 semaines : refais-le pour caler la course rapide sur ta vitesse aérobie. D’ici là, le standard de 19,8 km/h s’applique." },
        sprintFromTopSpeed: { k, t in "Sprint dès \(k) : 80 % de ta vitesse maximale de \(t) (deuxième meilleure des 12 derniers mois, tenue 2 s)." },
        sprintFromReserve: { k, t in "Sprint dès \(k) : 80 % de ta vitesse maximale de \(t) serait trop proche de la course rapide, il commence donc à 30 % du chemin entre le début de la course rapide et ta vitesse maximale." },
        sprintAboveFastRunning: { k, t, g in "Sprint dès \(k) : 80 % de ta vitesse maximale de \(t) serait trop proche de la course rapide, le sprint commence donc \(g) au-dessus du début de la course rapide." },
        sprintLearning: { have, need in "Le sprint reste au standard de 25,2 km/h jusqu’à ce que \(need) séance\(need == 1 ? " montre" : "s montrent") ta vitesse maximale (\(have) pour l’instant)." },
        standardComparison: "Les comparaisons avec les autres joueurs, la carte joueur et les valeurs de la saison sur 90 minutes utilisent toujours les zones standard (19,8 / 25,2 km/h), celles des études chez les pros.",
        thresholdsPersonal: { h, s in "Zones personnelles : course rapide dès \(h), sprint dès \(s)." },
        thresholdsStandard: "Zones standard : course rapide dès 19,8 km/h, sprint dès 25,2 km/h.",
        accelerationBadgeText: { g, w in "\(g)+ km/h en \(w) s" },
        accelerationRuleText: { g, w, p in "Accélérations d'au moins \(g) km/h en \(w) s, jusqu'à au moins \(p) % de ta vitesse maximale. Comptées avec le GPS de la montre une fois par seconde : compare-les seulement avec tes propres séances, les gilets GPS du football comptent différemment." },
        hrModeMaximum: "% du maximum",
        hrModeReserve: "% de la réserve",
        hrMaximumNote: "Zones en part de ta fréquence cardiaque maximale, comme les études de football les rapportent.",
        hrReserveNote: { r in "Zones en part de ta réserve cardiaque (Karvonen), avec une fréquence de repos de \(r) bpm sur les 30 derniers jours. Elle ne fait pas clairement mieux que le % du maximum pour le football ; elle est là si tu la préfères." },
        hrReserveMissing: { have, need in "La réserve cardiaque demande une fréquence de repos sur \(need) matins des 30 derniers jours (\(have) pour l’instant). D’ici là, les zones utilisent le % du maximum." },
        maxEstimated: { _ in "Estimée d’après ton âge : les limites des zones s’écartent en général de ±10 bpm au plus, chez certains jusqu’à ±20 bpm." },
        maxEstimateRises: "L’estimation passe à ton maximum mesuré dès que deux séances des 12 derniers mois mesurent plus, à 3 bpm au plus l’une de l’autre.",
        maxFallback: "Pas d’année de naissance : 190 bpm sont supposés, prends les zones comme un repère approximatif.",
        aboveShare: { p in "Au-dessus de \(p) % du max" },
        above90Rough: "Ta fréquence cardiaque maximale est encore estimée : le temps au-dessus de 90 % est approximatif.",
        trendHighSpeedTitle: "Course rapide",
        trendSprintsTitle: "Sprints",
        trendLearning: { have, need in "Une tendance demande \(need) matchs d’au moins 30 minutes (\(have) pour l’instant)." },
        trendSteady: { m, l, h, t in "4 derniers matchs : \(m) sur 90 minutes (\(l)–\(h)), dans ta fourchette habituelle. Les écarts sous \(t) % sont la variation normale d’un match à l’autre." },
        trendUp: { m, c, t in "4 derniers matchs : \(m) sur 90 minutes, \(c) % de plus que les 4 précédents, au-delà de la variation normale (\(t) %)." },
        trendDown: { m, c, t in "4 derniers matchs : \(m) sur 90 minutes, \(c) % de moins que les 4 précédents, au-delà de la variation normale (\(t) %). Le poste, la tactique et le score changent beaucoup cette valeur." },
        trendZonesPersonal: "zones personnelles",
        trendZonesStandard: "zones standard",
        trendNote: "Le GPS de la montre sous-estime les efforts rapides courts, et le poste, la tactique et le score font beaucoup varier ces valeurs : compare-toi à toi-même.",
        trendRecent: "4 derniers matchs",
        trendBandNote: "La bande verte est ta variation habituelle autour des 4 matchs précédents ; le point, ce sont les 4 derniers."
    )

    static let es = MetricStrings(
        modeStandard: "Estándar",
        modePersonal: "Personal",
        standardExplanation: "Los umbrales de la mayoría de los sistemas GPS de fútbol: carrera rápida desde 19,8 km/h, sprint desde 25,2 km/h. Vienen del fútbol profesional, así que los amateurs llegan menos a las zonas altas.",
        personalExplanation: "La carrera rápida empieza en tu velocidad aeróbica y el sprint en el 80 % de tu velocidad máxima, así las zonas se ajustan a tus piernas. Cada umbral sigue siendo estándar hasta que la app lo conoce.",
        highSpeedFromTest: { k, v, d in "Carrera rápida desde \(k): tu velocidad aeróbica, de tu test 30-15 del \(d) (\(v) menos 2 km/h, unos ±1,6 km/h)." },
        highSpeedNoTest: "La carrera rápida sigue en los 19,8 km/h estándar hasta que hagas un test 30-15.",
        highSpeedStaleTest: { d in "Tu último test 30-15 (\(d)) tiene más de 12 semanas: repítelo para que la carrera rápida parta de tu velocidad aeróbica. Hasta entonces se aplican los 19,8 km/h estándar." },
        sprintFromTopSpeed: { k, t in "Sprint desde \(k): el 80 % de tu velocidad máxima de \(t) (la segunda mejor de los últimos 12 meses, mantenida 2 s)." },
        sprintFromReserve: { k, t in "Sprint desde \(k): el 80 % de tu velocidad máxima de \(t) quedaría demasiado cerca de la carrera rápida, así que empieza al 30 % del camino entre el inicio de la carrera rápida y tu velocidad máxima." },
        sprintAboveFastRunning: { k, t, g in "Sprint desde \(k): el 80 % de tu velocidad máxima de \(t) quedaría demasiado cerca de la carrera rápida, así que el sprint empieza \(g) por encima del inicio de la carrera rápida." },
        sprintLearning: { have, need in "El sprint sigue en los 25,2 km/h estándar hasta que \(need) \(need == 1 ? "sesión muestre" : "sesiones muestren") tu velocidad máxima (\(have) por ahora)." },
        standardComparison: "Las comparaciones con otros jugadores, la tarjeta de jugador y los valores por 90 minutos de la temporada usan siempre las zonas estándar (19,8 / 25,2 km/h), las de los estudios con profesionales.",
        thresholdsPersonal: { h, s in "Zonas personales: carrera rápida desde \(h), sprint desde \(s)." },
        thresholdsStandard: "Zonas estándar: carrera rápida desde 19,8 km/h, sprint desde 25,2 km/h.",
        accelerationBadgeText: { g, w in "\(g)+ km/h en \(w) s" },
        accelerationRuleText: { g, w, p in "Aumentos de velocidad de \(g) km/h o más en \(w) s, hasta al menos el \(p) % de tu velocidad máxima. Contados con el GPS del reloj una vez por segundo, así que compáralos solo con tus propias sesiones: los chalecos GPS de fútbol cuentan de otra forma." },
        hrModeMaximum: "% del máximo",
        hrModeReserve: "% de la reserva",
        hrMaximumNote: "Zonas como parte de tu frecuencia cardiaca máxima, como las indican los estudios de fútbol.",
        hrReserveNote: { r in "Zonas como parte de tu reserva cardiaca (Karvonen), con una frecuencia en reposo de \(r) ppm de los últimos 30 días. Para el fútbol no es claramente mejor que el % del máximo; está aquí por si la prefieres." },
        hrReserveMissing: { have, need in "La reserva cardiaca necesita la frecuencia en reposo de \(need) mañanas de los últimos 30 días (\(have) por ahora). Hasta entonces las zonas usan el % del máximo." },
        maxEstimated: { _ in "Estimada por tu edad: los límites de las zonas suelen desviarse hasta ±10 ppm y en algunos jugadores hasta ±20 ppm." },
        maxEstimateRises: "La estimación sube a tu máximo medido en cuanto dos sesiones de los últimos 12 meses midan más, con no más de 3 ppm de diferencia entre ellas.",
        maxFallback: "Sin año de nacimiento se suponen 190 ppm: toma las zonas solo como guía aproximada.",
        aboveShare: { p in "Por encima del \(p) % del máx." },
        above90Rough: "Tu frecuencia cardiaca máxima aún es una estimación, así que el tiempo por encima del 90 % es aproximado.",
        trendHighSpeedTitle: "Carrera rápida",
        trendSprintsTitle: "Sprints",
        trendLearning: { have, need in "Una tendencia necesita \(need) partidos de al menos 30 minutos (\(have) por ahora)." },
        trendSteady: { m, l, h, t in "Últimos 4 partidos: \(m) por 90 minutos (\(l)–\(h)), dentro de tu rango habitual. Los cambios por debajo del \(t) % son la variación normal entre partidos." },
        trendUp: { m, c, t in "Últimos 4 partidos: \(m) por 90 minutos, un \(c) % más que los 4 anteriores, más que la variación normal (\(t) %)." },
        trendDown: { m, c, t in "Últimos 4 partidos: \(m) por 90 minutos, un \(c) % menos que los 4 anteriores, más que la variación normal (\(t) %). La posición, la táctica y el marcador cambian mucho este valor." },
        trendZonesPersonal: "zonas personales",
        trendZonesStandard: "zonas estándar",
        trendNote: "El GPS del reloj se queda corto en esfuerzos rápidos breves, y la posición, la táctica y el marcador mueven mucho estos valores: compárate contigo mismo.",
        trendRecent: "Últimos 4 partidos",
        trendBandNote: "La banda verde es tu variación habitual alrededor de los 4 partidos anteriores; el punto son los últimos 4."
    )

    static let pl = MetricStrings(
        modeStandard: "Standardowe",
        modePersonal: "Osobiste",
        standardExplanation: "Progi używane przez większość piłkarskich systemów GPS: szybki bieg od 19,8 km/h, sprint od 25,2 km/h. Pochodzą z piłki zawodowej, więc amatorzy rzadziej wchodzą w górne strefy.",
        personalExplanation: "Szybki bieg zaczyna się od twojej prędkości tlenowej, a sprint od 80 % twojej prędkości maksymalnej, więc strefy pasują do twoich nóg. Każdy próg pozostaje standardowy, dopóki aplikacja go nie pozna.",
        highSpeedFromTest: { k, v, d in "Szybki bieg od \(k): twoja prędkość tlenowa z testu 30-15 z dnia \(d) (\(v) minus 2 km/h, około ±1,6 km/h)." },
        highSpeedNoTest: "Szybki bieg pozostaje na standardowych 19,8 km/h, dopóki nie zrobisz testu 30-15.",
        highSpeedStaleTest: { d in "Twój ostatni test 30-15 (\(d)) ma ponad 12 tygodni: powtórz go, aby szybki bieg liczył się od twojej prędkości tlenowej. Do tego czasu obowiązuje standardowe 19,8 km/h." },
        sprintFromTopSpeed: { k, t in "Sprint od \(k): 80 % twojej prędkości maksymalnej \(t) (druga najlepsza z ostatnich 12 miesięcy, utrzymana 2 s)." },
        sprintFromReserve: { k, t in "Sprint od \(k): 80 % twojej prędkości maksymalnej \(t) byłoby za blisko szybkiego biegu, więc zaczyna się w 30 % drogi od początku szybkiego biegu do prędkości maksymalnej." },
        sprintAboveFastRunning: { k, t, g in "Sprint od \(k): 80 % twojej prędkości maksymalnej \(t) byłoby za blisko szybkiego biegu, więc sprint zaczyna się \(g) powyżej początku szybkiego biegu." },
        sprintLearning: { have, need in
            let word = slavicPlural(need, one: "jednostka nie pokaże", few: "jednostki nie pokażą", many: "jednostek nie pokaże")
            return "Sprint pozostaje na standardowych 25,2 km/h, dopóki \(need) \(word) twojej prędkości maksymalnej (na razie \(have))."
        },
        standardComparison: "Porównania z innymi zawodnikami, karta zawodnika i wartości sezonu na 90 minut zawsze używają stref standardowych (19,8 / 25,2 km/h), takich jak w badaniach zawodowców.",
        thresholdsPersonal: { h, s in "Strefy osobiste: szybki bieg od \(h), sprint od \(s)." },
        thresholdsStandard: "Strefy standardowe: szybki bieg od 19,8 km/h, sprint od 25,2 km/h.",
        accelerationBadgeText: { g, w in "\(g)+ km/h w \(w) s" },
        accelerationRuleText: { g, w, p in "Przyspieszenia o co najmniej \(g) km/h w ciągu \(w) s, do co najmniej \(p) % twojej prędkości maksymalnej. Liczone z GPS zegarka raz na sekundę, więc porównuj je tylko z własnymi treningami: piłkarskie kamizelki GPS liczą inaczej." },
        hrModeMaximum: "% maksimum",
        hrModeReserve: "% rezerwy",
        hrMaximumNote: "Strefy jako część twojego tętna maksymalnego, tak jak podają je badania piłkarskie.",
        hrReserveNote: { r in "Strefy jako część twojej rezerwy tętna (Karvonen), z tętnem spoczynkowym \(r) uderzeń/min z ostatnich 30 dni. W piłce nie jest wyraźnie lepsza od % maksimum; jest tu, jeśli wolisz." },
        hrReserveMissing: { have, need in "Rezerwa tętna wymaga tętna spoczynkowego z \(need) poranków w ostatnich 30 dniach (na razie \(have)). Do tego czasu strefy używają % maksimum." },
        maxEstimated: { _ in "Szacunek z wieku: granice stref zwykle odbiegają o najwyżej ±10 uderzeń/min, u niektórych nawet o ±20 uderzeń/min." },
        maxEstimateRises: "Szacunek wzrośnie do zmierzonego maksimum, gdy dwie sesje z ostatnich 12 miesięcy zmierzą więcej, różniąc się najwyżej o 3 uderzenia/min.",
        maxFallback: "Brak roku urodzenia, więc przyjęto 190 uderzeń/min: traktuj strefy jako zgrubną wskazówkę.",
        aboveShare: { p in "Powyżej \(p) % maks." },
        above90Rough: "Tętno maksymalne to wciąż szacunek, więc czas powyżej 90 % jest przybliżony.",
        trendHighSpeedTitle: "Szybki bieg",
        trendSprintsTitle: "Sprinty",
        trendLearning: { have, need in
            "Trend wymaga \(need) \(slavicPlural(need, one: "meczu", few: "meczów", many: "meczów")) po co najmniej 30 minut (na razie \(have))."
        },
        trendSteady: { m, l, h, t in "Ostatnie 4 mecze: \(m) na 90 minut (\(l)–\(h)), w twoim zwykłym zakresie. Zmiany poniżej \(t) % to zwykłe wahania między meczami." },
        trendUp: { m, c, t in "Ostatnie 4 mecze: \(m) na 90 minut, o \(c) % więcej niż 4 poprzednie, ponad zwykłe wahania (\(t) %)." },
        trendDown: { m, c, t in "Ostatnie 4 mecze: \(m) na 90 minut, o \(c) % mniej niż 4 poprzednie, ponad zwykłe wahania (\(t) %). Pozycja, taktyka i wynik mocno zmieniają tę wartość." },
        trendZonesPersonal: "strefy osobiste",
        trendZonesStandard: "strefy standardowe",
        trendNote: "GPS zegarka zaniża krótkie szybkie wysiłki, a pozycja, taktyka i wynik mocno zmieniają te wartości: porównuj się ze sobą.",
        trendRecent: "Ostatnie 4 mecze",
        trendBandNote: "Zielone pasmo to twoje zwykłe wahania wokół 4 poprzednich meczów; kropka to ostatnie 4."
    )
}
