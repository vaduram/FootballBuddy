import Foundation

/// "y" and "o" become "e" and "u" before an i- or o-sound: "u 80 g", "u 11 g".
private func listES(_ items: [String], _ word: String) -> String {
    guard items.count > 1, let last = items.last else { return items.first ?? "" }
    let joiner = word == "o" && (last.hasPrefix("8") || last.hasPrefix("11 ")) ? "u" : word
    return items.dropLast().joined(separator: ", ") + " \(joiner) " + last
}

extension NutritionStrings {
    static let es = NutritionStrings(
        titleAfterTraining: "Después del entrenamiento",
        titleAfterMatch: "Después del partido",
        nextInHours: { "Próxima sesión en aprox. \($0) \(simplePlural($0, "hora", "horas"))" },
        nextTomorrowMorning: "Próxima sesión mañana por la mañana",
        nextTomorrow: "Próxima sesión mañana",
        nextInDays: { "Próxima sesión en \($0) \(simplePlural($0, "día", "días"))" },
        carbsLabel: "Hidratos de carbono",
        proteinLabel: "Proteínas",
        mealLabel: "En las próximas 2 horas",
        breakfastLabel: "Mañana por la mañana",
        examplesLabel: "Por ejemplo",
        fluidLabel: "Líquidos",
        saltLabel: "Sal",
        alcoholLabel: "Alcohol",
        sleepLabel: "Sueño",
        hourlyUntilNext: { "Unos \($0)–\($1) g cada hora hasta tu próxima sesión, en tentempiés pequeños." },
        hourlyForHours: { "Unos \($0)–\($1) g cada hora durante las próximas \($2) \(simplePlural($2, "hora", "horas")), en tentempiés pequeños; después, tus comidas de siempre." },
        hourlyAlternative: { "¿Es demasiado? \($0) g de hidratos con \($1)–\($2) g de proteínas por hora también sirve." },
        hourlySnacks: "Un tentempié pequeño con hidratos cada hora hasta tu próxima sesión: un plátano, pan o un vaso de leche.",
        meal: { "Una comida con unos \($0) g de hidratos y \($1)–\($2) g de proteínas." },
        mealPlate: { "Una comida con proteínas y alimentos ricos en almidón (arroz, pasta, patatas o pan) en \($0)." },
        usualMeals: { "Sin prisa antes de tu próxima sesión: tus comidas de siempre recargan las reservas. Alimentos ricos en almidón (arroz, pasta, patatas o pan) en \($0) en cada comida." },
        plate: { share in
            switch share {
            case .quarter: "aproximadamente un cuarto del plato"
            case .third: "aproximadamente un tercio del plato"
            case .half: "aproximadamente la mitad del plato"
            }
        },
        dailyGrams: { days, low, high in
            switch days {
            case .today: "Hoy, unos \(low)–\(high) g en total."
            case .tomorrow: "Mañana, unos \(low)–\(high) g en total."
            case .todayAndTomorrow: "Hoy y mañana, unos \(low)–\(high) g al día."
            }
        },
        firstMeal: { "Empieza en las próximas 2 horas con una comida de unos \($0) g." },
        dailyPlate: { days, plate in
            switch days {
            case .today: "Hoy: alimentos ricos en almidón (arroz, pasta, patatas o pan) en \(plate) en cada comida."
            case .tomorrow: "Mañana: alimentos ricos en almidón (arroz, pasta, patatas o pan) en \(plate) en cada comida."
            case .todayAndTomorrow: "Hoy y mañana: alimentos ricos en almidón (arroz, pasta, patatas o pan) en \(plate) en cada comida."
            }
        },
        proteinGrams: { "\($0)–\($1) g en cada una de 3–4 comidas al día, unos \($2)–\($3) g en total. Una de las comidas poco antes de dormir." },
        proteinPlain: { "\($0)–\($1) g en cada una de 3–4 comidas al día, una de ellas poco antes de dormir. Unos \($2) g son \($3)." },
        proteinEveryMeal: "Algo de proteína en cada comida, una de ellas poco antes de dormir: carne, pescado, huevos, yogur o leche.",
        breakfast: { "1–2 horas antes del entrenamiento, un desayuno ligero con unos \($0) g de hidratos." },
        breakfastPlain: "1–2 horas antes del entrenamiento, un desayuno ligero, por ejemplo copos de avena con leche y un plátano.",
        typicalSweat: { "En \($0) \(simplePlural($0, "minuto", "minutos")), los jugadores suelen sudar \($1)." },
        hotNote: "Con calor suele ser más.",
        coolNote: "Vale incluso con tiempo fresco.",
        drinkWithMeals: "Bebe con las comidas y entre ellas hasta que la orina sea clara; no hace falta beber grandes cantidades por si acaso.",
        learnOwnLoss: "Cuánto pierdes tú lo sabrás si te pesas antes y después de una sesión.",
        learnOwnLossTurnOn: "Cuánto pierdes tú lo sabrás si te pesas antes y después de una sesión (Ajustes → Mediciones corporales).",
        ownLoss: { "Según tus pesadas anteriores, en esta sesión perdiste unos \($0) de líquido." },
        noRushDrink: "Tu próxima sesión es dentro de más de un día: bastan tus comidas y bebidas de siempre.",
        unknownNextDrink: "Aún no hay próxima sesión prevista: bastan tus comidas y bebidas de siempre.",
        smallLossDrink: "Es demasiado poco para necesitar bebida extra: bebe con tus comidas como siempre.",
        weighInDrinksNote: "Lo que bebas durante la sesión o antes de la segunda pesada hace que la pérdida parezca menor.",
        saltNote: "La comida salada ayuda a tu cuerpo a retener lo que bebes.",
        alcoholNote: "Las cantidades grandes de alcohol frenan la recuperación de los músculos y la rehidratación. Si bebes, come y toma agua primero.",
        caffeineNote: "Hoy ya sin café ni bebidas energéticas: la cafeína tan cerca de la hora de dormir puede acortar el sueño.",
        portion: { food, n in
            switch food {
            case .rice: "\(n) g de arroz cocido"
            case .pasta: "\(n) g de pasta cocida"
            case .potatoes: "\(n) g de patatas cocidas"
            case .bread: "\(n) g de pan"
            case .oats: "\(n) g de copos de avena"
            case .banana: "\(n) \(simplePlural(n, "plátano", "plátanos"))"
            case .milk: "\(n) ml de leche"
            case .chicken: "\(n) g de pechuga de pollo"
            case .eggs: "\(n) \(simplePlural(n, "huevo", "huevos"))"
            case .greekYogurt: "\(n) g de yogur griego"
            }
        },
        and: { listES($0, "y") },
        or: { listES($0, "o") },
        mealTotals: { "\($0) (\($1) g de hidratos, \($2) g de proteínas)" },
        orExample: { "O \($0)" },
        notHungry: { "¿Sin hambre? \($0)" },
        breakfastExample: { "Desayuno: \($0)" },
        hourlyExample: { "Cada hora: \($0)" },
        massCheck: "¿Tu peso aproximado en Ajustes sigue siendo correcto? Lo indicaste hace más de 3 meses.",
        footerMass: "Según las recomendaciones de la UEFA (2021) y el ACSM (2016), para tu peso aproximado. Consejo general para deportistas sin problemas de salud, no es consejo médico.",
        footerPlain: "Según las recomendaciones de la UEFA (2021) y el ACSM (2016). Consejo general para deportistas sin problemas de salud, no es consejo médico.",
        whyLink: "¿Por qué estas cantidades?",
        whyTitle: "Por qué estas cantidades",
        whyRulesTitle: "Cómo se calculan las cantidades",
        whyRules: [
            "Las recomendaciones para deportistas dan los hidratos y las proteínas en gramos por kilo de peso. Football Buddy usa tu peso aproximado redondeado a 5 kg, de tu báscula o de Ajustes, y muestra solo los gramos.",
            "Próxima sesión en menos de 8 horas: 1–1,2 g de hidratos por kg cada hora durante 4 horas como máximo, o 0,8 g/kg con 0,2–0,4 g/kg de proteínas (ACSM 2016; ISSN 2017).",
            "De 8 a 24 horas: la siguiente comida en las 2 horas siguientes con alrededor de 1 g/kg de hidratos y 0,3–0,4 g/kg de proteínas; antes de una sesión por la mañana, un desayuno con alrededor de 1 g/kg 1–2 horas antes (nuestra elección dentro de los 1–4 g/kg del ACSM 2016).",
            "Más de un día: tus comidas de siempre recargan las reservas; el total del día importa más que el momento (ACSM 2016).",
            "Hidratos al día: 3–5 g/kg en un día ligero (ACSM 2016), 3–6 g/kg con alrededor de una hora de entrenamiento si juegas un partido a la semana (UEFA 2021: puede bastar, datos de jugadores de élite), 6–8 g/kg el día de partido, el día anterior, los días con dos sesiones y el día después de al menos 60 minutos jugados solo si tu próximo partido es en menos de 72 horas (UEFA 2021; las 72 horas son nuestra elección). La tarjeta muestra el total del día solo esos días.",
            "Proteínas: 0,3–0,4 g/kg por comida, 3–4 comidas al día, la primera en las 2 horas siguientes y una antes de dormir; 1,2–2,0 g/kg al día bastan a la mayoría de deportistas (ACSM 2016; ISSN 2017; UEFA 2021). Sin peso: 20–30 g por comida.",
            "Líquidos: 1,25–1,5 l por cada kilo perdido entre dos pesadas (ACSM 2016). Sin pesarse: los futbolistas sudan de media 0,94 ± 0,38 l por hora (Barnes 2019), y los jugadores de un mismo equipo se diferenciaron 2,5 veces en la misma sesión (Maughan 2005), por eso el rango sigue siendo amplio. Tras 3 sesiones con pesada, Football Buddy usa tu propia pérdida por hora.",
            "El sudor lleva alrededor de 1 g de sodio por litro; la comida salada ayuda a retener el agua (ACSM 2016).",
            "Sin cifras de energía: los relojes estiman el gasto de energía con errores de más del 20 % (Shcherbina 2017).",
        ],
        whyAlcohol: "Alcohol: alrededor de 1–1,5 g por kg (4–6 cervezas de 0,5 l con 75 kg) frenó la recuperación muscular en estudios pequeños de laboratorio; alrededor de 0,5 g/kg no tuvo efecto (Barnes 2010, 2011; Parr 2014). UEFA 2021: como mucho 2 unidades de vez en cuando.",
        whyCaffeine: "En un ensayo, una taza de café (unos 100 mg de cafeína) no cambió el sueño ni siquiera 4 horas antes de dormir. Una dosis grande (400 mg) retrasó el inicio del sueño incluso 12 horas antes, y los participantes no lo notaron (Gardiner 2025, solo hombres).",
        whyMinor: [
            "Con menos de 18 años, Football Buddy no muestra cantidades por kilo ni nada sobre alcohol o cafeína: en su lugar, el plato y alimentos sencillos.",
            "Alimentos ricos en almidón en parte de cada plato, más los días de partido; proteínas en cada comida, la primera en las 2 horas después del entrenamiento (Sports Dietitians Australia 2014; IOC 2010).",
            "Líquidos: bebe con las comidas hasta que la orina sea clara. Pesarte antes y después de una sesión muestra tu propia pérdida en porcentaje.",
        ],
        whyFoodsTitle: "A qué equivalen los gramos",
        foods100Carbs: { "100 g de hidratos: \($0)." },
        foods25Protein: { "25 g de proteínas: \($0)." },
        whyFoodSource: "Valores: USDA FoodData Central (SR Legacy). Solo alimentos sencillos; añade verdura y fruta a tu gusto.",
        whySpecialTitle: "Conviene saber",
        whySpecial: [
            "Vegetariano: los ejemplos con leche, yogur y huevos sirven. De proteína vegetal hace falta un poco más y funciona mejor combinada (UEFA 2021); si dejas fuera grupos enteros de alimentos, un dietista deportivo puede ayudarte (ACSM 2016).",
            "Poco apetito después del partido: bebidas y porciones pequeñas como leche, yogur, un plátano o pan; la leche además rehidrata bien (Shirreffs 2007). Con intolerancia a la lactosa, otra fuente de proteína.",
            "Mujeres: las mismas cantidades por kilo; de media algo menos de sudor y más riesgo de beber demasiado (ACSM 2016).",
        ],
        disclaimerTitle: "No es consejo médico",
        disclaimer: "Consejo general para deportistas sin problemas de salud, no es consejo médico ni dietético. Si tienes diabetes, una enfermedad renal, tensión alta o alergia alimentaria, o estás en tratamiento por un trastorno de la conducta alimentaria, sigue las indicaciones de tu médico o dietista-nutricionista.",
        sourcesTitle: "Fuentes",
        hide: "Ocultar",
        showAll: "Ver todo",
        settingsTitle: "Nutrición",
        settingsToggle: "Tarjeta para después de entrenar",
        settingsFooter: "Líquidos, hidratos y proteínas después de cada sesión, según el tiempo hasta la siguiente. Nada que contar ni puntuar sobre la comida; solo lo ves tú.",
        massTitle: "Peso aproximado",
        massNotSet: "Sin indicar",
        massValue: { "unos \($0) kg" },
        massFooter: "Opcional, en pasos de 5 kg, solo para los gramos de la tarjeta. No se muestra en ningún otro sitio ni se comparte. Con las mediciones corporales activadas se usa tu báscula. «Eliminar todos los datos» lo borra.",
        massSetOn: { "Indicado el \($0)." },
        massBackupToggle: "Incluir el peso en las copias",
        alcoholToggle: "Nota sobre alcohol tras los partidos",
        vegetarianToggle: "Ejemplos vegetarianos",
        vegetarianFooter: "Ejemplos vegetarianos: las comidas de la tarjeta dejan la carne fuera. Solo cambian los ejemplos; las cantidades y los consejos siguen igual.",
        minorSettingsNote: "Con menos de 18 años, la tarjeta no muestra cantidades por kilo ni nada sobre alcohol o cafeína.",
        ownLossRate: { "Tu pérdida habitual: unos \($0) por hora de juego, según tus últimas \($1) pesadas." }
    )
}
