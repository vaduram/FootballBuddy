import Foundation

/// Text of the refuel plan: what one session used, as meals. `NutritionWordingTests` checks it like the rest of the card.
public struct RefuelStrings: Sendable {
    public let titleAfterRun: String
    public let replaceTraining: String
    public let replaceMatch: String
    public let replaceRun: String
    /// Lowest and highest carbohydrate grams, lowest and highest protein grams.
    public let amount: @Sendable (Int, Int, Int, Int) -> String
    public let basisHeartRate: String
    public let basisEffort: String
    public let now: String
    public let afterHours: @Sendable (Int) -> String
    public let laterToday: String
    public let alsoToday: String
    public let tomorrowBreakfast: String
    public let tomorrowMorning: String
    public let otherMealsLabel: String
    public let otherMeals: String
    /// The link to Settings while no body mass is known.
    public let addMass: String
    public let whyTitle: String
    public let why: [String]
    public let wholeDayTitle: String

    public func label(_ when: RefuelStep.When) -> String {
        switch when {
        case .now: now
        case .afterHours(let hours): afterHours(hours)
        case .laterToday: laterToday
        case .alsoToday: alsoToday
        case .tomorrowBreakfast: tomorrowBreakfast
        case .tomorrowMorning: tomorrowMorning
        }
    }

    public static var current: RefuelStrings { strings(.current) }

    public static func strings(_ language: AppLanguage) -> RefuelStrings {
        switch language {
        case .en: en
        case .cs: cs
        case .de: de
        case .fr: fr
        case .es: es
        case .pl: pl
        }
    }

    static let en = RefuelStrings(
        titleAfterRun: "After the run",
        replaceTraining: "Put back this training",
        replaceMatch: "Put back this match",
        replaceRun: "Put back this run",
        amount: { "It used about \($0)–\($1) g carbohydrate. The meals below put it back, with \($2)–\($3) g protein in the first one for your muscles." },
        basisHeartRate: "Estimated from your heart rate, the time and your approximate body mass; not measured.",
        basisEffort: "Rough estimate from the effort, the time and your approximate body mass: there is no heart rate for it.",
        now: "Now, within 2 hours",
        afterHours: { "\($0) \($0 == 1 ? "hour" : "hours") later" },
        laterToday: "Later today",
        alsoToday: "And once more today",
        tomorrowBreakfast: "Tomorrow for breakfast",
        tomorrowMorning: "Tomorrow during the morning",
        otherMealsLabel: "Other meals",
        otherMeals: "Eat them as usual. If one of these portions is your usual lunch or dinner, it counts.",
        addMass: "Add your approximate body mass to see the portions for this session",
        whyTitle: "How much this session used",
        why: [
            "Your average heart rate as a share of your maximum says how hard the body worked (Swain 1994). With the VO2max from your watch and your approximate body mass that gives the oxygen used. Without a VO2max from the watch the app takes 45 ml/kg/min (our choice).",
            "The share of carbohydrate grows with intensity and falls slightly with time (Rothschild 2022, measured on cyclists). As a check: for a 90-minute match this gives about 2.5 g a minute for a recreational player of 77 kg; 2.2–2.7 g was measured in such players in a simulated match (Kaviani 2020).",
            "It stays an estimate: a method from heart rate was off by 15–45 % for single runs (Rothschild 2025). The range of ±20 % (±30 % without heart rate) and at most about 1 g/kg in one meal are our choice.",
        ],
        wholeDayTitle: "The whole day"
    )

    static let cs = RefuelStrings(
        titleAfterRun: "Po běhu",
        replaceTraining: "Doplň tenhle trénink",
        replaceMatch: "Doplň tenhle zápas",
        replaceRun: "Doplň tenhle běh",
        amount: { "Padlo na něj asi \($0)–\($1) g sacharidů. Doplní je jídla níže; v prvním je i \($2)–\($3) g bílkovin pro svaly." },
        basisHeartRate: "Odhad z tepu, délky a přibližné hmotnosti, ne měření.",
        basisEffort: "Hrubý odhad z náročnosti, délky a přibližné hmotnosti: tep k tomu chybí.",
        now: "Teď, do 2 hodin",
        afterHours: { "Za \($0) \(czechPlural($0, one: "hodinu", few: "hodiny", many: "hodin"))" },
        laterToday: "Později dnes",
        alsoToday: "A ještě jednou dnes",
        tomorrowBreakfast: "Zítra k snídani",
        tomorrowMorning: "Zítra během dopoledne",
        otherMealsLabel: "Ostatní jídla",
        otherMeals: "Jez je jako obvykle. Když je některá z těchhle porcí tvůj běžný oběd nebo večeře, počítá se.",
        addMass: "Zadej přibližnou hmotnost a uvidíš porce přímo za tenhle výkon",
        whyTitle: "Kolik padlo na tenhle výkon",
        why: [
            "Průměrný tep jako podíl maximálního říká, jak naplno tělo pracovalo (Swain 1994). S VO2max z hodinek a přibližnou hmotností z toho vyjde spotřebovaný kyslík. Bez VO2max z hodinek aplikace počítá s 45 ml/kg/min (naše volba).",
            "Podíl sacharidů roste s intenzitou a s délkou mírně klesá (Rothschild 2022, měřeno na cyklistech). Kontrola: pro zápas na 90 minut vychází u rekreačního hráče se 77 kg asi 2,5 g za minutu; při simulovaném zápase se u takových hráčů naměřilo 2,2–2,7 g (Kaviani 2020).",
            "Pořád je to odhad: metoda z tepu se u jednotlivých běhů mýlila o 15–45 % (Rothschild 2025). Rozmezí ±20 % (bez tepu ±30 %) a nejvýš asi 1 g/kg v jednom jídle jsou naše volba.",
        ],
        wholeDayTitle: "Celý den"
    )

    static let de = RefuelStrings(
        titleAfterRun: "Nach dem Lauf",
        replaceTraining: "Dieses Training auffüllen",
        replaceMatch: "Dieses Spiel auffüllen",
        replaceRun: "Diesen Lauf auffüllen",
        amount: { "Dafür gingen etwa \($0)–\($1) g Kohlenhydrate drauf. Die Mahlzeiten unten füllen sie auf; in der ersten stecken auch \($2)–\($3) g Eiweiß für die Muskeln." },
        basisHeartRate: "Geschätzt aus Herzfrequenz, Dauer und ungefährem Körpergewicht, nicht gemessen.",
        basisEffort: "Grobe Schätzung aus Anstrengung, Dauer und ungefährem Körpergewicht: Die Herzfrequenz fehlt.",
        now: "Jetzt, innerhalb von 2 Stunden",
        afterHours: { "\($0) \($0 == 1 ? "Stunde" : "Stunden") später" },
        laterToday: "Später heute",
        alsoToday: "Und heute noch einmal",
        tomorrowBreakfast: "Morgen zum Frühstück",
        tomorrowMorning: "Morgen im Laufe des Vormittags",
        otherMealsLabel: "Andere Mahlzeiten",
        otherMeals: "Iss sie wie gewohnt. Wenn eine dieser Portionen dein übliches Mittag- oder Abendessen ist, zählt sie mit.",
        addMass: "Gib dein ungefähres Körpergewicht ein, um die Portionen für diese Einheit zu sehen",
        whyTitle: "Wie viel diese Einheit verbraucht hat",
        why: [
            "Deine durchschnittliche Herzfrequenz als Anteil der maximalen sagt, wie stark der Körper gearbeitet hat (Swain 1994). Mit der VO2max deiner Uhr und deinem ungefähren Körpergewicht ergibt das den verbrauchten Sauerstoff. Ohne VO2max von der Uhr rechnet die App mit 45 ml/kg/min (unsere Wahl).",
            "Der Anteil der Kohlenhydrate steigt mit der Intensität und sinkt leicht mit der Dauer (Rothschild 2022, an Radfahrern gemessen). Zur Kontrolle: Für ein Spiel von 90 Minuten ergibt das bei einem Freizeitspieler mit 77 kg etwa 2,5 g pro Minute; gemessen wurden bei solchen Spielern in einem simulierten Spiel 2,2–2,7 g (Kaviani 2020).",
            "Es bleibt eine Schätzung: Eine Methode aus der Herzfrequenz lag bei einzelnen Läufen um 15–45 % daneben (Rothschild 2025). Die Spanne von ±20 % (ohne Herzfrequenz ±30 %) und höchstens etwa 1 g/kg pro Mahlzeit sind unsere Wahl.",
        ],
        wholeDayTitle: "Der ganze Tag"
    )

    static let fr = RefuelStrings(
        titleAfterRun: "Après la course",
        replaceTraining: "Recharge après cet entraînement",
        replaceMatch: "Recharge après ce match",
        replaceRun: "Recharge après cette course",
        amount: { "Environ \($0)–\($1) g de glucides y sont passés. Les repas ci-dessous les remplacent ; le premier apporte aussi \($2)–\($3) g de protéines pour les muscles." },
        basisHeartRate: "Estimation d'après ta fréquence cardiaque, la durée et ton poids approximatif, pas une mesure.",
        basisEffort: "Estimation grossière d'après l'effort, la durée et ton poids approximatif : la fréquence cardiaque manque.",
        now: "Maintenant, dans les 2 heures",
        afterHours: { "\($0) \($0 == 1 ? "heure" : "heures") plus tard" },
        laterToday: "Plus tard aujourd'hui",
        alsoToday: "Et encore une fois aujourd'hui",
        tomorrowBreakfast: "Demain au petit-déjeuner",
        tomorrowMorning: "Demain dans la matinée",
        otherMealsLabel: "Autres repas",
        otherMeals: "Mange-les comme d'habitude. Si l'une de ces portions est ton déjeuner ou ton dîner habituel, elle compte.",
        addMass: "Ajoute ton poids approximatif pour voir les portions de cette séance",
        whyTitle: "Ce que cette séance a utilisé",
        why: [
            "Ta fréquence cardiaque moyenne, en part de ta fréquence maximale, dit à quel point le corps a travaillé (Swain 1994). Avec la VO2max de ta montre et ton poids approximatif, cela donne l'oxygène utilisé. Sans VO2max de la montre, l'app prend 45 ml/kg/min (notre choix).",
            "La part des glucides augmente avec l'intensité et baisse un peu avec la durée (Rothschild 2022, mesuré chez des cyclistes). Contrôle : pour un match de 90 minutes, on obtient environ 2,5 g par minute pour un joueur amateur de 77 kg ; 2,2–2,7 g ont été mesurés chez de tels joueurs lors d'un match simulé (Kaviani 2020).",
            "Cela reste une estimation : une méthode par la fréquence cardiaque se trompait de 15–45 % pour des courses isolées (Rothschild 2025). La marge de ±20 % (±30 % sans fréquence cardiaque) et environ 1 g/kg au plus par repas sont notre choix.",
        ],
        wholeDayTitle: "Toute la journée"
    )

    static let es = RefuelStrings(
        titleAfterRun: "Después de la carrera",
        replaceTraining: "Repón este entrenamiento",
        replaceMatch: "Repón este partido",
        replaceRun: "Repón esta carrera",
        amount: { "Se fueron unos \($0)–\($1) g de hidratos. Las comidas de abajo los reponen; la primera lleva también \($2)–\($3) g de proteínas para los músculos." },
        basisHeartRate: "Estimación según tu frecuencia cardíaca, la duración y tu peso aproximado, no una medición.",
        basisEffort: "Estimación aproximada según el esfuerzo, la duración y tu peso aproximado: falta la frecuencia cardíaca.",
        now: "Ahora, en las próximas 2 horas",
        afterHours: { "\($0) \($0 == 1 ? "hora" : "horas") después" },
        laterToday: "Más tarde hoy",
        alsoToday: "Y una vez más hoy",
        tomorrowBreakfast: "Mañana en el desayuno",
        tomorrowMorning: "Mañana durante la mañana",
        otherMealsLabel: "Otras comidas",
        otherMeals: "Cómelas como siempre. Si una de estas porciones es tu comida o cena habitual, cuenta.",
        addMass: "Añade tu peso aproximado para ver las porciones de esta sesión",
        whyTitle: "Cuánto usó esta sesión",
        why: [
            "Tu frecuencia cardíaca media como parte de la máxima dice cuánto trabajó el cuerpo (Swain 1994). Con el VO2max de tu reloj y tu peso aproximado sale el oxígeno utilizado. Sin VO2max del reloj, la app usa 45 ml/kg/min (elección nuestra).",
            "La parte de hidratos crece con la intensidad y baja un poco con la duración (Rothschild 2022, medido en ciclistas). Comprobación: para un partido de 90 minutos da unos 2,5 g por minuto en un jugador aficionado de 77 kg; en jugadores así se midieron 2,2–2,7 g en un partido simulado (Kaviani 2020).",
            "Sigue siendo una estimación: un método con la frecuencia cardíaca falló un 15–45 % en carreras sueltas (Rothschild 2025). El margen de ±20 % (±30 % sin frecuencia cardíaca) y como mucho 1 g/kg aproximado por comida son elección nuestra.",
        ],
        wholeDayTitle: "Todo el día"
    )

    static let pl = RefuelStrings(
        titleAfterRun: "Po biegu",
        replaceTraining: "Uzupełnij ten trening",
        replaceMatch: "Uzupełnij ten mecz",
        replaceRun: "Uzupełnij ten bieg",
        amount: { "Poszło na to około \($0)–\($1) g węglowodanów. Uzupełnią je posiłki poniżej; w pierwszym jest też \($2)–\($3) g białka dla mięśni." },
        basisHeartRate: "Szacunek z tętna, czasu i przybliżonej masy ciała, nie pomiar.",
        basisEffort: "Zgrubny szacunek z wysiłku, czasu i przybliżonej masy ciała: brakuje tętna.",
        now: "Teraz, w ciągu 2 godzin",
        afterHours: { "Za \($0) \(slavicPlural($0, one: "godzinę", few: "godziny", many: "godzin"))" },
        laterToday: "Później dzisiaj",
        alsoToday: "I jeszcze raz dzisiaj",
        tomorrowBreakfast: "Jutro na śniadanie",
        tomorrowMorning: "Jutro przed południem",
        otherMealsLabel: "Pozostałe posiłki",
        otherMeals: "Jedz je jak zwykle. Jeśli któraś z tych porcji to twój zwykły obiad albo kolacja, liczy się.",
        addMass: "Podaj przybliżoną masę ciała, a zobaczysz porcje dokładnie za ten wysiłek",
        whyTitle: "Ile poszło na ten wysiłek",
        why: [
            "Średnie tętno jako część maksymalnego mówi, jak mocno pracowało ciało (Swain 1994). Z VO2max z zegarka i przybliżoną masą ciała daje to zużyty tlen. Bez VO2max z zegarka aplikacja przyjmuje 45 ml/kg/min (nasz wybór).",
            "Udział węglowodanów rośnie z intensywnością i lekko spada z czasem (Rothschild 2022, mierzone na kolarzach). Kontrola: dla meczu 90 minut wychodzi około 2,5 g na minutę u gracza rekreacyjnego o masie 77 kg; u takich graczy w symulowanym meczu zmierzono 2,2–2,7 g (Kaviani 2020).",
            "To nadal szacunek: metoda oparta na tętnie myliła się dla pojedynczych biegów o 15–45 % (Rothschild 2025). Zakres ±20 % (bez tętna ±30 %) i najwyżej około 1 g/kg w jednym posiłku to nasz wybór.",
        ],
        wholeDayTitle: "Cały dzień"
    )
}
