import Foundation

private func daysDative(_ n: Int) -> String { n == 1 ? "1 Tag" : "\(n) Tagen" }
private func matches(_ n: Int) -> String { n == 1 ? "1 Spiel" : "\(n) Spiele" }
private func mornings(_ n: Int) -> String { n == 1 ? "1 Morgen" : "\(n) Morgen" }
private func measurements(_ n: Int) -> String { n == 1 ? "1 Messung" : "\(n) Messungen" }
private func cap(_ text: String) -> String { text.prefix(1).uppercased() + text.dropFirst() }
private func afterMatch(_ offset: Int) -> String { offset == 1 ? "am Tag nach einem Spiel" : "zwei Tage nach einem Spiel" }

extension ReadinessStrings {
    static let de = ReadinessStrings(
        checkInLearningSpan: { "Heute \($0)/25. Ich lerne deinen Normalwert: Check-ins über \($1) von \($2) Tagen." },
        checkInExpectedAfterMatch: { "Heute \($0)/25. \(cap(afterMatch($3))) liegst du sonst bei \($1)–\($2): wie erwartet." },
        checkInBelowPostMatch: { "Heute \($0)/25, niedriger als sonst \(afterMatch($3)) (\($1)–\($2))." },
        checkInLowestItem: { "Am niedrigsten: \($0) \($1)/5." },
        checkInFocal: { "\(cap($0)) \($1)/5, sonst \($2)." },
        playedDaysAgo: { $0 == 1 ? "Du hast gestern gespielt." : "Du hast vorgestern gespielt." },

        sleepShortNight: { last, usual in
            "Letzte Nacht \(last)" + (usual.map { " (sonst \($0))" } ?? "")
                + ". Nächte mit 6 Stunden oder weniger senken die Leistung im Schnitt um einige Prozent, am stärksten nachmittags und abends."
        },
        sleepDebt: { "Letzte Nacht \($0). In den letzten 3 Nächten fehlten \($1) zu deinem Bedarf von etwa \($2)." },
        sleepExpectedAfterEveningMatch: { "Letzte Nacht \($0): Nach Abendspielen schläfst du meist \($1)–\($2), also wie erwartet." },
        sleepDebtAfterEveningMatch: { "In den letzten 3 Nächten fehlten trotzdem \($0) zu deinem Bedarf von etwa \($1)." },

        restingAcute: { "\($0) bpm, über deinem Normalbereich \($2)–\($3) an \($1) der letzten 3 Tage." },
        restingAcuteCause: "So ein Anstieg kommt häufiger mit Krankheit, Alkohol, wenig Schlaf, Hitze oder Stress als mit Training.",
        restingSustained: { "7-Tage-Schnitt \($0) bpm, über deinem Normalbereich \($1)–\($2)." },
        restingNormal: { "7-Tage-Schnitt \($0) bpm, normal \($1)–\($2)." },
        restingFromStrap: "Aus deiner morgendlichen Gurtmessung.",

        hrvLearningSpan: { "Ich lerne deine übliche HRV: Messungen über \($0) von \($1) Tagen." },
        hrvNotEnoughThisWeek: { n, needed, last in
            "Zu wenige Messungen diese Woche (\(n) von \(needed))" + (last.map { "; zuletzt \($0) ms" } ?? "") + "."
        },
        hrvLow: { "7-Tage-Schnitt \($0) ms, unter deinem Normalbereich \($1)–\($2) ms." },
        hrvAlsoSharpDrop: "Heute und gestern beide deutlich darunter.",
        hrvSharpDrop: { "Heute \($0) ms und gestern \($1) ms, beide deutlich unter deinem Normalbereich \($2)–\($3) ms." },
        hrvHigh: { "7-Tage-Schnitt \($0) ms, über deinem Normalbereich \($1)–\($2) ms. Zählt nicht als Abweichung." },
        hrvNormal: { "7-Tage-Schnitt \($0) ms, normal \($1)–\($2) ms." },
        hrvFewThisWeek: { "\(measurements($0)) diese Woche; verlässlich ab \($1)." },

        illRest: "Du fühlst dich krank: Ruh dich aus und schau morgen wieder. Heute zählt nicht zu deinen Normalwerten.",
        reasonIll: "Du hast im Check-in angegeben, dass du dich krank fühlst: Ruh dich heute aus und schau morgen wieder.",
        signNames: [.wellness: "Check-in", .sleep: "Schlaf", .restingHR: "Ruhepuls", .hrv: "HRV"],
        causes: [
            "alcohol": "3 oder mehr Drinks gestern",
            "eveningMatch": "das gestrige Abendspiel",
            "match": "das gestrige Spiel",
            "shortNight": "eine kurze Nacht",
        ],
        sharedCause: { signs, cause in cap("\(signs) weichen ab, am ehesten aus einem gemeinsamen Grund: \(cause).") },
        joinAnd: { names in
            names.count <= 1 ? names.first ?? "" : names.dropLast().joined(separator: ", ") + " und " + (names.last ?? "")
        },
        offForDays: { "\(cap($0)) seit \(daysDative($1)) in Folge abweichend." },
        provisional: "Vorläufig: Füll deinen Check-in aus, das empfindlichste Zeichen.",
        basedOn: { "Basierend auf \($0) von \($1) Zeichen." },

        needGoodRange: { "Deine guten Nächte: \($0)–\($1)." },
        planBanking: { "Spiel in zwei Tagen: heute und morgen je \($0) Minuten früher ins Bett, das legt etwas Schlaf auf Vorrat." },
        planEveningMatchTonight: "Heute Abendspiel: Eine spätere Nacht danach ist normal, der Plan für morgen gleicht sie aus.",
        planAfterEveningMatch: { "Nach dem gestrigen Abendspiel: heute \($0) Minuten früher, und wenn dein Tag es zulässt, hilft ein Nickerchen von 20–45 Minuten am frühen Nachmittag." },
        planWeekDebt: { "In den letzten 7 Nächten fehlten dir \($0) zu deinem Bedarf. Studien deuten an, dass etwa vier Tage mit etwas längeren Nächten 1 Stunde aufholen." },
        planEarlyKickoff: "Lieber früher ins Bett als das Ende der Nacht kürzen: Frühes Aufstehen kostet mehr Leistung als spätes Zubettgehen.",

        recoveryNeed: { "Bedarf \($0)" },
        recoveryExpectedDays: { "\($0)× wie erwartet nach einem Spiel" },

        lateMeasurement: { "Gemessen \($0) Minuten nach dem Aufwachen. Direkt nach dem Aufwachen im Liegen bleibt dein Trend vergleichbar." },

        patternClear: "In deinen Daten klar.",
        patternHint: "Ein Hinweis, noch nicht klar.",
        habitualShortSleep: { "Dein Schnitt der letzten \($1) Nächte liegt bei \($0). Der Schlafkonsens für Sportler sieht weniger als 7 Stunden als Gewohnheit als zu wenig an; nicht eine kurze Nacht ist das Thema, sondern die Gewohnheit." },
        hrvAfterMatch: { percent, back, n in
            "Am Tag nach Spielen liegt deine HRV \(percent) % unter deinem Normalwert"
                + (back <= 4 ? ", ab Tag \(back) wieder im Bereich" : " und an Tag 4 noch darunter") + " (\(matches(n)))."
        },
        restingAfterMatch: { bpm, back, n in
            "Am Tag nach Spielen liegt dein Ruhepuls \(bpm) bpm über deinem Normalwert"
                + (back <= 4 ? ", ab Tag \(back) wieder im Bereich" : " und an Tag 4 noch darüber") + " (\(matches(n)))."
        },
        loadNextMorning: { "Nach deinem härtesten Drittel der Tage liegt dein Check-in am nächsten Morgen \($0) Punkte niedriger als nach dem leichtesten Drittel (\($1) und \($2) Tage)." },

        caffeineTitle: "Spätes Koffein",
        condOneOrTwo: "nach 1–2 Drinks",
        condThreeOrMore: "nach 3 oder mehr Drinks",
        metricCheckInWithoutStress: "Check-in ohne die Stressfrage",
        habitHRV: { cond, percent, with, without in
            "HRV am nächsten Morgen \(cond): \(abs(percent)) % \(percent >= 0 ? "niedriger" : "höher") als ohne (\(mornings(with)) und \(mornings(without)))."
        },
        habitHeartRate: { cond, bpm, with, without in
            "Puls am nächsten Morgen \(cond): \(abs(bpm)) bpm \(bpm >= 0 ? "höher" : "niedriger") als ohne (\(mornings(with)) und \(mornings(without)))."
        },
        habitGroupMornings: { "\($0) \($1) (\(mornings($2)))" },
        habitWeekendOnly: "Die meisten dieser Morgen waren am Wochenende, deshalb werden sie nur mit Wochenendmorgen verglichen.",
        habitContextAlcohol: "In großen Studien folgte auf mehr Alkohol eine niedrigere nächtliche HRV und ein höherer Puls, schon bei kleinen Mengen.",
        habitNeedMore: { "Noch zu wenige Morgen: mindestens \($2) mit und \($2) ohne (jetzt \($0) und \($1))." },
        habitExcluded: "Krankheitstage sind in beiden Gruppen ausgelassen. Morgen nach einem Spiel auch, außer die meisten Abende mit Alkohol folgen auf ein Spiel und es gibt genug solche Morgen mit und ohne Alkohol.",
        condAlcoholAfterMatch: "nach einem Spiel mit Alkohol",
        condNoAlcoholAfterMatch: "nach einem Spiel ohne",
        habitAfterMatchOnly: "Die meisten Abende mit Alkohol folgten auf ein Spiel, deshalb werden die Morgen nach Spielen nur untereinander verglichen.",
        habitNeedMoreAfterMatch: { "Noch zu wenige Morgen nach Spielen: mindestens \($2) mit Alkohol und \($2) ohne (jetzt \($0) und \($1))." },
        habitAlcoholSleepWeak: "Die Schlafdauer zeigt Alkohol schlecht: Eine Übersicht von 27 Studien an gesunden Erwachsenen fand seinen Einfluss auf die Schlafdauer unsicher, ein fehlender klarer Unterschied heißt also nicht, dass es keine Wirkung gibt.",
        eveningMatchExpected: "Nach einem Abendspiel ist die Nacht meist kürzer, der Puls höher und die HRV niedriger. Das ist zu erwarten.",
        eveningMatchWithAlcohol: "Gestern war ein Abendspiel, und für gestern ist Alkohol eingetragen. Nach einem Abendspiel ist die Nacht meist kürzer, der Puls höher und die HRV niedriger; nach Alkohol sind der Puls meist höher und die HRV niedriger. Die Zahlen der letzten Nacht sagen nicht, welches von beiden es war.",
        hrvExpectedAfterEveningMatch: "Nach einem Abendspiel ist das zu erwarten und zählt neben dem Puls nicht als zweites Zeichen außerhalb der Norm.",

        recoveryCheckInAbove: "Letzter Wert über deinem üblichen Bereich",
        recoveryCheckInFocal: "Letzter Wert: eine Antwort deutlich unter ihrem üblichen Wert",
        recoverySleepDebt: "In den letzten 3 Nächten unter deinem Schlafbedarf",
        recoverySleepExpected: "Letzte Nacht wie erwartet nach einem Abendspiel",
        recoverySleepLonger: "Letzte Nacht länger als sonst",
        recoveryRestingAcute: { "An \($0) der letzten 3 Tage über deinem üblichen Bereich" },
        recoveryRestingBelow: "7-Tage-Schnitt unter deinem üblichen Bereich (zählt nicht als Abweichung)",
        recoveryHRVSharpDrop: "Heute und gestern deutlich unter deinem Normalbereich",
        recoveryHRVAbove: "7-Tage-Schnitt über deinem üblichen Bereich (zählt nicht als Abweichung)",

        recoveryDayInside: "In deinem üblichen Bereich",
        recoveryDayAbove: "Über deinem üblichen Bereich",
        recoveryDayBelow: "Unter deinem üblichen Bereich",
        recoveryDayBelowNotOff: "Unter deinem üblichen Bereich (zählt nicht als Abweichung)",
        recoveryDayFocal: "Eine Antwort deutlich unter ihrem üblichen Wert",
        recoveryDayBelowPostMatch: "Niedriger als sonst nach einem Spiel",
        recoveryDayExpectedAfterMatch: "Niedriger, wie sonst nach einem Spiel",
        recoveryDayShortNight: { "Kurze Nacht: \($0) oder weniger" },
        recoveryDaySleepBelowUsual: { "Unter \($0) und mehr als \($1) unter deinem Üblichen" },
        recoveryDaySleepExpected: "Wie erwartet nach einem Abendspiel",
        recoveryDaySleepLonger: "Länger als sonst",
        recoveryDayHRVSharpDrop: "An diesem Morgen und am Morgen davor deutlich unter deinem Normalbereich",
        recoveryDayLearning: "Ich lerne deine Normalwerte noch",
        recoveryDayNotJudged: "Nicht bewertet: zu wenige Werte in den letzten 7 Tagen"
    )
}
