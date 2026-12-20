import Foundation

extension PlanningStrings {
    static let es = PlanningStrings(
        easeOffMornings: "Tu disposición estuvo por debajo de lo habitual \(PlanningNumbers.offLimit) o más de las últimas \(PlanningNumbers.offWindow) mañanas: una semana más ligera, sin extras duros durante 3 días.",
        easeRedTwoMornings: "Varias señales de disposición fuera de lo normal dos mañanas seguidas: esta semana solo una sesión de fuerza y movilidad, y más cortas.",
        easeAddBack: "Dos semanas por debajo de tu carga habitual y tus señales son normales: esta semana vuelve una sesión.",

        baselineOwn: { "Tu semana de referencia: unos \($0) (esfuerzo × minutos), el punto medio de tus semanas normales antes del parón (\($1) \(simplePlural($1, "semana", "semanas")))." },
        baselineTypical: { "Semana de referencia: unos \($0), una semana amateur típica (dos entrenamientos y un partido). Tras tres semanas normales con la app pasa a ser la tuya." },
        weekGoal: { "Esta semana: unos \($0)–\($1)." },
        lastWeek: { "La semana pasada: \($0)." },
        gateMovesOn: { "La semana pasada hiciste el \($0) % del plan y tu disposición aguantó, así que el plan avanza." },
        gateTooLittle: { "La semana pasada llegó al \($0) % del plan (avanza desde el \(PlanningNumbers.completionPercent) %), así que esta semana repite el nivel." },
        gateRedDays: { "La semana pasada tuvo \($0) \(simplePlural($0, "mañana", "mañanas")) con varias señales de disposición fuera de lo normal, así que esta semana repite el nivel." },
        gateEffort: { "Tus entrenamientos se sintieron como un \($0) en vez de tu \($1) de 10 habitual, así que esta semana repite el nivel." },
        taperWeek: "Última semana: alrededor de un \(PlanningNumbers.taperCutLow)–\(PlanningNumbers.taperCutHigh) % menos de volumen con la misma intensidad, para empezar fresco.",
        driftStart: { "Nada registrado durante \($0) \(simplePlural($0, "día", "días")) antes del inicio: la semana 1 empieza al \(PlanningNumbers.driftPercent) % de tu semana de referencia en lugar del \(PlanningNumbers.weekOnePercent) %." },
        compressed: "Solo tres semanas hasta el primer partido: el plan mantiene la última semana más ligera y tiene una semana de carga menos.",
        comebackWeekOne: "Semana 1: sin intervalos y nada por encima del esfuerzo 6. Un partido completo cabe desde la semana 2, cuando ya hayas hecho dos entrenamientos de equipo.",
        fitnessMarker: { "Pulso a \($0) km/h: \($1) → \($2) ppm desde el inicio (más bajo suele significar más en forma)." },
        rechargeWeek: "Una semana de descanso está bien: movimiento suave solo si te apetece.",
        keepFitWeek: "Dos sesiones cortas e intensas a la semana mantienen la mayor parte de tu forma de carrera; en estudios, dos semanas de reposo total costaron una pérdida de forma medible.",
        twoMatchWeek: { "Dos partidos esta semana (\($0)): nada de carrera extra, los partidos llevan la carga. Gimnasio solo un día a al menos tres días de ambos." },
        lowExposureWeek: "Sin partido esta semana y poco fútbol intenso últimamente: una sesión dura (intervalos o un partido en campo reducido) mantiene tu velocidad y tu forma.",
        repeatedWeek: "repetida",
        hardSessions: { "incluidas \($0) \(simplePlural($0, "sesión corta e intensa", "sesiones cortas e intensas"))" },

        reasonTaper: { "Partido importante en \($0) \(simplePlural($0, "día", "días"))\($1): la semana previa apunta a cerca del \(PlanningNumbers.taperPercent) % de tu carga habitual con la misma intensidad, así que sesiones más cortas y menos extras." },
        reasonTeamCeiling: { "Entrenamiento de equipo \($0) \(simplePlural($0, "día", "días")) antes del partido: ve y mantén tu propio esfuerzo en torno al \($1) % de tu entrenamiento más duro de la semana." },
        reasonSoloActivation: "Por tu cuenta: 15–25 minutos con 4–6 aceleraciones cortas a esfuerzo 4–5, o descanso.",
        reasonRedTwoMornings: "Varias señales de disposición fuera de lo normal dos mañanas seguidas: toma un día de recuperación. Los extras de la semana se quedan en una sesión de fuerza y movilidad.",
        reasonOffMornings: { "Tu disposición estuvo por debajo de lo habitual \($0) de las últimas \(PlanningNumbers.offWindow) mañanas: una semana más ligera, sin día principal y sin extras duros los próximos 3 días." },
        reasonAddBack: "Dos semanas por debajo de tu carga habitual y tus señales de disposición son normales: hoy puede volver a ser una sesión más dura.",

        taperTrimmed: { "Recortado por el partido importante: los 7 días previos llegarían a unos \($0); la puesta a punto apunta a unos \($1)." },
        budgetOverPlan: { "Más bajo que este tipo de día por sí solo: con los entrenamientos de equipo que quedan, esta semana llegaría a unos \($0) frente al plan de la semana de unos \($1)." },
        teamCeiling: { "Entrenamiento de equipo tan cerca del partido: hasta unos \($0), el \($1) % de tu día principal de entrenamiento." },

        extrasTrend: "Sin gimnasio ni intervalos durante 3 días: tu disposición está por debajo de lo habitual.",

        extrasAddBack: "Dos semanas por debajo de tu carga habitual y tus señales son normales: una sesión de intervalos recupera la intensidad.",

        importantMatch: "Partido importante",
        importantMatchFooter: "Los 7 días antes de un partido importante apuntan a cerca del \(PlanningNumbers.taperPercent) % de tu carga habitual con la misma intensidad.",

        warmUpModeTraining: { "Entrenamiento · \($0) min" },
        warmUpModeMatch: { "Antes de un partido · \($0) min" },
        warmUpModeSplit: { "Antes del entrenamiento, dividido · \($0) min" },
        warmUpModeAfter: { "Después de entrenar · \($0) min" },
        warmUpFooter: "El FIFA 11+ es el calentamiento de fútbol con la mejor evidencia de estudios en jugadores amateurs. Dos veces por semana antes de entrenar; antes de un partido, solo las partes de carrera. El manual del FIFA 11+ muestra cada ejercicio.",
        warmUpAfterNote: "Parte 2 después del entrenamiento, 10 minutos. Si la haces tras las partes 1 y 3 antes del mismo entrenamiento, cuenta como una de las dos sesiones completas; sola no cuenta. Un estudio con jugadores semiprofesionales encontró que la versión dividida funcionaba igual que hacer las tres partes antes del entrenamiento.",
        teamDidWarmUp: "El equipo hizo el 11+ hoy",
        teamWarmUpCounted: "Calentamiento de equipo contado hoy",
        postTrainingThisWeek: { "Parte 2 después de entrenar esta semana: \($0)" },
        levelSuggestion: { "\($0) \(simplePlural($0, "sesión", "sesiones")) desde que elegiste este nivel: prueba el nivel \($1) de la parte 2 si mantienes una buena técnica." },
        lowAdherence: "Menos de dos veces por semana durante tres semanas: pruébalo al inicio de cada entrenamiento de equipo o pide a tu entrenador que lo haga con el equipo.",
        teamLedNoReminders: { "Sin recordatorios (\($0)): tu equipo suele hacer el calentamiento." },

        warmUpSummary: "Un calentamiento de 20 minutos con la mejor evidencia de estudios entre los calentamientos de fútbol para amateurs.",
        warmUpHowItWorks: "La app cuenta los calentamientos completos que marcas como hechos esta semana, incluidos los que dirige tu equipo; el objetivo es \(FIFA11Plus.sessionsPerWeek). Antes de un partido solo se hacen las partes 1 y 3, y no cuentan. Con el recordatorio activado, te avisa los días de entrenamiento hasta llegar al objetivo, pero no un día en que tu equipo lo dirigió \(FIFA11Plus.teamLedMinimum) de las últimas \(FIFA11Plus.teamLedOccasions) veces. Una parte 2 de \(FIFA11Plus.postTrainingMinutes) minutos después de entrenar se cuenta aparte. Tras \(FIFA11Plus.sessionsPerLevel) sesiones en un nivel, la app ofrece el siguiente nivel de la parte 2.",
        dayAdviceAddendum: "Antes de un partido que marques como importante, los 7 días previos apuntan a cerca del \(PlanningNumbers.taperPercent) % de tu carga habitual con la misma intensidad. En el entrenamiento de equipo dos días antes de un partido mantén tu esfuerzo en torno al \(PlanningNumbers.mdMinus2Percent) % de tu día principal de entrenamiento, el día anterior en torno al \(PlanningNumbers.mdMinus1Percent) %. Varias señales fuera de lo normal dos mañanas seguidas suponen un día de recuperación; una disposición por debajo de lo habitual \(PlanningNumbers.offLimit) de las últimas \(PlanningNumbers.offWindow) mañanas descarta el día principal y deja fuera los extras duros durante 3 días. Tras \(PlanningNumbers.underLoadDays) días claramente por debajo de tu carga habitual con todas las señales normales, un día libre puede volver a ser más duro.",
        metrics: { PlanningStrings.spanishMetrics() }
    )

    static func spanishMetrics() -> [MetricExplanation] {
        let n = PlanningNumbers.self
        return [
            MetricExplanation(
                id: "trainingPlan",
                title: "Planes de entrenamiento",
                summary: "Planes de pretemporada y de vuelta a partir de tus propias semanas antes del parón, que solo avanzan cuando una semana ha ido bien.",
                what: "Un plan fija los extras de cada semana (fuerza, carrera, movilidad) y, en pretemporada y tras un parón, un objetivo de carga semanal: esfuerzo × minutos de entrenamientos de equipo, partidos y extras juntos. El objetivo es una parte de tu semana de referencia, el punto medio de tus últimas 3–4 semanas normales antes del parón.",
                why: "Tras dos a doce semanas parado, los jugadores pierden forma aeróbica, salto y sprints repetidos, y los programas del parón solo lo compensan en parte. Construir desde tu propio nivel es más seguro que una cifra fija, y una semana que fue mal es mejor repetirla que forzarla.",
                howItWorks: "Pretemporada: semana 1 en torno al \(n.weekOnePercent) % de tu semana de referencia (\(n.driftPercent) % tras diez días o más sin registrar nada), subiendo hacia el \(n.peakPercent) %, cada semana como mucho 1,3 × la media de las semanas anteriores del plan; la última semana recorta el volumen un \(n.taperCutLow)–\(n.taperCutHigh) % y mantiene la intensidad. Vuelta: alrededor del 50–60 %, 70–80 % y 90–100 % de tu semana de referencia. El plan solo avanza si la semana pasada llegó al \(n.completionPercent) % del plan (extras o carga), tuvo como mucho una mañana con varias señales de disposición fuera de lo normal y tus entrenamientos no se sintieron más de \(Format.number(PlanProgress.maximumEffortRise, digits: 1, language: .es)) puntos más duros que antes del parón; si no, repite la semana. Un parón invernal empieza con una o dos semanas libres y luego dos sesiones cortas e intensas y una o dos de fuerza por semana.",
                whatToDo: "Registra tus extras y valora tus sesiones: el plan solo juzga lo que ve. Repetir una semana no es un fracaso; es el plan ajustándose a tu ritmo.",
                limits: "Ningún estudio fija ritmos de progresión semanal para futbolistas amateurs, y una regla fija del 10 % no funcionó mejor que un programa estándar en un ensayo con corredores principiantes. Las proporciones y las condiciones son valores por defecto de la app. Tras una lesión o enfermedad, sigue a tu médico o fisioterapeuta: estos planes son para un parón sin lesión.",
                evidence: "Fuerte en que parar cuesta forma y que mantener la intensidad la conserva; baja para las proporciones y umbrales exactos."
            ),
        ]
    }
}
