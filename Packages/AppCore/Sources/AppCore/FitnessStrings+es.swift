import Foundation

extension FitnessStrings {
    static let es = FitnessStrings(
        title: "Test físico",
        submaxName: "Carrera submáxima",
        submaxSubtitle: "3 × 3 min a 10, 11, 12 km/h",
        iftName: "30-15 IFT",
        iftSubtitle: "Test máximo de ida y vuelta con pitidos",

        submaxSteps: [
            "Calienta igual 10 minutos antes de cada test y empieza cuando recuperes el aliento: tu pulso es el resultado.",
            "Corre por un recorrido llano y abierto: una pista o vueltas al campo.",
            "El reloj vibra cuando debes acelerar o frenar.",
            "Quédate quieto en las pausas de 1 minuto y 1 minuto al final.",
        ],
        iftSteps: [
            "Marca tres líneas: 0, 20 y 40 m.",
            "Corre para llegar a la siguiente línea en cada pitido; gira en los extremos.",
            "Tras 30 s camina a la línea más cercana y espera el pitido de salida.",
            "Cuando ya no puedas seguir el ritmo, deja de correr: el reloj termina el test y te pide confirmar la etapa.",
        ],
        iftSafety: "El test es máximo. Hazlo solo con buena salud, tras descansar y calentar.",
        start: "Empezar",
        stop: "Terminar test",
        done: "Listo",
        endQuestion: "¿Terminar el test?",
        endAndSave: "Terminar y guardar",
        discard: "Descartar",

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

        courseTitle: "Recorrido: 40 m",
        coursePenaltyArea: "Usa la línea larga del área de penalti: 40,32 m de esquina a esquina. Pon el cono central a la altura del punto de penalti.",
        courseTape: "¿Sin campo de tamaño completo? Mide 40 m con una cinta.",
        courseZones: "Marca una zona de 3 m delante de cada línea: debes estar dentro en cada pitido.",
        autoEndRule: "El reloj termina el test cuando dejas de correr. No llegar a la zona de 3 m en tres pitidos seguidos también lo termina, pero el GPS se desvía unos metros, tanto como la zona, así que eso lo decides tú o un compañero.",
        courseCheck: "Comprobar los conos con GPS",
        courseAtFirst: "Quédate unos segundos en el primer cono y toca.",
        courseAtFar: "Camina hasta el cono lejano, espera un momento y toca.",
        courseHere: "Estoy en el cono",
        courseMeasured: { "GPS: unos \($0) m ± \($1) m" },
        courseOK: "Parece correcto. El GPS no mide 40 m con exactitud: manda la línea o la cinta.",
        courseTooShort: "Mucho más corto que 40 m. Revisa los conos.",
        courseTooLong: "Mucho más largo que 40 m. Revisa los conos.",
        courseWeakGPS: "Aquí el GPS es demasiado impreciso para comprobar el recorrido.",
        autoEndQuestion: { "¿Test terminado en la etapa \($0) (\($1))?" },
        autoEndReason: "Dejaste de correr.",
        save: "Guardar",
        change: "Cambiar",
        stillRunning: "Sigo corriendo",
        doubleTapHint: "Apple Watch Series 9, Ultra 2 y posteriores: doble toque para guardar.",
        sourceStrap: "Pulso de la banda de pecho",
        sourceWatch: "Pulso del sensor del reloj",
        trendSources: "Las pruebas con el otro sensor de pulso se dejan fuera: la banda de pecho y el sensor del reloj nunca se comparan.",

        heartRateAt: { "Pulso a \($0)" },
        offPace: { "Corrido a \($0) – fuera de ritmo, no cuenta" },
        noHeartRate: "Sin pulso",
        recoveryDrop: { "El pulso bajó \($0) ppm en el minuto siguiente" },
        recoveryInfo: "La recuperación es solo informativa: varía demasiado de un día a otro para valorar pruebas sueltas.",
        partial: "No se corrieron todas las etapas; solo cuentan las terminadas.",
        vift: { "VIFT \($0)" },
        viftNote: "La VIFT es la velocidad de tu última etapa completada. Los entrenadores la usan para fijar las velocidades de las series.",
        sentToPhone: "Guardado. Irá a tu iPhone cuando esté cerca.",
        correctedAt: { "A \($0), corregido por el ritmo" },
        lessPreciseShort: "Solo contó una etapa, así que este valor es menos preciso.",

        trendLine: { speed, before, after, period in "Pulso a \(speed): \(before) → \(after) ppm en \(period)." },
        trendFitter: { "Un \($0) más bajo a la misma velocidad: estás en mejor forma." },
        trendProbablyFitter: { "Un \($0) más bajo: probablemente en mejor forma, pero cerca de la variación normal de la prueba. La próxima prueba lo dirá." },
        trendWithin: { "Un cambio del \($0) está dentro de la variación normal entre días: ningún cambio claro." },
        trendProbablyLessFit: { "Un \($0) más alto: quizá peor forma, pero cerca de la variación normal de la prueba. El calor, el cansancio o una noche corta también lo hacen." },
        trendLessFit: { "Un \($0) más alto a la misma velocidad. No siempre significa peor forma: el cansancio, una enfermedad, el calor o menos entrenamiento también lo suben." },
        trendBasisStrap: { "Basado en \($0) \($0 == 1 ? "prueba" : "pruebas") con banda de pecho." },
        trendBasisWatch: { "Basado en \($0) \($0 == 1 ? "prueba" : "pruebas") con el sensor del reloj." },
        trendLessPrecise: "Una prueba tuvo solo una etapa útil, así que su valor es menos preciso.",
        trendConditions: "Las condiciones fueron distintas (temperatura, humedad u hora), interpreta el cambio con cautela.",
        trendNeedsMore: "Repite la prueba dentro de 3–6 semanas, a la misma hora, para ver una tendencia.",
        period: { $0 < 14 ? "\($0) \($0 == 1 ? "día" : "días")" : "\($0 / 7) semanas" },

        capacityTitle: "Capacidad de carrera (30-15 IFT)",
        viftFaster: { stages, speed, period in "\(stages) \(stages == 1 ? "etapa" : "etapas") más que en la prueba anterior, hace \(period): \(speed) más rápido." },
        viftSlower: { stages, speed, period in "\(stages) \(stages == 1 ? "etapa" : "etapas") menos que en la prueba anterior, hace \(period): \(speed) más lento." },
        viftSame: { "La misma etapa que en la prueba anterior, hace \($0)." },
        viftNeedsMore: "Repite el 30-15 IFT dentro de unas semanas para ver cómo cambia tu capacidad.",
        viftEmpty: "Aún no hay ningún 30-15 IFT. Mide tu capacidad de carrera: en el reloj, Test físico → 30-15 IFT.",
        viftChangeNote: "Una etapa (0,5 km/h) es el error habitual de la prueba. Un cambio de 1 a 1,5 km/h (2 a 3 etapas) cuenta como real en un jugador. Estos límites vienen de profesionales y semiprofesionales; ningún estudio los da para aficionados.",
        viftWithinError: "Dentro del error habitual de la prueba: todavía no es un cambio real.",
        viftLikelyChange: "Probablemente un cambio real (1 km/h, 2 etapas).",
        viftClearChange: "Un cambio claro (1,5 km/h, 3 etapas o más).",
        viftFamiliarisation: "Tu primera prueba fue de familiarización y no juzga nada, por eso este cambio no se valora.",
        viftFirstTest: "Es tu primera prueba, de familiarización: no juzga nada. Repítela dentro de unas semanas.",

        steadyTitle: "Pulso a ritmo de carrera",
        steadyExplain: "De carreras constantes de 3 minutos o más a 7–13 km/h en tus sesiones, como un trote de calentamiento: el pulso del último minuto de cada carrera, convertido a una misma velocidad. Más bajo suele significar mejor forma.",
        steadyNeedsMore: "Aún hay poca carrera constante: la tendencia necesita 3 carreras constantes en cada uno de los dos últimos periodos de 4 semanas. Ayuda un trote de calentamiento constante de 3 minutos o más.",
        steadyTrend: { speed, recent, earlier, runs in "En carreras constantes a \(speed), tu pulso medio fue de \(recent) ppm en las últimas 4 semanas, frente a \(earlier) ppm en las 4 anteriores (\(runs) \(runs == 1 ? "carrera" : "carreras"))." },
        steadyLower: "La bajada es mayor que tu variación habitual, así que tu forma aeróbica probablemente ha mejorado.",
        steadyHigher: "La subida es mayor que tu variación habitual. El calor, el cansancio, una enfermedad o menos entrenamiento pueden causarla.",
        steadySame: { "El cambio está dentro de tu variación habitual (±\($0) ppm): ningún cambio claro." },
        steadyWatchSensor: "Medido con el sensor del reloj. Las carreras con banda de pecho forman su propia línea; nunca se mezclan.",

        morning: "Mañana",
        afternoon: "Tarde",
        evening: "Noche",
        temperature: "Temperatura",
        notNoted: "Sin anotar",
        conditionsHint: "Compara lo comparable: misma hora del día, temperatura parecida, tras descansar y no justo después de un partido.",
        explanation: "Tu pulso a una velocidad fija baja a medida que mejora tu forma aeróbica. Cada prueba se corrige según el ritmo que corriste de verdad y se lee a 11 km/h. Una prueba varía alrededor de un 3 %, así que un cambio cuenta a partir del 4,5 %; entre el 3 y el 4,5 % es un cambio probable.",
        sources: "Protocolo: Shushan et al. 2022 (Sports Med), Buchheit 2014 (Front Physiol); umbrales de cambio: Altmann et al. 2021 (Int J Sports Physiol Perform); 30-15 IFT: Buchheit 2008 (J Strength Cond Res).",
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
