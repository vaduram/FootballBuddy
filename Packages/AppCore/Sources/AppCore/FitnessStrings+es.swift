import Foundation

extension FitnessStrings {
    static let es = FitnessStrings(
        title: "Test físico",
        submaxName: "Carrera submáxima",
        submaxSubtitle: "3 × 3 min a 10, 11, 12 km/h",
        iftName: "30-15 IFT",
        iftSubtitle: "Test máximo de ida y vuelta con pitidos",

        submaxSteps: [
            "Calienta primero 10 minutos.",
            "Corre por un recorrido llano y abierto: una pista o vueltas al campo.",
            "El reloj vibra cuando debes acelerar o frenar.",
            "Quédate quieto en las pausas de 1 minuto y 1 minuto al final.",
        ],
        iftSteps: [
            "Marca tres líneas: 0, 20 y 40 m.",
            "Corre para llegar a la siguiente línea en cada pitido; gira en los extremos.",
            "Tras 30 s camina a la línea más cercana y espera el pitido de salida.",
            "Si no llegas a la línea tres veces seguidas, para e introduce la última etapa completada.",
        ],
        iftSafety: "El test es máximo. Hazlo solo con buena salud, tras descansar y calentar.",
        start: "Empezar",
        stop: "Terminar test",
        done: "Listo",

        stageOf: { "Etapa \($0) de \($1)" },
        target: { "Objetivo \($0)" },
        paceSlow: "Más rápido",
        paceFast: "Más lento",
        paceOK: "Ritmo correcto",
        paceNoGPS: "Esperando GPS",
        measuring: "Midiendo pulso",
        restStill: "Pausa – quédate quieto",
        next: { "Siguiente: \($0)" },
        recoveryStill: "Quédate quieto – midiendo recuperación",

        iftStage: { "Etapa \($0) · \($1)" },
        iftRun: "Corre",
        iftWalk: "Camina a la línea",
        iftEnterStage: "Última etapa completada",

        heartRateAt: { "Pulso a \($0)" },
        offPace: { "Corrido a \($0) – fuera de ritmo, no cuenta" },
        noHeartRate: "Sin pulso",
        recoveryDrop: { "El pulso bajó \($0) ppm en el minuto siguiente" },
        partial: "No se corrieron todas las etapas; solo cuentan las terminadas.",
        vift: { "VIFT \($0)" },
        viftNote: "La VIFT es la velocidad de tu última etapa completada. Los entrenadores la usan para fijar las velocidades de las series.",
        sentToPhone: "Guardado. Irá a tu iPhone cuando esté cerca.",

        trendLine: { speed, before, after, period in "Pulso a \(speed): \(before) → \(after) ppm en \(period)." },
        trendFitter: "Más bajo a la misma velocidad: estás en mejor forma.",
        trendWithin: "Dentro de la variación normal entre días (±3,5 %).",
        trendLessFit: "Más alto a la misma velocidad: cansancio, enfermedad, calor o menos entrenamiento pueden causarlo.",
        trendConditions: "Las condiciones fueron distintas (temperatura u hora), interpreta el cambio con cautela.",
        trendNeedsMore: "Repite el test en 2–4 semanas para ver una tendencia.",
        period: { $0 < 14 ? "\($0) \($0 == 1 ? "día" : "días")" : "\($0 / 7) semanas" },

        morning: "Mañana",
        afternoon: "Tarde",
        evening: "Noche",
        temperature: "Temperatura",
        notNoted: "Sin anotar",
        conditionsHint: "Compara lo comparable: misma hora del día, temperatura parecida, tras descansar y no justo después de un partido.",
        explanation: "Tu pulso a una velocidad fija baja a medida que mejora tu forma aeróbica. Los cambios menores de un 3,5 % aproximadamente son variación normal.",
        sources: "Protocolo: Shushan et al. 2022 (Sports Med), Buchheit 2014 (Front Physiol); 30-15 IFT: Buchheit 2008 (J Strength Cond Res).",
        empty: "Aún no hay test físico. Empiézalo en el reloj: Test físico → Carrera submáxima.",
        latest: "Último test",
        history: "Todos los tests",

        benchmarkTitle: "Según la literatura",
        positionPlural: { position in
            switch position {
            case .goalkeeper: "porteros"
            case .defender: "defensas"
            case .midfielder: "centrocampistas"
            case .forward: "delanteros"
            }
        },
        benchmarkMatchLine: { yours, position, low, high in
            "Corriste \(yours) m/min. Los \(position) amateurs de un estudio: \(low)–\(high) m/min."
        },
        benchmarkSeasonLine: { yours, matches, position, low, high in
            "Tu media en \(matches) \(matches == 1 ? "partido" : "partidos"): \(yours) m/min. Los \(position) amateurs de un estudio: \(low)–\(high) m/min."
        },
        benchmarkSource: { citation, sample in
            "Solo como referencia, no es una nota: \(citation); \(sample). El reloj mide con GPS de 1 Hz, así que los valores pueden diferir."
        }
    )
}
