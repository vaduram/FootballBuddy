import Foundation

extension SleepProfileStrings {
    static let es = SleepProfileStrings(
        sleepSettingsTitle: "Sueño",
        needQuestion: "¿Cuántas horas de sueño necesitas para despertar con energía?",
        needQuestionNote: "Tu respuesta es el punto de partida del plan de sueño hasta que la app tenga suficientes noches tuyas. Después se muestra junto al valor de tus noches cuando se separan una hora o más. El plan nunca baja de 7 ni pasa de 10 horas. Se queda en este iPhone y en tu propia copia de seguridad.",
        needNotSure: "No lo sé",
        needAnswered: "Tu necesidad de sueño es tu propia respuesta hasta que el reloj haya registrado una semana de tus noches.",
        needCheck: { answer, computed in "Tu respuesta: unas \(answer). Tus noches dan unas \(computed). El plan sigue tus noches." },
        worksShifts: "Trabajo por turnos",
        worksShiftsNote: "La regularidad se muestra entonces solo como información, nunca como objetivo. Marca las noches tras un turno de noche en el resumen del sueño: no cuentan para tu rango habitual.",
        markNightTitle: "Marcar una noche",
        markNightNote: "Una noche marcada no cuenta para tu rango habitual, tu necesidad de sueño, tu hora habitual de despertar ni la regularidad. Dormir más para recuperarse es normal y nunca se cuenta en tu contra. Una noche marcada de 6 horas o menos se sigue mostrando como noche corta.",
        labelNightShift: "Turno de noche",
        labelUnusual: "Noche inusual",
        labelNone: "Sin marca",
        markedNight: "Has marcado esta noche: no se compara con tus noches habituales y no cuenta para tu rango habitual.",
        regularityTitle: "Regularidad",
        regularityLearning: "Las horas medias aparecen tras una semana de noches registradas.",
        regularityAverages: { fall, wake in "En las últimas cuatro semanas sueles dormirte hacia las \(fall) y despertarte hacia las \(wake)." },
        regularityVariation: { "En las últimas doce semanas tu hora de dormirte varió unos \($0) min de una noche a otra (desviación típica)." },
        regularityVariationLater: "Cuánto varía tu hora de dormirte de una noche a otra aparece tras unas seis semanas de noches.",
        regularityLeftOut: "Las noches que marcaste no cuentan.",
        regularityNote: "Es información sobre tus propias noches, no un objetivo.",
        regularityShiftNote: "Tus horas siguen tus turnos y pueden variar mucho de una noche a otra. Es información, no un objetivo.",
        departureLabel: "Hora de salida",
        departureNone: "Sin indicar",
        departureNote: "En un partido fuera, el plan de sueño te despierta como tarde una hora antes de salir, si eso es antes que 3 horas antes del saque inicial. Esa hora es una estimación de la app, no una regla probada. No se añade ningún recordatorio.",
        planDeparture: { "Salida a las \($0): el plan cuenta con despertarte una hora antes. La hora para prepararte es una estimación; calcula más si la necesitas." },
        stagesNewAlgorithm: { major, date in "Desde el \(date) tu reloj tiene watchOS \(major), cuyo algoritmo de sueño probablemente difiere del anterior, así que el rango habitual de las fases vuelve a empezar." },
        stagesShow: "Mostrar las fases del sueño",
        stagesHide: "Ocultar las fases del sueño",
        matchDayOff: { list, line in capitalisedSentence("\(list) fuera de lo habitual, por eso por debajo de \(line).") }
    )
}
