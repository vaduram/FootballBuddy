import Foundation

private func dias(_ n: Int) -> String { "\(n) \(n == 1 ? "día" : "días")" }

extension WorkoutStrings {
    static let es = WorkoutStrings(
        addTraining: "Añadir un entrenamiento",
        whatToDo: "¿Qué quieres hacer?",
        whatToImprove: "¿Qué quieres mejorar?",
        bodyAreasTitle: "Fuerza y equilibrio por zona",
        bodyAreasIntro: "Programas generales de fuerza y equilibrio para futbolistas, iguales para todos. Elige lo que te guste.",
        fitsToday: "Encaja hoy",
        anywayNote: "Es solo un consejo: puedes hacerlo hoy igualmente.",
        startAnywayOnWatch: "Iniciar igualmente en el reloj",
        notToday: "Hoy no",
        insteadToday: "En su lugar puedes hacer",
        todaySection: "Hoy",
        warmUp: "Calentamiento",
        mainSet: "Parte principal",
        coolDown: "Vuelta a la calma",
        howItShouldFeel: "Cómo debe sentirse",
        whyItWorks: "Por qué funciona",
        yourLevel: "Tu nivel",
        safety: "Seguridad",
        youNeed: "Necesitas",
        coolDownNote: "Opcional. La vuelta a la calma no acelera la recuperación ni reduce las agujetas.",
        safetyNote: "Si algo duele, sáltate la sesión que carga esa zona. Dolor agudo, hinchazón o cojera: ve al fisio o al médico.",
        painStopMessage: "Registro de dolor: hoy solo recuperación suave. Si continúa, consulta a un profesional.",
        recoveryOptional: "Opcional. Los estudios no muestran que moverse suave sea mejor que descansar.",
        swimmingNote: "Bueno para moverse suave y para la forma general, pero apenas mejora la forma para correr.",

        matchIn: { "Partido \($0), en \(dias($1))." },
        matchTodayHeadline: "Día de partido: hoy nada extra.",
        matchTomorrowHeadline: "Partido mañana: como mucho 15 minutos de movilidad.",
        dayAfterMatchHeadline: "Día después del partido: solo recuperación, y es opcional.",
        dayAfterShortMatchHeadline: "Día después del partido: recuperación, o un complemento porque jugaste poco.",
        noMatchHeadline: "Sin partido en los próximos días.",
        hardFitsToday: "Hoy encajan sesiones suaves y duras.",
        easyOnlyToday: { "Hoy solo sesiones suaves. \($0)" },
        activityOpen: "Suave y duro",
        activityEasyOnly: "Solo suave",
        activityClosed: "Hoy no",

        activity: { activity in
            switch activity {
            case .running: "Correr"
            case .gym: "Fuerza (gimnasio o casa)"
            case .core: "Core"
            case .swimming: "Natación"
            case .cycling: "Bici"
            case .mobility: "Movilidad"
            }
        },
        goal: { goal in
            switch goal {
            case .aerobicBase: "Base aeróbica"
            case .vo2max: "VO2máx (tu motor)"
            case .topSpeed: "Velocidad máxima"
            case .acceleration: "Aceleración"
            case .repeatedSprints: "Sprints repetidos"
            case .runRecovery: "Recuperación"
            case .legStrength: "Fuerza de piernas"
            case .power: "Potencia y saltos"
            case .hamstrings: "Parte posterior del muslo"
            case .groin: "Ingle (aductores)"
            case .singleLeg: "Fuerza y equilibrio a una pierna"
            case .homeLegs: "Sin gimnasio (en casa)"
            case .upperBody: "Tren superior"
            case .trunkControl: "Control del tronco"
            case .swimRecovery: "Recuperación"
            case .swimFitness: "Forma general"
            case .bikeRecovery: "Recuperación"
            case .bikeIntervals: "Intervalos sin impacto"
            case .bikeShortHard: "Corto e intenso"
            case .bikeTopUp: "Complemento tras pocos minutos"
            case .mobility: "Movilidad"
            }
        },
        goalDetail: { goal in
            switch goal {
            case .aerobicBase: "Resistencia para aguantar todo el partido."
            case .vo2max: "Intervalos duros que suben tu techo aeróbico."
            case .topSpeed: "Sprints lanzados; combínalos con fuerza de piernas o saltos la misma semana."
            case .acceleration: "Los primeros pasos: sprints en cuesta más fuerza o saltos. Los sprints en llano solos no bastan."
            case .repeatedSprints: "Esprintar una y otra vez tras pausas cortas."
            case .runRecovery: "Un trote suave. Para ahorrar impactos a las piernas, también sirven bici o natación suaves."
            case .legStrength: "Sentadillas pesadas y zancadas; la versión corta mantiene la fuerza en temporada."
            case .power: "Saltos y multisaltos, más piernas pesadas."
            case .hamstrings: "Curl nórdico; los sprints rápidos son la otra mitad."
            case .groin: "El ejercicio de aductores Copenhagen."
            case .singleLeg: "Sentadillas búlgaras, peso muerto a una pierna y subidas al cajón."
            case .homeLegs: "Fuerza de piernas con tu peso, en casa."
            case .upperBody: "Empujes, remos y dominadas."
            case .trunkControl: "Core breve. Las pruebas para el rendimiento son débiles."
            case .swimRecovery: "Natación suave, sin impacto."
            case .swimFitness: "Intervalos de natación: sin impacto, poca transferencia a la carrera."
            case .bikeRecovery: "Pedaleo suave."
            case .bikeIntervals: "4 × 4 min en bici."
            case .bikeShortHard: "Sprints de 30 segundos en bici cuando falta tiempo."
            case .bikeTopUp: "Cuando jugaste menos de 45 minutos en el último partido."
            case .mobility: "Rango de movimiento y sensación de soltura."
            }
        },
        workout: spanishWorkout,
        exercise: spanishExercise,
        workoutClass: { cls in
            switch cls {
            case .recovery: "Recuperación"
            case .easy: "Suave"
            case .lowLeg: "Cuida las piernas"
            case .hardMetabolic: "Duro: resistencia"
            case .hardNeuromuscular: "Duro: piernas y velocidad"
            case .topUp: "Complemento moderado"
            }
        },
        equipment: { item in
            switch item {
            case .gym: "Un gimnasio"
            case .bike: "Una bici o rodillo"
            case .pool: "Una piscina"
            case .partnerOrAnchor: "Un compañero, o algo bajo lo que enganchar los talones"
            case .hillOrSled: "Una cuesta (5–10 %), o un trineo o banda elástica"
            case .bench: "Un banco, sofá o compañero"
            case .group: "Un grupo para jugar"
            }
        },
        evidence: { level in
            switch level {
            case .a: "Pruebas: sólidas (ensayos controlados o metaanálisis)."
            case .b: "Pruebas: moderadas (estudios comparativos u observacionales)."
            case .c: "Pruebas: limitadas (revisiones o práctica de expertos)."
            case .d: "Pruebas: elección propia de la app (deducido)."
            }
        },
        population: { population in
            switch population {
            case .pro: "Estudio con jugadores profesionales."
            case .semiPro: "Estudio con jugadores semiprofesionales."
            case .youth: "Estudio con jugadores jóvenes."
            case .nonFootball: "Estudio fuera del fútbol."
            }
        },
        restKind: { kind in
            switch kind {
            case .passive: "de pie"
            case .walk: "caminando"
            case .walkBack: "vuelta caminando"
            case .easyJog: "trote suave"
            case .easySpin: "pedaleo suave"
            }
        },
        source: { "Fuente: \($0)" },
        duration: { "\($0) min" },
        perWeek: { "Hasta \($0)× por semana" },
        onWeekday: { ["el domingo", "el lunes", "el martes", "el miércoles", "el jueves", "el viernes", "el sábado"][(($0 - 1) % 7 + 7) % 7] },
        inDays: { "en \(dias($0))" },
        nextPossible: { "Próxima opción: \($0)." },
        notSoon: "No en las próximas dos semanas.",

        unitMinutes: "min",
        perSide: "por lado",
        perLeg: "por pierna",
        rest: { "Pausa \($0)" },
        betweenSets: { "Entre series: \($0)" },
        percentMaxHR: { "\($0) % de la FC máx." },
        belowPercentMaxHR: { "por debajo del \($0) % de la FC máx." },
        bpm: { "\($0) ppm" },
        percentVIFT: { "\($0) % de la VIFT" },
        metersIn: { "\($0) m en \($1) s" },
        shuttleNote: "(ida y vuelta de 40 m, giros incluidos)",
        effort: { "esfuerzo \($0)/10" },
        repsInReserve: { "\($0) repeticiones en reserva" },
        percentEffort: { "a un \($0) % de esfuerzo aprox." },
        maxIntent: "intención máxima",
        talkTest: "aún puedes hablar con frases completas",
        lowering: { "baja en \($0) s" },
        hold: { "aguanta \($0) s" },
        cadence: { "\($0) rpm" },
        fastNotSprint: "rápido pero suelto, no un sprint",
        contactsTotal: { "Unos \($0) apoyos en total." },

        noVIFT: "Aún no tienes resultado del 30-15 IFT: guíate por el esfuerzo. Tras el test, la app calcula tus distancias.",
        viftBasis: { "Distancias según tu VIFT de \($0) (30-15 IFT)." },
        viftOld: { "Tu 30-15 IFT del \($0) tiene más de 12 semanas: repite el test." },
        maxHREstimated: { "Zonas de pulso según una FC máx. de \($0) ppm estimada por tu edad; puede desviarse unos 10 ppm." },
        maxHRMeasured: { "Zonas de pulso según tu FC máx. de \($0) ppm." },
        maxHRFallback: { "Zonas de pulso según una FC máx. supuesta de \($0) ppm: sin tu año de nacimiento son solo una guía aproximada." },
        bikeHeartRate: "En bici la FC máx. suele ser más baja que corriendo: si no llegas a la zona, guíate por un esfuerzo de 8.",
        fitnessTestLink: "Test de forma 30-15 IFT",

        level: { "Nivel \($0) de \($1)" },
        levelStart: "Primera vez: empieza en el nivel 1.",
        levelAdvance: "Tus dos últimas sesiones fueron bien: un nivel más.",
        levelRepeat: "Repite este nivel hasta que dos sesiones seguidas salgan bien.",
        levelRestart: "Dos semanas o más desde la última vez: un nivel menos.",
        levelRestartFirst: "Dos semanas o más desde la última vez: vuelta al nivel 1.",
        levelTop: "Nivel máximo: mantén la dosis; el ritmo o la carga pueden subir.",
        deloadWeek: "Semana más ligera (una de cada cuatro): un tercio menos de volumen, misma intensidad.",
        maintenance: "Mantenimiento: 2 × 5 una vez por semana mantiene la fuerza.",
        speedLite: "Dos días antes de un partido, solo una versión corta: unas pocas aceleraciones en llano con recuperación completa. Este momento es una elección de la app, no probada en estudios (deducido).",
        flyingLite: "Dos días antes de un partido, solo una versión corta: 2 o 3 sprints lanzados, 20 m de aproximación y luego 10 a 20 m a tope, con descanso completo. Algunos clubes de élite incluyen un sprint corto a máxima velocidad tan cerca de un partido; la app lo ofrece como opción junto a las aceleraciones, no como protección. Este momento es una elección de la app, no probada en estudios (estimado).",

        timingAfterTeam: "Después del entrenamiento del equipo.",
        timingAfterTeamOrApart: "Después del entrenamiento del equipo, o con al menos 3 horas de margen (mejor 6 horas).",
        timingAfterTeamWithoutSprints: "Después del entrenamiento del equipo, y solo si no tuvo sprints.",
        noteConsiderBike: "Fuerza de piernas en las últimas 24 horas: la versión en bici cuida las piernas. Para la condición física del fútbol es mejor correr; la bici es el sustituto.",
        noteFirstSessions: "Ejercicio nuevo: las dos primeras sesiones se quedan en el nivel 1.",
        noteKeepUpWeek: "Tu plan no tiene esta semana intervalos ni sprints porque quieres estar al nivel de tu competición. Aun así puedes hacer esta sesión.",
        minutesToday: { "Hoy \($0) min." },

        blockPainStop: "Registro de dolor: hoy solo recuperación suave. Si continúa, consulta a un profesional.",
        blockSore: { "\($0): marcado como dolorido y esta sesión carga esa zona, así que ahora no." },
        blockMatchDay: "Día de partido: nada extra.",
        blockMatchTomorrow: "Partido mañana: solo hasta 15 minutos de movilidad.",
        blockCongested: "Dos partidos en 4 días: entre ellos, solo trabajo suave que cuide las piernas.",
        blockTeamAfterMatch: "Entrenamiento del equipo dos días después del partido: hoy solo movilidad, equilibrio del tobillo o espalda y tronco.",
        blockDayAfterMatch: "Día después del partido: solo recuperación.",
        blockBeforeMatch: { "Necesita \(dias($0)) antes del partido." },
        blockAfterMatch: { "Necesita \(dias($0)) después del partido." },
        blockNotReadyAfterMatch: "Tres días después de un partido, lo duro solo con disposición normal y piernas sin agujetas.",
        blockSpeedLite: "Dos días antes de un partido, una sesión corta de velocidad solo con disposición verde y 3 días desde el último partido.",
        blockNotShortAppearance: "Solo después de un partido en el que jugaste menos de 45 minutos.",
        blockTeamDay: "No en un día con entrenamiento del equipo: ya lo cubre la sesión del equipo.",
        blockTeamCarries: { "Con \($0) \($0 == 1 ? "entrenamiento" : "entrenamientos") de equipo por semana, el equipo ya pone la carrera dura." },
        blockJumpsAfterStrength: { "Ya hiciste fuerza de piernas esta semana: con \($0) \($0 == 1 ? "entrenamiento" : "entrenamientos") de equipo por semana, no toca añadir saltos." },
        blockReadinessRed: "Varias señales de disposición están alteradas: hoy solo recuperación.",
        blockReadinessOrange: "Una señal de disposición está alterada: hoy nada duro.",
        blockShortNight: "Noche corta: hoy nada duro.",
        blockSoreLegs: "Agujetas en el check-in de hoy: hoy nada duro.",
        blockRestRecovery: "Toca día de descanso: solo recuperación.",
        blockRestLight: "La carga reciente aún se nota: nada duro hoy ni mañana.",
        blockHardStreak: { "\($0) \($0 == 1 ? "día duro" : "días duros") seguidos: ni uno más." },
        blockLoadHigh: "Esta semana va muy por encima de tu carga habitual: ninguna sesión dura extra.",
        blockOneHardPerDay: "Tres días antes del partido basta con un extra duro al día.",
        blockWeeklyLimit: { "Ya \($0) \($0 == 1 ? "vez" : "veces") esta semana: por ahora es suficiente." },
        blockPreparationOnly: "Solo en un plan de preparación: estas carreras a tope son duras para la parte posterior del muslo.",
        blockWeeklyLimitElevenPlus: { "Ya \($0) \($0 == 1 ? "vez" : "veces") esta semana, contando el Nordic del FIFA 11+: por ahora es suficiente." },
        blockNewExercise: "Ejercicio nuevo: las dos primeras sesiones necesitan 4 días antes de un partido.",
        blockAlreadyDone: "Ya hecho hoy.",
        blockPlanComeback: "Tu plan no tiene esta semana intervalos ni sprints: vuelves poco a poco.",
        blockPlanRestWeek: "Tu plan marca descanso esta semana: nada exigente.",

        done: "Hecho",
        howDidItGo: "¿Qué tal fue?",
        minutesLabel: "Minutos",
        effortLabel: "Esfuerzo (0–10)",
        targetEffort: { "Esfuerzo objetivo \($0)" },
        save: "Guardar",
        logged: "Guardado como extra: cuenta en tu carga y tu fatiga."
    )
}

private let spanishWorkout: @Sendable (WorkoutID) -> WorkoutText = { id in
    switch id {
    case .easyRun: WorkoutText(
        "Carrera suave", "Base aeróbica con poco coste.",
        "Cómodo: puedes hablar con frases completas todo el rato. Si no, baja el ritmo.",
        "Correr suave suma volumen aeróbico con poca fatiga. Para la mejor forma, un estudio vio mejores los intervalos 4 × 4 que correr al 70 % de la FC máx., así que esta es para la base y el volumen.")
    case .recoveryJog: WorkoutText(
        "Trote de recuperación", "Moverse suave tras un partido o un día duro.",
        "Muy suave, más lento de lo natural, sobre superficie blanda y llana.",
        "Para quien prefiere moverse a descansar. Los estudios no muestran que moverse suave te deje más fresco al día siguiente que descansar.")
    case .fourByFour: WorkoutText(
        "Intervalos 4 × 4 min", "VO2máx y capacidad de carrera en el partido.",
        "El pulso sube los primeros 1–2 minutos de cada bloque; los 2 últimos van al 90–95 % de la FC máx. Acabas cada bloque casi vacío.",
        "En juveniles de élite, 4 × 4 min al 90–95 % de la FC máx. dos veces por semana subieron el VO2máx unos 6 ml/kg/min y la distancia en el partido un 20 %. En hombres moderadamente entrenados superaron a correr más suave.")
    case .fifteenFifteen: WorkoutText(
        "Carreras 15/15", "Potencia aeróbica y carrera intermitente como en el partido.",
        "Duro pero controlado: rápido y suelto, no un sprint. Esfuerzo 8–9 al final de una serie. El pulso va con retraso, guíate por los conos.",
        "En temporada, carreras de 15 s con 15 s de pausa dos veces por semana subieron la velocidad aeróbica un 8 % y mejoraron el sprint de 40 m. Las distancias según tu 30-15 IFT igualan el esfuerzo entre jugadores.")
    case .thirtyThirty: WorkoutText(
        "Idas y vueltas 30/30", "Potencia aeróbica con giros, más cerca del fútbol.",
        "Constante y duro, esfuerzo de 8. Frena y gira con control: los giros cargan la ingle y la parte posterior del muslo.",
        "Las carreras de 30 s no se aguantan a la VIFT completa, por eso van a un 90–93 % de ella. Estas cifras vienen de recomendaciones de expertos, con poca certeza.")
    case .maxSpeed: WorkoutText(
        "Sprints a velocidad máxima", "Velocidad máxima y carrera rápida para la parte posterior del muslo.",
        "Rápido pero suelto: cara y hombros relajados, recuperación completa entre carreras. Para si una carrera sale más lenta o notas tensión detrás del muslo.",
        "El entrenamiento de sprint mejora los tiempos, y en un estudio el sprint alargó las fibras de la parte posterior del muslo más que el curl nórdico. La dosis es una elección de la app (deducido).")
    case .acceleration: WorkoutText(
        "Aceleración: sprints en cuesta", "Los primeros 5–20 metros.",
        "Corto y explosivo, cada repetición a tope, recuperación completa entre ellas. En cuesta o contra una resistencia ligera que te frene solo un poco.",
        "En futbolistas, el sprint en llano solo no mejoró los primeros 20 m; los sprints con resistencia, la fuerza y los saltos sí. El número de sprints es una elección de la app (deducido).")
    case .repeatedSprints: WorkoutText(
        "Sprints repetidos", "Volver a esprintar tras pausas cortas.",
        "Cada repetición a tope, esfuerzo 9 al final de una serie. Corta la serie si bajas mucho.",
        "Los programas de sprints cortos con pausas cortas mejoraron la capacidad de repetir sprints y la carrera intermitente. Otras semanas, combina sprints sueltos e intervalos.")
    case .sprintEndurance: WorkoutText(
        "Carreras a tope de 20 s", "Resistencia al sprint: carreras a tope repetidas con pausas largas.",
        "A tope, esfuerzo 10, con 2 minutos de pausa. Solo sin molestias en la parte posterior del muslo. Para la sesión si una carrera sale más lenta o la parte posterior del muslo se tensa.",
        "En un estudio pequeño con 13 jóvenes profesionales, de 6 a 8 carreras a tope de 20 s con 2 minutos de pausa mejoraron los sprints repetidos y la carrera intermitente más que las mismas carreras con 40 s de pausa. Un segundo estudio pequeño, con carreras de 30 s en jugadores universitarios, también mejoró ambas cosas. Es duro para los isquiotibiales, por eso solo en la preparación. En los estudios hacían dos o tres sesiones por semana; una vez por semana es una elección de la app (estimado).")
    case .sprintIntervals: WorkoutText(
        "Intervalos de 30 s en cuesta", "Sesión aeróbica y anaeróbica dura en poco tiempo.",
        "Casi a tope, esfuerzo 9–10, con una caminata larga entre bloques. Exigente para la parte posterior del muslo: la versión en bici es más suave.",
        "Los esfuerzos repetidos de 30 s a tope subieron el VO2máx más o menos como un entrenamiento moderado más largo, en menos tiempo. Repeticiones y pausas son valores habituales (deducido).")
    case .smallSidedGame: WorkoutText(
        "Partido reducido", "Potencia aeróbica con balón, y diversión.",
        "Bloques de 4 minutos a ritmo alto, esfuerzo 7–8. Campo pequeño para que todos se muevan.",
        "Los partidos reducidos al 90–95 % de la FC máx. mejoraron la forma y la carrera en el partido tanto como los intervalos corriendo.")
    case .heavyLegs: WorkoutText(
        "Fuerza pesada de piernas", "Fuerza máxima de piernas para esprintar y saltar.",
        "Pesado pero limpio: acaba cada serie con 1–2 buenas repeticiones en reserva. Sube lo más rápido posible, baja con control. Las dos primeras semanas deja 3 repeticiones en reserva.",
        "Medias sentadillas pesadas dos veces por semana durante 8 semanas subieron la fuerza máxima un 52 % y mejoraron el sprint de 10 m y el salto. Añade 2,5–5 kg cuando todas las series salgan con 2 repeticiones en reserva.")
    case .minimalLegs: WorkoutText(
        "Fuerza de piernas corta (20 min)", "Mantener la fuerza en temporada con poca fatiga.",
        "La misma carga pesada que antes, solo menos series. Deja 2 repeticiones en reserva.",
        "Una sesión por semana mantuvo fuerza, sprint y salto durante 12 semanas; una cada dos semanas no. Una serie por ejercicio puede bastar si la carga sigue siendo pesada.")
    case .plyometrics: WorkoutText(
        "Saltos y multisaltos", "Salto, sprints cortos y explosividad.",
        "Cada salto con intención máxima, aterrizajes silenciosos. Para cuando los saltos bajen a simple vista. Sobre hierba o césped artificial, y descansado.",
        "En futbolistas adultos, la pliometría mejoró el salto y el sprint de 20 m (estudios de baja calidad). Unos 80 saltos por sesión, una o dos veces por semana, funcionaron en estudios de fútbol.")
    case .nordic: WorkoutText(
        "Curl nórdico", "Fuerza de la parte posterior del muslo.",
        "De rodillas, con los tobillos sujetos, cadera algo flexionada y firme. Baja lo más despacio posible, frena con las manos y empújate de vuelta. Las agujetas los días siguientes son normales al principio.",
        "Puede reducir el riesgo de lesiones en la parte posterior del muslo: en un ensayo con aficionados, los equipos que lo hacían tuvieron menos, aunque en conjunto las pruebas son mixtas. Poco volumen desarrolla fuerza casi tanto como mucho.")
    case .copenhagen: WorkoutText(
        "Aductores Copenhagen", "Fuerza en la cara interna del muslo (ingle).",
        "Baja despacio, unos 3 segundos. Para antes de que duela. Pasa al siguiente nivel cuando controles 2 × 10 por lado.",
        "Menos problemas de ingle en un ensayo con semiprofesionales: los jugadores de equipos que lo hacían los comunicaron con menos frecuencia (13,5 % frente a 21,3 %). No es una garantía para ti.")
    case .singleLeg: WorkoutText(
        "Fuerza a una pierna", "Fuerza y equilibrio a una pierna; una alternativa a la sentadilla.",
        "Acaba cada serie 1–2 repeticiones antes del fallo. Rodilla sobre los dedos del pie.",
        "Las sentadillas búlgaras dieron las mismas mejoras de fuerza, sprint y cambio de dirección que la sentadilla con barra.")
    case .homeLegs: WorkoutText(
        "Fuerza de piernas en casa", "Una sesión de piernas sin material.",
        "Acaba cada serie 1–3 repeticiones antes del fallo, bajando despacio. Más difícil: más repeticiones, más lento, luego una mochila.",
        "En estudios sobre lesiones, los programas de fuerza mostraron los mayores efectos de todos los tipos de ejercicio, y el FIFA 11+, hecho de ejercicios parecidos, fue de la mano de menos lesiones en fútbol recreativo. Este circuito exacto no está probado.")
    case .upperBody: WorkoutText(
        "Tren superior y tronco", "Fuerza general, proteger el balón y duelos.",
        "Deja 1–3 repeticiones en reserva. Apenas cuesta a las piernas.",
        "Los adultos deberían fortalecer sus músculos al menos dos veces por semana (OMS). No hay pruebas de que el tren superior por sí solo mejore el rendimiento en el fútbol.")
    case .coreCircuit: WorkoutText(
        "Circuito de core para fútbol", "Control del tronco y la cadera.",
        "Buena técnica antes que aguantes largos, esfuerzo 4–5. Quita cualquier ejercicio que no te siente bien.",
        "Siendo honestos: en las revisiones, el core solo da pequeñas mejoras de rendimiento, y los estudios de fútbol son de baja calidad. Es un complemento barato y de poco riesgo; las planchas forman parte del FIFA 11+.")
    case .loadedTrunk: WorkoutText(
        "Tronco con carga", "Fuerza del tronco bajo carga.",
        "Lo bastante pesado para trabajar, nunca a costa de la técnica; esfuerzo 6–7.",
        "El fútbol pide al tronco fuerza bajo carga, que el core ligero no entrena. En jugadores jóvenes de élite, el entrenamiento de fuerza del core mejoró un poco la fuerza del tronco y los sprints cortos (sin grupo de comparación).")
    case .easySwim: WorkoutText(
        "Natación suave", "Moverse suave sin impacto.",
        "Respiración relajada, esfuerzo 2–3, cualquier estilo.",
        "Se ofrece por comodidad y bajo impacto. Ningún estudio ha probado la natación como recuperación para el fútbol.")
    case .easySpin: WorkoutText(
        "Bici suave", "Moverse suave sin impacto.",
        "Poca resistencia, pedaleo ágil, esfuerzo 2–3.",
        "La bici, a diferencia de correr, no redujo las mejoras de fuerza al combinarse con entrenamiento de fuerza. No está demostrado que moverse suave te deje más fresco.")
    case .bikeFourByFour: WorkoutText(
        "Bici 4 × 4 min", "VO2máx sin el impacto de correr.",
        "Los 2 últimos minutos de cada bloque al 90–95 % de la FC máx., o la mayor potencia que aguantes 4 minutos.",
        "El estímulo 4 × 4 sube el VO2máx, y la bici interfiere menos con la fuerza que correr. La forma de la bici solo se transfiere en parte a la carrera.")
    case .bikeSprints: WorkoutText(
        "Sprints en bici", "Una sesión dura en poco tiempo.",
        "30 s a tope, luego 4 minutos de pedaleo muy suave. Si eres nuevo, empieza con 3 sprints.",
        "Los esfuerzos repetidos de 30 s a tope subieron el VO2máx más o menos como un entrenamiento moderado más largo, en menos tiempo.")
    case .topUp: WorkoutText(
        "Complemento tras pocos minutos", "Recuperar parte de la carga de partido que te faltó.",
        "Minutos duros a esfuerzo 7 con minutos suaves entre ellos: moderadamente duro en total, no agotador.",
        "Los equipos profesionales dan a los suplentes una sesión extra el día después del partido. El protocolo es una elección de la app (deducido).")
    case .swimIntervals: WorkoutText(
        "Intervalos de natación", "Forma general sin impacto.",
        "50 m duros a esfuerzo 7–8, luego 30 s de pausa.",
        "En un ensayo, los intervalos de natación mejoraron la forma nadando, pero no corriendo. Mantienen la forma general, pero no sustituyen a los intervalos de carrera.")
    case .mobility: WorkoutText(
        "Movilidad", "Rango de movimiento y sensación de soltura.",
        "Suave y agradable, esfuerzo 1–2. El día antes de un partido: corto y dinámico, sin aguantes largos.",
        "Por comodidad y rutina. Los estiramientos no redujeron las lesiones en los ensayos, así que la app no lo afirma.")
    case .ankleBalance: WorkoutText(
        "Equilibrio del tobillo", "Equilibrio y control del tobillo.",
        "Ponte recto sobre una pierna con la rodilla algo flexionada. Pasa a la versión más difícil cuando estés estable.",
        "En un ensayo con jugadores que ya se habían torcido un tobillo, quienes hicieron un programa de equilibrio de 8 semanas en casa se lo volvieron a torcer con menos frecuencia (22 % frente a 33 %). No es una garantía para ti.")
    case .calfStrength: WorkoutText(
        "Fuerza de gemelos y Aquiles", "Fuerza en los gemelos y el tendón de Aquiles.",
        "Despacio y en todo el recorrido. Añade una mochila cuando 3 × 15 resulte fácil.",
        "Los ejercicios y las dosis vienen de programas publicados de carga de gemelos. Para jugadores sin molestias son fuerza general; ningún ensayo los ha probado para tener menos lesiones.")
    case .kneeStrength: WorkoutText(
        "Fuerza alrededor de la rodilla", "Fuerza de piernas alrededor de la rodilla.",
        "Despacio, 3 s para bajar y 3 s para subir, rodilla sobre los dedos. Añade una mochila cuando 3 × 10 resulte fácil.",
        "Fuerza general de piernas para futbolistas. El FIFA 11+, con ejercicios parecidos, fue de la mano de menos lesiones en fútbol recreativo; esta versión casera no está probada.")
    case .backTrunk: WorkoutText(
        "Espalda y tronco", "Fuerza y movilidad del tronco y la cadera.",
        "Lento y controlado, esfuerzo 2–4. Sube aguantes y repeticiones un 20 % cada 2 semanas.",
        "Las revisiones sobre ejercicio para la espalda no encontraron ningún tipo claramente mejor que otro, así que esta rutina es corta y sencilla.")
    case .homeRoutine: WorkoutText(
        "Fuerza en casa",
        "Fuerza y equilibrio en general para las zonas que elijas.",
        "Termina cada serie con 2–3 repeticiones de reserva, esfuerzo 3–5.",
        "Estudios en adultos sanos muestran que la banda y el entrenamiento en casa aumentan la fuerza. Esta mezcla concreta no se ha probado.")
    case .ownRun: WorkoutText(
        "Carrera propia", "Una carrera que configuras tú.",
        "Tal como la planeaste.",
        "Es tu elección: cuenta como cualquier carrera y nunca se bloquea.")
    }
}

private let spanishExercise: @Sendable (Exercise) -> String = { exercise in
    switch exercise {
    case .easyJogOrBike: "Trote o bici suave"
    case .dynamicDrills: "Ejercicios dinámicos: skipping, zancadas con giro, balanceos de pierna, rodillas arriba"
    case .progressiveRuns: "Progresivos a un 60, 75 y 90 % de esfuerzo aprox."
    case .buildUps: "Carreras de aproximación"
    case .warmUpSets: "Series de calentamiento con menos peso"
    case .submaxJumps: "Saltos de prueba suaves"
    case .armShoulderWarmUp: "Calentamiento de brazos y hombros"
    case .easyCoolDown: "Trote, caminata o bici suaves"
    case .walk: "Caminar"
    case .easySpin: "Pedaleo suave"
    case .easySwim: "Natación suave, estilos variados"
    case .waterWalking: "Caminar en el agua o movilidad"
    case .easyRun: "Carrera continua suave"
    case .recoveryJog: "Trote muy suave"
    case .hardRun: "Carrera dura (en cuesta o en llano)"
    case .run15: "Series de carreras de 15 s con 15 s de pausa"
    case .shuttle30: "Series de idas y vueltas de 30 s (40 m) con 30 s de pausa"
    case .flyingSprint: "Sprint: 20 m de aproximación, luego a tope"
    case .hillSprint: "Sprint en cuesta o con resistencia"
    case .freeSprint: "Sprint desde salidas variadas (de pie, de lado, desde trote)"
    case .flatAcceleration: "Aceleración en llano"
    case .repeatedSprint: "Sprint a tope, salida cada 20–25 s"
    case .uphillRun: "Carrera en cuesta casi a tope"
    case .allOutRun: "Carrera a tope, 20 s"
    case .smallSidedGame: "Partido reducido, de 3 contra 3 a 5 contra 5"
    case .strides: "Progresivos cortos"
    case .squat: "Media sentadilla o sentadilla trasera, o peso muerto con barra hexagonal"
    case .splitSquatRearFoot: "Sentadilla búlgara (pie trasero elevado)"
    case .nordic: "Curl nórdico"
    case .standingCalfRaise: "Elevación de talones de pie"
    case .splitSquat: "Sentadilla en zancada"
    case .countermovementJump: "Salto con contramovimiento"
    case .broadJump: "Salto horizontal sin carrera"
    case .lateralBound: "Salto lateral"
    case .pogoHops: "Rebotes de tobillo"
    case .singleLegHop: "Salto hacia delante a una pierna"
    case .sideLyingAdduction: "Aducción de cadera tumbado de lado (sube la pierna de abajo)"
    case .copenhagenShort: "Plancha lateral Copenhagen, rodilla en el banco"
    case .copenhagenLong: "Plancha lateral Copenhagen, tobillo en el banco"
    case .singleLegDeadlift: "Peso muerto rumano a una pierna"
    case .stepUp: "Subida al cajón"
    case .singleLegCalfRaise: "Elevación de talón a una pierna"
    case .singleLegBridge: "Puente de glúteo a una pierna"
    case .squatJump: "Salto desde sentadilla"
    case .benchPress: "Press de banca o flexiones"
    case .row: "Remo (mancuerna, polea o invertido)"
    case .chinUp: "Dominadas o jalón al pecho"
    case .overheadPress: "Press por encima de la cabeza"
    case .coreCircuit: "Circuito de core para fútbol"
    case .frontPlank: "Plancha frontal"
    case .sidePlank: "Plancha lateral"
    case .birdDog: "Bird-dog (a cuatro patas, brazo y pierna opuestos)"
    case .deadBug: "Dead bug (boca arriba, brazo y pierna opuestos)"
    case .singleLegBalance: "Equilibrio a una pierna"
    case .pallofPress: "Press Pallof"
    case .suitcaseCarry: "Paseo con peso en una mano (pesado)"
    case .rollout: "Rueda abdominal o fitball"
    case .rotationalThrow: "Lanzamiento con rotación (polea o balón medicinal)"
    case .hardSwim: "Natación intensa"
    case .hardBike: "Esfuerzo intenso en bici"
    case .bikeSprint: "Sprint a tope en bici"
    case .hardMinute: "Minuto intenso (bici o carrera)"
    case .hipStretches: "Estiramientos de flexores de cadera y aductores"
    case .thoracicRotation: "Rotaciones de la parte alta de la espalda"
    case .ankleMobility: "Movilidad de tobillos"
    case .gluteBridge: "Puente de glúteo"
    case .legSwings: "Balanceos de pierna"
    case .oneLegStance: "Apoyo a una pierna, rodilla algo flexionada"
    case .oneLegStanceEyesClosed: "Apoyo a una pierna con los ojos cerrados"
    case .oneLegStanceCushion: "Apoyo a una pierna sobre un cojín o tabla de equilibrio"
    case .calfRaise: "Elevación de talones con las dos piernas"
    case .smallHops: "Pequeños saltitos a una pierna en el sitio"
    case .stepCalfRaise: "Elevación de talón a una pierna en el borde de un escalón"
    case .slowLowering: "Subir con dos piernas, bajar despacio con una"
    case .seatedCalfRaise: "Elevación de talones sentado, mochila sobre las rodillas"
    case .reboundCalfRaise: "Elevaciones de talón con rebote rápido"
    case .wallSit: "Sentadilla en la pared, rodillas a unos 60°"
    case .stepDown: "Bajada controlada de un escalón bajo"
    case .catCamel: "Gato–camello"
    case .backSquat: "Sentadilla trasera"
    case .gobletSquat: "Sentadilla goblet (mancuerna al pecho)"
    case .legPress: "Prensa de piernas"
    case .isoSquatPins: "Sentadilla isométrica contra los topes"
    case .legExtension: "Extensión de cuádriceps (máquina)"
    case .boxJump: "Salto al cajón"
    case .trapBarJump: "Salto con barra hexagonal"
    case .trapBarDeadlift: "Peso muerto con barra hexagonal"
    case .romanianDeadlift: "Peso muerto rumano"
    case .hipThrust: "Hip thrust (espalda en un banco)"
    case .kettlebellSwing: "Swing con kettlebell"
    case .isoMidThighPull: "Tirón isométrico a media altura del muslo"
    case .reverseLunge: "Zancada hacia atrás"
    case .forwardLunge: "Zancada hacia delante"
    case .splitSquatHold: "Mantener la zancada"
    case .splitSquatJump: "Saltos en zancada"
    case .lyingLegCurl: "Curl femoral tumbado (máquina)"
    case .copenhagenHold: "Copenhagen mantenido"
    case .calfRaiseHold: "Mantener de puntillas"
    case .hollowHold: "Hollow hold (posición de barca)"
    case .pallofHold: "Pallof mantenido"
    case .cableWoodchop: "Leñador en polea"
    case .medBallSlam: "Slam con balón medicinal"
    case .barbellBenchPress: "Press de banca (barra)"
    case .dumbbellBenchPress: "Press de banca con mancuernas"
    case .inclineDumbbellPress: "Press inclinado con mancuernas"
    case .pushUp: "Flexión"
    case .plyoPushUp: "Flexión pliométrica"
    case .medBallChestPass: "Pase de pecho con balón medicinal"
    case .pushUpHold: "Mantener la flexión"
    case .chestFly: "Aperturas (mancuernas o polea)"
    case .dips: "Fondos en paralelas"
    case .pullUp: "Dominada (prono o supino)"
    case .latPulldown: "Jalón al pecho"
    case .chinUpHold: "Mantener la dominada"
    case .barbellRow: "Remo con barra inclinado"
    case .dumbbellRow: "Remo con mancuerna a una mano"
    case .seatedCableRow: "Remo sentado en polea"
    case .invertedRow: "Remo invertido (bajo una barra)"
    case .dumbbellShoulderPress: "Press de hombros con mancuernas"
    case .pushPress: "Push press (empuje con las piernas)"
    case .lateralRaise: "Elevaciones laterales"
    case .facePull: "Face pull (cuerda a la cara)"
    case .bandPullApart: "Separación de banda elástica"
    case .underhandChinUp: "Dominada con agarre supino"
    case .closeGripPushUp: "Flexión con agarre cerrado"
    case .bicepsCurl: "Curl de bíceps con mancuernas"
    case .hammerCurl: "Curl martillo"
    case .tricepsPushdown: "Extensión de tríceps en polea o banda"
    case .overheadTricepsExtension: "Extensión de tríceps sobre la cabeza"
    case .ankleEversionPress: "Presión del pie hacia fuera sin moverlo"
    case .ankleEversionBand: "Giro del pie hacia fuera con banda"
    case .adductorSqueeze: "Apretar las rodillas tumbado boca arriba"
    case .bandAdduction: "Llevar la pierna hacia dentro de pie con banda"
    case .sideLyingAbduction: "Elevación de la pierna de arriba de lado"
    case .bandSideWalk: "Pasos laterales con minibanda"
    case .bridgeWalkout: "Puente caminando con los talones"
    case .slidingLegCurl: "Curl de piernas deslizando sobre una toalla"
    case .bandLegCurl: "Curl de pierna boca abajo con minibanda"
    }
}
