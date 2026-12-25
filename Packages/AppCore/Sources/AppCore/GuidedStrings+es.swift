import Foundation

extension GuidedStrings {
    static let es = GuidedStrings(
        startOnWatch: "Iniciar en el reloj",
        startAgainOnWatch: "Iniciar de nuevo en el reloj",
        sentToWatch: "Enviado a tu reloj. Abre Football Buddy allí y toca Empezar.",
        watchAppMissing: "Football Buddy no está en tu Apple Watch.",
        openingOnWatch: "Abriendo Football Buddy en tu reloj…",
        openedOnWatch: "Football Buddy está abierto en tu reloj. Revisa allí el plan y toca Empezar.",
        watchNotPaired: "No hay ningún Apple Watch enlazado con este iPhone.",
        watchNotReached: "Tu reloj no abrió la app. Actívalo y tenlo cerca del iPhone: el entrenamiento te espera en Football Buddy, en «Entrenamientos guiados».",
        doneAfterWatch: "El reloj guarda el entrenamiento cuando lo terminas en él. Toca «Hecho» solo si lo hiciste sin el reloj.",

        title: "Entrenamientos guiados",
        newFromPhone: "Nuevo desde el iPhone",
        waitingForPlan: "Recibiendo el entrenamiento del iPhone…",
        plansOnWatch: "Entrenamientos en el reloj",
        updateWatchApp: "Actualiza Football Buddy en este reloj para abrir el plan del iPhone.",
        emptyList: "Elige un entrenamiento en el iPhone y toca «Iniciar en el reloj». Los cinco últimos se quedan aquí, también sin el teléfono.",
        aboutMinutes: { "unos \($0) min" },
        start: "Empezar",
        getReady: "Prepárate",

        setOf: { "Serie \($0) de \($1)" },
        repOf: { "Repetición \($0) de \($1)" },
        roundOf: { "Ronda \($0) de \($1)" },
        sideOf: { "Lado \($0) de \($1)" },
        rest: "Descanso",
        next: { "Después: \($0)" },
        lastBlock: "El último",
        shortExercise: spanishShortExercise,
        repsLabel: "repeticiones",
        tapDone: "Toca Hecho cuando termines.",
        goWhenReady: "Sal cuando quieras.",
        done: "Hecho",
        skip: "Saltar",
        pause: "Pausa",
        resume: "Seguir",
        end: "Terminar",
        endQuestion: "¿Terminar el entrenamiento?",
        endAndSave: "Terminar y guardar",
        discard: "Descartar",
        paused: "En pausa",
        heartBelow: "Por debajo del objetivo",
        heartInRange: "En el objetivo",
        heartAbove: "Por encima del objetivo",
        heartRising: "El pulso aún sube",
        target: { "Objetivo \($0)" },
        lastRep: { "Última repetición: \($0) m" },

        paceSection: "Ritmo",
        paceNone: "Sin objetivo",
        paceHint: "Para las carreras de la parte principal. Fuera de ritmo, la pantalla lo muestra y la muñeca avisa más o menos una vez por minuto. Más lejos = más largo y fuerte.",
        paceTaps: "Toques de ritmo",
        paceStyleTaps: "En la muñeca: zumbido = frena · doble toque = acelera",
        paceStyleOff: "Solo en pantalla",
        restByHeartRate: "Siguiente repetición según el pulso",
        restRule: { "Siguiente repetición con \($0) o menos, dentro de los límites del descanso. Los sprints nunca descansan menos de lo previsto." },

        restUntil: { "Descanso hasta \($0)" },
        restAtLeast: { "Al menos \($0)" },
        restAtMost: { "Como mucho \($0)" },
        restReady: "Pulso abajo: prepárate",
        restNoHeartRate: "Sin pulso: descanso por tiempo",
        heartRecovering: "Bajando",

        saved: "Entrenamiento guardado",
        batterySaved: "Batería baja: entrenamiento guardado",
        effortValue: { "Esfuerzo \($0)/10" },
        blocksDone: { "Hecho: \($0) de \($1)" },
        countsInLoad: "En el iPhone cuenta en la carga y la fatiga como cualquier extra.",
        notInLoad: "Sin valorar el esfuerzo, aún no cuenta en la carga ni la fatiga. Valóralo en tu iPhone.",
        waitsForPhone: "Pasa al iPhone cuando esté cerca.",

        planDone: "Plan completado",
        freeRunHint: "Sigue el tiempo que quieras. Sigue contando.",
        summaryAverage: "prom.",
        summaryMaximum: "máx.",
        summaryFastestKm: "Km más rápido",
        summaryOnTarget: { "\($0)/\($1) en objetivo" },
        summaryFreePart: { "Carrera libre: \($0)" },

        combineTitle: "Combinar carreras",
        addPart: "Añadir parte",
        removePart: "Quitar la parte añadida",
        partsRule: "Un calentamiento, 3 min caminando entre partes, una vuelta a la calma.",
        speedFirst: "Los sprints a tope salen mejor en fresco, así que primero.",
        swapOrder: "Sprints primero",
        nothingToAdd: "Hoy no cabe nada más.",
        moveUp: "Subir",
        moveDown: "Bajar"
    )
}

private let spanishShortExercise: @Sendable (Exercise) -> String = { exercise in
    switch exercise {
    case .easyJogOrBike: "Trote o bici suave"
    case .dynamicDrills: "Técnica de carrera"
    case .progressiveRuns: "Progresivos"
    case .buildUps: "Aproximaciones"
    case .warmUpSets: "Series ligeras"
    case .submaxJumps: "Saltos de prueba"
    case .armShoulderWarmUp: "Calentar brazos"
    case .easyCoolDown: "Vuelta a la calma"
    case .walk: "Caminar"
    case .easySpin: "Pedaleo suave"
    case .easySwim: "Nado suave"
    case .waterWalking: "Caminar en el agua"
    case .easyRun: "Carrera suave"
    case .recoveryJog: "Trote muy suave"
    case .hardRun: "Carrera dura"
    case .run15: "Carrera"
    case .shuttle30: "Ida y vuelta"
    case .flyingSprint: "Sprint lanzado"
    case .hillSprint: "Sprint en cuesta"
    case .freeSprint: "Salidas variadas"
    case .flatAcceleration: "Aceleración"
    case .repeatedSprint: "Sprint"
    case .uphillRun: "Carrera en cuesta"
    case .allOutRun: "Carrera a tope"
    case .smallSidedGame: "Partido reducido"
    case .strides: "Progresivos cortos"
    case .squat: "Sentadilla"
    case .splitSquatRearFoot: "Sentadilla búlgara"
    case .nordic: "Curl nórdico"
    case .standingCalfRaise: "Talones de pie"
    case .splitSquat: "Sentadilla zancada"
    case .countermovementJump: "Salto vertical"
    case .broadJump: "Salto horizontal"
    case .lateralBound: "Salto lateral"
    case .pogoHops: "Rebotes de tobillo"
    case .singleLegHop: "Salto a una pierna"
    case .sideLyingAdduction: "Aducción de lado"
    case .copenhagenShort: "Copenhagen, rodilla"
    case .copenhagenLong: "Copenhagen, tobillo"
    case .singleLegDeadlift: "Peso muerto 1 pierna"
    case .stepUp: "Subida al cajón"
    case .singleLegCalfRaise: "Talón a una pierna"
    case .singleLegBridge: "Puente 1 pierna"
    case .squatJump: "Sentadilla con salto"
    case .benchPress: "Press o flexiones"
    case .row: "Remo"
    case .chinUp: "Dominadas"
    case .overheadPress: "Press militar"
    case .coreCircuit: "Circuito de core"
    case .frontPlank: "Plancha"
    case .sidePlank: "Plancha lateral"
    case .birdDog: "Bird-dog"
    case .deadBug: "Dead bug"
    case .singleLegBalance: "Equilibrio 1 pierna"
    case .pallofPress: "Press Pallof"
    case .suitcaseCarry: "Paseo con peso"
    case .rollout: "Rueda abdominal"
    case .rotationalThrow: "Lanzamiento con giro"
    case .hardSwim: "Nado intenso"
    case .hardBike: "Bici intensa"
    case .bikeSprint: "Sprint en bici"
    case .hardMinute: "Minuto intenso"
    case .hipStretches: "Estirar cadera"
    case .thoracicRotation: "Giros de espalda"
    case .ankleMobility: "Movilidad tobillos"
    case .gluteBridge: "Puente de glúteo"
    case .legSwings: "Balanceos de pierna"
    case .oneLegStance: "Apoyo a una pierna"
    case .oneLegStanceEyesClosed: "Apoyo, ojos cerrados"
    case .oneLegStanceCushion: "Apoyo sobre cojín"
    case .calfRaise: "Talones, dos piernas"
    case .smallHops: "Saltitos"
    case .stepCalfRaise: "Talón en escalón"
    case .slowLowering: "Bajada lenta"
    case .seatedCalfRaise: "Talones sentado"
    case .reboundCalfRaise: "Talones con rebote"
    case .wallSit: "Sentadilla en pared"
    case .stepDown: "Bajada de escalón"
    case .catCamel: "Gato–camello"
    case .backSquat: "Sentadilla barra"
    case .gobletSquat: "Sentadilla goblet"
    case .legPress: "Prensa"
    case .isoSquatPins: "Sentadilla isométr."
    case .legExtension: "Extensión cuádriceps"
    case .boxJump: "Salto al cajón"
    case .trapBarJump: "Salto barra hex."
    case .trapBarDeadlift: "Peso muerto hex."
    case .romanianDeadlift: "Peso muerto rumano"
    case .hipThrust: "Hip thrust"
    case .kettlebellSwing: "Swing kettlebell"
    case .isoMidThighPull: "Tirón isométrico"
    case .reverseLunge: "Zancada atrás"
    case .forwardLunge: "Zancada adelante"
    case .splitSquatHold: "Zancada mantenida"
    case .splitSquatJump: "Saltos en zancada"
    case .lyingLegCurl: "Curl femoral"
    case .copenhagenHold: "Copenhagen mantenido"
    case .calfRaiseHold: "De puntillas"
    case .hollowHold: "Hollow hold"
    case .pallofHold: "Pallof mantenido"
    case .cableWoodchop: "Leñador"
    case .medBallSlam: "Slam con balón"
    case .barbellBenchPress: "Press de banca"
    case .dumbbellBenchPress: "Press mancuernas"
    case .inclineDumbbellPress: "Press inclinado"
    case .pushUp: "Flexión"
    case .plyoPushUp: "Flexión pliométrica"
    case .medBallChestPass: "Pase de pecho"
    case .pushUpHold: "Flexión mantenida"
    case .chestFly: "Aperturas"
    case .dips: "Fondos"
    case .pullUp: "Dominada"
    case .latPulldown: "Jalón al pecho"
    case .chinUpHold: "Dominada mantenida"
    case .barbellRow: "Remo con barra"
    case .dumbbellRow: "Remo mancuerna"
    case .seatedCableRow: "Remo en polea"
    case .invertedRow: "Remo invertido"
    case .dumbbellShoulderPress: "Press de hombros"
    case .pushPress: "Push press"
    case .lateralRaise: "Elev. laterales"
    case .facePull: "Face pull"
    case .bandPullApart: "Separar la banda"
    case .underhandChinUp: "Dominadas supinas"
    case .closeGripPushUp: "Flexiones cerradas"
    case .bicepsCurl: "Curl de bíceps"
    case .hammerCurl: "Curl martillo"
    case .tricepsPushdown: "Extensión de tríceps"
    case .overheadTricepsExtension: "Tríceps sobre cabeza"
    case .ankleEversionPress: "Presión del pie"
    case .ankleEversionBand: "Pie con banda"
    case .adductorSqueeze: "Apretar rodillas"
    case .bandAdduction: "Aducción con banda"
    case .sideLyingAbduction: "Elevación de lado"
    case .bandSideWalk: "Pasos laterales"
    case .bridgeWalkout: "Pasos en puente"
    case .slidingLegCurl: "Curl deslizante"
    case .bandLegCurl: "Curl con banda"
    }
}
