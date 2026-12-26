import Foundation

private func nights(_ n: Int) -> String { "\(n) \(simplePlural(n, "noche", "noches"))" }

extension SleepStageStrings {
    static let es = SleepStageStrings(
        awake: "Despierto",
        rem: "REM",
        core: "Ligero",
        deep: "Profundo",
        awakeInSentence: "tiempo despierto",
        remInSentence: "sueño REM",
        coreInSentence: "sueño ligero",
        deepInSentence: "sueño profundo",

        minutes: { "\($0) min" },
        share: { "\($0) % del sueño" },
        usual: { "normalmente \($0)–\($1)" },
        firstHalf: { "el \($0) % en la primera mitad de la noche" },
        weekAbove: { "Últimas 7 noches: más de lo habitual (mediana \($0))" },
        weekBelow: { "Últimas 7 noches: menos de lo habitual (mediana \($0))" },
        shorterNights: { "Esas noches también fueron más cortas (mediana \($0), normalmente \($1)). Una noche más corta quita sobre todo sueño REM y ligero (Brunner 1990, experimento)." },
        intro: "Anoche, según la estimación de tu dispositivo. Toca una fase para ver para qué sirve y qué la favorece.",
        accuracyNote: "Las fases se estiman a partir del movimiento, con mucha menos precisión que la duración total del sueño; el sueño profundo suele salir más corto que en un laboratorio del sueño. Una noche dice poco, así que la app solo compara tus propias noches del mismo dispositivo.",
        estimateNote: "Las fases son una estimación aproximada a partir del movimiento.",
        gaugeNote: "Banda: lo normal. Punto: anoche.",

        learning: { "Tu rango habitual por fase aparecerá tras \($0) \($0 == 1 ? "noche más" : "noches más") con fases." },
        noStages: "Anoche no tiene fases del sueño en Apple Salud, solo la duración total. Las fases vienen del Apple Watch con watchOS 9 o posterior y de algunos otros dispositivos. Todo lo demás de esta página funciona sin ellas.",
        noStagesSource: { "Tus noches de \($0) no tienen fases del sueño en Apple Salud, solo la duración total. Las fases vienen del Apple Watch con watchOS 9 o posterior y de algunos otros dispositivos. Todo lo demás de esta página funciona sin ellas." },
        noStagesLastNight: "Anoche no se registraron fases del sueño, solo la duración total. El Apple Watch registra fases solo si duermes más de 3 horas.",

        shorter: { "\($0) min más corto" },
        longer: { "\($0) min más largo" },
        patternHeavyDrinks: { "Tras 3 copas o más, tu \($0) fue \($1) que tras las noches sin alcohol (\($2) frente a \(nights($3)))." },
        patternDrinks: { "Tras las noches con alcohol, tu \($0) fue \($1) que tras las noches sin él (\($2) frente a \(nights($3)))." },
        patternEveningMatch: { "Tras los partidos por la noche, tu \($0) fue \($1) que en otras noches (\($2) frente a \(nights($3)))." },
        patternMatch: { "Tras los días de partido, tu \($0) fue \($1) que en otras noches (\($2) frente a \(nights($3)))." },
        patternCaffeine: { "Tras la cafeína tarde, tu \($0) fue \($1) que sin ella (\($2) frente a \(nights($3)))." },

        awakeSummary: "Despertares breves después de dormirte.",
        awakeWhat: "Despertarse brevemente por la noche es normal y a menudo no se recuerda. En laboratorios del sueño, adultos sanos de 20 a 50 años pasaron despiertos alrededor de media hora después de dormirse por primera vez, algo más con cada década de edad. Tu reloj solo cuenta el tiempo entre dormirte y despertarte del todo, y se le escapa una parte.",
        awakeHelps: [
            "Un dormitorio que no sea caluroso ni húmedo (Okamoto-Mizuno 2012, revisión).",
            "Cafeína solo más temprano en el día (Gardiner 2023, metaanálisis).",
        ],
        awakeDisrupts: [
            "Cafeína por la tarde o la noche: de media 12 min más despierto tras dormirte (Gardiner 2023, metaanálisis).",
            "Calor en el dormitorio (Okamoto-Mizuno 2012, revisión).",
            "Alcohol: la segunda mitad de la noche es más inquieta (Ebrahim 2013, revisión).",
        ],
        awakeEvidence: "Fuerte en que los despertares breves son normales y en que la cafeína añade tiempo despierto; moderada para el calor. Fuentes: Apple 2025, Robbins 2024 y Boulos 2019 (datos de laboratorio), Gardiner 2023, Okamoto-Mizuno 2012.",
        remSummary: "La fase de los sueños, sobre todo en la segunda mitad de la noche.",
        remWhat: "En el sueño REM tus músculos están relajados, los ojos se mueven rápido y el cerebro está casi tan activo como despierto. Los periodos REM más largos llegan hacia la mañana, así que una noche acortada por un despertador temprano pierde sobre todo REM; tras una noche corta, el REM se recupera en la noche o las dos noches siguientes. Los investigadores creen que el REM ayuda a la memoria y a procesar las emociones, pero sigue siendo una hipótesis.",
        remHelps: [
            "Una noche completa con tu hora habitual de levantarte: la mayor parte del REM llega en las últimas horas (Brunner 1990, experimento).",
            "Poco o nada de alcohol por la noche (Gardiner 2025, metaanálisis).",
            "Cuando puedas, terminar el entrenamiento duro al menos 2 horas antes de dormir: en los estudios el sueño no se alteró (Frimpong 2021, metaanálisis).",
        ],
        remDisrupts: [
            "Alcohol: el REM llega más tarde y hay menos, desde unas 2 copas y más con cada una (Gardiner 2025, metaanálisis).",
            "Acortar la noche (Brunner 1990, experimento).",
            "Entrenamiento duro que termina poco antes de dormir: de media algo menos de REM (Frimpong 2021, metaanálisis).",
            "Leer durante horas en una tableta luminosa antes de dormir: menos REM, y más tarde (Chang 2015, experimento pequeño).",
        ],
        remEvidence: "Fuerte en que el alcohol y las noches cortas reducen el REM; moderada para el entrenamiento duro tardío; baja para su papel exacto en la memoria y las emociones. Fuentes: Gardiner 2025, Brunner 1990, Frimpong 2021, Chang 2015, Walker y van der Helm 2009.",
        coreSummary: "Sueño ligero, la mayor parte de la noche.",
        coreWhat: "«Core» es el nombre que Apple da al sueño ligero (fases N1 y N2). Suele ser más de la mitad de la noche y es sueño normal, no de menor calidad. Breves ráfagas de actividad cerebral en él, los husos del sueño, van unidas al aprendizaje de movimientos en estudios de laboratorio, pero una revisión de 34 estudios no encontró pruebas de que el sueño en sí mejore el aprendizaje motor. Los relojes colocan aquí minutos mal reconocidos de las otras fases, así que el sueño ligero parece más largo de lo que es.",
        coreHelps: [
            "Una noche completa: una noche corta quita sueño ligero junto con REM (Brunner 1990, experimento).",
        ],
        coreDisrupts: [
            "Acortar la noche (Brunner 1990, experimento).",
            "Cafeína tarde: más del sueño más ligero y más despertares (Gardiner 2023, metaanálisis).",
        ],
        coreEvidence: "Fuerte en que el sueño ligero es la fase más larga y en que las noches cortas lo reducen; baja en que tener más signifique aprender mejor la técnica. Fuentes: Apple 2025, Brunner 1990, Walker 2002, Pan y Rickard 2015 (metaanálisis).",
        deepSummary: "La fase más profunda, sobre todo en la primera mitad de la noche.",
        deepWhat: "El sueño profundo (sueño de ondas lentas, fase N3) es la fase de la que más cuesta despertar y llega sobre todo en las primeras horas de la noche. Con él llega la mayor liberación nocturna de hormona del crecimiento. Que el sueño profundo acelere la recuperación muscular es una hipótesis que no se ha demostrado en deportistas. Tras una noche corta, el cuerpo protege primero el sueño profundo y lo recupera la noche siguiente.",
        deepHelps: [
            "Tiempo suficiente para dormir: el sueño profundo se protege y se recupera tras una noche corta (Brunner 1990, experimento).",
            "Ejercicio, también por la tarde-noche: de media algo más de sueño profundo (Stutz 2019, metaanálisis).",
            "Un dormitorio que no sea caluroso ni húmedo (Okamoto-Mizuno 2012, revisión).",
        ],
        deepDisrupts: [
            "Cafeína tarde en el día: de media 11 min menos de sueño profundo y 45 min menos de sueño en total. Una estimación de modelo da unas 9 horas antes de dormir para un café (unos 107 mg) y unas 13 horas para una bebida preentreno (unos 220 mg); una dosis grande puede alterar el sueño incluso 12 horas antes (Gardiner 2023, metaanálisis; Gardiner 2025, ensayo).",
            "Calor con humedad en el dormitorio (Okamoto-Mizuno 2012, revisión).",
            "El alcohol añade sueño profundo al principio de la noche pero altera la segunda mitad (Ebrahim 2013, revisión).",
        ],
        deepEvidence: "Fuerte en que el sueño profundo llega pronto y se recupera tras dormir poco, y en su relación con la hormona del crecimiento; baja en que repare los músculos. Fuentes: Brunner 1990, Van Cauter 2000, Gardiner 2023, Stutz 2019, Halson 2014.",
        accuracy: "El Apple Watch estima las fases a partir del movimiento de tu muñeca y de tu respiración, no de las ondas cerebrales. En estudios de laboratorio mostró el sueño profundo 25–43 min más corto y el ligero 45–59 min más largo que un laboratorio del sueño; en una sola noche el error puede ser de una hora o más. Otros dispositivos se equivocan en otras direcciones. Compara semanas de noches del mismo dispositivo, no noches sueltas (Apple 2025, Robbins 2024, Schyvens 2025)."
    )
}
