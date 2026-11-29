import Foundation

private func nights(_ n: Int) -> String { n == 1 ? "1 noche" : "\(n) noches" }
private func sessions(_ n: Int) -> String { n == 1 ? "1 sesión" : "\(n) sesiones" }

extension DayPlanStrings {
    static let es = DayPlanStrings(
        clock: { hour, minute in "\(hour):\(minute < 10 ? "0" : "")\(minute)" },

        targetRange: { "Carga de hoy \($0)–\($1)" },
        targetRest: { "Descanso, o carga hasta \($0)" },
        targetHint: { "por ejemplo \($0) min con esfuerzo \($1)–\($2)" },
        targetRestHint: { "o hasta \($0) min muy suave (esfuerzo 1–2)" },
        basisSameDay: { "Según tu carga habitual en este tipo de día (\(sessions($0)))." },
        basisUsual: { "Según tu sesión de entrenamiento habitual (\(sessions($0)) en 6 semanas)." },
        basisTypical: "Valores orientativos hasta que valores el esfuerzo de 3 sesiones.",
        targetLowered: "Varias señales se salen de lo habitual, así que solo la mitad baja.",
        outcomeOnTarget: { "Carga de hoy \($0): en el objetivo." },
        outcomeOver: { "Carga de hoy \($0): por encima del objetivo de hoy." },
        outcomeUnder: { "Carga de hoy \($0): por debajo del objetivo de hoy." },
        outcomeNeedsEffort: "Valora el esfuerzo de hoy para compararlo con el objetivo.",

        bedtimeHeadline: { "En la cama antes de las \($0)" },
        bedtimeDetail: { "\($0) de sueño antes de levantarte a las \($1)" },
        bedtimeMatch: { opponent, kickoff in
            "Partido mañana" + (kickoff.map { " a las \($0)" } ?? "") + " contra \(opponent): esta noche 30 minutos antes."
        },
        wakeForKickoff: "Despertar 3 horas antes del inicio.",
        needGoodNights: { "Tu necesidad de sueño sale de \(nights($0)) tras las que valoraste tu sueño con 4 o 5." },
        needAllNights: { "Tu necesidad de sueño sale de tu sueño habitual (\(nights($0))). Valorar el sueño en el check-in la afina." },
        needTypical: "8 horas de sueño hasta que el reloj registre una semana de tus noches.",
        needFloor: "Nunca menos de 7 horas: según el consenso sobre el sueño de los deportistas, menos es insuficiente.",
        wakeUsual: { "Hora de despertar según tus últimas \($0) mañanas del mismo tipo." },
        wakeTypical: "Despertar a las 7:00 hasta que el reloj conozca tus mañanas.",
        shortfall: { "Las últimas 3 noches te faltaron \($0) respecto a tu necesidad: acostarte antes ayuda a recuperar." },
        reminderTitle: "Pronto a dormir",
        reminderBody: { "En la cama antes de las \($0) para \($1) de sueño." },
        reminderMatchBody: { "Partido mañana: en la cama antes de las \($0)." },

        statusHeadline: { "Últimas 4 semanas: \($0)." },
        fragLoadRising: "carga en aumento",
        fragLoadSteady: "carga estable",
        fragLoadFalling: "carga en descenso",
        fragFitnessLower: { "pulso a \($0) km/h más bajo" },
        fragFitnessHigher: { "pulso a \($0) km/h más alto" },
        fragFitnessSame: { "pulso a \($0) km/h sin cambios" },
        fragSessions: { "\($0) sesiones por semana" },
        fragLearning: "la tendencia aparece tras 8 semanas de sesiones",
        detailLoad: { "Carga por semana \($0), las 4 semanas anteriores \($1)." },
        detailLoadNoHistory: { "Carga por semana \($0)." },
        detailFitness: { "Pulso a \($0) km/h: \($1) → \($2) ppm. Más bajo a la misma velocidad suele significar mejor forma." },
        statusNote: "Una descripción de tus últimas semanas, no un aviso ni una predicción.",

        habitTitleAlcohol: "Alcohol",
        habitTitleCaffeine: "Cafeína después de las 14:00",
        habitTitleStress: "Estrés fuera del fútbol",
        condAlcohol: "tras alcohol",
        condNoAlcohol: "sin él",
        condCaffeine: "tras cafeína tardía",
        condNoCaffeine: "sin ella",
        condStressHigh: "en días estresantes",
        condStressLow: "en días tranquilos",
        metricSleep: "Sueño",
        metricSleepQuality: "Calidad del sueño",
        habitGroup: { "\($0) \($1) (\(nights($2)))" },
        habitLine: { "\($0): \($1), \($2)." },
        habitSame: "Por ahora no hay una diferencia clara en tus datos.",
        habitNeedMore: { "Todavía pocas noches: al menos 4 con y 4 sin (ahora \($0) y \($1))." },
        habitNote: "Patrones en tus propios datos, no prueba de una causa. Tus respuestas se quedan en tu iPhone y en tus propias copias de seguridad; no se envían a ningún sitio.",
        ofFive: { "\($0) de 5" }
    )
}
