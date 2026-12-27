import Foundation

private func dias(_ n: Int) -> String { "\(n) \(simplePlural(n, "día", "días"))" }

extension GymStrings {
    static let es = GymStrings(
        title: "Sesiones de gimnasio",
        intro: "Monta una sesión por zona del cuerpo. Los pesos se ajustan según cómo te ha ido cada serie.",
        buildSet: "Crear una sesión",
        historyTitle: "Historial de gimnasio",
        noHistory: "Aún no hay sesiones de gimnasio anotadas.",

        partTitle: "Zona del cuerpo",
        part: { part in
            switch part {
            case .legs: "Piernas"
            case .core: "Core"
            case .chest: "Pecho"
            case .back: "Espalda"
            case .shoulders: "Hombros"
            case .arms: "Brazos"
            case .fullBody: "Cuerpo entero"
            }
        },
        variantTitle: "Tipo",
        variant: { variant in
            switch variant {
            case .strength: "Fuerza"
            case .power: "Potencia"
            case .isometric: "Isométrico"
            case .hypertrophy: "Volumen"
            }
        },
        variantDetail: { variant in
            switch variant {
            case .strength: "Pesado, pocas repeticiones: bajar controlado, subir rápido."
            case .power: "Lo más rápido posible, poco o ningún peso, nunca hasta el agotamiento."
            case .isometric: "Sin movimiento: empujes máximos cortos o posiciones mantenidas."
            case .hypertrophy: "Peso medio, 8–12 repeticiones, descansos más cortos."
            }
        },
        mechanicsTitle: "Ejercicios",
        mechanics: { choice in
            switch choice {
            case .mix: "Ambos"
            case .compound: "Multiarticulares"
            case .isolation: "Aislamiento"
            }
        },
        placeTitle: "Dónde",
        place: { place in
            switch place {
            case .gym: "Gimnasio"
            case .homeDumbbells: "En casa con mancuernas"
            case .noEquipment: "Sin material"
            }
        },
        homeNote: "En casa sirven una silla, un escalón y un sofá para enganchar los pies.",
        partsHint: "Elige una o varias.",
        timeTitle: "¿Cuánto tiempo tienes?",
        noTimeLimit: "Sin límite",
        minutesChoice: { "\($0) min" },
        combinedNote: { "En \($0) min: ejercicios compuestos que cubren todas las partes elegidas." },
        separateNote: "Cada parte tiene sus propios ejercicios.",
        alsoWorks: { "También trabaja: \($0)" },
        exercisesTitle: "Tu sesión",
        setClass: { kind in
            switch kind {
            case .heavyLegs: "Duro para las piernas"
            case .plyometrics: "Saltos: duro para las piernas"
            case .isometricLegs: "Isometría de piernas"
            case .lightLegs: "Trabajo ligero de piernas"
            case .upperBody: "Tren superior"
            case .core: "Core"
            }
        },
        window: { "Al menos \(dias($0)) antes de un partido y \(dias($1)) después." },
        nothingFits: "Nada del catálogo encaja con esta combinación aquí. Prueba otro tipo u otro lugar.",
        start: "Empezar",
        swap: "Cambiar",
        remove: "Quitar",
        minutes: { "Unos \($0) min" },
        contacts: { "\($0) \(simplePlural($0, "contacto con el suelo", "contactos con el suelo"))" },
        limitedBy: { "\($0): \($1)" },
        safety: "Sentadilla y press de banca solo con barras de seguridad o un compañero. Nunca hasta el fallo en sentadilla, peso muerto, press de banca ni press militar.",

        setsReps: { "\($0) × \($1)" },
        setsSeconds: { "\($0) × \($1) s" },
        setsMeters: { "\($0) × \($1) m" },
        kg: { "\($0) kg" },
        bodyweight: "Peso corporal",
        rest: { "Descanso \(gymRestTime($0))" },
        tempo: { tempo in
            switch tempo {
            case .controlled: "Baja en unos 2 s, sube rápido"
            case .slowLowering: "Baja en 3 s"
            case .explosive: "Lo más rápido que puedas"
            case .jump: "Lo más alto o lejos que puedas, aterriza suave"
            case .maxPush: "Empuja lo más fuerte y rápido que puedas, como si quisieras doblar la barra"
            case .hold: "Duro, pero en buena posición"
            case .steady: "Erguido, a ritmo constante"
            }
        },
        perHand: "El peso de las mancuernas es por mano.",

        swapTitle: { "En lugar de \($0)" },
        samePattern: "Mismo movimiento, otra ejecución",
        samePart: "Misma zona, otro movimiento",
        notAgain: "No volver a proponer este ejercicio",
        dislikedTitle: "Ya no se proponen",
        offerAgain: "Volver a proponer",
        difficulty: { "Dificultad \($0) de 3" },
        tool: { tool in
            switch tool {
            case .barbell: "Barra"
            case .trapBar: "Barra hexagonal"
            case .dumbbell: "Mancuernas"
            case .kettlebell: "Kettlebell"
            case .machine: "Máquina"
            case .cable: "Polea"
            case .band: "Banda elástica"
            case .medicineBall: "Balón medicinal"
            case .bodyweight: "Peso corporal"
            }
        },
        noSwap: "Aquí no encaja ningún otro ejercicio.",

        setOf: { "Serie \($0) de \($1)" },
        suggested: "Propuesta",
        weight: "Peso",
        reps: "Repeticiones",
        seconds: "Segundos",
        howWasIt: "¿Qué tal la serie?",
        rating: { rating in
            switch rating {
            case .easy: "Fácil"
            case .right: "En su punto"
            case .hard: "Duro"
            }
        },
        ratingHint: { rating in
            switch rating {
            case .easy: "Quedaban muchas"
            case .right: "Quedaban un par"
            case .hard: "Al límite, o fallé repeticiones"
            }
        },
        afterEasy: { "\($0) kg: la última serie fue fácil." },
        afterHard: { "\($0) kg: la última serie fue dura." },
        afterRight: "Mismo peso: la última serie estuvo en su punto.",
        calibration: "Primera vez: empieza ligero y valora cada serie. Puedes cambiar el peso cuando quieras.",
        fromEstimate: { "Según la última vez (máximo estimado: unos \($0) kg)." },
        topOfRange: "La última vez todas las series llegaron a lo alto del rango: un escalón más.",
        eased: "La última vez fue duro: un poco más ligero.",
        restart: "Dos semanas o más sin hacerlo: un 10 % más ligero.",
        bigJump: "Gran salto. Si es sentadilla o peso muerto, ¿tienes puestas las barras de seguridad?",
        logSet: "Anotar la serie",
        undoSet: "Deshacer la última serie",
        finish: "Terminar",
        exerciseDone: "Todas las series hechas",
        exerciseOf: { "Ejercicio \($0) de \($1)" },
        nextUp: "Siguiente",
        continueSet: "Continuar",
        restOver: "Descanso terminado",
        techniqueQuestion: "¿Quieres ver la técnica correcta?",
        lastTime: { "La última vez: \($0)" },
        discard: "Descartar la sesión",
        discardQuestion: "¿Descartar esta sesión? Las series que anotaste no se guardan.",
        discardConfirm: "Descartar",

        summaryTitle: "Sesión terminada",
        setsWord: { simplePlural($0, "serie", "series") },
        effortWord: "esfuerzo",
        coloursNote: "Verde: justo; naranja: duro; claro: fácil.",
        estimate: { "Máximo estimado \($0)–\($1) kg: una estimación a partir de tus series, no un máximo medido." },
        nextTime: { "La próxima vez: \($0) kg" },
        nextTimeReps: { "La próxima vez: \($0) \(simplePlural($0, "repetición", "repeticiones"))" },
        nextTimeSeconds: { "La próxima vez: \($0) s" },
        lastSets: "Últimas series",
        workingWeight: "Peso de trabajo",
        lighter: "Más ligero",
        heavier: "Más pesado",
        estimateTrend: "Máximo estimado (rango)",
        sessionsCount: { "\($0) \(simplePlural($0, "sesión", "sesiones"))" }
    )
}
