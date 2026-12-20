import Foundation

private func days(_ n: Int) -> String { n == 1 ? "1 día" : "\(n) días" }
private func matches(_ n: Int) -> String { n == 1 ? "1 partido" : "\(n) partidos" }
private func mornings(_ n: Int) -> String { n == 1 ? "1 mañana" : "\(n) mañanas" }
private func measurements(_ n: Int) -> String { n == 1 ? "1 medición" : "\(n) mediciones" }
private func cap(_ text: String) -> String { text.prefix(1).uppercased() + text.dropFirst() }
private func afterMatch(_ offset: Int) -> String { offset == 1 ? "el día después de un partido" : "dos días después de un partido" }

extension ReadinessStrings {
    static let es = ReadinessStrings(
        checkInLearningSpan: { "Hoy \($0)/25. Aprendiendo tu valor habitual: cuestionarios en \($1) de \($2) días." },
        checkInExpectedAfterMatch: { "Hoy \($0)/25. \(cap(afterMatch($3))) sueles estar en \($1)–\($2): lo esperado." },
        checkInBelowPostMatch: { "Hoy \($0)/25, por debajo de lo habitual \(afterMatch($3)) (\($1)–\($2))." },
        checkInLowestItem: { "Lo más bajo: \($0) \($1)/5." },
        checkInFocal: { "\(cap($0)) \($1)/5, normalmente \($2)." },
        playedDaysAgo: { $0 == 1 ? "Ayer jugaste." : "Anteayer jugaste." },

        sleepShortNight: { last, usual in
            "Anoche \(last)" + (usual.map { " (normalmente \($0))" } ?? "")
                + ". Las noches de 6 horas o menos reducen el rendimiento unos pocos puntos porcentuales de media, sobre todo por la tarde y por la noche."
        },
        sleepDebt: { "Anoche \($0). En las últimas 3 noches te faltaron \($1) respecto a tu necesidad de unas \($2)." },
        sleepExpectedAfterEveningMatch: { "Anoche \($0): después de partidos nocturnos sueles dormir \($1)–\($2), así que es lo esperado." },
        sleepDebtAfterEveningMatch: { "Aun así, en las últimas 3 noches te faltaron \($0) respecto a tu necesidad de unas \($1)." },

        restingAcute: { "\($0) ppm, por encima de tu rango habitual \($2)–\($3) en \($1) de los últimos 3 días." },
        restingAcuteCause: "Una subida así suele venir más de una enfermedad, el alcohol, dormir poco, el calor o el estrés que del entrenamiento.",
        restingSustained: { "Media de 7 días \($0) ppm, por encima de tu rango habitual \($1)–\($2)." },
        restingNormal: { "Media de 7 días \($0) ppm, rango habitual \($1)–\($2)." },
        restingFromStrap: "De tu medición matinal con la banda.",

        hrvLearningSpan: { "Aprendiendo tu VFC habitual: mediciones en \($0) de \($1) días." },
        hrvNotEnoughThisWeek: { n, needed, last in
            "Pocas mediciones esta semana (\(n) de \(needed))" + (last.map { "; última \($0) ms" } ?? "") + "."
        },
        hrvLow: { "Media de 7 días \($0) ms, por debajo de tu rango habitual \($1)–\($2) ms." },
        hrvAlsoSharpDrop: "Hoy y ayer, ambas claramente por debajo.",
        hrvSharpDrop: { "Hoy \($0) ms y ayer \($1) ms, ambas claramente por debajo de tu rango habitual \($2)–\($3) ms." },
        hrvHigh: { "Media de 7 días \($0) ms, por encima de tu rango habitual \($1)–\($2) ms. No cuenta como desviación." },
        hrvNormal: { "Media de 7 días \($0) ms, rango habitual \($1)–\($2) ms." },
        hrvFewThisWeek: { "\(measurements($0)) esta semana; fiable a partir de \($1)." },

        illRest: "No te encuentras bien: descansa y vuelve a mirar mañana. Hoy no cuenta para tus valores habituales.",
        reasonIll: "En el cuestionario indicaste que no te encuentras bien: descansa hoy y vuelve a mirar mañana.",
        signNames: [.wellness: "cuestionario", .sleep: "sueño", .restingHR: "FC en reposo", .hrv: "VFC"],
        causes: [
            "alcohol": "3 copas o más ayer",
            "eveningMatch": "el partido de anoche",
            "match": "el partido de ayer",
            "shortNight": "una noche corta",
        ],
        sharedCause: { signs, cause in cap("\(signs) están fuera de lo habitual, muy probablemente por una misma razón: \(cause).") },
        joinAnd: { names in
            names.count <= 1 ? names.first ?? "" : names.dropLast().joined(separator: ", ") + " y " + (names.last ?? "")
        },
        offForDays: { "\(cap($0)) fuera de lo habitual \(days($1)) seguidos." },
        provisional: "Provisional: rellena tu cuestionario, la señal más sensible.",
        basedOn: { "Basado en \($0) de \($1) señales." },

        needGoodRange: { "Tus buenas noches: \($0)–\($1)." },
        planBanking: { "Partido en dos días: \($0) minutos antes a la cama hoy y mañana guarda un poco de sueño extra." },
        planEveningMatchTonight: "Partido esta noche: es normal acostarse más tarde después, el plan de mañana lo compensa.",
        planAfterEveningMatch: { "Después del partido de anoche: \($0) minutos antes hoy y, si tu día lo permite, ayuda una siesta de 20–45 minutos a primera hora de la tarde." },
        planWeekDebt: { "En las últimas 7 noches te faltaron \($0) respecto a tu necesidad. Los estudios sugieren que unos cuatro días de noches algo más largas recuperan 1 hora." },
        planEarlyKickoff: "Mejor acostarte antes que recortar el final de la noche: madrugar cuesta más rendimiento que acostarse tarde.",

        recoveryNeed: { "necesidad \($0)" },
        recoveryExpectedDays: { "\($0) esperados tras un partido" },

        lateMeasurement: { "Medido \($0) minutos después de despertarte. Justo al despertar, aún tumbado, tu tendencia sigue siendo comparable." },

        patternClear: "Claro en tus datos.",
        patternHint: "Un indicio, aún no claro.",
        habitualShortSleep: { "Tu media de las últimas \($1) noches es \($0). El consenso sobre el sueño de deportistas considera insuficiente dormir menos de 7 horas como hábito; lo importante no es una noche corta, sino el hábito." },
        hrvAfterMatch: { percent, back, n in
            "El día después de los partidos tu VFC está un \(percent) % por debajo de lo habitual"
                + (back <= 4 ? ", de vuelta en tu rango el día \(back)" : " y aún por debajo el día 4") + " (\(matches(n)))."
        },
        restingAfterMatch: { bpm, back, n in
            "El día después de los partidos tu FC en reposo está \(bpm) ppm por encima de lo habitual"
                + (back <= 4 ? ", de vuelta en tu rango el día \(back)" : " y aún por encima el día 4") + " (\(matches(n)))."
        },
        loadNextMorning: { "Tras tu tercio de días más duro, tu cuestionario de la mañana siguiente está \($0) puntos más bajo que tras el tercio más fácil (\($1) y \($2) días)." },

        caffeineTitle: "Cafeína tardía",
        condOneOrTwo: "tras 1–2 copas",
        condThreeOrMore: "tras 3 copas o más",
        metricCheckInWithoutStress: "Cuestionario sin la pregunta de estrés",
        habitHRV: { cond, percent, with, without in
            "VFC a la mañana siguiente \(cond): un \(abs(percent)) % \(percent >= 0 ? "más baja" : "más alta") que sin (\(mornings(with)) y \(mornings(without)))."
        },
        habitHeartRate: { cond, bpm, with, without in
            "Pulso a la mañana siguiente \(cond): \(abs(bpm)) ppm \(bpm >= 0 ? "más alto" : "más bajo") que sin (\(mornings(with)) y \(mornings(without)))."
        },
        habitGroupMornings: { "\($0) \($1) (\(mornings($2)))" },
        habitWeekendOnly: "La mayoría de estas mañanas fueron en fin de semana, así que solo se comparan con mañanas de fin de semana.",
        habitContextAlcohol: "En estudios grandes, más alcohol se siguió de una VFC nocturna más baja y un pulso más alto, incluso en cantidades pequeñas.",
        habitNeedMore: { "Aún pocas mañanas: al menos \($2) con y \($2) sin (ahora \($0) y \($1))." },
        habitExcluded: "Los días de enfermedad quedan fuera de ambos grupos. Las mañanas después de un partido también, salvo que la mayoría de las noches con alcohol sigan a un partido y haya suficientes de esas mañanas con y sin alcohol.",
        condAlcoholAfterMatch: "tras un partido con alcohol",
        condNoAlcoholAfterMatch: "tras un partido sin él",
        habitAfterMatchOnly: "La mayoría de las noches con alcohol siguieron a un partido, así que las mañanas después de un partido se comparan solo entre sí.",
        habitNeedMoreAfterMatch: { "Aún pocas mañanas después de partidos: al menos \($2) con alcohol y \($2) sin (ahora \($0) y \($1))." },
        habitAlcoholSleepWeak: "La duración del sueño refleja mal el alcohol: una revisión de 27 estudios en adultos sanos encontró incierto su efecto sobre cuánto se duerme, así que la ausencia de una diferencia clara no significa que no haya efecto.",
        eveningMatchExpected: "Después de un partido nocturno la noche suele ser más corta, el pulso más alto y la VFC más baja. Es lo esperado.",
        eveningMatchWithAlcohol: "Ayer hubo un partido nocturno y hay alcohol anotado para ayer. Después de un partido nocturno la noche suele ser más corta, el pulso más alto y la VFC más baja; después del alcohol el pulso suele ser más alto y la VFC más baja. Los números de anoche no dicen cuál de los dos fue.",
        hrvExpectedAfterEveningMatch: "Después de un partido nocturno es lo esperado y, junto al pulso, no cuenta como una segunda señal fuera de lo normal.",

        recoveryCheckInAbove: "Último valor por encima de tu rango habitual",
        recoveryCheckInFocal: "Último valor: una respuesta muy por debajo de lo habitual",
        recoverySleepDebt: "Por debajo de tu necesidad de sueño en las últimas 3 noches",
        recoverySleepExpected: "Anoche, lo esperado tras un partido por la noche",
        recoverySleepLonger: "Anoche más larga de lo habitual",
        recoveryRestingAcute: { "Por encima de tu rango habitual en \($0) de los últimos 3 días" },
        recoveryRestingBelow: "Media de 7 días por debajo de tu rango habitual (no cuenta como desviación)",
        recoveryHRVSharpDrop: "Hoy y ayer claramente por debajo de tu rango habitual",
        recoveryHRVAbove: "Media de 7 días por encima de tu rango habitual (no cuenta como desviación)",

        recoveryDayInside: "Dentro de tu rango habitual",
        recoveryDayAbove: "Por encima de tu rango habitual",
        recoveryDayBelow: "Por debajo de tu rango habitual",
        recoveryDayBelowNotOff: "Por debajo de tu rango habitual (no cuenta como desviación)",
        recoveryDayFocal: "Una respuesta muy por debajo de lo habitual",
        recoveryDayBelowPostMatch: "Más bajo de lo habitual tras un partido",
        recoveryDayExpectedAfterMatch: "Más bajo, como es habitual tras un partido",
        recoveryDayShortNight: { "Noche corta: \($0) o menos" },
        recoveryDaySleepBelowUsual: { "Menos de \($0) y más de \($1) por debajo de lo habitual" },
        recoveryDaySleepExpected: "Lo esperado tras un partido por la noche",
        recoveryDaySleepLonger: "Más larga de lo habitual",
        recoveryDayHRVSharpDrop: "Esa mañana y la anterior, claramente por debajo de tu rango habitual",
        recoveryDayLearning: "Aún aprendiendo tus valores",
        recoveryDayNotJudged: "Sin valorar: pocos valores en los últimos 7 días"
    )
}
