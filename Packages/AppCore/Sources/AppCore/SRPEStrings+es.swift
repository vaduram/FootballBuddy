import Foundation

extension SRPEStrings {
    static let es = SRPEStrings(
        lateMark: "Añadido después",
        lateWhy: "¿Por qué? Una valoración dada más de 48 horas después de la sesión se marca, porque el recuerdo del esfuerzo se desvanece. En 38 adolescentes, la valoración dada a las 24 horas fue casi igual que la dada enseguida (r = 0,98); a las 72 horas ya no (r = 0,73). Un solo estudio, solo resumen: Scantlebury 2018. El límite de 48 horas es elección nuestra. La valoración sigue contando entera.",
        lateCount: { "Valoraciones añadidas después: \($0)" },
        unrecordedTitle: "¿Entrenaste sin el reloj?",
        unrecordedBody: "Una sesión sin registro falta en tu carga semanal. Añádela con su duración y lo dura que fue.",
        unrecordedPlanned: { "Sin registro del entrenamiento previsto: \($0)." },
        addSession: "Añadir una sesión",
        addSessionTitle: "Sesión sin el reloj",
        sessionStart: "Inicio",
        sessionLength: "Duración",
        sessionEffort: "¿Qué tan dura fue?",
        minutesValue: { "\($0) min" },
        byHand: "Añadida a mano, sin registro",
        returnShare: { "Los últimos 7 días son el \($0) % de tu semana habitual antes de la pausa." },
        hardDayOutside: "Día duro fuera del fútbol",
        hardDayOutsideNote: "Solo una nota para ti. No cambia ningún número ni ningún consejo."
    )
}
