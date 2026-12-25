import Foundation

extension HomeStrengthStrings {
    static let es = HomeStrengthStrings(
        title: "Fuerza en casa",
        intro: "Elige las zonas que quieres fortalecer.",
        sameForEveryone: "Fuerza y equilibrio en general, igual para todos.",
        withWhat: "Con banda, con cosas de casa o sin nada.",
        ownWeight: "Peso corporal",
        equipment: { item in
            switch item {
            case .longBand: "Banda larga"
            case .miniBand: "Minibanda en lazo"
            case .household: "Cosas de casa (pared, escalón, silla, mochila, toalla)"
            }
        },
        load: { load in
            switch load {
            case .ownWeight: "Peso corporal"
            case .band: "Con banda"
            case .backpack: "Con mochila"
            case .heelsOnChair: "Talones en una silla"
            }
        },
        bandUnderFoot: "Lazo largo bajo el pie delantero y sobre los hombros.",
        bandInHands: "Lazo largo bajo el pie de apoyo, el otro extremo en las manos.",
        bandOnKnees: "Minibanda justo encima de las rodillas.",
        backpackOnBack: "Mochila a la espalda.",
        backpackOnHips: "Mochila sobre las caderas, sujeta con las manos.",
        heelsOnChair: "Talones en una silla firme o un sofá apoyado en la pared.",
        exercise: { exercise in
            switch exercise {
            case .ankleEversionPress: HomeExerciseText(
                "Sentado, empuja el borde exterior del pie contra una pared o contra el otro pie sin moverlo.",
                "Solo trabaja el pie, la rodilla no se mueve.")
            case .ankleEversionBand: HomeExerciseText(
                "Sentado con un lazo alrededor de los dos antepiés, gira un pie hacia fuera y vuelve despacio.",
                "El talón no se levanta del suelo.")
            case .adductorSqueeze: HomeExerciseText(
                "Tumbado boca arriba, aprieta un cojín o tus puños entre las rodillas.",
                "Sube la fuerza en 2 segundos y sigue respirando.")
            case .bandAdduction: HomeExerciseText(
                "De pie de lado a un anclaje bajo, con el lazo en el tobillo más cercano, cruza esa pierna por delante de la otra.",
                "Mantente erguido y vuelve despacio.")
            case .sideLyingAbduction: HomeExerciseText(
                "Tumbado de lado, levanta la pierna de arriba.",
                "Puntera al frente, pierna un poco atrás.")
            case .bandSideWalk: HomeExerciseText(
                "Con un lazo encima de las rodillas, da pasos cortos de lado en media sentadilla.",
                "Rodillas hacia fuera, los pies no se tocan.")
            case .bridgeWalkout: HomeExerciseText(
                "Desde el puente, aleja los talones a pasos cortos y vuelve.",
                "La cadera se mantiene arriba.")
            case .slidingLegCurl: HomeExerciseText(
                "En puente con los talones sobre una toalla en un suelo liso, desliza los pies hacia fuera y tráelos de vuelta.",
                "Cadera arriba, despacio al alejar.")
            case .bandLegCurl: HomeExerciseText(
                "Tumbado boca abajo con un lazo en los dos tobillos, deja un pie quieto y lleva el otro talón hacia los glúteos.",
                "La cadera se queda en el suelo.")
            case .oneLegStance: HomeExerciseText(
                "Mantente sobre una pierna con la rodilla algo flexionada.",
                "Peso en todo el pie, caderas niveladas.")
            case .oneLegStanceEyesClosed: HomeExerciseText(
                "Ponte sobre una pierna junto a una pared y cierra los ojos.",
                "Toca la pared siempre que lo necesites.")
            case .oneLegStanceCushion: HomeExerciseText(
                "Ponte sobre una pierna en un cojín doblado, junto a una pared.",
                "Rodilla algo flexionada, mirada en un punto.")
            case .calfRaise: HomeExerciseText(
                "Sube de puntillas con los dos pies y baja despacio.",
                "Sube del todo, peso sobre los dedos gordos.")
            case .singleLegCalfRaise: HomeExerciseText(
                "Sobre una pierna, con una mano en la pared, sube de puntillas.",
                "Rodilla estirada, siempre a la misma altura.")
            case .stepCalfRaise: HomeExerciseText(
                "Con la parte delantera de los pies en un escalón, sube y baja por debajo de él.",
                "Agárrate a la barandilla y usa todo el recorrido.")
            case .calfRaiseHold: HomeExerciseText(
                "Sube de puntillas y quédate arriba.",
                "Talones altos, cuerpo quieto.")
            case .seatedCalfRaise: HomeExerciseText(
                "En una silla, con un peso sobre las rodillas, levanta los talones.",
                "Pausa arriba, baja del todo.")
            case .slowLowering: HomeExerciseText(
                "Sube con las dos piernas, pasa a una y baja despacio.",
                "Cuenta toda la bajada, sin dejarte caer.")
            case .reboundCalfRaise: HomeExerciseText(
                "Haz elevaciones de talones cortas y rápidas sin parar abajo.",
                "Cortas, elásticas y silenciosas.")
            case .smallHops: HomeExerciseText(
                "Da saltitos en el sitio desde los tobillos.",
                "Aterriza sin ruido, rodillas sueltas.")
            case .singleLegDeadlift: HomeExerciseText(
                "Sobre una pierna, inclina el tronco y lleva la otra pierna atrás; luego incorpórate.",
                "Espalda recta, caderas paralelas al suelo.")
            case .splitSquatHold: HomeExerciseText(
                "En zancada larga, baja hasta la mitad y aguanta.",
                "Talón delantero en el suelo, tronco erguido.")
            case .wallSit: HomeExerciseText(
                "Apoya la espalda en la pared y baja hasta flexionar las rodillas unos 60 grados.",
                "Pies adelante, rodillas en línea con los dedos.")
            case .splitSquat: HomeExerciseText(
                "En zancada larga, baja la rodilla trasera hacia el suelo y sube.",
                "La rodilla delantera sigue a los dedos.")
            case .splitSquatRearFoot: HomeExerciseText(
                "Con el pie trasero en una silla contra la pared, baja y sube.",
                "Mantén el equilibrio sobre el pie delantero.")
            case .reverseLunge: HomeExerciseText(
                "Da un paso atrás en zancada y empuja para volver.",
                "Empuja con todo el pie delantero.")
            case .stepDown: HomeExerciseText(
                "En un escalón bajo, toca despacio el suelo con el otro talón y sube.",
                "La rodilla de apoyo se mantiene sobre los dedos.")
            case .stepUp: HomeExerciseText(
                "Pon un pie en un escalón, sube y baja despacio.",
                "Empuja con la pierna de arriba, no con la de abajo.")
            case .gluteBridge: HomeExerciseText(
                "Boca arriba con las rodillas flexionadas, levanta la cadera.",
                "Aprieta los glúteos sin arquear la zona lumbar.")
            case .singleLegBridge: HomeExerciseText(
                "Boca arriba, un pie en el suelo y la otra pierna en el aire, levanta la cadera.",
                "La cadera se mantiene nivelada.")
            case .sideLyingAdduction: HomeExerciseText(
                "De lado, cruza la pierna de arriba por delante y levanta la de abajo.",
                "Pierna de abajo estirada, sube despacio.")
            case .copenhagenShort: HomeExerciseText(
                "Plancha lateral sobre el antebrazo con la rodilla de arriba en una silla firme, levanta la cadera.",
                "El cuerpo en una línea recta.")
            case .sidePlank: HomeExerciseText(
                "De lado, apoyado en el antebrazo, levanta la cadera.",
                "Codo bajo el hombro, cadera adelante.")
            case .birdDog: HomeExerciseText(
                "A cuatro patas, estira un brazo y la pierna contraria.",
                "La cadera no gira.")
            case .deadBug: HomeExerciseText(
                "Boca arriba con las rodillas en alto, baja un brazo y la pierna contraria.",
                "La zona lumbar no se separa del suelo.")
            case .frontPlank: HomeExerciseText(
                "Aguanta sobre los antebrazos y las puntas de los pies.",
                "Línea recta, sigue respirando.")
            case .pallofPress: HomeExerciseText(
                "De lado al anclaje, empuja la banda recta desde el pecho.",
                "El tronco no gira.")
            default: nil
            }
        },
        noSwap: "Aquí no hay otra opción.",
        warmUpNote: "Empieza con 2 minutos marchando en el sitio.",
        effortNote: "Aunque sea suave, tiene que costar: para cada serie con 2–3 repeticiones de reserva.",
        secondsEach: { "unos \($0) s cada una" },
        stopNote: "Para con un dolor de más de 3 sobre 10, un dolor agudo repentino, mareo, dolor en el pecho o ahogo inusual, o cuando se pierda la técnica. Salta la sesión si tienes hinchazón, cojera o una enfermedad.",
        bandSafety: "Antes de cada sesión revisa la banda, también en el anclaje: cortes, roturas y agujeros; tira la que esté dañada. No la estires más de tres veces su longitud, no cargues en ella el peso del cuerpo, no la sueltes en tensión y mantenla lejos de la cara; los fabricantes aconsejan además protección para los ojos. Muévete despacio y guárdala en un sitio fresco, seco y sin sol. Muchas bandas llevan látex: con alergia al látex usa una sin látex o ninguna.",
        anchorSafety: "Ancla la banda a un objeto fijo y pesado que no pueda volcar, deslizarse ni cortarla, o usa un anclaje de puerta en una puerta cerrada con llave. Nunca en un picaporte, una silla o un radiador. Pruébalo tirando despacio y vigílalo durante la serie.",
        householdSafety: "Apoya la silla o el sofá en la pared, usa un escalón seco con barandilla, desliza la toalla solo en suelo liso y haz el equilibrio junto a una pared. Cierra la mochila y empieza con 3–5 kg.",
        askFirst: "Consulta a un médico o fisioterapeuta antes de empezar si tienes una enfermedad del corazón, tensión alta, dolor en el pecho, mareos o desmayos; otra enfermedad crónica o medicación habitual; una afección de huesos, articulaciones, músculos o tendones, ahora o en los últimos 12 meses, que la actividad pueda empeorar, o una operación reciente; o si estás embarazada, te han dicho que hagas ejercicio solo con supervisión o llevas mucho tiempo sin hacerlo.",
        blockAreaRecently: "Has entrenado esta zona hoy o ayer.",
        blockWeekDone: "Las sesiones de fuerza en casa de esta semana ya están hechas.",
        blockNordic: "Nordic hoy o ayer, así que esta espera.",
        blockGymLegs: "Demasiado cerca de una sesión de piernas en el gimnasio.",
        blockCopenhagen: "El ejercicio de Copenhague ya está hecho hoy.",
        areasTitle: "Zonas",
        equipmentTitle: "¿Qué tienes en casa?",
        ownWeightEnough: "Tu propio peso siempre está y es suficiente.",
        reminderToggle: "Recordatorio",
        reminderTime: "Hora",
        reminderNote: "Los días en que encaja una sesión, nunca en la hora anterior al saque inicial.",
        reminderBody: "La sesión de fuerza en casa de hoy está lista.",
        buildMine: "Crear mi rutina en casa",
        changeSetup: "Cambiar zonas y material",
        pickArea: "Elige al menos una zona.",
        showToday: "Ver la sesión de hoy",
        warmUpName: "Marcha en el sitio",
        swap: "Cambiar",
        swapTitle: "Otras formas de hacerlo",
        doneToday: "La sesión de hoy está hecha.")
}
