import Foundation

extension MobilityStrings {
    static let es = MobilityStrings(
        sectionTitle: "Movilidad y yoga",
        sectionFooter: "Rutinas que eliges tú, cada una con su duración exacta. Antes de entrenar y el día antes de un partido, solo ejercicios en movimiento.",
        byArea: "Por zona del cuerpo",
        byAreaDetail: "Una rutina corta y una larga para cada una de las 9 zonas",
        wholeSets: "Rutinas completas",
        wholeSetsDetail: "Antes de entrenar, después de un partido, noche, mañana, yoga, respiración",
        areasFooter: "Corta: una vuelta para ponerte en movimiento. Larga: dos vueltas o contraer–relajar. La amplitud de movimiento crece si haces la versión larga al menos 5 días por semana durante 2–4 semanas; después, 2–3 veces por semana la mantienen.",
        wholeSetsFooter: "La duración cuenta cada posición mantenida, cada cambio de lado (5 s) y cada paso al siguiente ejercicio (15 s), igual que lo hace el reloj.",
        shortFitsToday: "Hoy: la versión corta",
        length: { length in
            switch length {
            case .short: "Corta"
            case .long: "Larga"
            case .extended: "La más larga"
            }
        },

        exercisesTitle: "Ejercicios",
        dynamicOnly: "Siempre en movimiento, sin posiciones estáticas: sirve también antes de entrenar.",
        breakdownWork: { "\($0) s de ejercicio" },
        breakdownSwitches: { "\($0) × \($1) s para cambiar de lado" },
        breakdownMoves: { "\($0) × \($1) s al siguiente ejercicio" },
        breakdownCountdown: { "\($0) s de cuenta atrás" },
        omitted: { "Sin ejercicios para zonas del registro de dolor: \($0)." },

        howTitle: "Cómo",
        mistakeTitle: "Error frecuente",
        takeCareTitle: "Cuidado",

        alternating: "alternando",
        pnfDose: { "\($0) \(simplePlural($0, "vuelta", "vueltas")): presiona \($1) s, suelta \($2) s, estira \($3) s" },
        breaths: { "\($0) \(simplePlural($0, "respiración", "respiraciones"))" },
        breathPattern: { "inspira \($0) s, espira \($1) s" },
        boxPattern: { "inspira \($0) s, aguanta, espira, aguanta" },

        area: spanishArea,
        setTitle: { id in
            switch id {
            case .preTraining: "Antes de entrenar (dinámico)"
            case .recovery: "Después de un partido o entrenamiento"
            case .morning: "Mañana"
            case .evening: "Calma por la noche"
            case .yoga: "Yoga"
            case .breathing: "Respiración"
            case .roller: "Rodillo de espuma"
            default: id.area.map(spanishArea) ?? ""
            }
        },
        setPurpose: { id in
            switch id {
            case .hips: "Flexores de cadera, glúteos y rotación de cadera."
            case .groin: "La cara interna de los muslos, poco a poco hacia una postura más abierta."
            case .hamstrings: "La parte posterior de los muslos, de moverte a mantener la posición."
            case .calvesAnkles: "Flexión del tobillo y los dos músculos de la pantorrilla."
            case .quads: "La parte delantera de los muslos y los flexores de cadera."
            case .lowerBack: "Mover la zona lumbar y descansar en posiciones cómodas."
            case .thoracic: "Girar y abrir la espalda alta."
            case .shoulders: "Círculos de hombros, brazos por encima de la cabeza, pecho."
            case .neck: "Movimiento suave del cuello y círculos de hombros."
            case .preTraining: "Un calentamiento en movimiento para tu propio entrenamiento, el gimnasio o antes de salir a entrenar."
            case .recovery: "Posiciones tranquilas después de un partido o entrenamiento, por sensación y movimiento."
            case .morning: "Un flow corto para ponerte en marcha por la mañana."
            case .evening: "Posiciones en el suelo y respiración lenta antes de dormir."
            case .yoga: "Yoga para un día libre: flow, posturas de pie y en el suelo, y relajación."
            case .breathing: "Respiración lenta, unas 6 respiraciones por minuto."
            case .roller: "Rodar gemelos, muslos y espalda alta, por la sensación."
            }
        },
        setWhy: { id in
            switch id {
            case .preTraining:
                "Los estiramientos en movimiento justo antes de la actividad no bajan el rendimiento y pueden ayudar un poco. Mantener un estiramiento estático 60 s o más por músculo baja la fuerza y la potencia unos pocos puntos porcentuales, así que esta rutina no tiene ninguno. Antes del entrenamiento de equipo, FIFA 11+ sigue siendo el calentamiento."
            case .recovery:
                "Por sensación y movimiento. En los estudios, estirar después del ejercicio no devolvió la fuerza más rápido ni redujo las agujetas de los 3 días siguientes."
            case .morning:
                "Moverte en todo tu rango lo mantiene. Las recomendaciones consideran mejor estirar a diario, y cuentan los estiramientos mantenidos de 10–30 s. Las rutinas cortas diarias se suman en la semana."
            case .evening:
                "Las posiciones tranquilas en el suelo y una espiración larga ayudan a calmarte. En un estudio pequeño, 15 min de respiración lenta antes de dormir durante 30 días mejoraron cómo valoraba la gente su sueño. Ayuda a desconectar y a algunos a dormirse, pero no garantiza el sueño."
            case .yoga:
                "En un estudio pequeño con deportistas universitarios, 10 semanas de yoga 2 veces por semana mejoraron la flexibilidad y el equilibrio. En futbolistas profesionales, 12 semanas de yoga extra no hicieron más lentos los sprints ni los cambios de dirección (resumen de congreso). En los ensayos, el yoga fue tan seguro como el ejercicio habitual."
            case .breathing:
                "Respirar unas 6 veces por minuto sube la variabilidad de la frecuencia cardiaca durante y poco después. En un estudio, 15 min antes de dormir durante 30 días mejoraron la valoración del sueño. Después de intervalos duros no aceleró la recuperación, así que la app lo ofrece para calmarte, no para recuperar."
            case .roller:
                "Un rodillo de espuma amplió el rango de movimiento más o menos como el estiramiento y no redujo la fuerza antes del ejercicio. Este set es solo para la sensación: los estudios no muestran prevención ni una recuperación más rápida."
            default:
                "Cualquier estiramiento da más amplitud de movimiento justo después. Con las semanas crece si estiras con regularidad al menos 2 semanas; los estiramientos estáticos y contraer–relajar la aumentan más que los balanceos. En los estudios funcionaron unos 5 min por semana y músculo, al menos 5 días. Los estudios no muestran más, así que la app no promete más."
            }
        },
        kind: { kind in
            switch kind {
            case .dynamic: "Dinámico"
            case .staticHold: "Estático"
            case .pnf: "Contraer–relajar"
            case .yoga: "Yoga"
            case .breathing: "Respiración"
            case .roller: "Rodillo"
            }
        },
        equipment: { equipment in
            switch equipment {
            case .mat: "Esterilla"
            case .band: "Banda o toalla"
            case .roller: "Rodillo de espuma"
            case .wall: "Pared"
            case .wallOrChair: "Pared o silla"
            case .support: "Algo donde apoyarte"
            case .sofaOrWall: "Sofá o pared"
            case .doorway: "Marco de la puerta"
            }
        },
        caution: { caution in
            switch caution {
            case .kneePad: "Pon algo blando bajo las rodillas. Si la presión en la rodilla te molesta, sáltate el ejercicio."
            case .deepKnee: "Rodilla muy doblada: si notas presión en la rodilla, usa la versión más fácil."
            case .headDown: "Cabeza abajo: levántate despacio, puedes marearte."
            case .neckGently: "El cuello, solo con suavidad. No tires con la mano ni gires la cabeza en círculos hacia atrás."
            case .breath: "No aguantes la respiración a la fuerza. Si te mareas, respira con normalidad."
            case .roller: "Nada de rodillo sobre huesos, articulaciones ni la parte de atrás de la rodilla. Solo la presión que soportes bien."
            }
        },
        cautionStop: "Solo hasta notar una tensión suave. Dolor agudo, hormigueo, entumecimiento o mareo: para.",
        cautionProfessional: "Si un médico o fisioterapeuta te dijo que evitaras una posición, manda lo que dijo.",
        exercise: spanishMobilityExercise,

        blockNothingToday: "Registro de dolor: hoy sin sugerencias de entrenamiento.",
        blockMatchDay: "Día de partido: solo respiración o la versión corta de la calma nocturna.",
        blockDynamicOnly: "Partido mañana: hoy solo rutinas en movimiento y respiración, sin posiciones estáticas.",
        blockDayLimit: { "Partido mañana: hoy como mucho \($0) min de movilidad." },
        blockTooSoon: "Es pronto tras el partido para esta versión: la corta sí encaja.",
        blockGentleOnly: "Hoy solo recuperación: solo rutinas suaves (después del partido, noche, respiración, rutinas cortas por zona).",
        noteAfterTeam: "Día de entrenamiento de equipo: hazla después de la sesión. Antes de entrenar, la app se queda con ejercicios en movimiento.",
        noteTeamWarmUp: "Antes del entrenamiento de equipo, FIFA 11+ sigue siendo tu calentamiento. Esta rutina es para tu propio entrenamiento o antes de salir de casa.",
        noteNotTraining: "Para calmarte, no es entrenamiento: vale en día de partido.",
        noteDayLimit: { "Partido mañana: hoy como mucho \($0) min de movilidad en total." },

        sideLeft: "Lado izquierdo",
        sideRight: "Lado derecho",
        otherSide: "Otro lado",
        breatheIn: "Inspira",
        holdBreath: "Aguanta",
        breatheOut: "Espira",
        pnfPress: "Presiona suave",
        pnfLetGo: "Suelta",
        pnfStretch: "Estira un poco más"
    )
}

private func spanishArea(_ area: MobilityArea) -> String {
    switch area {
    case .hips: "Caderas"
    case .groin: "Ingle"
    case .hamstrings: "Parte posterior de los muslos"
    case .calvesAnkles: "Pantorrillas y tobillos"
    case .quads: "Parte delantera de los muslos"
    case .lowerBack: "Zona lumbar"
    case .thoracic: "Espalda alta"
    case .shoulders: "Hombros"
    case .neck: "Cuello"
    }
}

// swiftlint:disable:next cyclomatic_complexity function_body_length
private func spanishMobilityExercise(_ id: MobilityExerciseID) -> MobilityExerciseText {
    typealias T = MobilityExerciseText
    switch id {
    case .legSwings:
        return T("Balanceos de pierna adelante y atrás",
                 "De lado junto a una pared, con una mano apoyada. Balancea la pierna estirada adelante y atrás, un poco más cada vez.",
                 "Balancear el tronco, arquear la zona lumbar en el balanceo atrás.")
    case .hipOpener:
        return T("Abrir la puerta",
                 "Sube la rodilla a la altura de la cadera, ábrela hacia el lado y apoya el pie. Mantente erguido.",
                 "Inclinarte hacia la pierna de apoyo.")
    case .hipSwitch9090:
        return T("Cambio 90/90",
                 "Sentado, las dos rodillas dobladas en ángulo recto, una delante y otra al lado. Pasa las dos rodillas al otro lado. Espalda recta; las manos pueden apoyarse detrás.",
                 "Espalda redonda, dejar caer las rodillas de golpe.")
    case .kneelingHipFlexor:
        return T("Flexores de cadera de rodillas",
                 "Una rodilla en el suelo, el otro pie delante. Mete la pelvis y aprieta el glúteo de la pierna de atrás. Lo notas en la parte delantera de la cadera.",
                 "Arquear la zona lumbar e inclinarte adelante en vez de meter la pelvis.")
    case .figureFour:
        return T("Figura 4 tumbado",
                 "Túmbate boca arriba. Pon un tobillo sobre la otra rodilla y lleva el muslo de abajo hacia el pecho. Si notas presión en la rodilla de arriba, aleja más la pierna de abajo.",
                 "Levantar la cabeza y los hombros, empujar la rodilla con la mano.")
    case .pigeon:
        return T("Paloma",
                 "Desde cuadrupedia, lleva una rodilla hacia la mano del mismo lado, con la espinilla en diagonal. Pierna de atrás estirada. Apóyate en las manos o los antebrazos. Versión más fácil: figura 4 tumbado.",
                 "La pelvis cae hacia el lado de la pierna delantera, presión en la rodilla.")
    case .worldsGreatestStretch:
        return T("Zancada con rotación",
                 "Zancada grande. Apoya en el suelo la mano del lado de la pierna delantera y acerca el codo al pie. Luego gira ese brazo hacia el techo y síguelo con la mirada. Vuelve y repite.",
                 "Rodilla de atrás hundida, espalda redonda.")
    case .gluteBridge:
        return T("Puente de glúteo",
                 "Boca arriba, rodillas dobladas. Sube la pelvis, aprieta los glúteos, aguanta un momento, baja despacio.",
                 "Arquear la zona lumbar en vez de subir con los glúteos.")
    case .sideLungeShift:
        return T("Cambio de peso lateral",
                 "Piernas abiertas. Pasa el peso a una pierna y dóblala; la otra sigue estirada. Los dos pies apoyados. Baja más poco a poco.",
                 "Se levanta el talón de la pierna doblada, la rodilla se va hacia dentro.")
    case .rockingAdductor:
        return T("Balanceo de aductores",
                 "En cuadrupedia, estira una pierna hacia el lado con el pie apoyado. Lleva despacio la pelvis atrás hacia el talón y vuelve.",
                 "Espalda redonda, balancearte más allá de lo cómodo.")
    case .butterfly:
        return T("Mariposa",
                 "Sentado, plantas de los pies juntas, rodillas hacia los lados. Espalda recta, inclínate un poco adelante desde la cadera.",
                 "Empujar las rodillas hacia el suelo con las manos, pecho encogido.")
    case .butterflyContractRelax:
        return T("Mariposa, contraer–relajar",
                 "Posición de mariposa, manos en la cara interna de las rodillas. Empuja 6 s las rodillas suavemente contra las manos, con un cuarto de tu fuerza más o menos. Suelta 3 s. Luego estira un poco más 20 s. Tres vueltas.",
                 "Empujar con toda la fuerza, aguantar la respiración al empujar.")
    case .seatedStraddle:
        return T("Piernas abiertas sentado",
                 "Sentado con las piernas bien abiertas, puntas hacia arriba. Inclínate adelante desde la cadera con la espalda recta, manos delante. Las rodillas pueden estar algo dobladas.",
                 "Redondear la espalda en vez de inclinarte desde la cadera.")
    case .frog:
        return T("Rana",
                 "Sobre antebrazos y rodillas, rodillas muy separadas, espinillas paralelas. Lleva despacio la pelvis hacia atrás. Posición intensa: nunca como primer ejercicio de una rutina.",
                 "La pelvis se hunde y la espalda se arquea.")
    case .inchworm:
        return T("Gusano",
                 "De pie, inclínate y apoya las manos en el suelo (las rodillas pueden doblarse). Avanza con las manos hasta la posición de flexión. Luego lleva los pies a las manos con pasos cortos.",
                 "Zona lumbar hundida en la posición de flexión.")
    case .straightLegKicks:
        return T("Patadas con pierna estirada",
                 "Caminando, sube la pierna estirada delante de ti y ve a buscarla con la mano contraria. Sube un poco más en cada paso.",
                 "Espalda redonda, patada con fuerza hasta el tope.")
    case .lyingHamstring:
        return T("Isquiotibiales tumbado",
                 "Boca arriba, la banda en un pie. Sube la pierna estirada hasta notar una tensión suave; la otra sigue en el suelo. Hormigueo hacia la pantorrilla o el pie: afloja y para.",
                 "Se levanta la pelvis; rodilla muy doblada (un poco está bien).")
    case .hamstringContractRelax:
        return T("Isquiotibiales, contraer–relajar",
                 "Misma posición que tumbado con banda. Empuja 6 s el talón hacia abajo contra la banda, con un cuarto de tu fuerza más o menos. Suelta 3 s. Sube la pierna un poco más 20 s. Tres vueltas por pierna.",
                 "Empujar con toda la fuerza.")
    case .downwardDog:
        return T("Perro boca abajo",
                 "Desde cuadrupedia, sube la pelvis hacia arriba y atrás. Espalda larga, talones hacia el suelo solo hasta donde lleguen; las rodillas pueden doblarse.",
                 "Espalda redonda por bloquear las rodillas, hombros junto a las orejas.")
    case .forwardFold:
        return T("Flexión hacia delante de pie",
                 "De pie, rodillas sueltas. Inclínate desde la cadera, cabeza y brazos colgando relajados.",
                 "Hacer rebotes para llegar más lejos.")
    case .ankleCircles:
        return T("Círculos de tobillo",
                 "De pie sobre una pierna; puedes sujetarte. Dibuja círculos grandes con la punta del otro pie, en los dos sentidos.",
                 "Círculos pequeños y rápidos.")
    case .kneeToWall:
        return T("Rodilla a la pared",
                 "Zancada mirando a una pared, el pie delantero un poco separado de ella. Lleva la rodilla por encima de los dedos hacia la pared; el talón sigue en el suelo.",
                 "Se levanta el talón, la rodilla se va hacia dentro.")
    case .wallCalfStraight:
        return T("Pantorrilla, rodilla estirada",
                 "Manos en la pared, pierna de atrás estirada, talón en el suelo, punta recta. Lleva la pelvis hacia la pared.",
                 "Punta girada hacia fuera, talón levantado.")
    case .wallCalfBent:
        return T("Pantorrilla, rodilla doblada",
                 "Como con la rodilla estirada, pero dobla la rodilla de atrás y baja más. Lo notas más abajo en la pantorrilla.",
                 "Se levanta el talón.")
    case .downDogPedal:
        return T("Perro boca abajo, pedaleo",
                 "En perro boca abajo, dobla una rodilla y lleva el otro talón hacia el suelo, luego cambia.",
                 "Dar botes.")
    case .calfRoll:
        return T("Rodillo, pantorrillas",
                 "Sentado, una pantorrilla sobre el rodillo, levanta la pelvis. Rueda despacio desde el talón hasta debajo de la rodilla.",
                 "Rodar rápido, pasar por la parte de atrás de la rodilla.")
    case .walkingQuadPull:
        return T("Talón al glúteo caminando",
                 "Caminando, agarra el empeine y lleva el talón al glúteo. Rodillas juntas, de puntillas sobre la pierna de apoyo.",
                 "Inclinarte adelante, arquear la zona lumbar.")
    case .standingQuad:
        return T("Cuádriceps de pie",
                 "De pie sobre una pierna, agarra el empeine de la otra y lleva el talón al glúteo. Mete la pelvis, rodillas juntas.",
                 "La rodilla se va adelante o al lado, zona lumbar arqueada.")
    case .couchStretch:
        return T("Estiramiento en el sofá",
                 "De rodillas, el empeine de la pierna de atrás apoyado en un sofá o una pared, la pierna delantera en zancada. Mete la pelvis y endereza el tronco poco a poco. Versión más fácil: cuádriceps de pie.",
                 "Arquear la zona lumbar.")
    case .lowLunge:
        return T("Zancada baja",
                 "Zancada con la rodilla de atrás en el suelo. Lleva la pelvis adelante y abajo. Manos en la rodilla delantera o arriba.",
                 "Zona lumbar arqueada, rodilla delantera que se va hacia fuera.")
    case .quadRoll:
        return T("Rodillo, muslos",
                 "Apoyado en los antebrazos, un muslo sobre el rodillo. Rueda despacio desde la cadera hasta encima de la rodilla.",
                 "Zona lumbar hundida, rodar sobre la rodilla.")
    case .catCow:
        return T("Gato–vaca",
                 "En cuadrupedia. Al espirar, redondea la espalda y baja la cabeza. Al inspirar, arquea despacio la espalda y sube la cabeza. El movimiento empieza en la pelvis.",
                 "Mover solo la cabeza, ir demasiado rápido.")
    case .pelvicTilt:
        return T("Basculación pélvica",
                 "Boca arriba, rodillas dobladas. Pega suavemente la zona lumbar al suelo y luego deja que se arquee un poco.",
                 "Levantar la pelvis del suelo.")
    case .kneesToChest:
        return T("Rodillas al pecho",
                 "Boca arriba, abraza las rodillas y llévalas al pecho. Puedes mecerte suavemente.",
                 "Levantar la cabeza.")
    case .lyingTwist:
        return T("Giro tumbado",
                 "Boca arriba, deja caer las rodillas dobladas a un lado, brazos en cruz, cabeza girada al otro lado. Los hombros siguen en el suelo.",
                 "Forzar las rodillas hacia el suelo.")
    case .childsPose:
        return T("Postura del niño",
                 "De rodillas, siéntate sobre los talones, apoya el tronco en los muslos, brazos delante o junto al cuerpo. Respira hacia la espalda. Versión más fácil: rodillas separadas, un cojín entre glúteos y talones.",
                 "Aguantar la respiración, hombros tensos.")
    case .sphinx:
        return T("Esfinge",
                 "Boca abajo, apoyado en los antebrazos, codos bajo los hombros. Pecho adelante, hombros lejos de las orejas, glúteos sueltos. Si arquear la zona lumbar te molesta, sáltate el ejercicio.",
                 "Apretar los glúteos.")
    case .openBook:
        return T("Libro abierto",
                 "Tumbado de lado, rodillas dobladas delante. Lleva el brazo de arriba en un arco al otro lado; los ojos siguen la mano. Las rodillas se quedan juntas.",
                 "Las rodillas se separan y la pelvis gira con el brazo.")
    case .threadTheNeedle:
        return T("Enhebrar la aguja",
                 "En cuadrupedia. Pasa un brazo por debajo del otro hasta apoyar el hombro en el suelo. Luego gíralo hacia el techo.",
                 "La pelvis se va hacia un lado.")
    case .quadrupedRotation:
        return T("Rotación en cuadrupedia",
                 "En cuadrupedia o sentado sobre los talones, una mano detrás de la cabeza. Lleva el codo hacia la otra mano y luego gíralo hacia el techo.",
                 "Girar con la zona lumbar en vez del pecho.")
    case .thoracicRoll:
        return T("Rodillo, espalda alta",
                 "Boca arriba, el rodillo atravesado bajo los omóplatos, manos detrás de la cabeza. Échate suavemente hacia atrás sobre el rodillo. Luego muévelo un poco más arriba o más abajo.",
                 "Rodillo bajo la zona lumbar, cabeza echada atrás.")
    case .armCircles:
        return T("Círculos de brazos",
                 "De pie, haz círculos grandes con los brazos estirados, hombros abajo: 10 adelante, 10 atrás.",
                 "Subir los hombros hacia las orejas.")
    case .wallSlides:
        return T("Deslizamientos en la pared",
                 "Espalda contra la pared, antebrazos en la pared en forma de W. Deslízalos despacio hacia arriba hasta una Y y vuelve, omóplatos abajo.",
                 "La zona lumbar se despega de la pared.")
    case .bandPassThrough:
        return T("Pasar la banda por encima de la cabeza",
                 "Sujeta la banda con un agarre ancho. Pasa los brazos estirados por encima de la cabeza hasta detrás de ti y vuelve. Estrecha el agarre solo mientras siga siendo cómodo.",
                 "Doblar los codos, arquear la zona lumbar.")
    case .crossBodyShoulder:
        return T("Brazo cruzado sobre el pecho",
                 "Con la otra mano, lleva el brazo estirado por delante del pecho. Hombro abajo.",
                 "El tronco gira con el brazo.")
    case .doorwayChest:
        return T("Pectoral en la puerta",
                 "Antebrazo en el marco de la puerta, codo a la altura del hombro. Da un paso corto adelante y gira el pecho lejos del brazo. Hormigueo hacia la mano: para.",
                 "El hombro se va adelante hacia la oreja.")
    case .puppyPose:
        return T("Postura del cachorro",
                 "En cuadrupedia. Avanza las manos; la pelvis se queda sobre las rodillas y el pecho va hacia el suelo.",
                 "Zona lumbar arqueada, cabeza colgando.")
    case .chinTuck:
        return T("Meter la barbilla",
                 "Sentado o de pie, erguido. Lleva la barbilla recta hacia atrás (doble barbilla), aguanta 2 s, suelta.",
                 "Bajar la cabeza en vez de llevarla atrás.")
    case .headTurns:
        return T("Giros lentos de cabeza",
                 "Gira despacio la cabeza a la derecha, vuelve al centro y a la izquierda. Solo hasta donde sea cómodo.",
                 "Girar rápido, hacer círculos con la cabeza hacia atrás.")
    case .neckSideBend:
        return T("Inclinación lateral del cuello",
                 "Oreja hacia el hombro, el otro hombro hacia abajo. Solo apoya la mano en la cabeza, no tires. Hormigueo hacia el brazo: para.",
                 "Tirar con la mano, hombro levantado.")
    case .shoulderRolls:
        return T("Círculos de hombros",
                 "Hombros arriba, atrás y abajo en un círculo fluido.",
                 "Círculos pequeños y rápidos.")
    case .sunSalutation:
        return T("Saludo al sol",
                 "De pie. Inspira, brazos arriba. Espira, flexión hacia delante. Inspira, media flexión con la espalda plana. Espira, da un paso atrás a la posición de flexión y baja rodillas y pecho al suelo. Inspira, cobra. Espira, perro boca abajo durante 5 respiraciones. Paso adelante, flexión, inspira al subir, espira al bajar los brazos. Las rodillas pueden quedarse en el suelo.",
                 "Ir con prisa, zona lumbar hundida en la posición de flexión.")
    case .warriorTwo:
        return T("Guerrero II",
                 "Piernas muy abiertas, punta delantera al frente, la de atrás un poco hacia dentro. Dobla la rodilla delantera sobre el tobillo, brazos a los lados, mirada por encima de la mano delantera.",
                 "La rodilla se va hacia dentro, el tronco se inclina adelante.")
    case .triangle:
        return T("Triángulo",
                 "Piernas abiertas como en el guerrero, las dos estiradas. Lleva el tronco sobre la pierna delantera e inclínate de lado. Mano de abajo en la espinilla, la de arriba hacia el techo.",
                 "Inclinarte adelante en vez de hacia el lado.")
    case .lizard:
        return T("Lagarto",
                 "Zancada profunda, las dos manos por dentro del pie delantero, rodilla de atrás en el suelo. Pelvis baja, antebrazos al suelo si puedes.",
                 "Espalda redonda.")
    case .tree:
        return T("Árbol",
                 "De pie sobre una pierna, la planta del otro pie en la pantorrilla o el muslo, no en la rodilla. Manos al pecho o arriba, mirada fija en un punto.",
                 "El pie presiona la rodilla, la cadera se va hacia fuera.")
    case .happyBaby:
        return T("Bebé feliz",
                 "Boca arriba, agarra los pies o las espinillas, rodillas hacia las axilas. La zona lumbar sigue en el suelo; mécete suavemente.",
                 "Levantar la cabeza y la pelvis.")
    case .legsUpTheWall:
        return T("Piernas en la pared",
                 "Túmbate de lado junto a una pared y sube las piernas por ella. Glúteos pegados a la pared o un poco separados, brazos sueltos.",
                 "Levantarte deprisa.")
    case .finalRelaxation:
        return T("Relajación final",
                 "Boca arriba, brazos junto al cuerpo, palmas hacia arriba. Respira libremente. Relaja uno tras otro la cara, los hombros, los brazos, la tripa y las piernas.",
                 "Mantener tensos la mandíbula y los hombros.")
    case .slowBreathing:
        return T("Respiración lenta",
                 "Sentado o tumbado. Inspira por la nariz 4 s hacia la tripa, espira 6 s. No mientras conduces ni en el agua.",
                 "Forzar respiraciones grandes, subir los hombros.")
    case .longExhale:
        return T("Espiración larga",
                 "Como la respiración lenta, con la espiración más larga: inspira 4 s, espira 8 s. Si 8 s es mucho, espira 6 s.",
                 "Forzar respiraciones grandes, subir los hombros.")
    case .boxBreathing:
        return T("Respiración cuadrada",
                 "Inspira 4 s, aguanta 4 s, espira 4 s, aguanta 4 s. Nunca aguantes más de 4 s.",
                 "Aguantar la respiración a la fuerza.")
    case .bodyScan:
        return T("Escáner corporal",
                 "Túmbate. Fíjate uno por uno en los pies, las pantorrillas, los muslos, la pelvis, la tripa, las manos, los hombros y la cara, y relaja cada zona.",
                 "Pasar de una zona a otra con prisa.")
    }
}
