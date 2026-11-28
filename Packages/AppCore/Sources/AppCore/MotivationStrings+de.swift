import Foundation

/// Dative plural after "von 7": "4 von 7 Tagen".
private func ofUnit(_ unit: AchievementUnit) -> String {
    switch unit {
    case .days: "Tagen"
    case .weeks: "Wochen"
    case .nights: "Nächten"
    case .sessions: "Einheiten"
    case .kilometres: "km"
    }
}

private func unit(_ n: Int, _ unit: AchievementUnit) -> String {
    switch unit {
    case .days: n == 1 ? "Tag" : "Tage"
    case .weeks: n == 1 ? "Woche" : "Wochen"
    case .nights: n == 1 ? "Nacht" : "Nächte"
    case .sessions: n == 1 ? "Einheit" : "Einheiten"
    case .kilometres: "km"
    }
}

extension MotivationStrings {
    static let de = MotivationStrings(
        title: { kind in
            switch kind {
            case .checkIn7: "Check-in-Woche"
            case .checkIn30: "Check-in-Monat"
            case .warmUp4: "FIFA-11+-Routine"
            case .activeWeeks4: "Jede Woche"
            case .activeWeeks12: "Saisonrhythmus"
            case .sleep7: "Schlafwoche"
            case .firstMatch: "Erstes Spiel"
            case .sessions10: "10 Einheiten"
            case .sessions50: "50 Einheiten"
            case .sessions100: "100 Einheiten"
            case .distance100: "100 km"
            case .distance500: "500 km"
            case .firstPitch: "Heimplatz"
            case .firstHRV: "Erste Morgen-HRV"
            case .topSpeed: "Tempo-Rekord"
            case .longestSprint: "Sprint-Rekord"
            }
        },
        rule: { kind in
            switch kind {
            case .checkIn7: "Mach 7 Tage hintereinander deinen Check-in."
            case .checkIn30: "Mach 30 Tage hintereinander deinen Check-in."
            case .warmUp4: "Mach das FIFA-11+-Aufwärmen zweimal pro Woche, 4 Wochen hintereinander."
            case .activeWeeks4: "Zeichne jede Woche mindestens eine Einheit auf, 4 Wochen hintereinander."
            case .activeWeeks12: "Zeichne jede Woche mindestens eine Einheit auf, 12 Wochen hintereinander."
            case .sleep7: "Schlaf 7 Stunden oder mehr, 7 Nächte hintereinander."
            case .firstMatch: "Zeichne dein erstes Spiel auf."
            case .sessions10: "Zeichne 10 Einheiten auf."
            case .sessions50: "Zeichne 50 Einheiten auf."
            case .sessions100: "Zeichne 100 Einheiten auf."
            case .distance100: "Leg in aufgezeichneten Einheiten 100 km zurück."
            case .distance500: "Leg in aufgezeichneten Einheiten 500 km zurück."
            case .firstPitch: "Lass die App deinen ersten Platz finden oder markiere ihn selbst."
            case .firstHRV: "Miss zum ersten Mal deine Morgen-HRV."
            case .topSpeed: "Übertriff deine Höchstgeschwindigkeit um etwa 1 km/h, sobald du 5 Einheiten hast."
            case .longestSprint: "Übertriff deinen längsten Sprint um 5 m, sobald du 5 Einheiten hast."
            }
        },
        category: { category in
            switch category {
            case .streak: "Serien"
            case .milestone: "Meilensteine"
            case .personalBest: "Persönliche Bestwerte"
            }
        },
        progress: { done, target, u in "\(done) von \(target) \(ofUnit(u))" },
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
        zonesOutside: { "\($0) min außerhalb des Platzes nicht gezählt." }
    )
}
