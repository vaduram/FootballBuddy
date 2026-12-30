import Foundation

extension L10n {
    /// Text for the sprint technique hints (beta) in the current language.
    public static var technique: TechniqueStrings { technique(.current) }

    public static func technique(_ language: AppLanguage) -> TechniqueStrings {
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

/// The technique card and its detail sheet. Hints speak about speed only, never about injuries.
public struct TechniqueStrings: Sendable {
    public let title: String
    public let beta: String
    /// Zone from and to (formatted metres), steps measured.
    public let zoneSteps: @Sendable (String, String, Int) -> String
    public let confidence: @Sendable (TechniqueConfidence) -> String
    public let footAheadTitle: String
    /// Degrees (formatted), steps that showed it, steps measured.
    public let footAheadSeen: @Sendable (String, Int, Int) -> String
    /// Centimetres the foot landed ahead of the hips.
    public let aheadOfHips: @Sendable (Int) -> String
    /// Video seconds and metres along the lane (formatted) of the example touchdown.
    public let exampleFrame: @Sendable (String, String) -> String
    public let footAheadWhy: String
    public let footAheadCue: String
    public let noHint: String
    /// Frames per second the video was filmed at.
    public let lowFrameRate: @Sendable (Int) -> String
    public let zoneNotSeen: String
    public let runnerTooSmall: String
    public let lowConfidence: String
    /// Steps found, steps needed.
    public let tooFewSteps: @Sendable (Int, Int) -> String
    /// Formatted numbers.
    public let stepRate: @Sendable (String) -> String
    public let stepLength: @Sendable (String) -> String
    public let trunkLean: @Sendable (String) -> String
    public let measuredNote: String
    public let measuresTitle: String
    public let notJudged: String
    public let touchdownTitle: String
    /// Formatted degrees.
    public let ankleInFront: @Sendable (String) -> String
    public let ankleBehind: @Sendable (String) -> String
    public let ankleUnderKnee: String
    /// Centimetres.
    public let footAheadOfHips: @Sendable (Int) -> String
    public let contactTitle: String
    /// Formatted seconds.
    public let onGround: @Sendable (String) -> String
    public let inAir: @Sendable (String) -> String
    public let startLeanTitle: String
    /// Formatted degrees.
    public let startLeanValue: @Sendable (String) -> String
    public let stepsMeasured: @Sendable (Int) -> String
    /// Captions of the two figures of a contact.
    public let touchdownLabel: String
    public let toeOffLabel: String
    public let howTitle: String
    public let studiesTitle: String
    public let touchdownHow: String
    public let touchdownStudies: String
    public let contactHow: String
    public let contactStudies: String
    public let startLeanHow: String
    public let startLeanStudies: String
    public let measureConfidenceNote: String
    public let seenTitle: String
    public let whyTitle: String
    public let tryTitle: String
    public let confidenceTitle: String
    public let confidenceNote: String
    public let seeFrame: String
    public let frameNote: String
    public let figureNote: String
    public let limits: String
    public let setupNote: String
    public let done: String
}

extension TechniqueStrings {
    public func title(_ check: TechniqueCheck) -> String {
        switch check {
        case .footAhead: footAheadTitle
        }
    }

    public func why(_ check: TechniqueCheck) -> String {
        switch check {
        case .footAhead: footAheadWhy
        }
    }

    public func cue(_ check: TechniqueCheck) -> String {
        switch check {
        case .footAhead: footAheadCue
        }
    }

    /// The card's line: what was seen, in one sentence.
    public func summary(_ hint: TechniqueHint, language: AppLanguage = .current) -> String {
        switch hint.check {
        case .footAhead: footAheadSeen(Format.number(hint.value, digits: 0, language: language), hint.flagged, hint.steps)
        }
    }

    /// The detail sheet's text: the summary and the supporting numbers.
    public func seen(_ hint: TechniqueHint, language: AppLanguage = .current) -> String {
        var text = summary(hint, language: language)
        switch hint.check {
        case .footAhead:
            if let ahead = hint.aheadOfHips, ahead > 0 { text += " " + aheadOfHips(Int((ahead * 100).rounded())) }
        }
        return text
    }

    public func example(_ hint: TechniqueHint, language: AppLanguage = .current) -> String {
        exampleFrame(Format.number(hint.frameTime, digits: 2, language: language), Format.number(hint.distance, digits: 0, language: language))
    }

    /// Why a video gave no hints.
    public func notice(_ technique: SprintTechnique, recordedFPS: Double) -> String? {
        guard let notice = technique.notice else { return nil }
        switch notice {
        case .lowFrameRate: return lowFrameRate(Int(recordedFPS.rounded()))
        case .zoneNotSeen: return zoneNotSeen
        case .runnerTooSmall: return runnerTooSmall
        case .lowConfidence: return lowConfidence
        case .tooFewSteps: return tooFewSteps(technique.stepsFound, TechniqueAnalyzer.minimumSteps)
        }
    }

    /// "4.4 steps/s · 1.95 m per step · trunk 7° forward", or `nil` before anything was measured.
    public func measured(_ technique: SprintTechnique, language: AppLanguage = .current) -> String? {
        var parts: [String] = []
        if let rate = technique.stepRate { parts.append(stepRate(Format.number(rate, digits: 1, language: language))) }
        if let length = technique.stepLength { parts.append(stepLength(Format.number(length, digits: 2, language: language))) }
        if let lean = technique.trunkLean { parts.append(trunkLean(Format.number(lean, digits: 0, language: language))) }
        return parts.isEmpty ? nil : parts.joined(separator: " · ")
    }

    public func title(_ kind: TechniqueMeasureKind) -> String {
        switch kind {
        case .touchdown: touchdownTitle
        case .contact: contactTitle
        case .startLean: startLeanTitle
        }
    }

    public func how(_ kind: TechniqueMeasureKind) -> String {
        switch kind {
        case .touchdown: touchdownHow
        case .contact: contactHow
        case .startLean: startLeanHow
        }
    }

    public func studies(_ kind: TechniqueMeasureKind) -> String {
        switch kind {
        case .touchdown: touchdownStudies
        case .contact: contactStudies
        case .startLean: startLeanStudies
        }
    }

    /// The numbers of a measure, e.g. "Ankle 3° behind the knee · foot 14 cm ahead of the hips".
    public func value(_ measure: TechniqueMeasure, language: AppLanguage = .current) -> String {
        switch measure.kind {
        case .touchdown:
            let degrees = Format.number(abs(measure.value), digits: 0, language: language)
            var parts = [degrees == "0" ? ankleUnderKnee : measure.value > 0 ? ankleInFront(degrees) : ankleBehind(degrees)]
            if let ahead = measure.aheadOfHips, ahead > 0 { parts.append(footAheadOfHips(Int((ahead * 100).rounded()))) }
            return parts.joined(separator: " · ")
        case .contact:
            var parts = [onGround(Format.number(measure.value, digits: 2, language: language))]
            if let flight = measure.flight { parts.append(inAir(Format.number(flight, digits: 2, language: language))) }
            return parts.joined(separator: " · ")
        case .startLean:
            return startLeanValue(Format.number(measure.value, digits: 0, language: language))
        }
    }

    public func example(_ measure: TechniqueMeasure, language: AppLanguage = .current) -> String {
        exampleFrame(Format.number(measure.frameTime, digits: 2, language: language),
                     Format.number(measure.distance, digits: 0, language: language))
    }
}

extension TechniqueStrings {
    static let en = TechniqueStrings(
        title: "Technique",
        beta: "Estimate",
        zoneSteps: { from, to, n in "\(from)–\(to) m · " + simplePlural(n, "\(n) step", "\(n) steps") },
        confidence: { confidence in
            switch confidence {
            case .medium: "Medium confidence"
            case .high: "High confidence"
            }
        },
        footAheadTitle: "Foot lands in front of the knee",
        footAheadSeen: { "At touchdown your ankle was \($0)° in front of your knee (median); \($1) of \($2) steps showed it." },
        aheadOfHips: { "Your foot landed about \($0) cm ahead of your hips." },
        exampleFrame: { "Example: touchdown at \($0) s in the video, near \($1) m." },
        footAheadWhy: "A foot that lands far in front of the body brakes every contact. In sprinters, a shorter touchdown distance and a foot that barely moved forward as it landed went with less braking (Hunter et al. 2005). Among team-sport players, those whose foot landed less far ahead of their centre of mass were faster at top speed (Clark et al. 2025).",
        footAheadCue: "Try: run tall and think \"step down under the hips\". Just before landing, let the foot come down and back to the ground instead of reaching forward with it. Practise it in a few relaxed build-up runs before you sprint flat out again.",
        noHint: "No hint from this run: at touchdown your ankle was not clearly in front of your knee.",
        lowFrameRate: { "Filmed at \($0) fps: technique needs at least \(Int(TechniqueAnalyzer.minimumFPS)) fps." },
        zoneNotSeen: "The 20–30 m part of the run was not seen clearly enough.",
        runnerTooSmall: "You were too small in the picture to judge technique. Use the Finish zone setup: the phone stands closer and sees 20–30 m.",
        lowConfidence: "Your knees and ankles were not seen clearly enough (light, motion blur or someone in front of you).",
        tooFewSteps: { "Steps found between 20 and 30 m: \($0); \($1) are needed." },
        stepRate: { "\($0) steps/s" },
        stepLength: { "\($0) m per step" },
        trunkLean: { "trunk \($0)° forward" },
        measuredNote: "Measured at touchdown in 20–30 m, for comparing your own runs; the app does not judge these.",
        measuresTitle: "Measured, not judged",
        notJudged: "Not judged",
        touchdownTitle: "Foot at touchdown",
        ankleInFront: { "Ankle \($0)° in front of the knee" },
        ankleBehind: { "Ankle \($0)° behind the knee" },
        ankleUnderKnee: "Ankle right under the knee",
        footAheadOfHips: { "foot \($0) cm ahead of the hips" },
        contactTitle: "Ground contact and flight",
        onGround: { "On the ground \($0) s" },
        inAir: { "in the air \($0) s" },
        startLeanTitle: "Trunk in the first steps",
        startLeanValue: { "Trunk \($0)° forward between 1 and 5 m" },
        stepsMeasured: { "Steps measured: \($0)" },
        touchdownLabel: "Touchdown",
        toeOffLabel: "Toe-off",
        howTitle: "How the camera measures it",
        studiesTitle: "What studies say",
        touchdownHow: "At each touchdown between 20 and 30 m the app measures how far the line from your knee to your ankle leans from vertical, and how far your ankle landed ahead of your hips. The phone finds the ankle joint only, not the heel or the toes, so it cannot tell how your foot was angled.",
        touchdownStudies: "A foot that lands far in front of the body brakes each contact. In sprinters, a shorter touchdown distance went with less braking (Hunter et al. 2005); among team-sport players, those whose foot landed less far ahead were faster at top speed (Clark et al. 2025). Your ankle was not clearly in front of your knee, so there is no hint.",
        contactHow: "Touchdown is the first frame your lower ankle stays put. Toe-off is the frame where the knee of the standing leg is straightest, as gait studies find it from joint centres (Fellin et al. 2010; Young et al. 2023); flight runs from toe-off to the next touchdown. This toe-off rule was not tested on sprints, so the times are approximate. One frame is 4 ms at 240 fps and 8 ms at 120 fps.",
        contactStudies: "Faster runners reach top speed by pushing harder into the ground, not by swinging their legs faster (Weyand et al. 2000). At the same top speed, team-sport players had longer contacts and shorter flights than track athletes (Meng et al. 2024). No study gave a cue that changes these times, so the app shows them for comparing your own runs and gives no hint.",
        startLeanHow: "From the whole-run video, while your hips go from 1 to 5 m: the line from the middle of your hips to the base of your neck, against the vertical taken from the markers; the median over all those frames. You are small in that picture, so take it as approximate and compare only runs filmed the same way.",
        startLeanStudies: "Studies disagree for team-sport players: rugby players who stayed more upright in the first steps moved faster (Calderbank et al. 2023), while in PE students a body leaning further forward went with a more horizontal push (Kugler & Janshen 2010). So the app shows the angle and does not judge it.",
        measureConfidenceNote: "Higher when more steps or frames were measured, the video had a high frame rate and you were big and sharp in the picture. It says how well the camera could measure, not whether the number is good.",
        seenTitle: "What the camera saw",
        whyTitle: "Why it matters for speed",
        tryTitle: "Try this",
        confidenceTitle: "Confidence",
        confidenceNote: "Higher when more steps showed it, the value was clearly past the limit, and your knees and ankles were big and sharp in the picture.",
        seeFrame: "See the frame",
        frameNote: "The touchdown is the middle frame; step through the frames around it.",
        figureNote: "Drawn from the stored body points: the video was deleted after the analysis.",
        limits: "An estimate. From one side camera and the body points the phone finds, tuned on simulated runs only and not yet checked against a coach. It looks at where the foot lands at touchdown in 20–30 m. The phone finds the ankle joint but no points on the foot, so it cannot see the heel, the toes or how the foot is angled. It cannot see the pelvis, trunk rotation, knees caving in or arms crossing, and it does not judge the start. Hints are about speed, not about injuries.",
        setupNote: "Technique hints need the Finish zone setup: only from there are you big enough in the picture.",
        done: "Done"
    )

    static let cs = TechniqueStrings(
        title: "Technika",
        beta: "Odhad",
        zoneSteps: { from, to, n in "\(from)–\(to) m · " + czechPlural(n, one: "1 krok", few: "\(n) kroky", many: "\(n) kroků") },
        confidence: { confidence in
            switch confidence {
            case .medium: "Střední jistota"
            case .high: "Vysoká jistota"
            }
        },
        footAheadTitle: "Noha dopadá před koleno",
        footAheadSeen: { "Při došlapu byl kotník \($0)° před kolenem (medián); ukázalo to \($1) z \($2) kroků." },
        aheadOfHips: { "Chodidlo dopadlo asi \($0) cm před boky." },
        exampleFrame: { "Příklad: došlap v \($0) s videa, kolem \($1) m." },
        footAheadWhy: "Noha, která dopadne daleko před tělo, při každém kontaktu brzdí. U sprinterů šla kratší vzdálenost došlapu a noha, která se při dopadu skoro nepohybovala dopředu, s menším brzděním (Hunter a kol. 2005). Mezi hráči kolektivních sportů byli v maximální rychlosti rychlejší ti, kterým noha dopadala méně daleko před těžiště (Clark a kol. 2025).",
        footAheadCue: "Zkus: běž vzpřímeně a mysli na „šlápni pod boky“. Těsně před dopadem nech nohu jít dolů a dozadu k zemi, nesahej s ní dopředu. Vyzkoušej to v několika volných stupňovaných bězích, než zase poběžíš naplno.",
        noHint: "Z tohoto běhu žádná rada: při došlapu nebyl kotník zřetelně před kolenem.",
        lowFrameRate: { "Natočeno rychlostí \($0) snímků/s: technika potřebuje aspoň \(Int(TechniqueAnalyzer.minimumFPS)) snímků/s." },
        zoneNotSeen: "Úsek 20–30 m nebyl vidět dost zřetelně.",
        runnerTooSmall: "Na záběru jsi byl moc malý, aby šla technika posoudit. Použij nastavení Cílový úsek: telefon stojí blíž a vidí 20–30 m.",
        lowConfidence: "Kolena a kotníky nebyly vidět dost zřetelně (světlo, rozmazání pohybem nebo někdo před tebou).",
        tooFewSteps: { "Nalezené kroky mezi 20 a 30 m: \($0); potřeba je \($1)." },
        stepRate: { "\($0) kroků/s" },
        stepLength: { "\($0) m na krok" },
        trunkLean: { "trup \($0)° vpřed" },
        measuredNote: "Měřeno při došlapu v úseku 20–30 m, pro srovnání tvých vlastních běhů; aplikace tyto hodnoty nehodnotí.",
        measuresTitle: "Změřeno, nehodnoceno",
        notJudged: "Nehodnoceno",
        touchdownTitle: "Noha při došlapu",
        ankleInFront: { "Kotník \($0)° před kolenem" },
        ankleBehind: { "Kotník \($0)° za kolenem" },
        ankleUnderKnee: "Kotník přímo pod kolenem",
        footAheadOfHips: { "chodidlo \($0) cm před boky" },
        contactTitle: "Kontakt se zemí a let",
        onGround: { "Na zemi \($0) s" },
        inAir: { "ve vzduchu \($0) s" },
        startLeanTitle: "Trup v prvních krocích",
        startLeanValue: { "Trup \($0)° vpřed mezi 1 a 5 m" },
        stepsMeasured: { "Změřené kroky: \($0)" },
        touchdownLabel: "Došlap",
        toeOffLabel: "Odraz",
        howTitle: "Jak to kamera měří",
        studiesTitle: "Co říkají studie",
        touchdownHow: "Při každém došlapu mezi 20 a 30 m aplikace změří, jak moc se spojnice kolena a kotníku odklání od svislice a jak daleko před boky kotník dopadl. Telefon najde jen kloub kotníku, ne patu ani špičku, takže nepozná, jak bylo chodidlo natočené.",
        touchdownStudies: "Noha, která dopadne daleko před tělo, při každém kontaktu brzdí. U sprinterů šla kratší vzdálenost došlapu s menším brzděním (Hunter a kol. 2005); mezi hráči kolektivních sportů byli v maximální rychlosti rychlejší ti, kterým noha dopadala méně daleko vpředu (Clark a kol. 2025). Kotník nebyl zřetelně před kolenem, proto žádná rada.",
        contactHow: "Došlap je první snímek, kdy níže položený kotník zůstane na místě. Odraz je snímek, kdy je koleno stojné nohy nejvíc natažené, jak ho studie chůze a běhu určují z kloubů (Fellin a kol. 2010; Young a kol. 2023); let trvá od odrazu do dalšího došlapu. Toto pravidlo pro odraz nebylo ověřeno na sprintu, časy jsou proto přibližné. Jeden snímek je 4 ms při 240 snímcích/s a 8 ms při 120 snímcích/s.",
        contactStudies: "Rychlejší běžci dosahují maximální rychlosti tím, že silněji tlačí do země, ne rychlejším švihem nohou (Weyand a kol. 2000). Při stejné maximální rychlosti měli hráči kolektivních sportů delší kontakty a kratší lety než atleti (Meng a kol. 2024). Žádná studie nedala radu, jak tyto časy změnit, proto je aplikace ukazuje pro srovnání tvých vlastních běhů a radu nedává.",
        startLeanHow: "Z videa celého běhu, zatímco se boky posunou z 1 na 5 m: spojnice středu boků a kořene krku proti svislici odvozené ze značek; medián ze všech těch snímků. Na tom záběru jsi malý, ber to proto jako přibližné a porovnávej jen běhy natočené stejně.",
        startLeanStudies: "Studie se u hráčů kolektivních sportů neshodují: ragbisté, kteří byli v prvních krocích vzpřímenější, se pohybovali rychleji (Calderbank a kol. 2023), zatímco u studentů tělesné výchovy šlo tělo víc nakloněné vpřed s vodorovnějším odrazem (Kugler a Janshen 2010). Aplikace proto úhel ukazuje a nehodnotí ho.",
        measureConfidenceNote: "Vyšší, když se změřilo víc kroků nebo snímků, video mělo vysokou snímkovou frekvenci a na záběru jsi byl velký a ostrý. Říká, jak dobře mohla kamera měřit, ne jestli je číslo dobré.",
        seenTitle: "Co kamera viděla",
        whyTitle: "Proč je to důležité pro rychlost",
        tryTitle: "Zkus tohle",
        confidenceTitle: "Jistota",
        confidenceNote: "Vyšší, když to ukázalo víc kroků, hodnota byla zřetelně za hranicí a kolena i kotníky byly na záběru velké a ostré.",
        seeFrame: "Ukázat snímek",
        frameNote: "Došlap je prostřední snímek; projdi si snímky kolem něj.",
        figureNote: "Nakresleno z uložených bodů těla: video se po analýze smazalo.",
        limits: "Odhad. Z jedné kamery ze strany a z bodů těla, které najde telefon; vyladěno jen na simulovaných bězích a zatím neporovnáno s trenérem. Sleduje, kam dopadá noha při došlapu v úseku 20–30 m. Telefon najde kloub kotníku, ale žádné body na chodidle, takže nevidí patu, špičku ani natočení chodidla. Nevidí pánev, rotaci trupu, padání kolen dovnitř ani křížení paží a neposuzuje start. Rady jsou o rychlosti, ne o zraněních.",
        setupNote: "Rady k technice potřebují nastavení Cílový úsek: jen odtud jsi na záběru dost velký.",
        done: "Hotovo"
    )

    static let de = TechniqueStrings(
        title: "Technik",
        beta: "Schätzung",
        zoneSteps: { from, to, n in "\(from)–\(to) m · " + simplePlural(n, "\(n) Schritt", "\(n) Schritte") },
        confidence: { confidence in
            switch confidence {
            case .medium: "Mittlere Sicherheit"
            case .high: "Hohe Sicherheit"
            }
        },
        footAheadTitle: "Fuß landet vor dem Knie",
        footAheadSeen: { "Beim Aufsetzen war dein Knöchel \($0)° vor dem Knie (Median); \($1) von \($2) Schritten zeigten das." },
        aheadOfHips: { "Dein Fuß landete etwa \($0) cm vor der Hüfte." },
        exampleFrame: { "Beispiel: Aufsetzen bei \($0) s im Video, bei etwa \($1) m." },
        footAheadWhy: "Ein Fuß, der weit vor dem Körper landet, bremst bei jedem Bodenkontakt. Bei Sprintern gingen ein kürzerer Aufsetzabstand und ein Fuß, der sich beim Aufsetzen kaum noch nach vorn bewegte, mit weniger Bremsen einher (Hunter et al. 2005). Unter Teamsportlern waren diejenigen, deren Fuß weniger weit vor dem Körperschwerpunkt landete, bei Höchstgeschwindigkeit schneller (Clark et al. 2025).",
        footAheadCue: "Probier: Lauf aufrecht und denk „unter die Hüfte treten“. Lass den Fuß kurz vor dem Aufsetzen nach unten und hinten zum Boden gehen, statt nach vorn zu greifen. Übe das in ein paar lockeren Steigerungsläufen, bevor du wieder voll sprintest.",
        noHint: "Kein Hinweis aus diesem Lauf: Beim Aufsetzen war dein Knöchel nicht deutlich vor dem Knie.",
        lowFrameRate: { "Mit \($0) Bildern/s gefilmt: Für die Technik braucht es mindestens \(Int(TechniqueAnalyzer.minimumFPS)) Bilder/s." },
        zoneNotSeen: "Der Abschnitt 20–30 m war nicht deutlich genug zu sehen.",
        runnerTooSmall: "Du warst im Bild zu klein, um die Technik zu beurteilen. Nimm die Aufstellung Zielbereich: Das Handy steht näher und sieht 20–30 m.",
        lowConfidence: "Knie und Knöchel waren nicht deutlich genug zu sehen (Licht, Bewegungsunschärfe oder jemand vor dir).",
        tooFewSteps: { "Gefundene Schritte zwischen 20 und 30 m: \($0); nötig sind \($1)." },
        stepRate: { "\($0) Schritte/s" },
        stepLength: { "\($0) m pro Schritt" },
        trunkLean: { "Oberkörper \($0)° nach vorn" },
        measuredNote: "Beim Aufsetzen in 20–30 m gemessen, zum Vergleich deiner eigenen Läufe; die App bewertet diese Werte nicht.",
        measuresTitle: "Gemessen, nicht bewertet",
        notJudged: "Nicht bewertet",
        touchdownTitle: "Fuß beim Aufsetzen",
        ankleInFront: { "Knöchel \($0)° vor dem Knie" },
        ankleBehind: { "Knöchel \($0)° hinter dem Knie" },
        ankleUnderKnee: "Knöchel genau unter dem Knie",
        footAheadOfHips: { "Fuß \($0) cm vor der Hüfte" },
        contactTitle: "Bodenkontakt und Flug",
        onGround: { "Am Boden \($0) s" },
        inAir: { "in der Luft \($0) s" },
        startLeanTitle: "Oberkörper in den ersten Schritten",
        startLeanValue: { "Oberkörper \($0)° nach vorn zwischen 1 und 5 m" },
        stepsMeasured: { "Gemessene Schritte: \($0)" },
        touchdownLabel: "Aufsetzen",
        toeOffLabel: "Abdruck",
        howTitle: "Wie die Kamera es misst",
        studiesTitle: "Was Studien sagen",
        touchdownHow: "Bei jedem Aufsetzen zwischen 20 und 30 m misst die App, wie weit die Linie vom Knie zum Knöchel von der Senkrechten abweicht und wie weit vor der Hüfte der Knöchel landete. Das Handy findet nur das Sprunggelenk, nicht Ferse oder Zehen, und erkennt daher nicht, wie der Fuß geneigt war.",
        touchdownStudies: "Ein Fuß, der weit vor dem Körper landet, bremst bei jedem Kontakt. Bei Sprintern ging ein kürzerer Aufsetzabstand mit weniger Bremsen einher (Hunter et al. 2005); unter Teamsportlern waren diejenigen bei Höchstgeschwindigkeit schneller, deren Fuß weniger weit vorn landete (Clark et al. 2025). Dein Knöchel war nicht deutlich vor dem Knie, daher kein Hinweis.",
        contactHow: "Aufsetzen ist das erste Bild, in dem der untere Knöchel stehen bleibt. Abdruck ist das Bild, in dem das Knie des Standbeins am geradesten ist, so wie Gangstudien ihn aus Gelenkpunkten bestimmen (Fellin et al. 2010; Young et al. 2023); der Flug reicht vom Abdruck bis zum nächsten Aufsetzen. Diese Abdruck-Regel wurde nicht im Sprint geprüft, die Zeiten sind daher ungefähr. Ein Bild sind 4 ms bei 240 Bildern/s und 8 ms bei 120 Bildern/s.",
        contactStudies: "Schnellere Läufer erreichen ihre Höchstgeschwindigkeit, indem sie stärker in den Boden drücken, nicht indem sie die Beine schneller schwingen (Weyand et al. 2000). Bei gleicher Höchstgeschwindigkeit hatten Teamsportler längere Bodenkontakte und kürzere Flugphasen als Leichtathleten (Meng et al. 2024). Keine Studie nannte einen Hinweis, der diese Zeiten ändert; die App zeigt sie zum Vergleich deiner eigenen Läufe und gibt keinen Hinweis.",
        startLeanHow: "Aus dem Video des ganzen Laufs, während deine Hüfte von 1 auf 5 m kommt: die Linie von der Hüftmitte zum Halsansatz gegen die Senkrechte aus den Markierungen; der Median über all diese Bilder. In diesem Bild bist du klein, nimm den Wert daher als ungefähr und vergleiche nur gleich gefilmte Läufe.",
        startLeanStudies: "Für Teamsportler sind sich Studien nicht einig: Rugbyspieler, die in den ersten Schritten aufrechter blieben, waren schneller (Calderbank et al. 2023), während bei Sportstudierenden ein weiter nach vorn geneigter Körper mit einem waagerechteren Abdruck einherging (Kugler & Janshen 2010). Deshalb zeigt die App den Winkel und bewertet ihn nicht.",
        measureConfidenceNote: "Höher, wenn mehr Schritte oder Bilder gemessen wurden, das Video eine hohe Bildrate hatte und du groß und scharf im Bild warst. Sie sagt, wie gut die Kamera messen konnte, nicht ob der Wert gut ist.",
        seenTitle: "Was die Kamera sah",
        whyTitle: "Warum es für das Tempo zählt",
        tryTitle: "Probier das",
        confidenceTitle: "Sicherheit",
        confidenceNote: "Höher, wenn mehr Schritte es zeigten, der Wert deutlich über der Grenze lag und Knie und Knöchel groß und scharf im Bild waren.",
        seeFrame: "Bild ansehen",
        frameNote: "Das Aufsetzen ist das mittlere Bild; blättere durch die Bilder darum herum.",
        figureNote: "Aus den gespeicherten Körperpunkten gezeichnet: Das Video wurde nach der Analyse gelöscht.",
        limits: "Eine Schätzung. Aus einer seitlichen Kamera und den Körperpunkten, die das Handy findet; nur an simulierten Läufen abgestimmt und noch nicht mit einem Trainer abgeglichen. Bewertet wird, wo der Fuß in 20–30 m aufsetzt. Das Handy findet das Sprunggelenk, aber keine Punkte am Fuß, und sieht daher weder Ferse noch Zehen noch die Neigung des Fußes. Becken, Rumpfrotation, nach innen knickende Knie oder überkreuzende Arme sieht die Kamera nicht, und den Start bewertet sie nicht. Die Hinweise betreffen das Tempo, nicht Verletzungen.",
        setupNote: "Technik-Hinweise brauchen die Aufstellung Zielbereich: Nur von dort bist du groß genug im Bild.",
        done: "Fertig"
    )

    static let fr = TechniqueStrings(
        title: "Technique",
        beta: "Estimation",
        zoneSteps: { from, to, n in "\(from)–\(to) m · " + simplePlural(n, "\(n) foulée", "\(n) foulées") },
        confidence: { confidence in
            switch confidence {
            case .medium: "Confiance moyenne"
            case .high: "Confiance élevée"
            }
        },
        footAheadTitle: "Le pied se pose devant le genou",
        footAheadSeen: { "Au contact, ta cheville était \($0)° devant ton genou (médiane) ; \($1) foulées sur \($2) le montraient." },
        aheadOfHips: { "Ton pied s'est posé environ \($0) cm devant tes hanches." },
        exampleFrame: { "Exemple : contact à \($0) s dans la vidéo, vers \($1) m." },
        footAheadWhy: "Un pied qui se pose loin devant le corps freine à chaque appui. Chez des sprinteurs, une distance de pose plus courte et un pied qui n'avançait presque plus au contact allaient avec moins de freinage (Hunter et al. 2005). Chez des joueurs de sports collectifs, ceux dont le pied se posait moins loin devant le centre de masse étaient plus rapides en vitesse maximale (Clark et al. 2025).",
        footAheadCue: "Essaie : cours grand et pense « poser sous les hanches ». Juste avant le contact, laisse le pied redescendre vers le sol en revenant vers l'arrière au lieu d'aller le chercher devant. Entraîne-le sur quelques accélérations progressives détendues avant de resprinter à fond.",
        noHint: "Aucun conseil pour cette course : au contact, ta cheville n'était pas nettement devant ton genou.",
        lowFrameRate: { "Filmé à \($0) images/s : la technique demande au moins \(Int(TechniqueAnalyzer.minimumFPS)) images/s." },
        zoneNotSeen: "La portion 20–30 m n'a pas été vue assez nettement.",
        runnerTooSmall: "Tu étais trop petit à l'image pour juger la technique. Utilise le réglage Zone d'arrivée : le téléphone est plus près et voit 20–30 m.",
        lowConfidence: "Tes genoux et tes chevilles n'étaient pas assez nets (lumière, flou de bougé ou quelqu'un devant toi).",
        tooFewSteps: { "Foulées trouvées entre 20 et 30 m : \($0) ; il en faut \($1)." },
        stepRate: { "\($0) foulées/s" },
        stepLength: { "\($0) m par foulée" },
        trunkLean: { "buste incliné de \($0)° vers l'avant" },
        measuredNote: "Mesuré au contact entre 20 et 30 m, pour comparer tes propres courses ; l'app ne juge pas ces valeurs.",
        measuresTitle: "Mesuré, non jugé",
        notJudged: "Non jugé",
        touchdownTitle: "Pied au contact",
        ankleInFront: { "Cheville \($0)° devant le genou" },
        ankleBehind: { "Cheville \($0)° derrière le genou" },
        ankleUnderKnee: "Cheville juste sous le genou",
        footAheadOfHips: { "pied \($0) cm devant les hanches" },
        contactTitle: "Contact au sol et envol",
        onGround: { "Au sol \($0) s" },
        inAir: { "en l'air \($0) s" },
        startLeanTitle: "Buste dans les premiers appuis",
        startLeanValue: { "Buste incliné de \($0)° vers l'avant entre 1 et 5 m" },
        stepsMeasured: { "Foulées mesurées : \($0)" },
        touchdownLabel: "Contact",
        toeOffLabel: "Décollage",
        howTitle: "Comment la caméra le mesure",
        studiesTitle: "Ce que disent les études",
        touchdownHow: "À chaque contact entre 20 et 30 m, l'app mesure de combien la ligne du genou à la cheville penche par rapport à la verticale, et à quelle distance devant tes hanches ta cheville s'est posée. Le téléphone ne trouve que l'articulation de la cheville, ni le talon ni les orteils : il ne peut donc pas dire comment ton pied était orienté.",
        touchdownStudies: "Un pied qui se pose loin devant le corps freine à chaque appui. Chez des sprinteurs, une distance de pose plus courte allait avec moins de freinage (Hunter et al. 2005) ; chez des joueurs de sports collectifs, ceux dont le pied se posait moins loin devant étaient plus rapides en vitesse maximale (Clark et al. 2025). Ta cheville n'était pas nettement devant ton genou, donc pas de conseil.",
        contactHow: "Le contact est la première image où ta cheville la plus basse reste en place. Le décollage est l'image où le genou de la jambe d'appui est le plus tendu, comme le déterminent les études de la marche et de la course à partir des articulations (Fellin et al. 2010 ; Young et al. 2023) ; l'envol va du décollage au contact suivant. Cette règle n'a pas été testée en sprint, les temps sont donc approximatifs. Une image dure 4 ms à 240 images/s et 8 ms à 120 images/s.",
        contactStudies: "Les coureurs plus rapides atteignent leur vitesse maximale en poussant plus fort dans le sol, pas en ramenant leurs jambes plus vite (Weyand et al. 2000). À vitesse maximale égale, les joueurs de sports collectifs avaient des appuis plus longs et des envols plus courts que les athlètes (Meng et al. 2024). Aucune étude ne donne de consigne qui modifie ces temps : l'app les montre pour comparer tes propres courses et ne donne pas de conseil.",
        startLeanHow: "D'après la vidéo de toute la course, pendant que tes hanches passent de 1 à 5 m : la ligne du milieu des hanches à la base du cou, comparée à la verticale tirée des repères ; la médiane sur toutes ces images. Tu es petit sur cette image : prends la valeur comme approximative et compare seulement des courses filmées de la même façon.",
        startLeanStudies: "Les études ne s'accordent pas pour les sports collectifs : des rugbymen restés plus droits dans les premiers appuis allaient plus vite (Calderbank et al. 2023), tandis que chez des étudiants en sport, un corps plus penché vers l'avant allait avec une poussée plus horizontale (Kugler & Janshen 2010). L'app montre donc l'angle sans le juger.",
        measureConfidenceNote: "Plus élevée quand plus de foulées ou d'images ont été mesurées, que la vidéo avait une fréquence d'images élevée et que tu étais grand et net à l'image. Elle dit à quel point la caméra pouvait bien mesurer, pas si la valeur est bonne.",
        seenTitle: "Ce que la caméra a vu",
        whyTitle: "Pourquoi c'est important pour la vitesse",
        tryTitle: "À essayer",
        confidenceTitle: "Confiance",
        confidenceNote: "Plus élevée quand plus de foulées le montraient, que la valeur dépassait nettement la limite et que genoux et chevilles étaient grands et nets à l'image.",
        seeFrame: "Voir l'image",
        frameNote: "Le contact est l'image du milieu ; fais défiler les images autour.",
        figureNote: "Dessiné à partir des points du corps enregistrés : la vidéo a été supprimée après l'analyse.",
        limits: "Une estimation. À partir d'une caméra de côté et des points du corps que trouve le téléphone ; réglé uniquement sur des courses simulées et pas encore comparé à l'avis d'un entraîneur. Il regarde où le pied se pose au contact entre 20 et 30 m. Le téléphone trouve l'articulation de la cheville mais aucun point sur le pied : il ne voit ni le talon, ni les orteils, ni l'orientation du pied. Il ne voit ni le bassin, ni la rotation du buste, ni les genoux qui rentrent, ni les bras qui se croisent, et il ne juge pas le départ. Les conseils portent sur la vitesse, pas sur les blessures.",
        setupNote: "Les conseils de technique demandent le réglage Zone d'arrivée : c'est seulement de là que tu es assez grand à l'image.",
        done: "OK"
    )

    static let es = TechniqueStrings(
        title: "Técnica",
        beta: "Estimación",
        zoneSteps: { from, to, n in "\(from)–\(to) m · " + simplePlural(n, "\(n) paso", "\(n) pasos") },
        confidence: { confidence in
            switch confidence {
            case .medium: "Confianza media"
            case .high: "Confianza alta"
            }
        },
        footAheadTitle: "El pie aterriza delante de la rodilla",
        footAheadSeen: { "Al apoyar, tu tobillo estaba \($0)° por delante de la rodilla (mediana); \($1) de \($2) pasos lo mostraron." },
        aheadOfHips: { "Tu pie aterrizó unos \($0) cm por delante de la cadera." },
        exampleFrame: { "Ejemplo: apoyo a los \($0) s del vídeo, hacia los \($1) m." },
        footAheadWhy: "Un pie que aterriza muy por delante del cuerpo frena en cada apoyo. En velocistas, una distancia de apoyo más corta y un pie que apenas avanzaba al tocar el suelo iban con menos frenado (Hunter et al. 2005). Entre jugadores de deportes de equipo, los que apoyaban el pie menos por delante de su centro de masas eran más rápidos a velocidad máxima (Clark et al. 2025).",
        footAheadCue: "Prueba: corre alto y piensa «pisa bajo la cadera». Justo antes de apoyar, deja que el pie baje hacia el suelo y hacia atrás en vez de estirarlo hacia delante. Pruébalo en unas cuantas progresiones relajadas antes de volver a esprintar a tope.",
        noHint: "Sin consejo en esta carrera: al apoyar, tu tobillo no estaba claramente por delante de la rodilla.",
        lowFrameRate: { "Grabado a \($0) fps: la técnica necesita al menos \(Int(TechniqueAnalyzer.minimumFPS)) fps." },
        zoneNotSeen: "El tramo de 20–30 m no se vio con suficiente claridad.",
        runnerTooSmall: "Salías demasiado pequeño en la imagen para juzgar la técnica. Usa la colocación Zona de llegada: el teléfono está más cerca y ve 20–30 m.",
        lowConfidence: "Las rodillas y los tobillos no se vieron con suficiente claridad (luz, desenfoque por movimiento o alguien delante de ti).",
        tooFewSteps: { "Pasos encontrados entre 20 y 30 m: \($0); hacen falta \($1)." },
        stepRate: { "\($0) pasos/s" },
        stepLength: { "\($0) m por paso" },
        trunkLean: { "tronco \($0)° hacia delante" },
        measuredNote: "Medido al apoyar entre 20 y 30 m, para comparar tus propias carreras; la app no valora estos datos.",
        measuresTitle: "Medido, sin valorar",
        notJudged: "Sin valorar",
        touchdownTitle: "Pie al apoyar",
        ankleInFront: { "Tobillo \($0)° por delante de la rodilla" },
        ankleBehind: { "Tobillo \($0)° por detrás de la rodilla" },
        ankleUnderKnee: "Tobillo justo bajo la rodilla",
        footAheadOfHips: { "pie \($0) cm por delante de la cadera" },
        contactTitle: "Contacto con el suelo y vuelo",
        onGround: { "En el suelo \($0) s" },
        inAir: { "en el aire \($0) s" },
        startLeanTitle: "Tronco en los primeros pasos",
        startLeanValue: { "Tronco \($0)° hacia delante entre 1 y 5 m" },
        stepsMeasured: { "Pasos medidos: \($0)" },
        touchdownLabel: "Apoyo",
        toeOffLabel: "Despegue",
        howTitle: "Cómo lo mide la cámara",
        studiesTitle: "Qué dicen los estudios",
        touchdownHow: "En cada apoyo entre 20 y 30 m la app mide cuánto se inclina respecto a la vertical la línea de la rodilla al tobillo, y a qué distancia por delante de la cadera aterrizó el tobillo. El teléfono solo encuentra la articulación del tobillo, no el talón ni los dedos, así que no puede saber cómo estaba orientado el pie.",
        touchdownStudies: "Un pie que aterriza muy por delante del cuerpo frena en cada apoyo. En velocistas, una distancia de apoyo más corta iba con menos frenado (Hunter et al. 2005); entre jugadores de deportes de equipo, los que apoyaban el pie menos por delante eran más rápidos a velocidad máxima (Clark et al. 2025). Tu tobillo no estaba claramente por delante de la rodilla, así que no hay consejo.",
        contactHow: "El apoyo es el primer fotograma en que tu tobillo más bajo se queda quieto. El despegue es el fotograma en que la rodilla de la pierna de apoyo está más extendida, como lo determinan los estudios de la marcha y la carrera a partir de las articulaciones (Fellin et al. 2010; Young et al. 2023); el vuelo va del despegue al siguiente apoyo. Esta regla no se probó en esprints, así que los tiempos son aproximados. Un fotograma son 4 ms a 240 fps y 8 ms a 120 fps.",
        contactStudies: "Los corredores más rápidos alcanzan su velocidad máxima empujando más fuerte contra el suelo, no moviendo las piernas más rápido por el aire (Weyand et al. 2000). A igual velocidad máxima, los jugadores de deportes de equipo tenían apoyos más largos y vuelos más cortos que los atletas (Meng et al. 2024). Ningún estudio dio una pauta que cambie estos tiempos, así que la app los muestra para comparar tus propias carreras y no da consejo.",
        startLeanHow: "Del vídeo de toda la carrera, mientras tu cadera pasa de 1 a 5 m: la línea del centro de la cadera a la base del cuello, frente a la vertical tomada de las marcas; la mediana de todos esos fotogramas. En esa imagen sales pequeño, así que tómalo como aproximado y compara solo carreras grabadas igual.",
        startLeanStudies: "Los estudios no coinciden para deportes de equipo: jugadores de rugby que iban más erguidos en los primeros pasos eran más rápidos (Calderbank et al. 2023), mientras que en estudiantes de educación física un cuerpo más inclinado hacia delante iba con un empuje más horizontal (Kugler y Janshen 2010). Por eso la app muestra el ángulo y no lo valora.",
        measureConfidenceNote: "Más alta cuando se midieron más pasos o fotogramas, el vídeo tenía muchos fps y salías grande y nítido. Indica lo bien que pudo medir la cámara, no si el valor es bueno.",
        seenTitle: "Lo que vio la cámara",
        whyTitle: "Por qué importa para la velocidad",
        tryTitle: "Prueba esto",
        confidenceTitle: "Confianza",
        confidenceNote: "Más alta cuando más pasos lo mostraron, el valor superó claramente el límite y las rodillas y los tobillos se veían grandes y nítidos.",
        seeFrame: "Ver el fotograma",
        frameNote: "El apoyo es el fotograma del medio; pasa por los fotogramas de alrededor.",
        figureNote: "Dibujado con los puntos del cuerpo guardados: el vídeo se borró tras el análisis.",
        limits: "Una estimación. Con una cámara lateral y los puntos del cuerpo que encuentra el teléfono; ajustado solo con carreras simuladas y aún sin comparar con un entrenador. Mira dónde apoya el pie entre 20 y 30 m. El teléfono encuentra la articulación del tobillo pero ningún punto del pie, así que no ve el talón, los dedos ni la orientación del pie. No ve la pelvis, la rotación del tronco, las rodillas que se van hacia dentro ni los brazos que se cruzan, y no valora la salida. Los consejos tratan de velocidad, no de lesiones.",
        setupNote: "Los consejos de técnica necesitan la colocación Zona de llegada: solo desde ahí sales lo bastante grande en la imagen.",
        done: "Hecho"
    )

    static let pl = TechniqueStrings(
        title: "Technika",
        beta: "Szacunek",
        zoneSteps: { from, to, n in "\(from)–\(to) m · " + slavicPlural(n, one: "1 krok", few: "\(n) kroki", many: "\(n) kroków") },
        confidence: { confidence in
            switch confidence {
            case .medium: "Średnia pewność"
            case .high: "Wysoka pewność"
            }
        },
        footAheadTitle: "Stopa ląduje przed kolanem",
        footAheadSeen: { "Przy postawieniu stopy kostka była \($0)° przed kolanem (mediana); pokazało to \($1) z \($2) kroków." },
        aheadOfHips: { "Stopa wylądowała około \($0) cm przed biodrami." },
        exampleFrame: { "Przykład: postawienie stopy w \($0) s nagrania, około \($1) m." },
        footAheadWhy: "Stopa, która ląduje daleko przed ciałem, hamuje przy każdym kontakcie. U sprinterów krótsza odległość postawienia stopy i stopa, która przy lądowaniu prawie nie przesuwała się do przodu, wiązały się z mniejszym hamowaniem (Hunter i in. 2005). Wśród zawodników sportów zespołowych szybsi przy maksymalnej prędkości byli ci, którym stopa lądowała mniej daleko przed środkiem masy (Clark i in. 2025).",
        footAheadCue: "Spróbuj: biegnij wysoko i myśl „stawiam stopę pod biodrami”. Tuż przed lądowaniem pozwól stopie iść w dół i do tyłu, do ziemi, zamiast sięgać nią do przodu. Przećwicz to w kilku luźnych przebieżkach z narastającą prędkością, zanim znów pobiegniesz na maksa.",
        noHint: "Brak wskazówki z tego biegu: przy postawieniu stopy kostka nie była wyraźnie przed kolanem.",
        lowFrameRate: { "Nagrano z \($0) kl./s: technika wymaga co najmniej \(Int(TechniqueAnalyzer.minimumFPS)) kl./s." },
        zoneNotSeen: "Odcinek 20–30 m nie był widoczny wystarczająco wyraźnie.",
        runnerTooSmall: "Byłeś na obrazie za mały, by ocenić technikę. Użyj ustawienia Strefa mety: telefon stoi bliżej i widzi 20–30 m.",
        lowConfidence: "Kolana i kostki nie były widoczne wystarczająco wyraźnie (światło, rozmycie ruchu lub ktoś przed tobą).",
        tooFewSteps: { "Znalezione kroki między 20 a 30 m: \($0); potrzeba \($1)." },
        stepRate: { "\($0) kroków/s" },
        stepLength: { "\($0) m na krok" },
        trunkLean: { "tułów \($0)° do przodu" },
        measuredNote: "Zmierzone przy postawieniu stopy na odcinku 20–30 m, do porównania twoich własnych biegów; aplikacja tych wartości nie ocenia.",
        measuresTitle: "Zmierzone, bez oceny",
        notJudged: "Bez oceny",
        touchdownTitle: "Stopa przy postawieniu",
        ankleInFront: { "Kostka \($0)° przed kolanem" },
        ankleBehind: { "Kostka \($0)° za kolanem" },
        ankleUnderKnee: "Kostka tuż pod kolanem",
        footAheadOfHips: { "stopa \($0) cm przed biodrami" },
        contactTitle: "Kontakt z podłożem i lot",
        onGround: { "Na ziemi \($0) s" },
        inAir: { "w powietrzu \($0) s" },
        startLeanTitle: "Tułów w pierwszych krokach",
        startLeanValue: { "Tułów \($0)° do przodu między 1 a 5 m" },
        stepsMeasured: { "Zmierzone kroki: \($0)" },
        touchdownLabel: "Postawienie stopy",
        toeOffLabel: "Oderwanie stopy",
        howTitle: "Jak mierzy kamera",
        studiesTitle: "Co mówią badania",
        touchdownHow: "Przy każdym postawieniu stopy między 20 a 30 m aplikacja mierzy, jak bardzo linia od kolana do kostki odchyla się od pionu i jak daleko przed biodrami wylądowała kostka. Telefon znajduje tylko staw skokowy, nie piętę ani palce, więc nie wie, jak była ustawiona stopa.",
        touchdownStudies: "Stopa, która ląduje daleko przed ciałem, hamuje przy każdym kontakcie. U sprinterów krótsza odległość postawienia stopy wiązała się z mniejszym hamowaniem (Hunter i in. 2005); wśród zawodników sportów zespołowych szybsi przy maksymalnej prędkości byli ci, którym stopa lądowała mniej daleko z przodu (Clark i in. 2025). Twoja kostka nie była wyraźnie przed kolanem, więc nie ma wskazówki.",
        contactHow: "Postawienie stopy to pierwsza klatka, w której niżej położona kostka zostaje w miejscu. Oderwanie stopy to klatka, w której kolano nogi podporowej jest najbardziej wyprostowane, tak jak wyznaczają je badania chodu i biegu na podstawie stawów (Fellin i in. 2010; Young i in. 2023); lot trwa od oderwania do następnego postawienia stopy. Tej reguły nie sprawdzono w sprincie, więc czasy są przybliżone. Jedna klatka to 4 ms przy 240 kl./s i 8 ms przy 120 kl./s.",
        contactStudies: "Szybsi biegacze osiągają maksymalną prędkość, mocniej odpychając się od podłoża, a nie szybciej przenosząc nogi w powietrzu (Weyand i in. 2000). Przy tej samej prędkości maksymalnej zawodnicy sportów zespołowych mieli dłuższe kontakty i krótsze loty niż lekkoatleci (Meng i in. 2024). Żadne badanie nie podało wskazówki, która zmienia te czasy, więc aplikacja pokazuje je do porównania twoich własnych biegów i nie daje wskazówki.",
        startLeanHow: "Z nagrania całego biegu, gdy biodra przesuwają się od 1 do 5 m: linia od środka bioder do podstawy szyi względem pionu wyznaczonego ze znaczników; mediana ze wszystkich tych klatek. Na tym ujęciu jesteś mały, więc traktuj wynik jako przybliżony i porównuj tylko biegi nagrane tak samo.",
        startLeanStudies: "Badania nie są zgodne w sportach zespołowych: rugbiści bardziej wyprostowani w pierwszych krokach poruszali się szybciej (Calderbank i in. 2023), a u studentów wychowania fizycznego ciało bardziej pochylone do przodu wiązało się z bardziej poziomym odbiciem (Kugler i Janshen 2010). Dlatego aplikacja pokazuje kąt i go nie ocenia.",
        measureConfidenceNote: "Wyższa, gdy zmierzono więcej kroków lub klatek, nagranie miało dużą liczbę klatek na sekundę, a ty byłeś na obrazie duży i ostry. Mówi, jak dobrze kamera mogła mierzyć, a nie czy wynik jest dobry.",
        seenTitle: "Co zobaczyła kamera",
        whyTitle: "Dlaczego to ważne dla prędkości",
        tryTitle: "Spróbuj tego",
        confidenceTitle: "Pewność",
        confidenceNote: "Wyższa, gdy pokazało to więcej kroków, wartość była wyraźnie ponad granicą, a kolana i kostki były na obrazie duże i ostre.",
        seeFrame: "Pokaż klatkę",
        frameNote: "Postawienie stopy to środkowa klatka; przejrzyj klatki wokół niej.",
        figureNote: "Narysowane z zapisanych punktów ciała: nagranie zostało usunięte po analizie.",
        limits: "Szacunek. Z jednej kamery z boku i punktów ciała, które znajduje telefon; dostrojone tylko na symulowanych biegach i jeszcze nieporównane z oceną trenera. Ocenia, gdzie ląduje stopa na odcinku 20–30 m. Telefon znajduje staw skokowy, ale żadnych punktów na stopie, więc nie widzi pięty, palców ani ustawienia stopy. Nie widzi miednicy, rotacji tułowia, kolan uciekających do środka ani krzyżujących się rąk i nie ocenia startu. Wskazówki dotyczą prędkości, nie kontuzji.",
        setupNote: "Wskazówki techniczne wymagają ustawienia Strefa mety: tylko stamtąd jesteś na obrazie wystarczająco duży.",
        done: "Gotowe"
    )
}
