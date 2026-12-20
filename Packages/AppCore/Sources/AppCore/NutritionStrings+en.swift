import Foundation

private func listEN(_ items: [String], _ word: String) -> String {
    guard items.count > 1, let last = items.last else { return items.first ?? "" }
    return items.dropLast().joined(separator: ", ") + " \(word) " + last
}

extension NutritionStrings {
    static let en = NutritionStrings(
        titleAfterTraining: "After training",
        titleAfterMatch: "After the match",
        nextInHours: { "Next session in about \($0) \(simplePlural($0, "hour", "hours"))" },
        nextTomorrowMorning: "Next session tomorrow morning",
        nextTomorrow: "Next session tomorrow",
        nextInDays: { "Next session in \($0) \(simplePlural($0, "day", "days"))" },
        carbsLabel: "Carbohydrate",
        proteinLabel: "Protein",
        mealLabel: "Within 2 hours",
        breakfastLabel: "Tomorrow morning",
        examplesLabel: "For example",
        fluidLabel: "Fluids",
        saltLabel: "Salt",
        alcoholLabel: "Alcohol",
        sleepLabel: "Sleep",
        hourlyUntilNext: { "About \($0)–\($1) g every hour until your next session, in small snacks." },
        hourlyForHours: { "About \($0)–\($1) g every hour for the next \($2) \(simplePlural($2, "hour", "hours")), in small snacks; then your usual meals." },
        hourlyAlternative: { "Too much to eat? \($0) g carbohydrate with \($1)–\($2) g protein an hour works too." },
        hourlySnacks: "A small carbohydrate snack every hour until your next session: a banana, bread or a glass of milk.",
        meal: { "A meal with about \($0) g carbohydrate and \($1)–\($2) g protein." },
        mealPlate: { "A meal with protein, and starchy food (rice, pasta, potatoes or bread) on \($0)." },
        usualMeals: { "No rush before your next session: your usual meals refill your stores. Starchy food (rice, pasta, potatoes or bread) on \($0) at each meal." },
        plate: { share in
            switch share {
            case .quarter: "about a quarter of the plate"
            case .third: "about a third of the plate"
            case .half: "about half of the plate"
            }
        },
        dailyGrams: { days, low, high in
            switch days {
            case .today: "Today about \(low)–\(high) g in total."
            case .tomorrow: "Tomorrow about \(low)–\(high) g in total."
            case .todayAndTomorrow: "Today and tomorrow about \(low)–\(high) g a day."
            }
        },
        firstMeal: { "Start within 2 hours with a meal of about \($0) g." },
        dailyPlate: { days, plate in
            switch days {
            case .today: "Today: starchy food (rice, pasta, potatoes or bread) on \(plate) at each meal."
            case .tomorrow: "Tomorrow: starchy food (rice, pasta, potatoes or bread) on \(plate) at each meal."
            case .todayAndTomorrow: "Today and tomorrow: starchy food (rice, pasta, potatoes or bread) on \(plate) at each meal."
            }
        },
        proteinGrams: { "\($0)–\($1) g in each of 3–4 meals a day, about \($2)–\($3) g in total. One of the meals shortly before bed." },
        proteinPlain: { "\($0)–\($1) g in each of 3–4 meals a day, one of them shortly before bed. About \($2) g is \($3)." },
        proteinEveryMeal: "Some protein in every meal, one of them shortly before bed: meat, fish, eggs, yogurt or milk.",
        breakfast: { "1–2 hours before training, a light breakfast with about \($0) g carbohydrate." },
        breakfastPlain: "1–2 hours before training, a light breakfast, such as oats with milk and a banana.",
        typicalSweat: { "In \($0) minutes players usually sweat \($1)." },
        hotNote: "In the heat it is usually more.",
        coolNote: "That holds even in cool weather.",
        drinkWithMeals: "Drink with your meals and in between until your urine is pale; large amounts just in case are not needed.",
        learnOwnLoss: "How much you lose shows when you weigh yourself before and after a session.",
        learnOwnLossTurnOn: "How much you lose shows when you weigh yourself before and after a session (Settings → Body measurements).",
        ownLoss: { "From your earlier weigh-ins, you probably lost about \($0) in this session." },
        noRushDrink: "Your next session is more than a day away: your usual meals and drinks will do.",
        unknownNextDrink: "No next session is planned yet: your usual meals and drinks will do.",
        smallLossDrink: "That is too little to need extra drinks: drink with your meals as usual.",
        weighInDrinksNote: "Drinks during the session or before the second weigh-in make the loss look smaller.",
        saltNote: "Salty food helps your body hold on to what you drink.",
        alcoholNote: "Larger amounts of alcohol slow down how your muscles recover and how you rehydrate. If you drink, eat and have water first.",
        caffeineNote: "No more coffee or energy drinks today: caffeine this close to bedtime can shorten sleep.",
        portion: { food, n in
            switch food {
            case .rice: "\(n) g cooked rice"
            case .pasta: "\(n) g cooked pasta"
            case .potatoes: "\(n) g boiled potatoes"
            case .bread: "\(n) g bread"
            case .oats: "\(n) g oats"
            case .banana: "\(n) \(simplePlural(n, "banana", "bananas"))"
            case .milk: "\(n) ml milk"
            case .chicken: "\(n) g chicken breast"
            case .eggs: "\(n) \(simplePlural(n, "egg", "eggs"))"
            case .greekYogurt: "\(n) g Greek yogurt"
            }
        },
        and: { listEN($0, "and") },
        or: { listEN($0, "or") },
        mealTotals: { "\($0) (\($1) g carbohydrate, \($2) g protein)" },
        orExample: { "Or \($0)" },
        notHungry: { "Not hungry? \($0)" },
        breakfastExample: { "Breakfast: \($0)" },
        hourlyExample: { "Each hour: \($0)" },
        massCheck: "Is the approximate body mass in Settings still about right? You set it more than 3 months ago.",
        footerMass: "From UEFA (2021) and ACSM (2016) guidance, for your approximate body mass. General advice for healthy athletes, not medical advice.",
        footerPlain: "From UEFA (2021) and ACSM (2016) guidance. General advice for healthy athletes, not medical advice.",
        whyLink: "Why these amounts?",
        whyTitle: "Why these amounts",
        whyRulesTitle: "How the amounts are worked out",
        whyRules: [
            "Sports nutrition guidance gives carbohydrate and protein in grams per kilogram of body mass. Football Buddy uses your approximate body mass rounded to 5 kg, from your scale or from Settings, and shows only the grams.",
            "Next session within 8 hours: 1–1.2 g carbohydrate per kg every hour for up to 4 hours, or 0.8 g/kg with 0.2–0.4 g/kg protein (ACSM 2016; ISSN 2017).",
            "8 to 24 hours: the next meal within 2 hours with about 1 g/kg carbohydrate and 0.3–0.4 g/kg protein; before a morning session, breakfast with about 1 g/kg 1–2 hours ahead (our choice within the 1–4 g/kg of ACSM 2016).",
            "More than a day: your usual meals refill the stores; the day's total matters more than the timing (ACSM 2016).",
            "A day's carbohydrate: 3–5 g/kg on a light day (ACSM 2016), 3–6 g/kg with about an hour of training when you play one match a week (UEFA 2021: \"may be sufficient\", from elite players), 6–8 g/kg on a match day, the day before it, on days with two sessions, and the day after at least 60 minutes played only when your next match is within 72 hours (UEFA 2021; the 72 hours are our choice). The card shows a day's total only on those days.",
            "Protein: 0.3–0.4 g/kg per meal, 3–4 meals a day, the first within 2 hours and one before bed; 1.2–2.0 g/kg a day covers most athletes (ACSM 2016; ISSN 2017; UEFA 2021). Without body mass: 20–30 g per meal.",
            "Fluids: 1.25–1.5 L for every kilogram lost between weigh-ins (ACSM 2016). Without weighing: footballers sweat 0.94 ± 0.38 L an hour on average (Barnes 2019), and players of one team differed 2.5-fold in the same session (Maughan 2005), so the range stays wide. After 3 weighed sessions Football Buddy uses your own loss per hour.",
            "Sweat carries about 1 g of sodium per litre; salty food helps you keep the water (ACSM 2016).",
            "No energy numbers: watches estimate the energy you use with errors above 20 % (Shcherbina 2017).",
        ],
        whyAlcohol: "Alcohol: about 1–1.5 g per kg (4–6 half-litre beers at 75 kg) slowed muscle recovery in small lab studies; about 0.5 g/kg showed no effect (Barnes 2010, 2011; Parr 2014). UEFA 2021: at most 2 units now and then.",
        whyCaffeine: "In one trial, one cup of coffee (about 100 mg of caffeine) did not change sleep even 4 hours before bed. A large dose (400 mg) made falling asleep later even 12 hours before, and people did not notice (Gardiner 2025, men only).",
        whyMinor: [
            "Under 18, Football Buddy shows no per-kilogram amounts and nothing about alcohol or caffeine: the plate and plain foods instead.",
            "Starchy food on part of every plate, more on match days; protein in every meal, the first within 2 hours after training (Sports Dietitians Australia 2014; IOC 2010).",
            "Fluids: drink with your meals until your urine is pale. Weighing before and after a session shows your own loss as a percentage.",
        ],
        whyFoodsTitle: "What the grams look like",
        foods100Carbs: { "100 g carbohydrate: \($0)." },
        foods25Protein: { "25 g protein: \($0)." },
        whyFoodSource: "Food values: USDA FoodData Central (SR Legacy). Plain foods only; add vegetables and fruit as you like.",
        whySpecialTitle: "Worth knowing",
        whySpecial: [
            "Vegetarian: the milk, yogurt and egg examples work. Plant protein needs a little more and works best mixed (UEFA 2021); if you leave out whole food groups, a sports dietitian can help (ACSM 2016).",
            "Small appetite after a match: drinks and small portions such as milk, yogurt, a banana or bread; milk also rehydrates well (Shirreffs 2007). With lactose intolerance, another protein food.",
            "Women: the same amounts per kilogram; on average a little less sweat and a higher risk of drinking too much (ACSM 2016).",
        ],
        disclaimerTitle: "Not medical advice",
        disclaimer: "General advice for healthy athletes, not medical or dietary advice. If you have diabetes, kidney disease, high blood pressure or a food allergy, or you are being treated for an eating disorder, follow your doctor or dietitian.",
        sourcesTitle: "Sources",
        hide: "Hide",
        showAll: "Show all",
        settingsTitle: "Nutrition",
        settingsToggle: "After-training card",
        settingsFooter: "Fluids, carbohydrate and protein after each session, from the time to your next session. Nothing to count and no food ratings; only you see it.",
        massTitle: "Approximate body mass",
        massNotSet: "Not set",
        massValue: { "about \($0) kg" },
        massFooter: "Optional, in 5 kg steps, only for the grams on the card. Never shown anywhere else and never shared. With Body measurements on, your scale is used instead. Delete all data removes it.",
        massSetOn: { "Set on \($0)." },
        massBackupToggle: "Include body mass in backups",
        alcoholToggle: "Alcohol note after matches",
        vegetarianToggle: "Vegetarian examples",
        vegetarianFooter: "Vegetarian examples: the meals on the card leave out meat. Only the examples change; the amounts and the advice stay the same.",
        minorSettingsNote: "Under 18 the card shows no per-kilogram amounts and nothing about alcohol or caffeine.",
        ownLossRate: { "Your usual loss: about \($0) per hour of play, from your last \($1) weigh-ins." }
    )
}
