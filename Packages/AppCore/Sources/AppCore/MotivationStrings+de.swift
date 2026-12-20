import Foundation

/// Dative after "von 7": "4 von 7 Tagen", "0 von 1 Spiel".
private func ofUnit(_ n: Int, _ unit: AchievementUnit) -> String {
    let one = n == 1
    return switch unit {
    case .days: one ? "Tag" : "Tagen"
    case .weeks: one ? "Woche" : "Wochen"
    case .nights: one ? "Nacht" : "Nächten"
    case .sessions: one ? "Einheit" : "Einheiten"
    case .kilometres: "km"
    case .mornings: "Morgen"
    case .matches: one ? "Spiel" : "Spielen"
    case .pitches: one ? "Platz" : "Plätzen"
    case .seasons: one ? "Saison" : "Saisons"
    case .tests: one ? "Test" : "Tests"
    case .friends: one ? "Freund" : "Freunden"
    case .challenges: one ? "Challenge" : "Challenges"
    }
}

private func unit(_ n: Int, _ unit: AchievementUnit) -> String {
    let one = n == 1
    return switch unit {
    case .days: one ? "Tag" : "Tage"
    case .weeks: one ? "Woche" : "Wochen"
    case .nights: one ? "Nacht" : "Nächte"
    case .sessions: one ? "Einheit" : "Einheiten"
    case .kilometres: "km"
    case .mornings: "Morgen"
    case .matches: one ? "Spiel" : "Spiele"
    case .pitches: one ? "Platz" : "Plätze"
    case .seasons: one ? "Saison" : "Saisons"
    case .tests: one ? "Test" : "Tests"
    case .friends: one ? "Freund" : "Freunde"
    case .challenges: one ? "Challenge" : "Challenges"
    }
}

private func quantity(_ n: Int, _ u: AchievementUnit) -> String { "\(n) \(unit(n, u))" }

/// "an 20 Tagen", "nach 2 Spielen"
private func dative(_ n: Int, _ u: AchievementUnit) -> String { "\(n) \(ofUnit(n, u))" }

extension MotivationStrings {
    static let de = MotivationStrings(
        title: { kind in
            switch kind {
            case .checkIn7: "Check-in-Woche"
            case .checkIn4Weeks: "Check-in-Monat"
            case .warmUp4: "FIFA-11+-Routine"
            case .activeWeeks4: "Jede Woche"
            case .activeWeeks12: "Saisonrhythmus"
            case .sleep7: "Schlafwoche"
            case .firstMatch: "Erstes Spiel"
            case .firstCheckIn: "Erster Check-in"
            case .firstWarmUp: "Erstes FIFA 11+"
            case .firstPitch: "Heimplatz"
            case .firstHRV: "Erste Morgen-HRV"
            case .wholePitch: "Ganzer Platz"
            case .fullMonth: "Ganzer Monat"
            case .returns: "Rückkehr"
            case .communityJoined: "Teil der Community"
            case .firstFriend: "Erster Freund"
            case .competitionComparison: "In deinem Wettbewerb"
            case .topSpeed: "Tempo-Rekord"
            case .longestSprint: "Sprint-Rekord"
            }
        },
        rule: { kind in
            switch kind {
            case .checkIn7: "Mach 7 Tage hintereinander deinen Check-in."
            case .checkIn4Weeks: "Mach an mindestens 5 Tagen pro Woche deinen Check-in, 4 Wochen hintereinander."
            case .warmUp4: "Mach das FIFA-11+-Aufwärmen zweimal pro Woche, 4 Wochen hintereinander."
            case .activeWeeks4: "Zeichne jede Woche mindestens eine Einheit auf, 4 Wochen hintereinander."
            case .activeWeeks12: "Zeichne jede Woche mindestens eine Einheit auf, 12 Wochen hintereinander."
            case .sleep7: "Schlaf 7 Stunden oder mehr, 7 Nächte hintereinander."
            case .firstMatch: "Zeichne dein erstes Spiel auf."
            case .firstCheckIn: "Mach deinen ersten Morgen-Check-in."
            case .firstWarmUp: "Mach zum ersten Mal das FIFA-11+-Aufwärmen."
            case .firstPitch: "Lass die App deinen ersten Platz finden oder markiere ihn selbst."
            case .firstHRV: "Miss zum ersten Mal deine Morgen-HRV."
            case .wholePitch: "Sei in einer Einheit mindestens 30 s in jeder der neun Platzzonen (auf einem gespeicherten Platz)."
            case .fullMonth: "Schaff alle Challenges eines Monats."
            case .returns: "Zählt jede Einheit, die du nach 14 Tagen oder mehr ohne Einheit aufzeichnest. Es gibt nichts zu erreichen, es wird nur gezählt."
            case .communityJoined: "Du teilst mit anderen Spielern in der Community."
            case .firstFriend: "Folge einem Freund oder lass dir folgen."
            case .competitionComparison: "Erscheine im Vergleich deines Wettbewerbs."
            case .topSpeed: "Kommt von selbst, wenn eine Einheit deine Höchstgeschwindigkeit um etwa 1 km/h übertrifft (ab 5 Einheiten). Nie ein Ziel."
            case .longestSprint: "Kommt von selbst, wenn eine Einheit deinen längsten Sprint um 5 m übertrifft (ab 5 Einheiten). Nie ein Ziel."
            }
        },
        category: { category in
            switch category {
            case .streak: "Serien"
            case .milestone: "Meilensteine"
            case .community: "Community"
            case .personalBest: "Persönliche Bestwerte"
            }
        },
        progress: { done, target, u in "\(done) von \(target) \(ofUnit(target, u))" },
        streakNow: { n, u in "Aktuelle Serie: \(n) \(unit(n, u))" },
        bestSoFar: { "Bestwert bisher: \($0)" },
        unlocked: "Erfolg freigeschaltet",
        newBest: "Neuer persönlicher Bestwert",

        third: { third in
            switch third {
            case .defensive: "Defensivdrittel"
            case .middle: "Mitteldrittel"
            case .attacking: "Angriffsdrittel"
            }
        },
        channel: { channel in
            switch channel {
            case .left: "Links"
            case .centre: "Mitte"
            case .right: "Rechts"
            }
        },
        zoneSentence: { percent, third, side, distance in
            let zone = switch third {
            case .defensive: "im Defensivdrittel"
            case .middle: "im Mitteldrittel"
            case .attacking: "im Angriffsdrittel"
            }
            let lean = switch side {
            case .left: "eher links"
            case .right: "eher rechts"
            case .even: "gleichmäßig über die Breite"
            }
            return distance
                ? "\(percent) % deiner Strecke hast du \(zone) zurückgelegt, \(lean)."
                : "\(percent) % deiner Zeit warst du \(zone), \(lean)."
        },
        zonesEstimated: "Der Platz ist aus deiner Spur geschätzt, die Zonen sind daher nur ungefähr.",
        zonesOutside: { "\($0) Min. außerhalb des Platzes nicht gezählt." },

        ladderTitle: { kind in
            switch kind {
            case .sessions: "Einheiten"
            case .matches: "Spiele"
            case .distance: "Distanz"
            case .activeWeeks: "Aktive Wochen"
            case .seasons: "Saisons"
            case .pitches: "Plätze"
            case .checkIns: "Check-ins"
            case .warmUps: "FIFA 11+"
            case .ratedSessions: "Bewertete Einheiten"
            case .matchNotes: "Spieltagebuch"
            case .hrvMornings: "Morgendliche HRV"
            case .challenges: "Monats-Challenges"
            case .goodNights: "Schlaf 7 h+"
            case .mobility: "Mobilität"
            case .recoveryAfterMatches: "Erholung nach Spielen"
            case .guidedWeeks: "Geführte Einheiten"
            case .fitnessTests: "Fitnesstests"
            case .friends: "Freunde"
            }
        },
        ladderRule: { kind in
            switch kind {
            case .sessions: "Jedes aufgezeichnete Training und Spiel zählt."
            case .matches: "Jedes aufgezeichnete Spiel zählt."
            case .distance: "Die Distanz aller aufgezeichneten Einheiten, für immer zusammengezählt."
            case .activeWeeks: "Jede Woche mit mindestens einer aufgezeichneten Einheit. Eine ausgelassene Woche nimmt nichts weg."
            case .seasons: "Jede Saison (Juli bis Juni) mit Einheiten in 8 verschiedenen Wochen."
            case .pitches: "Jeder gespeicherte Platz, auf dem du eine Einheit aufgezeichnet hast."
            case .checkIns: "Jeder Morgen mit Check-in."
            case .warmUps: "Jeder Tag mit dem FIFA-11+-Aufwärmen."
            case .ratedSessions: "Jede Einheit mit bewerteter Anstrengung."
            case .matchNotes: "Jedes Spiel mit einem Tagebucheintrag."
            case .hrvMornings: "Jede morgendliche HRV-Messung."
            case .challenges: "Jede geschaffte Monats-Challenge."
            case .goodNights: "Jede Nacht mit 7 Stunden Schlaf oder mehr."
            case .mobility: "Jeder Tag mit Mobilität."
            case .recoveryAfterMatches: "Jedes Spiel, nach dem innerhalb von 2 Tagen etwas Leichtes kommt: Mobilität, lockeres Laufen, Schwimmen oder Radfahren."
            case .guidedWeeks: "Jede Woche mit einer abgeschlossenen geführten Einheit oder einem Mobilitäts- oder Yoga-Programm über 10 Minuten. Eine pro Woche reicht."
            case .fitnessTests: "Jeder Fitness- oder Kameratest mindestens 3 Wochen nach dem vorigen. Es zählen Tests, keine Ergebnisse."
            case .friends: "Jeder Freund, dem du folgst oder der dir folgt."
            }
        },
        ladderGroup: { group in
            switch group {
            case .football: "Fußball"
            case .habits: "Gewohnheiten"
            case .recovery: "Erholung"
            case .extras: "Extras"
            case .community: "Community"
            }
        },
        tier: { level in
            switch level {
            case ...1: "Bronze"
            case 2: "Silber"
            case 3: "Gold"
            case 4: "Platin"
            default: "Stufe \(level)"
            }
        },
        amount: quantity,
        nextTier: { "Als Nächstes: \($0)" },
        newLevel: "Neue Stufe",
        levelsHeading: "Stufen",
        levelsNote: "Stufen enden nie und fangen nie von vorn an: Jede Einheit, jeder Morgen und jede Nacht zählt.",

        challengeTitle: { kind in
            switch kind {
            case .checkIns: "Morgen-Check-ins"
            case .hrvMornings: "Morgendliche HRV"
            case .goodNights: "7-Stunden-Nächte"
            case .mobility: "Mobilität"
            case .recoveryAfterMatches: "Erholung nach Spielen"
            case .restWeeks: "Jede Woche ein Ruhetag"
            case .warmUpWeeks: "FIFA 11+ zweimal pro Woche"
            case .ratedSessions: "Einheiten bewerten"
            case .matchNotes: "Spieltagebuch"
            }
        },
        challengeRule: { kind, n in
            switch kind {
            case .checkIns: "Mach an \(dative(n, .mornings)) diesen Monat deinen Check-in."
            case .hrvMornings: "Miss an \(dative(n, .mornings)) diesen Monat deine morgendliche HRV."
            case .goodNights: "Schlaf in \(dative(n, .nights)) diesen Monat 7 Stunden oder mehr."
            case .mobility: "Mach an \(dative(n, .days)) diesen Monat Mobilität."
            case .recoveryAfterMatches: "Mach nach \(dative(n, .matches)) innerhalb von 2 Tagen etwas Leichtes: Mobilität, lockeres Laufen, Schwimmen oder Radfahren."
            case .restWeeks: "Halte dir in \(dative(n, .weeks)) dieses Monats mindestens einen Tag ohne Training frei. Mobilität ist okay."
            case .warmUpWeeks: "Mach das FIFA-11+-Aufwärmen zweimal pro Woche, in \(dative(n, .weeks)) dieses Monats."
            case .ratedSessions: "Bewerte die Anstrengung von \(dative(n, .sessions))."
            case .matchNotes: "Füll nach \(dative(n, .matches)) das Spieltagebuch aus."
            }
        },
        challengesHeading: "Challenges diesen Monat",
        daysLeft: { "Noch \(quantity($0, .days))" },
        pausedNote: { "Angepasst: \(quantity($0, .days)) krank, mit Schmerzen oder in der Pause." },
        challengeComplete: "Challenge geschafft",
        challengeDone: "Geschafft",
        monthResult: { done, total in "\(done) von \(total) geschafft" },
        pastMonths: "Frühere Monate",
        noPastMonths: "Abgeschlossene Monate erscheinen hier.",

        earnedTotal: { "Erreicht: \($0)" },
        principle: "Erfolge, endlose Stufen und Monats-Challenges belohnen die Grundlagen: dabei sein, Schlaf, Check-ins, Aufwärmen und Erholung. Keiner verlangt, dass du härter trainierst.",
        streakPauseNote: "Tage, an denen du krank bist, Schmerzen einträgst oder in der Pause bist, unterbrechen keine Serie: Sie werden übersprungen."
    )
}
