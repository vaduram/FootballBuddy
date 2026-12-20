import Foundation

private func unit(_ n: Int, _ unit: AchievementUnit) -> String {
    let plural = n != 1
    switch unit {
    case .days: return plural ? "días" : "día"
    case .weeks: return plural ? "semanas" : "semana"
    case .nights: return plural ? "noches" : "noche"
    case .sessions: return plural ? "sesiones" : "sesión"
    case .kilometres: return "km"
    case .mornings: return plural ? "mañanas" : "mañana"
    case .matches: return plural ? "partidos" : "partido"
    case .pitches: return plural ? "campos" : "campo"
    case .seasons: return plural ? "temporadas" : "temporada"
    case .tests: return plural ? "tests" : "test"
    case .friends: return plural ? "amigos" : "amigo"
    case .challenges: return plural ? "retos" : "reto"
    }
}

private func quantity(_ n: Int, _ u: AchievementUnit) -> String { "\(n) \(unit(n, u))" }

extension MotivationStrings {
    static let es = MotivationStrings(
        title: { kind in
            switch kind {
            case .checkIn7: "Semana de check-ins"
            case .checkIn4Weeks: "Mes de check-ins"
            case .warmUp4: "Hábito FIFA 11+"
            case .activeWeeks4: "Cada semana"
            case .activeWeeks12: "Ritmo de temporada"
            case .sleep7: "Semana de sueño"
            case .firstMatch: "Primer partido"
            case .firstCheckIn: "Primer check-in"
            case .firstWarmUp: "Primer FIFA 11+"
            case .firstPitch: "Campo de casa"
            case .firstHRV: "Primera VFC matinal"
            case .wholePitch: "Todo el campo"
            case .fullMonth: "Mes completo"
            case .returns: "Regresos"
            case .communityJoined: "En la comunidad"
            case .firstFriend: "Primer amigo"
            case .competitionComparison: "En tu competición"
            case .topSpeed: "Récord de velocidad"
            case .longestSprint: "Récord de sprint"
            }
        },
        rule: { kind in
            switch kind {
            case .checkIn7: "Haz tu check-in 7 días seguidos."
            case .checkIn4Weeks: "Haz tu check-in al menos 5 días por semana, 4 semanas seguidas."
            case .warmUp4: "Haz el calentamiento FIFA 11+ dos veces por semana, 4 semanas seguidas."
            case .activeWeeks4: "Registra al menos una sesión cada semana, 4 semanas seguidas."
            case .activeWeeks12: "Registra al menos una sesión cada semana, 12 semanas seguidas."
            case .sleep7: "Duerme 7 horas o más, 7 noches seguidas."
            case .firstMatch: "Registra tu primer partido."
            case .firstCheckIn: "Haz tu primer check-in matinal."
            case .firstWarmUp: "Haz el calentamiento FIFA 11+ por primera vez."
            case .firstPitch: "Deja que la app encuentre tu primer campo o márcalo tú."
            case .firstHRV: "Mide por primera vez tu VFC matinal."
            case .wholePitch: "Pasa al menos 30 s en cada una de las nueve zonas del campo en una sesión (en un campo guardado)."
            case .fullMonth: "Completa todos los retos de un mes."
            case .returns: "Cuenta cada sesión que registras después de 14 días o más sin ninguna. No hay nada que alcanzar: solo se cuenta."
            case .communityJoined: "Compartes con otros jugadores en la comunidad."
            case .firstFriend: "Sigue a un amigo o deja que te siga."
            case .competitionComparison: "Aparece en la comparación de tu competición."
            case .topSpeed: "Llega solo cuando una sesión supera tu velocidad máxima en 1 km/h aproximadamente (tras 5 sesiones). Nunca es un objetivo."
            case .longestSprint: "Llega solo cuando una sesión supera tu sprint más largo en 5 m (tras 5 sesiones). Nunca es un objetivo."
            }
        },
        category: { category in
            switch category {
            case .streak: "Rachas"
            case .milestone: "Hitos"
            case .community: "Comunidad"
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
        zonesOutside: { "\($0) min fuera del campo no se cuentan." },

        ladderTitle: { kind in
            switch kind {
            case .sessions: "Sesiones"
            case .matches: "Partidos"
            case .distance: "Distancia"
            case .activeWeeks: "Semanas activas"
            case .seasons: "Temporadas"
            case .pitches: "Campos"
            case .checkIns: "Check-ins"
            case .warmUps: "FIFA 11+"
            case .ratedSessions: "Sesiones valoradas"
            case .matchNotes: "Diario de partido"
            case .hrvMornings: "VFC matinal"
            case .challenges: "Retos mensuales"
            case .goodNights: "Sueño 7 h+"
            case .mobility: "Movilidad"
            case .recoveryAfterMatches: "Recuperación tras partidos"
            case .guidedWeeks: "Entrenamientos guiados"
            case .fitnessTests: "Tests físicos"
            case .friends: "Amigos"
            }
        },
        ladderRule: { kind in
            switch kind {
            case .sessions: "Cuenta cada entrenamiento y partido registrado."
            case .matches: "Cuenta cada partido registrado."
            case .distance: "La distancia de todas tus sesiones registradas, sumada para siempre."
            case .activeWeeks: "Cada semana con al menos una sesión registrada. Una semana sin sesión no te quita nada."
            case .seasons: "Cada temporada (de julio a junio) con sesiones en 8 semanas distintas."
            case .pitches: "Cada campo guardado en el que tienes una sesión."
            case .checkIns: "Cada mañana con check-in."
            case .warmUps: "Cada día con el calentamiento FIFA 11+."
            case .ratedSessions: "Cada sesión con el esfuerzo valorado."
            case .matchNotes: "Cada partido con una entrada en el diario."
            case .hrvMornings: "Cada medición de VFC matinal."
            case .challenges: "Cada reto mensual completado."
            case .goodNights: "Cada noche de 7 horas o más."
            case .mobility: "Cada día con movilidad."
            case .recoveryAfterMatches: "Cada partido seguido en 2 días de algo suave: movilidad, carrera suave, natación o bici."
            case .guidedWeeks: "Cada semana con un entrenamiento guiado terminado o una rutina de movilidad o yoga de más de 10 minutos. Basta con uno a la semana."
            case .fitnessTests: "Cada test físico o con cámara al menos 3 semanas después del anterior. Cuentan los tests, no los resultados."
            case .friends: "Cada amigo al que sigues o que te sigue."
            }
        },
        ladderGroup: { group in
            switch group {
            case .football: "Fútbol"
            case .habits: "Hábitos"
            case .recovery: "Recuperación"
            case .extras: "Extras"
            case .community: "Comunidad"
            }
        },
        tier: { level in
            switch level {
            case ...1: "Bronce"
            case 2: "Plata"
            case 3: "Oro"
            case 4: "Platino"
            default: "Nivel \(level)"
            }
        },
        amount: quantity,
        nextTier: { "Siguiente: \($0)" },
        newLevel: "Nuevo nivel",
        levelsHeading: "Niveles",
        levelsNote: "Los niveles nunca terminan ni vuelven a cero: cada sesión, mañana y noche suma.",

        challengeTitle: { kind in
            switch kind {
            case .checkIns: "Check-ins matinales"
            case .hrvMornings: "VFC matinal"
            case .goodNights: "Noches de 7 horas"
            case .mobility: "Movilidad"
            case .recoveryAfterMatches: "Recupera tras los partidos"
            case .restWeeks: "Un día de descanso cada semana"
            case .warmUpWeeks: "FIFA 11+ dos veces por semana"
            case .ratedSessions: "Valora tus sesiones"
            case .matchNotes: "Diario de partido"
            }
        },
        challengeRule: { kind, n in
            switch kind {
            case .checkIns: "Haz tu check-in \(quantity(n, .mornings)) este mes."
            case .hrvMornings: "Mide tu VFC matinal \(quantity(n, .mornings)) este mes."
            case .goodNights: "Duerme 7 horas o más \(quantity(n, .nights)) este mes."
            case .mobility: "Haz movilidad \(quantity(n, .days)) este mes."
            case .recoveryAfterMatches: "Tras \(quantity(n, .matches)), haz algo suave en los 2 días siguientes: movilidad, carrera suave, natación o bici."
            case .restWeeks: "Guarda al menos un día sin entrenar en \(quantity(n, .weeks)) del mes. La movilidad vale."
            case .warmUpWeeks: "Haz el calentamiento FIFA 11+ dos veces por semana en \(quantity(n, .weeks)) del mes."
            case .ratedSessions: "Valora el esfuerzo de \(quantity(n, .sessions))."
            case .matchNotes: "Rellena el diario de partido después de \(quantity(n, .matches))."
            }
        },
        challengesHeading: "Retos de este mes",
        daysLeft: { $0 == 1 ? "Queda 1 día" : "Quedan \(quantity($0, .days))" },
        pausedNote: { "Ajustado: \(quantity($0, .days)) con enfermedad, dolor o parón." },
        challengeComplete: "Reto completado",
        challengeDone: "Completado",
        monthResult: { done, total in "\(done) de \(total) completados" },
        pastMonths: "Meses anteriores",
        noPastMonths: "Aquí aparecerán los meses terminados.",

        earnedTotal: { "Conseguidos: \($0)" },
        principle: "Logros, niveles sin fin y retos mensuales premian lo básico: estar, dormir, el check-in, el calentamiento y la recuperación. Ninguno te pide entrenar más duro.",
        streakPauseNote: "Los días con enfermedad, dolor anotado o parón nunca rompen una racha: se saltan."
    )
}
