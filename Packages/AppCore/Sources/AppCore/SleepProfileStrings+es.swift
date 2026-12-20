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
        markNightNote: "Una noche marcada no cuenta para tu rango habitual, tu necesidad de sueño, tu hora habitual de despertar ni la regularidad. Dormir más para recuperarse es normal y nunca se cuenta en tu contra.",
        labelNightShift: "Turno de noche",
        labelUnusual: "Noche inusual",
        labelNone: "Sin marca",
        markedNight: { "Anoche \($0): marcada por ti, así que no se compara con tu habitual ni cuenta." },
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
        departureNote: "En un partido fuera, el plan de sueño mantiene entonces 3 horas entre despertarte y salir, si eso es antes que según la regla del saque inicial. Es una estimación, no una regla probada. No se añade ningún recordatorio.",
        planDeparture: { "Tu salida a las \($0) probablemente pide despertarte antes: el plan mantiene 3 horas entre despertar y salir, como antes de un saque inicial. Es una estimación, no una regla probada." },
        stagesNewAlgorithm: { major, date in "Desde el \(date) tu reloj tiene watchOS \(major), cuyo algoritmo de sueño probablemente difiere del anterior, así que el rango habitual de las fases vuelve a empezar." },
        stagesShow: "Mostrar las fases del sueño",
        stagesHide: "Ocultar las fases del sueño",
        matchDayOff: { list, line in capitalisedSentence("\(list) fuera de lo habitual, por eso por debajo de \(line).") }
    )
}
