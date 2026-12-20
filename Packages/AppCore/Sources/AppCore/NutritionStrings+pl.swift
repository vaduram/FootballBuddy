import Foundation

private func listPL(_ items: [String], _ word: String) -> String {
    guard items.count > 1, let last = items.last else { return items.first ?? "" }
    return items.dropLast().joined(separator: ", ") + " \(word) " + last
}

extension NutritionStrings {
    static let pl = NutritionStrings(
        titleAfterTraining: "Po treningu",
        titleAfterMatch: "Po meczu",
        nextInHours: { "Następna jednostka mniej więcej za \($0) \(slavicPlural($0, one: "godzinę", few: "godziny", many: "godzin"))" },
        nextTomorrowMorning: "Następna jednostka jutro rano",
        nextTomorrow: "Następna jednostka jutro",
        nextInDays: { "Następna jednostka za \($0) \($0 == 1 ? "dzień" : "dni")" },
        carbsLabel: "Węglowodany",
        proteinLabel: "Białko",
        mealLabel: "W ciągu 2 godzin",
        breakfastLabel: "Jutro rano",
        examplesLabel: "Na przykład",
        fluidLabel: "Płyny",
        saltLabel: "Sól",
        alcoholLabel: "Alkohol",
        sleepLabel: "Sen",
        hourlyUntilNext: { "Około \($0)–\($1) g co godzinę aż do następnej jednostki, w małych przekąskach." },
        hourlyForHours: { "Około \($0)–\($1) g co godzinę przez następne \($2) \(slavicPlural($2, one: "godzinę", few: "godziny", many: "godzin")), w małych przekąskach; potem zwykłe posiłki." },
        hourlyAlternative: { "Za dużo do zjedzenia? \($0) g węglowodanów i \($1)–\($2) g białka na godzinę też wystarczy." },
        hourlySnacks: "Co godzinę aż do następnej jednostki mała przekąska z węglowodanami: banan, chleb albo szklanka mleka.",
        meal: { "Posiłek z około \($0) g węglowodanów i \($1)–\($2) g białka." },
        mealPlate: { "Posiłek z białkiem i produktami skrobiowymi (ryż, makaron, ziemniaki albo chleb), które zajmują \($0)." },
        usualMeals: { "Do następnej jednostki nie ma pośpiechu: zwykłe posiłki uzupełnią zapasy. Produkty skrobiowe (ryż, makaron, ziemniaki albo chleb) niech zajmują w każdym posiłku \($0)." },
        plate: { share in
            switch share {
            case .quarter: "około jednej czwartej talerza"
            case .third: "około jednej trzeciej talerza"
            case .half: "około połowy talerza"
            }
        },
        dailyGrams: { days, low, high in
            switch days {
            case .today: "Dziś łącznie około \(low)–\(high) g."
            case .tomorrow: "Jutro łącznie około \(low)–\(high) g."
            case .todayAndTomorrow: "Dziś i jutro około \(low)–\(high) g dziennie."
            }
        },
        firstMeal: { "Zacznij w ciągu 2 godzin od posiłku z około \($0) g." },
        dailyPlate: { days, plate in
            switch days {
            case .today: "Dziś produkty skrobiowe (ryż, makaron, ziemniaki albo chleb) niech zajmują w każdym posiłku \(plate)."
            case .tomorrow: "Jutro produkty skrobiowe (ryż, makaron, ziemniaki albo chleb) niech zajmują w każdym posiłku \(plate)."
            case .todayAndTomorrow: "Dziś i jutro produkty skrobiowe (ryż, makaron, ziemniaki albo chleb) niech zajmują w każdym posiłku \(plate)."
            }
        },
        proteinGrams: { "\($0)–\($1) g w każdym z 3–4 posiłków dziennie, łącznie około \($2)–\($3) g. Jeden z posiłków tuż przed snem." },
        proteinPlain: { "\($0)–\($1) g w każdym z 3–4 posiłków dziennie, jeden z nich tuż przed snem. Około \($2) g to \($3)." },
        proteinEveryMeal: "Trochę białka w każdym posiłku, jeden z nich tuż przed snem: mięso, ryba, jajka, jogurt albo mleko.",
        breakfast: { "1–2 godziny przed treningiem lekkie śniadanie z około \($0) g węglowodanów." },
        breakfastPlain: "1–2 godziny przed treningiem lekkie śniadanie, na przykład płatki owsiane z mlekiem i banan.",
        typicalSweat: { "W ciągu \($0) \($0 == 1 ? "minuty" : "minut") zawodnicy zwykle wypacają \($1)." },
        hotNote: "W upale zwykle więcej.",
        coolNote: "Tak jest nawet w chłodne dni.",
        drinkWithMeals: "Pij do posiłków i między nimi, aż mocz będzie jasny; duże ilości na zapas nie są potrzebne.",
        learnOwnLoss: "Ile tracisz, pokaże ważenie przed jednostką i po niej.",
        learnOwnLossTurnOn: "Ile tracisz, pokaże ważenie przed jednostką i po niej (Ustawienia → Pomiary ciała).",
        ownLoss: { "Według twoich wcześniejszych ważeń w tej jednostce ubyło ci prawdopodobnie około \($0) płynów." },
        noRushDrink: "Następna jednostka jest za ponad dobę: wystarczą zwykłe posiłki i napoje.",
        unknownNextDrink: "Następna jednostka nie jest jeszcze zaplanowana: wystarczą zwykłe posiłki i napoje.",
        smallLossDrink: "To za mało, żeby pić więcej niż zwykle: pij do posiłków jak zawsze.",
        weighInDrinksNote: "Picie w trakcie jednostki lub przed drugim ważeniem sprawia, że ubytek wygląda na mniejszy.",
        saltNote: "Słone jedzenie pomaga zatrzymać w ciele to, co pijesz.",
        alcoholNote: "Większe ilości alkoholu spowalniają regenerację mięśni i nawodnienie. Jeśli pijesz, najpierw zjedz i napij się wody.",
        caffeineNote: "Dziś już bez kawy i napojów energetycznych: kofeina tak blisko snu może skrócić sen.",
        portion: { food, n in
            switch food {
            case .rice: "\(n) g gotowanego ryżu"
            case .pasta: "\(n) g gotowanego makaronu"
            case .potatoes: "\(n) g gotowanych ziemniaków"
            case .bread: "\(n) g chleba"
            case .oats: "\(n) g płatków owsianych"
            case .banana: "\(n) \(slavicPlural(n, one: "banan", few: "banany", many: "bananów"))"
            case .milk: "\(n) ml mleka"
            case .chicken: "\(n) g piersi z kurczaka"
            case .eggs: "\(n) \(slavicPlural(n, one: "jajko", few: "jajka", many: "jajek"))"
            case .greekYogurt: "\(n) g jogurtu greckiego"
            }
        },
        and: { listPL($0, "i") },
        or: { listPL($0, "albo") },
        mealTotals: { "\($0) (\($1) g węglowodanów, \($2) g białka)" },
        orExample: { "Albo \($0)" },
        notHungry: { "Brak apetytu? \($0)" },
        breakfastExample: { "Śniadanie: \($0)" },
        hourlyExample: { "Co godzinę: \($0)" },
        massCheck: "Czy przybliżona masa ciała w Ustawieniach nadal się zgadza? Wpisano ją ponad 3 miesiące temu.",
        footerMass: "Według zaleceń UEFA (2021) i ACSM (2016), dla twojej przybliżonej masy ciała. Ogólna rada dla sportowców bez chorób przewlekłych, nie porada medyczna.",
        footerPlain: "Według zaleceń UEFA (2021) i ACSM (2016). Ogólna rada dla sportowców bez chorób przewlekłych, nie porada medyczna.",
        whyLink: "Dlaczego tyle?",
        whyTitle: "Dlaczego tyle",
        whyRulesTitle: "Jak liczone są ilości",
        whyRules: [
            "Zalecenia dla sportowców podają węglowodany i białko w gramach na kilogram masy ciała. Football Buddy bierze twoją przybliżoną masę ciała zaokrągloną do 5 kg, z wagi łazienkowej albo z Ustawień, i pokazuje tylko gramy.",
            "Następna jednostka za mniej niż 8 godzin: 1–1,2 g węglowodanów na kg co godzinę maksymalnie przez 4 godziny albo 0,8 g/kg razem z 0,2–0,4 g/kg białka (ACSM 2016; ISSN 2017).",
            "Od 8 do 24 godzin: następny posiłek w ciągu 2 godzin z około 1 g/kg węglowodanów i 0,3–0,4 g/kg białka; przed poranną jednostką śniadanie z około 1 g/kg 1–2 godziny wcześniej (nasz wybór w zakresie 1–4 g/kg z ACSM 2016).",
            "Ponad dobę: zwykłe posiłki uzupełniają zapasy; suma dnia liczy się bardziej niż pora (ACSM 2016).",
            "Węglowodany na dzień: 3–5 g/kg w lekki dzień (ACSM 2016), 3–6 g/kg przy około godzinie treningu, gdy grasz jeden mecz w tygodniu (UEFA 2021: może wystarczyć, dane zawodników elity), 6–8 g/kg w dniu meczu, dzień przed nim, w dni z dwiema jednostkami i dzień po co najmniej 60 rozegranych minutach tylko wtedy, gdy twój następny mecz jest w ciągu 72 godzin (UEFA 2021; 72 godziny to nasz wybór). Sumę dnia karta pokazuje tylko w te dni.",
            "Białko: 0,3–0,4 g/kg na posiłek, 3–4 posiłki dziennie, pierwszy w ciągu 2 godzin i jeden przed snem; 1,2–2,0 g/kg dziennie wystarcza większości sportowców (ACSM 2016; ISSN 2017; UEFA 2021). Bez masy ciała: 20–30 g na posiłek.",
            "Płyny: 1,25–1,5 l na każdy kilogram ubytku między dwoma ważeniami (ACSM 2016). Bez ważenia: piłkarze wypacają średnio 0,94 ± 0,38 l na godzinę (Barnes 2019), a zawodnicy jednej drużyny różnili się 2,5-krotnie na tej samej jednostce (Maughan 2005), dlatego zakres pozostaje szeroki. Po 3 jednostkach z ważeniem Football Buddy używa twojej własnej utraty na godzinę.",
            "Pot zawiera około 1 g sodu na litr; słone jedzenie pomaga zatrzymać wodę (ACSM 2016).",
            "Bez liczb o energii: zegarki szacują wydatek energii z błędem powyżej 20 % (Shcherbina 2017).",
        ],
        whyAlcohol: "Alkohol: około 1–1,5 g na kg (4–6 piw 0,5 l przy 75 kg) spowolniło regenerację mięśni w małych badaniach laboratoryjnych; około 0,5 g/kg nie miało wpływu (Barnes 2010, 2011; Parr 2014). UEFA 2021: najwyżej 2 jednostki alkoholu od czasu do czasu.",
        whyCaffeine: "W jednym badaniu filiżanka kawy (około 100 mg kofeiny) nie zmieniła snu nawet 4 godziny przed snem. Duża dawka (400 mg) opóźniła zasypianie nawet 12 godzin wcześniej, a uczestnicy tego nie zauważyli (Gardiner 2025, tylko mężczyźni).",
        whyMinor: [
            "Poniżej 18 lat Football Buddy nie pokazuje ilości na kilogram ani niczego o alkoholu czy kofeinie: zamiast tego talerz i zwykłe produkty.",
            "Produkty skrobiowe na części każdego talerza, w dniu meczu więcej; białko w każdym posiłku, pierwszy w ciągu 2 godzin po treningu (Sports Dietitians Australia 2014; IOC 2010).",
            "Płyny: pij do posiłków, aż mocz będzie jasny. Ważenie przed jednostką i po niej pokaże twoją własną utratę w procentach.",
        ],
        whyFoodsTitle: "Jak wyglądają te gramy",
        foods100Carbs: { "100 g węglowodanów: \($0)." },
        foods25Protein: { "25 g białka: \($0)." },
        whyFoodSource: "Wartości: USDA FoodData Central (SR Legacy). Tylko zwykłe produkty; warzywa i owoce dodaj według uznania.",
        whySpecialTitle: "Warto wiedzieć",
        whySpecial: [
            "Wegetarianin: przykłady z mlekiem, jogurtem i jajkami pasują. Białka roślinnego trzeba trochę więcej i działa najlepiej w połączeniu różnych źródeł (UEFA 2021); jeśli pomijasz całe grupy produktów, pomoże dietetyk sportowy (ACSM 2016).",
            "Mały apetyt po meczu: napoje i małe porcje, na przykład mleko, jogurt, banan albo chleb; mleko przy tym dobrze nawadnia (Shirreffs 2007). Przy nietolerancji laktozy inne źródło białka.",
            "Kobiety: te same ilości na kilogram; średnio trochę mniej potu i większe ryzyko wypicia za dużo (ACSM 2016).",
        ],
        disclaimerTitle: "To nie porada medyczna",
        disclaimer: "Ogólna rada dla sportowców bez chorób przewlekłych, nie porada medyczna ani dietetyczna. Jeśli masz cukrzycę, chorobę nerek, nadciśnienie albo alergię pokarmową lub leczysz się z powodu zaburzeń odżywiania, kieruj się zaleceniami lekarza albo dietetyka.",
        sourcesTitle: "Źródła",
        hide: "Ukryj",
        showAll: "Pokaż wszystko",
        settingsTitle: "Odżywianie",
        settingsToggle: "Karta „Po treningu”",
        settingsFooter: "Płyny, węglowodany i białko po każdej jednostce, zależnie od czasu do następnej. Nic do liczenia i żadnych ocen jedzenia; widzisz to tylko ty.",
        massTitle: "Przybliżona masa ciała",
        massNotSet: "Nie podano",
        massValue: { "około \($0) kg" },
        massFooter: "Opcjonalnie, co 5 kg, tylko do gramów na karcie. Nigdzie indziej się nie pojawia i nigdy nie jest udostępniana. Przy włączonych pomiarach ciała używana jest twoja waga łazienkowa. „Usuń wszystkie dane” ją usuwa.",
        massSetOn: { "Wpisano \($0)." },
        massBackupToggle: "Dołączaj masę ciała do kopii zapasowych",
        alcoholToggle: "Uwaga o alkoholu po meczach",
        vegetarianToggle: "Przykłady wegetariańskie",
        vegetarianFooter: "Przykłady wegetariańskie: posiłki na karcie pomijają mięso. Zmieniają się tylko przykłady; ilości i wskazówki zostają takie same.",
        minorSettingsNote: "Poniżej 18 lat karta nie pokazuje ilości na kilogram ani niczego o alkoholu czy kofeinie.",
        ownLossRate: { "Twoja zwykła utrata: około \($0) na godzinę gry, z ostatnich \($1) ważeń." }
    )
}
