import Foundation

private func hardDays(_ n: Int) -> String { "\(n) \(simplePlural(n, "día duro", "días duros"))" }

extension LoadStrings {
    static let es = LoadStrings(
        reasonStreakLight: { "\(hardDays($0)) seguidos (\($1)): hoy, solo suave." },
        reasonStreakRecovery: { "Toca un día de descanso: \(hardDays($0)) seguidos (\($1)). Moverse con calma está bien." },
        reasonFatigueLight: { "Tus últimas sesiones aún dejan cerca del \($0) % del cansancio de la mañana después de un partido típico: hoy, solo suave." },
        reasonFatigueRecovery: { "Toca un día de descanso: tras tus últimas sesiones estás tan cansado como la mañana después de un partido, o más (\($0) %)." },
        reasonLegsLight: { "Tus piernas aún cargan cerca del \($0) % de la carrera rápida y las aceleraciones de la mañana después de un partido típico: hoy, solo suave." },
        reasonLegsRecovery: { "Toca un día de descanso: tus piernas cargan tanta carrera rápida como la mañana después de un partido, o más (\($0) %)." },
        reasonCoping: "Todas tus señales de disposición están normales, así que basta una sesión suave en lugar de descansar.",
        reasonSignOff: "Con una señal de disposición fuera de lo normal además, tómate un día de recuperación.",
        reasonMatchAfterStreak: { "\(hardDays($0)) seguidos antes del partido de hoy: mañana, descanso." },

        reasonTopUp: { "Ayer jugaste \($0) \(simplePlural($0, "minuto", "minutos")): hoy puedes hacer una sesión extra opcional con esfuerzo moderado." },
        reasonTeamAfterMatch: "Entrenamiento de equipo dos días después del partido: ve, con un esfuerzo propio moderado.",
        reasonTeamHardDay: "El entrenamiento de equipo de hoy es la sesión más dura de tu semana.",
        reasonTeamNormalDay: "El entrenamiento de equipo de hoy es una sesión normal, no la más dura de la semana.",
        reasonFreeDay: "Hoy no hay entrenamiento de equipo: una sesión opcional con esfuerzo moderado, o descanso.",
        reasonNoPlanKnown: "No se conoce ningún partido ni horario de entrenamientos, así que hoy es un día moderado. Añádelos para un plan más preciso.",
        reasonUsualHardWeekday: "Este día de la semana suele ser tu entrenamiento más duro.",
        reasonMatchInDaysPlain: { "Partido en \($0) \(simplePlural($0, "día", "días"))\($1)." },
        reasonTeamOwnEffort: { "En el entrenamiento de equipo mantén tu propio esfuerzo en torno a \($0)–\($1) de 10: sáltate el ejercicio o el juego más duro, hoy nada extra, y díselo a tu entrenador." },
        reasonTeamRecovery: "Si vas al entrenamiento de equipo, haz el calentamiento y el resto muy suave; hoy nada extra.",
        weekdays: ["dom", "lun", "mar", "mié", "jue", "vie", "sáb"],
        dayWithMatch: { "\($0) partido" },

        hardMinutesRange: { "con \($0)–\($1) minutos duros" },
        hardMinutesMax: { "no más de \($0) minutos duros" },
        hardMinutesBursts: { "no más de \($0) minutos duros, en tramos cortos" },
        hardMinutesNone: "ningún minuto duro",
        highSpeedRange: { "carrera rápida \($0)–\($1) de un partido típico" },
        highSpeedMax: { "carrera rápida hasta \($0) de un partido típico" },
        budgetLowered: { "Más bajo que este tipo de día por sí solo: con los entrenamientos de equipo que aún quedan, esta semana llegaría a unos \($0) frente a tus \($1) habituales." },
        fatigueLowered: "Rebajado por los días duros que llevas.",

        hardDaysTitle: "Días duros",
        hardDaysWeek: { "\(hardDays($0)) en los últimos 7 días" },
        hardDaysUsual: { "normalmente \($0)" },
        hardDaysStreak: { "\($0) seguidos hasta ayer" },
        ledgerNote: "La carga cuenta cuánto entrenaste; los días duros, con qué intensidad. Cuatro sesiones suaves pueden sumar la carga de dos duras, pero no te cansan igual ni mantienen tu velocidad igual.",
        noHardDays: "Nada duro en los últimos 7 días: una sesión dura mantiene tu velocidad y tu forma.",
        manyHardDays: { "Más días duros de lo habitual (\($0), normalmente \($1)), aunque la carga parezca normal." },
        manyHardDaysLoadHigh: { "Más días duros de lo habitual (\($0), normalmente \($1)), y la carga también está muy por encima de lo habitual." },
        manyHardDaysPlain: { "Más días duros de lo habitual (\($0), normalmente \($1))." },
        freshnessLine: { "Cansancio restante: cerca del \($0) % de la mañana después de tu partido típico." },
        freshnessLow: "Cansancio restante: bajo, estás fresco.",
        freshnessTypical: "Según tiempos de recuperación típicos, hasta que la app aprenda los tuyos con los check-ins de la mañana.",
        freshnessPersonal: { "Tiempos de recuperación ajustados a tus \($0) check-ins tras días de entrenamiento." },

        sessionRated: { "Carga \($0): esfuerzo \($1) × \($2) min." },
        sessionFromHeartRate: { "Carga de unos \($0), estimada por la frecuencia cardiaca: valora el esfuerzo para más precisión." },
        sessionFromHeartRateApprox: { "Carga de unos \($0), aproximada, estimada por la frecuencia cardiaca de la muñeca: valora el esfuerzo para más precisión." },
        sessionFromDuration: { "Carga de unos \($0), estimada por la duración: valora el esfuerzo para más precisión." },
        sessionHardMinutes: { "\($0) minutos duros supusieron el \($1) % de la carga cardiaca." },
        sessionNoHardMinutes: "Ningún minuto duro según la frecuencia cardiaca.",
        sessionHighSpeed: { "Carrera rápida: \($0) de tu partido típico." },
        sessionHighSpeedTypical: { "Carrera rápida: \($0) de un partido amateur típico (el tuyo tras tres partidos)." },
        sensorOptical: "La carga cardiaca desde la muñeca es aproximada: el sensor es menos exacto a alta intensidad.",
        sensorOpticalWhy: "Los errores de la frecuencia cardiaca crecen en la carga: con el mismo sensor ECG en un chaleco en vez de una banda de pecho, un error del 3,3 % en la frecuencia cardiaca pasó a un 9,0 % en la carga cardiaca, el TRIMP (Parak 2021, un estudio del fabricante del sensor). La valoración del esfuerzo sigue siendo el número principal de la carga.",
        restingAssumed: "La frecuencia cardiaca en reposo se toma como 60 lpm hasta que Salud tenga dos semanas de datos.",

        metrics: { LoadStrings.spanishMetrics($0) },
        dayAdviceAddendum: { "Días duros seguidos: desde \($0), o con un cansancio restante cercano a la mañana después de un partido, el día es como mucho suave; desde \($1), o con más cansancio que tras un partido, se convierte en día de recuperación. Sin un partido cerca, el entrenamiento de equipo más duro es el día principal, los demás son sesiones normales y los días libres son opcionales. En días de equipo la sugerencia dice con qué intensidad ir; nunca sustituye la sesión del entrenador." },
        extrasRestDay: "Toca descanso tras tus días duros: como mucho, movilidad hoy.",
        extrasNoHard: "Ni gimnasio ni intervalos hoy y mañana: deja que los días duros se asienten primero."
    )

    static func spanishMetrics(_ limits: StreakLimits = .typical) -> [MetricExplanation] {
        let n = LoadGuideNumbers.self
        return [
            MetricExplanation(
                id: "heartRateLoad",
                title: "Carga cardiaca y minutos duros",
                summary: "No todos los minutos pesan igual: la frecuencia cardiaca muestra qué minutos de una sesión fueron duros.",
                what: "Con tu frecuencia cardiaca, la app pondera cada segundo de una sesión: cuanto más alta está entre tu frecuencia en reposo y la máxima, más cuenta ese minuto. Los minutos duros están por encima del \(n.hardReservePercent) % de ese rango. Con GPS, la carrera rápida (desde 19,8 km/h) y las aceleraciones se comparan con tu partido típico.",
                why: "Esfuerzo × minutos es una media de toda la sesión, así que 30 minutos de táctica y 20 de carrera física se mezclan. En la ponderación cardiaca, un minuto al 90 % del rango cuenta casi cuatro veces más que uno al 50 %. La carrera rápida es lo que más cansa las piernas, y la valoración del esfuerzo solo la recoge en parte.",
                howItWorks: "Esfuerzo × minutos sigue siendo la carga principal. Una sesión sin valoración recibe una estimación a partir de la frecuencia cardiaca, con tu propia relación entre esfuerzo × minutos y carga cardiaca (el valor central de tus sesiones valoradas con frecuencia cardiaca, en cuanto haya \(LoadCalibration.minimumRatioSessions); antes, un valor típico), y queda marcada como estimada. Sin frecuencia cardiaca, la estimación sale de la duración. La frecuencia cardiaca solo cuenta con pocos huecos y sin picos imposibles. La frecuencia en reposo viene de Apple Salud (60 lpm hasta que tenga \(LoadCalibration.restingMinimumDays) días).",
                whatToDo: "Sigue valorando tu esfuerzo: sigue siendo el número más fiable. Si entrenas con zonas o intervalos o haces la prueba de forma física, con una banda de pecho o un sensor óptico de brazo los minutos duros son más exactos que con la muñeca; para todo lo demás basta el reloj.",
                limits: "El sensor de muñeca es menos exacto a alta intensidad, justo en los minutos que más cuentan, y el calor sube la frecuencia cardiaca. El GPS del reloj mide de menos los sprints cortos y las aceleraciones, así que compárate solo contigo, con el mismo dispositivo. La ponderación es una fórmula general, no tu propia curva medida en laboratorio.",
                evidence: "Sólida para esfuerzo × minutos. La ponderación cardiaca es una fórmula publicada, y sumarla muestra a muestra sigue un método publicado. Los umbrales y la comparación con el partido son valores por defecto de la app."
            ),
            MetricExplanation(
                id: "freshness",
                title: "Cansancio restante",
                summary: "Cuánto de tus últimas sesiones llevas todavía encima, comparado con la mañana después de un partido típico.",
                what: "Cada sesión deja un cansancio que se va en los días siguientes. La app suma lo que queda esta mañana y lo compara con la mañana después de tu partido típico: 100 % significa más o menos tan cansado como tras un partido.",
                why: "Recuperarse lleva cerca de un día tras un entrenamiento suave, al menos dos tras uno duro y tres o más tras un partido. Por eso dos o tres días duros seguidos se suman, aunque cada uno por separado estuviera bien.",
                howItWorks: "Lo que queda se reduce a la mitad en unas \(n.halfLife(.easy)) horas tras una sesión suave, \(n.halfLife(.moderate)) horas tras una moderada y \(n.halfLife(.hard)) horas tras una dura; la carrera rápida y las aceleraciones se van más despacio (\(n.mechanicalHalfLife) horas). Desde el \(n.lightPercent) %, la sugerencia de hoy es como mucho suave; desde el \(n.recoveryPercent) %, un día de recuperación, salvo que todas tus señales de disposición estén normales. Tras \(FatigueCalibration.minimumCheckIns) check-ins en mañanas después de entrenar, la app ajusta tu velocidad de recuperación a tus respuestas.",
                whatToDo: "Úsalo para colocar tus sesiones duras: tras dos días duros, uno suave deja que el cansancio baje. Rellena el check-in de la mañana para que la app aprenda lo rápido que te recuperas.",
                limits: "Los tiempos de recuperación vienen de estudios, sobre todo con jugadores entrenados y profesionales, no de tu cuerpo, hasta que la app aprende de tus check-ins. Entrenar sin el reloj y las sesiones sin valorar te hacen parecer más fresco de lo que estás. Describe el cansancio; no predice lesiones.",
                evidence: "Moderada para cuánto dura la recuperación; baja para los tiempos y umbrales exactos, que son valores por defecto de la app."
            ),
            MetricExplanation(
                id: "hardDays",
                title: "Días duros",
                summary: "Lo dura que fue tu semana, contado aparte de cuánto entrenaste.",
                what: "Un día es duro con un partido de \(Int(HardDays.matchMinutes)) minutos o más, una sesión con esfuerzo \(HardDays.hardEffort) o más de al menos \(Int(HardDays.hardEffortMinutes)) minutos, o una carga del día de al menos el \(n.matchSharePercent) % de tu partido típico. También cuentan \(Int(HardDays.heartRateHardMinutes)) minutos duros o más según la frecuencia cardiaca, con o sin valoración del esfuerzo.",
                why: "Cuatro sesiones suaves pueden sumar la misma carga que dos duras, pero no te cansan igual ni mantienen tu velocidad y tu forma igual. Por eso la app lleva dos cuentas: la carga para cuánto y los días duros para con qué intensidad.",
                howItWorks: "Días duros seguidos: desde \(limits.light), la sugerencia de hoy es como mucho suave; desde \(limits.recovery), toca un día de descanso. Estos límites salen del modelo de cansancio restante, así que ambos nunca se contradicen, y se mueven un día cuando la app ha aprendido lo rápido que te recuperas. En un día de entrenamiento de equipo la app nunca te dice que lo saltes: te dice con qué intensidad ir y si añadir algo.",
                whatToDo: "Días duros, duros, y días suaves, suaves. Si el entrenador hace una sesión dura un día en que la app sugiere suave, entrena, pero sáltate el ejercicio más duro y lo extra.",
                limits: "Ningún estudio ha probado una regla como «descanso tras tres días duros» en el fútbol amateur; es un valor prudente sacado de la investigación sobre recuperación. Los partidos y sesiones que no grabaste no cuentan.",
                evidence: "Moderada en que para el cansancio y la forma importa más la intensidad que el volumen; baja para la definición y los límites exactos, que son valores por defecto de la app."
            ),
        ]
    }
}
