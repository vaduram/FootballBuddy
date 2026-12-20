import Foundation

private func hardDays(_ n: Int) -> String { "\(n) \(simplePlural(n, "harter Tag", "harte Tage"))" }

extension LoadStrings {
    static let de = LoadStrings(
        reasonStreakLight: { "\(hardDays($0)) in Folge (\($1)): heute nur locker." },
        reasonStreakRecovery: { "Ein Ruhetag ist fällig: \(hardDays($0)) in Folge (\($1)). Lockere Bewegung ist in Ordnung." },
        reasonFatigueLight: { "Deine letzten Einheiten hinterlassen noch etwa \($0) % der Müdigkeit vom Morgen nach einem typischen Spiel: heute nur locker." },
        reasonFatigueRecovery: { "Ein Ruhetag ist fällig: Nach deinen letzten Einheiten bist du so müde wie am Morgen nach einem Spiel oder mehr (\($0) %)." },
        reasonLegsLight: { "Deine Beine tragen noch etwa \($0) % der schnellen Läufe und Antritte vom Morgen nach einem typischen Spiel: heute nur locker." },
        reasonLegsRecovery: { "Ein Ruhetag ist fällig: Deine Beine tragen so viele schnelle Läufe wie am Morgen nach einem Spiel oder mehr (\($0) %)." },
        reasonCoping: "Alle deine Bereitschaftszeichen sind normal, daher reicht statt Pause ein lockeres Training.",
        reasonSignOff: "Dazu weicht ein Bereitschaftszeichen ab: Mach einen Regenerationstag.",
        reasonMatchAfterStreak: { "\(hardDays($0)) in Folge vor dem heutigen Spiel: Morgen ist ein Ruhetag." },

        reasonTopUp: { "Du hast gestern \($0) \(simplePlural($0, "Minute", "Minuten")) gespielt: Heute passt eine freiwillige Zusatzeinheit mit mittlerer Anstrengung." },
        reasonTeamAfterMatch: "Mannschaftstraining zwei Tage nach dem Spiel: Geh hin, mit mittlerer eigener Anstrengung.",
        reasonTeamHardDay: "Das heutige Mannschaftstraining ist die härteste Einheit deiner Woche.",
        reasonTeamNormalDay: "Das heutige Mannschaftstraining ist eine normale Einheit, nicht die härteste der Woche.",
        reasonFreeDay: "Heute kein Mannschaftstraining: eine freiwillige Einheit mit mittlerer Anstrengung oder Pause.",
        reasonNoPlanKnown: "Kein Spiel und kein Trainingsplan bekannt, daher ist heute ein mittlerer Tag. Trag sie ein, dann wird der Plan genauer.",
        reasonUsualHardWeekday: "An diesem Wochentag trainierst du meist am härtesten.",
        reasonMatchInDaysPlain: { "Spiel in \($0) \(simplePlural($0, "Tag", "Tagen"))\($1)." },
        reasonTeamOwnEffort: { "Halte im Mannschaftstraining deine eigene Anstrengung bei etwa \($0)–\($1) von 10: Setz bei der härtesten Übung oder dem Spiel aus, heute keine Zusatzeinheiten, und sag es deinem Trainer." },
        reasonTeamRecovery: "Wenn du zum Mannschaftstraining gehst, mach das Aufwärmen mit und den Rest sehr locker; heute keine Zusatzeinheiten.",
        weekdays: ["So", "Mo", "Di", "Mi", "Do", "Fr", "Sa"],
        dayWithMatch: { "\($0) Spiel" },

        hardMinutesRange: { "davon \($0)–\($1) harte Minuten" },
        hardMinutesMax: { "höchstens \($0) harte Minuten" },
        hardMinutesBursts: { "höchstens \($0) harte Minuten, in kurzen Abschnitten" },
        hardMinutesNone: "keine harten Minuten",
        highSpeedRange: { "schnelle Läufe \($0)–\($1) eines typischen Spiels" },
        highSpeedMax: { "schnelle Läufe bis \($0) eines typischen Spiels" },
        budgetLowered: { "Niedriger als dieser Tagestyp allein: Mit den Mannschaftstrainings, die noch kommen, käme diese Woche auf etwa \($0) statt deiner üblichen \($1)." },
        fatigueLowered: "Gesenkt wegen der harten Tage hinter dir.",

        hardDaysTitle: "Harte Tage",
        hardDaysWeek: { "\(hardDays($0)) in den letzten 7 Tagen" },
        hardDaysUsual: { "meist \($0)" },
        hardDaysStreak: { "\($0) in Folge bis gestern" },
        ledgerNote: "Die Belastung zählt, wie viel du trainiert hast, die harten Tage, wie hart. Vier lockere Einheiten können die Belastung von zwei harten ergeben, ermüden dich aber nicht gleich und halten dein Tempo nicht gleich.",
        noHardDays: "In den letzten 7 Tagen nichts Hartes: Eine harte Einheit hält Tempo und Fitness.",
        manyHardDays: { "Mehr harte Tage als üblich (\($0), meist \($1)), auch wenn die Belastung normal aussieht." },
        manyHardDaysLoadHigh: { "Mehr harte Tage als üblich (\($0), meist \($1)), und auch die Belastung liegt deutlich über dem Üblichen." },
        manyHardDaysPlain: { "Mehr harte Tage als üblich (\($0), meist \($1))." },
        freshnessLine: { "Restmüdigkeit: etwa \($0) % vom Morgen nach deinem typischen Spiel." },
        freshnessLow: "Restmüdigkeit: gering, du bist frisch.",
        freshnessTypical: "Nach typischen Erholungszeiten, bis die App deine aus den Morgen-Check-ins gelernt hat.",
        freshnessPersonal: { "Erholungszeiten aus deinen \($0) Check-ins nach Trainingstagen." },

        sessionRated: { "Belastung \($0): Anstrengung \($1) × \($2) Min." },
        sessionFromHeartRate: { "Belastung etwa \($0), aus der Herzfrequenz geschätzt: Bewerte die Anstrengung, dann wird es genauer." },
        sessionFromHeartRateApprox: { "Belastung etwa \($0), ungefähr, aus der Herzfrequenz am Handgelenk geschätzt: Bewerte die Anstrengung, dann wird es genauer." },
        sessionFromDuration: { "Belastung etwa \($0), aus der Dauer geschätzt: Bewerte die Anstrengung, dann wird es genauer." },
        sessionHardMinutes: { "\($0) harte Minuten machten \($1) % der Herzfrequenz-Belastung aus." },
        sessionNoHardMinutes: "Nach der Herzfrequenz keine harten Minuten.",
        sessionHighSpeed: { "Schnelle Läufe: \($0) deines typischen Spiels." },
        sessionHighSpeedTypical: { "Schnelle Läufe: \($0) eines typischen Amateurspiels (deines nach drei Spielen)." },
        sensorOptical: "Die Herzfrequenz-Belastung vom Handgelenk ist ungefähr: Der Sensor ist bei hoher Intensität weniger genau.",
        sensorOpticalWhy: "Fehler bei der Herzfrequenz wachsen in der Belastung: Mit demselben EKG-Sensor in einer Weste statt eines Brustgurts wurde ein Fehler von 3,3 % bei der Herzfrequenz zu 9,0 % in der Herzfrequenz-Belastung, dem TRIMP (Parak 2021, eine Studie des Sensorherstellers). Die Anstrengungsbewertung bleibt die Hauptzahl der Belastung.",
        restingAssumed: "Als Ruhepuls gilt 60 Schläge/min, bis Health zwei Wochen davon hat.",

        metrics: { LoadStrings.germanMetrics($0) },
        dayAdviceAddendum: { "Harte Tage in Folge: ab \($0), oder mit einer Restmüdigkeit nahe dem Morgen nach einem Spiel, ist der Tag höchstens locker; ab \($1), oder mit mehr Müdigkeit als nach einem Spiel, wird er zum Regenerationstag. Ohne nahes Spiel ist das härteste Mannschaftstraining der Haupttag, andere Mannschaftstrainings sind normale Einheiten und freie Tage freiwillig. An Teamtagen sagt der Vorschlag, wie hart du trainierst; er ersetzt nie das Training des Trainers." },
        extrasRestDay: "Nach deinen harten Tagen ist ein Ruhetag fällig: heute höchstens Mobilität.",
        extrasNoHard: "Heute und morgen kein Krafttraining und keine Intervalle: Lass die harten Tage erst abklingen."
    )

    static func germanMetrics(_ limits: StreakLimits = .typical) -> [MetricExplanation] {
        let n = LoadGuideNumbers.self
        return [
            MetricExplanation(
                id: "heartRateLoad",
                title: "Herzfrequenz-Belastung und harte Minuten",
                summary: "Nicht jede Minute wiegt gleich: Die Herzfrequenz zeigt, welche Minuten einer Einheit hart waren.",
                what: "Aus deiner Herzfrequenz gewichtet die App jede Sekunde einer Einheit: Je höher sie zwischen Ruhe- und Maximalpuls liegt, desto mehr zählt diese Minute. Harte Minuten liegen über \(n.hardReservePercent) % dieses Bereichs. Mit GPS werden schnelle Läufe (ab 19,8 km/h) und Antritte mit deinem typischen Spiel verglichen.",
                why: "Anstrengung × Minuten ist ein Durchschnitt für die ganze Einheit, daher verschwimmen 30 Minuten Taktik und 20 Minuten Konditionslauf. In der Herzfrequenz-Gewichtung zählt eine Minute bei 90 % des Bereichs fast viermal so viel wie eine bei 50 %. Schnelle Läufe ermüden die Beine am meisten, und die Bewertung der Anstrengung erfasst sie nur zum Teil.",
                howItWorks: "Anstrengung × Minuten bleibt die Hauptzahl. Eine Einheit ohne Bewertung bekommt eine Schätzung aus der Herzfrequenz, mit deinem eigenen Verhältnis von Anstrengung × Minuten zu Herzfrequenz-Belastung (der mittlere Wert deiner bewerteten Einheiten mit Herzfrequenz, sobald es \(LoadCalibration.minimumRatioSessions) sind; vorher ein typischer Wert), und ist als geschätzt markiert. Ohne Herzfrequenz kommt die Schätzung aus der Dauer. Die Herzfrequenz zählt nur mit wenigen Lücken und ohne unplausible Spitzen. Den Ruhepuls nimmt die App aus Apple Health (60 Schläge/min, bis es \(LoadCalibration.restingMinimumDays) Tage hat).",
                whatToDo: "Bewerte weiter deine Anstrengung: Sie bleibt die verlässlichste Zahl. Wenn du mit Zonen oder Intervallen trainierst oder den Fitnesstest machst, sind die harten Minuten mit einem Brustgurt oder einem optischen Armsensor genauer als vom Handgelenk; für alles andere reicht die Uhr.",
                limits: "Der Sensor am Handgelenk ist bei hoher Intensität weniger genau, gerade in den Minuten, die am meisten zählen, und Hitze hebt die Herzfrequenz. Uhren-GPS misst kurze Sprints und Antritte zu niedrig, vergleich dich daher nur mit dir selbst, auf demselben Gerät. Die Gewichtung ist eine allgemeine Formel, keine im Labor gemessene eigene Kurve.",
                evidence: "Stark für Anstrengung × Minuten. Die Herzfrequenz-Gewichtung ist eine veröffentlichte Formel, und das Aufsummieren Messwert für Messwert folgt einer veröffentlichten Methode. Die Schwellen und der Vergleich mit dem Spiel sind Standardwerte der App."
            ),
            MetricExplanation(
                id: "freshness",
                title: "Restmüdigkeit",
                summary: "Wie viel von deinen letzten Einheiten du noch trägst, verglichen mit dem Morgen nach einem typischen Spiel.",
                what: "Jede Einheit hinterlässt Müdigkeit, die in den nächsten Tagen abklingt. Die App zählt zusammen, was heute Morgen davon übrig ist, und vergleicht es mit dem Morgen nach deinem typischen Spiel: 100 % heißt etwa so müde wie nach einem Spiel.",
                why: "Erholung dauert nach lockerem Training etwa einen Tag, nach hartem mindestens zwei und nach einem Spiel drei oder mehr. Zwei oder drei harte Tage in Folge summieren sich deshalb, auch wenn jeder für sich in Ordnung war.",
                howItWorks: "Der Rest halbiert sich nach einer lockeren Einheit in etwa \(n.halfLife(.easy)) Stunden, nach einer mittleren in \(n.halfLife(.moderate)) und nach einer harten in \(n.halfLife(.hard)) Stunden; schnelle Läufe und Antritte klingen langsamer ab (\(n.mechanicalHalfLife) Stunden). Ab \(n.lightPercent) % ist der heutige Vorschlag höchstens locker, ab \(n.recoveryPercent) % ein Regenerationstag, außer alle deine Bereitschaftszeichen sind normal. Nach \(FatigueCalibration.minimumCheckIns) Check-ins an Morgen nach Trainingstagen passt die App deine Erholungsgeschwindigkeit an deine Antworten an.",
                whatToDo: "Plane damit deine harten Einheiten: Nach zwei harten Tagen lässt ein lockerer die Müdigkeit abklingen. Füll den Morgen-Check-in aus, damit die App lernt, wie schnell du dich erholst.",
                limits: "Die Erholungszeiten stammen aus Studien, meist mit trainierten und Profispielern, nicht aus deinem Körper, bis die App aus deinen Check-ins gelernt hat. Training ohne Uhr und Einheiten ohne Bewertung lassen dich frischer aussehen, als du bist. Sie beschreibt Müdigkeit; Verletzungen sagt sie nicht vorher.",
                evidence: "Mittel dafür, wie lange Erholung dauert; schwach für die genauen Erholungszeiten und Schwellen, die Standardwerte der App sind."
            ),
            MetricExplanation(
                id: "hardDays",
                title: "Harte Tage",
                summary: "Wie hart deine Woche war, getrennt davon gezählt, wie viel du trainiert hast.",
                what: "Ein Tag ist hart mit einem Spiel ab \(Int(HardDays.matchMinutes)) Minuten, einer Einheit mit Anstrengung ab \(HardDays.hardEffort) und mindestens \(Int(HardDays.hardEffortMinutes)) Minuten oder einer Tagesbelastung von mindestens \(n.matchSharePercent) % deines typischen Spiels. Auch \(Int(HardDays.heartRateHardMinutes)) oder mehr harte Minuten nach Herzfrequenz zählen, mit oder ohne Bewertung.",
                why: "Vier lockere Einheiten können dieselbe Belastung ergeben wie zwei harte, ermüden dich aber nicht gleich und halten Tempo und Fitness nicht gleich. Deshalb führt die App zwei Konten: die Belastung für wie viel, die harten Tage für wie hart.",
                howItWorks: "Harte Tage in Folge: ab \(limits.light) ist der heutige Vorschlag höchstens locker, ab \(limits.recovery) ist ein Ruhetag fällig. Diese Grenzen folgen aus dem Modell der Restmüdigkeit, daher widersprechen sich beide nie, und sie verschieben sich um einen Tag, sobald die App gelernt hat, wie schnell du dich erholst. An einem Mannschaftstrainingstag sagt dir die App nie, dass du es auslassen sollst: Sie sagt, wie hart du dort trainierst und ob Zusatzeinheiten passen.",
                whatToDo: "Harte Tage hart, lockere Tage locker. Wenn der Trainer an einem Tag hart trainieren lässt, an dem die App locker vorschlägt, trainier mit, setz aber bei der härtesten Übung aus und lass Zusatzeinheiten weg.",
                limits: "Keine Studie hat eine Regel wie „nach drei harten Tagen Pause“ im Amateurfußball geprüft; sie ist ein vorsichtiger Standardwert aus der Erholungsforschung. Spiele und Einheiten, die du nicht aufgezeichnet hast, zählen nicht.",
                evidence: "Mittel dafür, dass für Müdigkeit und Fitness die Intensität mehr zählt als der Umfang; schwach für die genaue Definition und die Grenzen, die Standardwerte der App sind."
            ),
        ]
    }
}
