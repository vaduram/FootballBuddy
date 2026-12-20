import Foundation

private func listDE(_ items: [String], _ word: String) -> String {
    guard items.count > 1, let last = items.last else { return items.first ?? "" }
    return items.dropLast().joined(separator: ", ") + " \(word) " + last
}

extension NutritionStrings {
    static let de = NutritionStrings(
        titleAfterTraining: "Nach dem Training",
        titleAfterMatch: "Nach dem Spiel",
        nextInHours: { "Nächste Einheit in etwa \($0) \(simplePlural($0, "Stunde", "Stunden"))" },
        nextTomorrowMorning: "Nächste Einheit morgen früh",
        nextTomorrow: "Nächste Einheit morgen",
        nextInDays: { "Nächste Einheit in \($0) \(simplePlural($0, "Tag", "Tagen"))" },
        carbsLabel: "Kohlenhydrate",
        proteinLabel: "Eiweiß",
        mealLabel: "Innerhalb von 2 Stunden",
        breakfastLabel: "Morgen früh",
        examplesLabel: "Zum Beispiel",
        fluidLabel: "Flüssigkeit",
        saltLabel: "Salz",
        alcoholLabel: "Alkohol",
        sleepLabel: "Schlaf",
        hourlyUntilNext: { "Bis zur nächsten Einheit jede Stunde etwa \($0)–\($1) g, in kleinen Snacks." },
        hourlyForHours: { "In den nächsten \($2) \(simplePlural($2, "Stunde", "Stunden")) jede Stunde etwa \($0)–\($1) g, in kleinen Snacks; danach wie gewohnt essen." },
        hourlyAlternative: { "Zu viel zu essen? \($0) g Kohlenhydrate mit \($1)–\($2) g Eiweiß pro Stunde geht auch." },
        hourlySnacks: "Bis zur nächsten Einheit jede Stunde ein kleiner Kohlenhydrat-Snack: eine Banane, Brot oder ein Glas Milch.",
        meal: { "Eine Mahlzeit mit etwa \($0) g Kohlenhydraten und \($1)–\($2) g Eiweiß." },
        mealPlate: { "Eine Mahlzeit mit Eiweiß und Beilage (Reis, Nudeln, Kartoffeln oder Brot) auf \($0)." },
        usualMeals: { "Bis zur nächsten Einheit keine Eile: deine gewohnten Mahlzeiten füllen die Speicher wieder auf. Beilage (Reis, Nudeln, Kartoffeln oder Brot) bei jeder Mahlzeit auf \($0)." },
        plate: { share in
            switch share {
            case .quarter: "etwa einem Viertel des Tellers"
            case .third: "etwa einem Drittel des Tellers"
            case .half: "etwa der Hälfte des Tellers"
            }
        },
        dailyGrams: { days, low, high in
            switch days {
            case .today: "Heute insgesamt etwa \(low)–\(high) g."
            case .tomorrow: "Morgen insgesamt etwa \(low)–\(high) g."
            case .todayAndTomorrow: "Heute und morgen etwa \(low)–\(high) g pro Tag."
            }
        },
        firstMeal: { "Fang innerhalb von 2 Stunden mit einer Mahlzeit mit etwa \($0) g an." },
        dailyPlate: { days, plate in
            switch days {
            case .today: "Heute bei jeder Mahlzeit Beilage (Reis, Nudeln, Kartoffeln oder Brot) auf \(plate)."
            case .tomorrow: "Morgen bei jeder Mahlzeit Beilage (Reis, Nudeln, Kartoffeln oder Brot) auf \(plate)."
            case .todayAndTomorrow: "Heute und morgen bei jeder Mahlzeit Beilage (Reis, Nudeln, Kartoffeln oder Brot) auf \(plate)."
            }
        },
        proteinGrams: { "\($0)–\($1) g in jeder von 3–4 Mahlzeiten am Tag, insgesamt etwa \($2)–\($3) g. Eine der Mahlzeiten kurz vor dem Schlafen." },
        proteinPlain: { "\($0)–\($1) g in jeder von 3–4 Mahlzeiten am Tag, eine davon kurz vor dem Schlafen. Etwa \($2) g sind \($3)." },
        proteinEveryMeal: "Etwas Eiweiß in jeder Mahlzeit, eine davon kurz vor dem Schlafen: Fleisch, Fisch, Eier, Joghurt oder Milch.",
        breakfast: { "1–2 Stunden vor dem Training ein leichtes Frühstück mit etwa \($0) g Kohlenhydraten." },
        breakfastPlain: "1–2 Stunden vor dem Training ein leichtes Frühstück, zum Beispiel Haferflocken mit Milch und eine Banane.",
        typicalSweat: { "In \($0) \(simplePlural($0, "Minute", "Minuten")) schwitzen Spieler meist \($1)." },
        hotNote: "Bei Hitze meist mehr.",
        coolNote: "Das gilt auch bei kühlem Wetter.",
        drinkWithMeals: "Trink zu den Mahlzeiten und dazwischen, bis dein Urin hell ist; große Mengen auf Vorrat braucht es nicht.",
        learnOwnLoss: "Wie viel du verlierst, zeigt das Wiegen vor und nach einer Einheit.",
        learnOwnLossTurnOn: "Wie viel du verlierst, zeigt das Wiegen vor und nach einer Einheit (Einstellungen → Körpermessungen).",
        ownLoss: { "Nach deinen bisherigen Wiegungen sind in dieser Einheit wohl etwa \($0) Flüssigkeit verloren gegangen." },
        noRushDrink: "Deine nächste Einheit ist mehr als einen Tag entfernt: deine gewohnten Mahlzeiten und Getränke reichen.",
        unknownNextDrink: "Noch keine nächste Einheit geplant: deine gewohnten Mahlzeiten und Getränke reichen.",
        smallLossDrink: "Das ist zu wenig für zusätzliche Getränke: trink wie gewohnt zu den Mahlzeiten.",
        weighInDrinksNote: "Getränke während der Einheit oder vor der zweiten Messung lassen den Verlust kleiner aussehen.",
        saltNote: "Salziges Essen hilft dem Körper, das Getrunkene zu halten.",
        alcoholNote: "Größere Mengen Alkohol bremsen die Erholung der Muskeln und das Auffüllen der Flüssigkeit. Wenn du trinkst, iss vorher und trink Wasser.",
        caffeineNote: "Heute keinen Kaffee und keine Energydrinks mehr: Koffein so kurz vor dem Schlafen kann den Schlaf verkürzen.",
        portion: { food, n in
            switch food {
            case .rice: "\(n) g gekochter Reis"
            case .pasta: "\(n) g gekochte Nudeln"
            case .potatoes: "\(n) g gekochte Kartoffeln"
            case .bread: "\(n) g Brot"
            case .oats: "\(n) g Haferflocken"
            case .banana: "\(n) \(simplePlural(n, "Banane", "Bananen"))"
            case .milk: "\(n) ml Milch"
            case .chicken: "\(n) g Hähnchenbrust"
            case .eggs: "\(n) \(simplePlural(n, "Ei", "Eier"))"
            case .greekYogurt: "\(n) g griechischer Joghurt"
            }
        },
        and: { listDE($0, "und") },
        or: { listDE($0, "oder") },
        mealTotals: { "\($0) (\($1) g Kohlenhydrate, \($2) g Eiweiß)" },
        orExample: { "Oder \($0)" },
        notHungry: { "Kein Hunger? \($0)" },
        breakfastExample: { "Frühstück: \($0)" },
        hourlyExample: { "Pro Stunde: \($0)" },
        massCheck: "Stimmt das ungefähre Körpergewicht in den Einstellungen noch? Es ist seit über 3 Monaten eingetragen.",
        footerMass: "Nach den Empfehlungen von UEFA (2021) und ACSM (2016), für dein ungefähres Körpergewicht. Allgemeiner Rat für Sportler ohne Erkrankungen, kein medizinischer Rat.",
        footerPlain: "Nach den Empfehlungen von UEFA (2021) und ACSM (2016). Allgemeiner Rat für Sportler ohne Erkrankungen, kein medizinischer Rat.",
        whyLink: "Warum diese Mengen?",
        whyTitle: "Warum diese Mengen",
        whyRulesTitle: "Wie die Mengen entstehen",
        whyRules: [
            "Empfehlungen für Sportler nennen Kohlenhydrate und Eiweiß in Gramm pro Kilogramm Körpergewicht. Football Buddy nimmt dein ungefähres Körpergewicht, auf 5 kg gerundet, von der Waage oder aus den Einstellungen, und zeigt nur die Gramm.",
            "Nächste Einheit in weniger als 8 Stunden: 1–1,2 g Kohlenhydrate pro kg und Stunde für bis zu 4 Stunden, oder 0,8 g/kg mit 0,2–0,4 g/kg Eiweiß (ACSM 2016; ISSN 2017).",
            "8 bis 24 Stunden: die nächste Mahlzeit innerhalb von 2 Stunden mit etwa 1 g/kg Kohlenhydraten und 0,3–0,4 g/kg Eiweiß; vor einer Einheit am Morgen ein Frühstück mit etwa 1 g/kg 1–2 Stunden vorher (unsere Wahl innerhalb der 1–4 g/kg von ACSM 2016).",
            "Mehr als ein Tag: die gewohnten Mahlzeiten füllen die Speicher; die Tagesmenge zählt mehr als der Zeitpunkt (ACSM 2016).",
            "Kohlenhydrate pro Tag: 3–5 g/kg an einem leichten Tag (ACSM 2016), 3–6 g/kg mit etwa einer Stunde Training, wenn du ein Spiel pro Woche machst (UEFA 2021: kann ausreichen, Daten von Profis), 6–8 g/kg am Spieltag, am Tag davor, an Tagen mit zwei Einheiten und am Tag nach mindestens 60 gespielten Minuten nur, wenn dein nächstes Spiel innerhalb von 72 Stunden liegt (UEFA 2021; die 72 Stunden sind unsere Wahl). Die Tagesmenge zeigt die Karte nur an diesen Tagen.",
            "Eiweiß: 0,3–0,4 g/kg pro Mahlzeit, 3–4 Mahlzeiten am Tag, die erste innerhalb von 2 Stunden und eine vor dem Schlafen; 1,2–2,0 g/kg am Tag reichen den meisten Sportlern (ACSM 2016; ISSN 2017; UEFA 2021). Ohne Körpergewicht 20–30 g pro Mahlzeit.",
            "Flüssigkeit: 1,25–1,5 l für jedes Kilogramm, das zwischen zwei Wiegungen fehlt (ACSM 2016). Ohne Wiegen: Fußballer schwitzen im Schnitt 0,94 ± 0,38 l pro Stunde (Barnes 2019), und Spieler eines Teams unterschieden sich in derselben Einheit um das 2,5-Fache (Maughan 2005), daher bleibt die Spanne breit. Nach 3 gewogenen Einheiten nimmt Football Buddy deinen eigenen Verlust pro Stunde.",
            "Schweiß enthält etwa 1 g Natrium pro Liter; salziges Essen hilft, das Wasser zu halten (ACSM 2016).",
            "Keine Energiezahlen: Uhren schätzen den Energieverbrauch mit Fehlern über 20 % (Shcherbina 2017).",
        ],
        whyAlcohol: "Alkohol: etwa 1–1,5 g pro kg (4–6 Bier à 0,5 l bei 75 kg) bremsten in kleinen Laborstudien die Erholung der Muskeln; etwa 0,5 g/kg zeigten keinen Effekt (Barnes 2010, 2011; Parr 2014). UEFA 2021: ab und zu höchstens 2 Standardgläser.",
        whyCaffeine: "In einer Studie veränderte eine Tasse Kaffee (etwa 100 mg Koffein) den Schlaf selbst 4 Stunden vor dem Schlafen nicht. Eine große Dosis (400 mg) verzögerte das Einschlafen noch 12 Stunden vorher, und die Teilnehmer bemerkten es nicht (Gardiner 2025, nur Männer).",
        whyMinor: [
            "Unter 18 zeigt Football Buddy keine Mengen pro Kilogramm und nichts zu Alkohol oder Koffein: stattdessen den Teller und einfache Lebensmittel.",
            "Beilage auf einem Teil jedes Tellers, am Spieltag mehr; Eiweiß in jeder Mahlzeit, die erste innerhalb von 2 Stunden nach dem Training (Sports Dietitians Australia 2014; IOC 2010).",
            "Flüssigkeit: trink zu den Mahlzeiten, bis dein Urin hell ist. Wiegen vor und nach einer Einheit zeigt deinen eigenen Verlust in Prozent.",
        ],
        whyFoodsTitle: "So sehen die Gramm aus",
        foods100Carbs: { "100 g Kohlenhydrate: \($0)." },
        foods25Protein: { "25 g Eiweiß: \($0)." },
        whyFoodSource: "Nährwerte: USDA FoodData Central (SR Legacy). Nur einfache Lebensmittel; Gemüse und Obst nach Lust dazu.",
        whySpecialTitle: "Wissenswert",
        whySpecial: [
            "Vegetarisch: die Beispiele mit Milch, Joghurt und Eiern passen. Pflanzliches Eiweiß braucht etwas mehr und wirkt gemischt am besten (UEFA 2021); wenn du ganze Lebensmittelgruppen weglässt, hilft eine Fachkraft für Sporternährung (ACSM 2016).",
            "Wenig Appetit nach dem Spiel: Getränke und kleine Portionen wie Milch, Joghurt, eine Banane oder Brot; Milch füllt auch die Flüssigkeit gut auf (Shirreffs 2007). Bei Laktoseintoleranz eine andere Eiweißquelle.",
            "Frauen: dieselben Mengen pro Kilogramm; im Schnitt etwas weniger Schweiß und ein höheres Risiko, zu viel zu trinken (ACSM 2016).",
        ],
        disclaimerTitle: "Kein medizinischer Rat",
        disclaimer: "Allgemeiner Rat für Sportler ohne Erkrankungen, keine medizinische oder Ernährungsberatung. Wenn du Diabetes, eine Nierenerkrankung, Bluthochdruck oder eine Lebensmittelallergie hast oder wegen einer Essstörung behandelt wirst, richte dich nach deiner Ärztin, deinem Arzt oder deiner Ernährungsfachkraft.",
        sourcesTitle: "Quellen",
        hide: "Ausblenden",
        showAll: "Alles anzeigen",
        settingsTitle: "Ernährung",
        settingsToggle: "Karte „Nach dem Training“",
        settingsFooter: "Flüssigkeit, Kohlenhydrate und Eiweiß nach jeder Einheit, je nach Zeit bis zur nächsten. Nichts zum Zählen und keine Bewertung von Essen; nur du siehst es.",
        massTitle: "Ungefähres Körpergewicht",
        massNotSet: "Nicht eingetragen",
        massValue: { "etwa \($0) kg" },
        massFooter: "Freiwillig, in 5-kg-Schritten, nur für die Gramm auf der Karte. Wird nirgends sonst gezeigt und nie geteilt. Mit eingeschalteten Körpermessungen wird stattdessen deine Waage genutzt. „Alle Daten löschen“ entfernt es.",
        massSetOn: { "Eingetragen am \($0)." },
        massBackupToggle: "Körpergewicht in Backups aufnehmen",
        alcoholToggle: "Hinweis zu Alkohol nach Spielen",
        vegetarianToggle: "Vegetarische Beispiele",
        vegetarianFooter: "Vegetarische Beispiele: Die Mahlzeiten auf der Karte lassen Fleisch weg. Nur die Beispiele ändern sich; Mengen und Hinweise bleiben gleich.",
        minorSettingsNote: "Unter 18 zeigt die Karte keine Mengen pro Kilogramm und nichts zu Alkohol oder Koffein.",
        ownLossRate: { "Dein üblicher Verlust: etwa \($0) pro Stunde Spiel, aus deinen letzten \($1) Wiegungen." }
    )
}
