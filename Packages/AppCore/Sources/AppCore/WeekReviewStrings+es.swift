import Foundation

extension WeekReviewStrings {
    static let es = WeekReviewStrings(
        title: "Tu semana",
        note: "Tus propios números frente a tus semanas habituales: una descripción de tu entrenamiento, no un veredicto.",
        sectionLoad: "Carga",
        sectionSessions: "Partidos y entrenamientos",
        sectionRecovery: "Preparación y sueño",
        sectionFitness: "Condición física",
        sectionPlan: "Plan de entrenamiento",
        sectionNextWeek: "Próxima semana",
        sectionHighlights: "Lo destacado",

        hardDays: { "\($0) \(simplePlural($0, "día duro", "días duros")) esta semana" },
        fatigueTitle: "Lunes por la mañana",

        matches: "Partidos",
        trainings: "Entrenamientos",
        minutes: "Minutos",
        distance: "Distancia",
        sprints: "Sprints",
        topSpeed: "Velocidad máxima",
        accelerations: "Aceleraciones",
        extrasDone: { "\($0) \(simplePlural($0, "extra hecho", "extras hechos"))" },
        noSessions: "Ninguna sesión registrada esta semana.",

        readinessMornings: "Preparación por la mañana",
        levelGreen: "Listo",
        levelOrange: "Más suave",
        levelRed: "Día suave",
        levelUnknown: "Sin datos",
        sleepAverage: { "\($0) por noche de media (\($1) \(simplePlural($1, "noche", "noches")))" },
        sleepUsual: { "normalmente \($0)" },
        sleepNone: "Sin datos de sueño esta semana.",

        gateMovesOn: { "Hiciste el \($0) % de la semana del plan y tu preparación aguantó: la próxima semana el plan avanza." },
        gateTooLittle: { "La semana del plan llegó al \($0) % (avanza desde el \(PlanningNumbers.completionPercent) %): la próxima semana repite su nivel." },
        gateRedDays: { "\($0) \(simplePlural($0, "mañana", "mañanas")) con varias señales de preparación fuera de lo habitual: la próxima semana repite su nivel." },
        gateEffort: { "Tus entrenamientos se sintieron como un \($0) en lugar de tu \($1) habitual de 10: la próxima semana repite su nivel." },

        nextWeekEmpty: "No hay partido ni entrenamiento del equipo la próxima semana.",
        matchNoOpponent: "Partido",
        openWeekPlan: "Sugerencias día a día",

        highlightTopSpeed: { "Nueva velocidad máxima: \($0)" },
        highlightLongestSprint: { "Sprint más largo hasta ahora: \($0)" },
        highlightPlan: "Semana del plan cumplida: el plan avanza",
        highlightActiveWeeks: { "\($0) \(simplePlural($0, "semana seguida", "semanas seguidas")) con fútbol" },
        highlightCheckIns: "Check-in matutino todos los días",
        highlightWarmUps: { "Calentamiento FIFA 11+ \($0) \(simplePlural($0, "vez", "veces"))" },
        highlightSleep: { $0 == 1 ? "7 horas o más en 1 noche" : "7 horas o más en las \($0) noches" },

        loadValue: { "carga \($0)" },
        usual: { "normalmente \($0)" },

        notificationBody: "De lunes a domingo de un vistazo, y lo que trae la próxima semana.",
        reminderToggle: "Resumen semanal",
        reminderFollows: { "Este domingo a las \($0): después de tu última sesión de la semana. Cambia la hora para fijarla tú." },
        reminderAutomatic: "Después de mi última sesión",
        reminderFooter: "Domingo por la tarde: tu semana en números y lo que trae la próxima semana."
    )
}
