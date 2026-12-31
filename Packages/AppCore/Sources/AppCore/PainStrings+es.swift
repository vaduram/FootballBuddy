import Foundation

extension PainStrings {
    static let es = PainStrings(
        logTitle: "Registro de dolor",
        anythingHurting: "¿Te duele algo?",
        anythingHurtingDetail: "Anota dónde y cuánto. La sugerencia de hoy lo tiene en cuenta.",
        logPain: "Anotar dolor",
        update: "Actualizar",
        gone: "Ya no duele",
        cardNothing: "Nada anotado. Si algo te duele, anótalo aquí.",
        cardRow: { "\($0) · \($1)/10" },
        cardStale: { "\($0): anotado hace dos semanas o más. ¿Cómo está ahora?" },
        footer: "No es un consejo médico. Consulta a un profesional si el dolor persiste o empeora.",
        historyTitle: "Entradas anteriores",

        whereQuestion: "¿Dónde te duele?",
        figureFront: "De frente",
        figureBack: "De espaldas",
        levelQuestion: "¿Cuánto dolió como máximo en las últimas 24 horas?",
        level: { "\($0)/10" },
        levelNone: "0 sin dolor",
        levelWorst: "10 el peor imaginable",
        onsetQuestion: "¿Cómo empezó?",
        onsetSudden: "De repente",
        onsetGradual: "Poco a poco",
        onsetHint: "De repente significa en un momento concreto: un sprint, una disputa, al caer de un salto o en un giro.",
        sinceQuestion: "¿Desde cuándo?",
        noteTitle: "Nota (opcional)",
        notePlaceholder: "Solo la ves tú. No pongas datos de otras personas.",
        questionsTitle: "Preguntas de seguridad",
        questionsIntro: "Sí o no. Estas preguntas no dicen qué pasa; muestran cuándo debería verlo un médico o un fisioterapeuta.",
        yes: "Sí",
        no: "No",
        answerAll: "Responde a todas las preguntas para guardar.",
        question: { question, region in
            switch question {
            case .cannotWalk: "Desde que empezó, ¿no puedes dar 4 pasos?"
            case .bonyTenderness:
                region == .knee
                    ? "¿Duele al presionar el bulto óseo de la parte externa justo debajo de la rodilla, o la rótula misma?"
                    : "¿Duele al presionar el bulto óseo de la parte interna o externa del tobillo, el hueso del borde externo del pie o la parte superior del centro del pie?"
            case .kneeBend: "¿No puedes doblar la rodilla hasta un ángulo recto (90°)?"
            case .popSwelling: "¿Oíste o notaste un chasquido, y se hinchó en pocas horas?"
            case .lockingGivingWay: region == .hip ? "¿La cadera se bloquea o se engancha?" : "¿La rodilla se bloquea, se engancha o falla?"
            case .numbness: "¿Entumecimiento, hormigueo o debilidad nueva en una pierna o un pie?"
            case .saddleNumbness: "¿Entumecimiento alrededor de los genitales o las nalgas, o problemas nuevos para controlar o notar la vejiga o el intestino?"
            case .systemic: "¿Fiebre o sensación de estar enfermo, pérdida de peso sin explicación, o dolor que te despierta por la noche y no cede al cambiar de postura?"
            case .hardImpact: "¿Empezó con una caída fuerte o un choque?"
            case .headKnock: "¿Te golpeaste la cabeza?"
            case .chestPain: "Durante el ejercicio, ¿dolor en el pecho, desmayo, corazón acelerado o falta de aire fuera de lo normal?"
            case .calfKick: "¿Sentiste como una patada repentina en el gemelo o el talón, o el gemelo está hinchado, caliente y rojo sin golpe?"
            }
        },
        flagLabel: { question in
            switch question {
            case .cannotWalk: "no puedes dar 4 pasos"
            case .bonyTenderness: "el hueso duele al presionar"
            case .kneeBend: "la rodilla no se dobla a 90°"
            case .popSwelling: "un chasquido con hinchazón"
            case .lockingGivingWay: "bloqueo o fallo"
            case .numbness: "entumecimiento, hormigueo o debilidad"
            case .saddleNumbness: "entumecimiento en las nalgas o problemas de vejiga o intestino"
            case .systemic: "fiebre, pérdida de peso o dolor nocturno"
            case .hardImpact: "una caída fuerte o un choque"
            case .headKnock: "un golpe en la cabeza"
            case .chestPain: "dolor en el pecho o desmayo durante el ejercicio"
            case .calfKick: "una patada repentina en el gemelo o un gemelo hinchado y caliente"
            }
        },
        flagSevere: "dolor de 7/10 o más",
        flagRising: "dolor que sube de una entrada a otra",
        list: { joinedList($0, and: "y") },

        emergencyTitle: "Busca ayuda médica ahora",
        emergencyBack: { "El dolor de espalda junto con entumecimiento en las nalgas o problemas nuevos de vejiga o intestino necesita ayuda médica urgente. Llama al \($0) o ve a urgencias ahora." },
        emergencyChest: { "El dolor en el pecho, un desmayo, el corazón acelerado o una falta de aire fuera de lo normal durante el ejercicio necesitan ayuda médica urgente. Deja el ejercicio y llama al \($0) o ve a urgencias ahora." },
        referralTitle: "Haz que lo revisen",
        referralBody: { "Algo de lo que respondiste (\($0)) es motivo para que un médico o un fisioterapeuta lo revise antes de entrenar esta zona. Football Buddy no planifica entrenamiento para ella hasta entonces." },
        referralToday: "Haz que lo revisen hoy.",
        headKnockTitle: "Golpe en la cabeza",
        headKnockBody: "Después de un golpe en la cabeza, un médico o un fisioterapeuta debería revisarte antes de que vuelvas a entrenar o jugar y decirte cuándo puedes volver. Football Buddy no sugiere ningún entrenamiento hasta entonces.",
        headKnockTimeline: "Guías británicas para el deporte aficionado (Concussion Guidelines for Non-Elite (Grassroots) Sport, actualización de 2024): haz que un profesional sanitario te examine en las primeras 24 horas; al menos 24 horas sin deporte ni entrenamiento. Entrenamiento en el que se puede recibir un golpe en la cabeza solo después de 14 días sin síntomas, y un partido como pronto el día 21 (el día del golpe es el día 0). Síntomas durante más de 28 días: ve al médico. Lo decide un médico o un fisioterapeuta; Football Buddy no puede.",
        headKnockSigns: "Señales de alarma que necesitan ayuda médica urgente, con ambulancia si hace falta (las mismas guías): pérdida de conciencia, conciencia que empeora, pérdida de memoria, confusión o irritabilidad crecientes, cambio de comportamiento, problemas nuevos con el habla, la sensibilidad, el equilibrio, la fuerza o visión doble, convulsiones, dolor de cabeza intenso o que empeora, vómitos repetidos, dolor intenso de cuello, sospecha de fractura de cráneo, una cirugía cerebral previa, un trastorno de la coagulación, anticoagulantes, estar bajo los efectos del alcohol o de drogas.",
        callNumber: { "Llamar al \($0)" },
        chestWarningTitle: "Dolor en el pecho o desmayo",
        emergencyNumberLine: { "Número de emergencias: \($0)." },
        recordWarning: "Anotar y detener las sugerencias de entrenamiento",
        clearButton: "Un médico o un fisioterapeuta lo revisó y puedo entrenar",
        clearNote: "Solo se guarda tu palabra, nada de la consulta.",
        restTitle: "Hoy solo recuperación",
        restLevel: { "\($0): \($1)/10. La sugerencia de hoy es solo recuperación, y los extras que cargan esta zona quedan fuera." },
        restWorse: { "\($0): claramente peor que en la última entrada. La sugerencia de hoy es solo recuperación, y los extras que cargan esta zona quedan fuera." },
        restNotSettled: { "\($0): no se había calmado la mañana después del entrenamiento. La sugerencia de hoy es solo recuperación, y los extras que cargan esta zona quedan fuera." },
        restSudden: "Empezó de repente en los últimos días: actualiza esta entrada dentro de dos días.",
        restCommon: "Recuperación significa nada de fútbol intenso ni extras para esta zona, no quedarte en la cama. Si en una semana no está claramente mejor, o empeora, consulta a un médico o un fisioterapeuta.",
        mildTitle: "Un día más suave",
        mildBody: { "\($0): \($1)/10. La sugerencia de hoy es un paso más suave, y los extras que cargan esta zona quedan fuera." },
        mildKeptTitle: "Sin extras que carguen esta zona",
        mildCoachTitle: "Habla con tu entrenador",
        mildKeptBody: { "\($0): \($1)/10. La sugerencia de hoy sigue igual, y los extras que cargan esta zona quedan fuera." },
        guardLine: "Si entrenas, para todo lo que lo suba por encima de 3/10. Mañana por la mañana el cuestionario te preguntará si se calmó.",
        painFreeTitle: "Sin dolor",
        painFreeBody: "Marcado como pasado. Vuelve a aplicarse el plan habitual.",
        clearedLine: "Según indicaste, un médico o un fisioterapeuta lo revisó.",
        negativeScreen: "Nada de la lista de seguridad aplica, así que la app mantiene su plan con los cambios de arriba. No puede decir qué pasa.",
        persistentLine: { "\($0): duele desde hace dos semanas o más, o una y otra vez. Un fisioterapeuta puede revisarlo." },

        dayEmergency: "Registro de dolor: primero ayuda médica. Hoy nada de entrenamiento.",
        dayHeadKnock: "Registro de dolor: golpe en la cabeza. Nada de entrenamiento hasta que un médico o un fisioterapeuta lo permita.",
        dayReferral: { "Registro de dolor, \($0): haz que lo revise un médico o un fisioterapeuta antes de entrenarlo. Hasta entonces, solo recuperación." },
        dayRest: { "Registro de dolor, \($0) \($1)/10: hoy solo recuperación. Consulta a un profesional si persiste." },
        dayMild: { "Registro de dolor, \($0) \($1)/10: un paso más suave, sin extras que lo carguen. Para todo lo que lo suba por encima de 3/10." },
        dayMildKept: { "Registro de dolor, \($0) \($1)/10: sin extras que lo carguen. Para todo lo que lo suba por encima de 3/10." },
        dayMatch: "Hoy hay partido: habla con tu entrenador antes de jugar.",
        dayMatchTomorrow: "Mañana hay partido: habla con tu entrenador antes de jugar.",

        statusEmergency: "Ayuda médica ahora",
        statusReferral: "Que lo revisen",
        statusHeadKnock: "Sin entrenar hasta la revisión",
        statusRest: "Hoy solo recuperación",
        statusMild: "Día más suave, para por encima de 3/10",
        statusMildKept: "Sin extras que lo carguen, para por encima de 3/10",
        statusMildCoach: "Habla con tu entrenador, para por encima de 3/10",

        morningQuestion: { "\($0) tras el entrenamiento de ayer: ¿como antes?" },
        morningSettled: "Sí, como antes",
        morningWorse: "No, peor",
        routineGuard: "Tienes dolor anotado. Para en cuanto pase de 3/10; mañana por la mañana el cuestionario te preguntará cómo está.",
        routineStop: "Parar: dolor por encima de 3/10",

        consentIntro: "Antes de tu primera entrada: qué guarda el registro de dolor y por qué. Son datos de salud, así que está desactivado hasta que aceptes.",
        consentRestoreIntro: "Esta copia de seguridad incluye un registro de dolor. Son datos de salud, así que solo vuelve si aceptas de nuevo. Si no, se restaura el resto de la copia sin el registro de dolor.",
        consentWhat: "Qué: la zona, cuánto duele, cómo y cuándo empezó, tus respuestas sí/no y tu nota.",
        consentWhy: "Para qué: para decirte cuándo ver a un profesional y para que las sugerencias de la app sean más suaves. Nada más.",
        consentWhere: "Dónde: solo en este iPhone y en la copia de seguridad de tu iPhone. Nunca se comparte con la comunidad ni con la liga, nunca se envía a herramientas de análisis.",
        consentBackup: "Copias de seguridad: el archivo de copia que creas en Ajustes lo incluye. El archivo no tiene contraseña, así que guárdalo en un lugar privado.",
        consentDelete: "Bórralo cuando quieras en Ajustes. Si retiras tu consentimiento, se borra todo el registro.",
        consentNotMedical: "Football Buddy es una app de fitness, no un producto sanitario. No puede decir qué pasa.",
        consentAgree: "Acepto",
        consentDecline: "Ahora no",
        settingsOn: { "Activado desde el \($0)" },
        settingsOff: "Desactivado",
        settingsStart: "Activar el registro de dolor",
        settingsEntries: { simplePlural($0, "1 entrada", "\($0) entradas") },
        settingsExport: "Exportar el registro de dolor (CSV)",
        settingsDelete: "Borrar el registro de dolor",
        settingsWithdraw: "Retirar el consentimiento y borrar",
        settingsFooter: "Se queda en este iPhone, en la copia de seguridad de tu iPhone y en las copias que crees. Nunca se comparte con la comunidad, la liga ni herramientas de análisis.",
        settingsDeleteConfirm: "Se borran de este iPhone todas las entradas de dolor. Las copias de seguridad guardadas no se tocan."
    )
}
