import Foundation

private func unit(_ n: Int, _ unit: AchievementUnit) -> String {
    let plural = n != 1
    switch unit {
    case .days: return plural ? "días" : "día"
    case .weeks: return plural ? "semanas" : "semana"
    case .nights: return plural ? "noches" : "noche"
    case .sessions: return plural ? "sesiones" : "sesión"
    case .kilometres: return "km"
    }
}

extension MotivationStrings {
    static let es = MotivationStrings(
        title: { kind in
            switch kind {
            case .checkIn7: "Semana de check-ins"
            case .checkIn30: "Mes de check-ins"
            case .warmUp4: "Hábito FIFA 11+"
            case .activeWeeks4: "Cada semana"
            case .activeWeeks12: "Ritmo de temporada"
            case .sleep7: "Semana de sueño"
            case .firstMatch: "Primer partido"
            case .sessions10: "10 sesiones"
            case .sessions50: "50 sesiones"
            case .sessions100: "100 sesiones"
            case .distance100: "100 km"
            case .distance500: "500 km"
            case .firstPitch: "Campo de casa"
            case .firstHRV: "Primera VFC matinal"
            case .topSpeed: "Récord de velocidad"
            case .longestSprint: "Récord de sprint"
            }
        },
        rule: { kind in
            switch kind {
            case .checkIn7: "Haz tu check-in 7 días seguidos."
            case .checkIn30: "Haz tu check-in 30 días seguidos."
            case .warmUp4: "Haz el calentamiento FIFA 11+ dos veces por semana, 4 semanas seguidas."
            case .activeWeeks4: "Registra al menos una sesión cada semana, 4 semanas seguidas."
            case .activeWeeks12: "Registra al menos una sesión cada semana, 12 semanas seguidas."
            case .sleep7: "Duerme 7 horas o más, 7 noches seguidas."
            case .firstMatch: "Registra tu primer partido."
            case .sessions10: "Registra 10 sesiones."
            case .sessions50: "Registra 50 sesiones."
            case .sessions100: "Registra 100 sesiones."
            case .distance100: "Recorre 100 km en sesiones registradas."
            case .distance500: "Recorre 500 km en sesiones registradas."
            case .firstPitch: "Deja que la app encuentre tu primer campo o márcalo tú."
            case .firstHRV: "Mide por primera vez tu VFC matinal."
            case .topSpeed: "Supera tu velocidad máxima en 1 km/h aproximadamente, cuando tengas 5 sesiones."
            case .longestSprint: "Supera tu sprint más largo en 5 m, cuando tengas 5 sesiones."
            }
        },
        category: { category in
            switch category {
            case .streak: "Rachas"
            case .milestone: "Hitos"
            case .personalBest: "Récords personales"
            }
        },
        progress: { done, target, u in "\(done) de \(target) \(unit(target, u))" },
        streakNow: { n, u in "Racha actual: \(n) \(unit(n, u))" },
        bestSoFar: { "Tu mejor marca: \($0)" },
        unlocked: "Logro desbloqueado",
        newBest: "Nuevo récord personal",

        third: { third in
            switch third {
            case .defensive: "Tercio defensivo"
            case .middle: "Tercio medio"
            case .attacking: "Tercio ofensivo"
            }
        },
        channel: { channel in
            switch channel {
            case .left: "Izquierda"
            case .centre: "Centro"
            case .right: "Derecha"
            }
        },
        zoneSentence: { percent, third, side, distance in
            let zone = switch third {
            case .defensive: "el tercio defensivo"
            case .middle: "el tercio medio"
            case .attacking: "el tercio ofensivo"
            }
            let lean = switch side {
            case .left: "más por la izquierda"
            case .right: "más por la derecha"
            case .even: "repartido por todo el ancho"
            }
            return distance
                ? "Recorriste el \(percent) % de tu distancia en \(zone), \(lean)."
                : "Pasaste el \(percent) % de tu tiempo en \(zone), \(lean)."
        },
        zonesEstimated: "El campo se ha estimado a partir de tu recorrido, así que las zonas son aproximadas.",
        zonesOutside: { "\($0) min fuera del campo no se cuentan." }
    )
}
