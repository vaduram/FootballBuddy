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
        blockCopenhagen: "El ejercicio de Copenhague ya está hecho hoy.")
}
