import Foundation

private func listCS(_ items: [String], _ word: String) -> String {
    guard items.count > 1, let last = items.last else { return items.first ?? "" }
    return items.dropLast().joined(separator: ", ") + " \(word) " + last
}

extension NutritionStrings {
    static let cs = NutritionStrings(
        titleAfterTraining: "Po tréninku",
        titleAfterMatch: "Po zápase",
        nextInHours: { "Další jednotka asi za \($0) \(czechPlural($0, one: "hodinu", few: "hodiny", many: "hodin"))" },
        nextTomorrowMorning: "Další jednotka zítra ráno",
        nextTomorrow: "Další jednotka zítra",
        nextInDays: { "Další jednotka za \($0) \(czechPlural($0, one: "den", few: "dny", many: "dní"))" },
        carbsLabel: "Sacharidy",
        proteinLabel: "Bílkoviny",
        mealLabel: "Do 2 hodin",
        breakfastLabel: "Zítra ráno",
        examplesLabel: "Třeba",
        fluidLabel: "Tekutiny",
        saltLabel: "Sůl",
        alcoholLabel: "Alkohol",
        sleepLabel: "Spánek",
        hourlyUntilNext: { "Každou hodinu asi \($0)–\($1) g až do další jednotky, v malých svačinách." },
        hourlyForHours: { "Každou hodinu asi \($0)–\($1) g po dobu \($2) h, v malých svačinách. Potom jez jako obvykle." },
        hourlyAlternative: { "Tolik toho nesníš? Stačí i \($0) g sacharidů a \($1)–\($2) g bílkovin za hodinu." },
        hourlySnacks: "Každou hodinu až do další jednotky malá svačina se sacharidy: banán, chleba nebo sklenice mléka.",
        meal: { "Jídlo s asi \($0) g sacharidů a \($1)–\($2) g bílkovin." },
        mealPlate: { "Jídlo s bílkovinami a přílohou (rýže, těstoviny, brambory nebo chléb), která zabere \($0)." },
        usualMeals: { "Do další jednotky není kam spěchat: zásoby doplní běžná jídla. Příloha (rýže, těstoviny, brambory nebo chléb) ať v každém jídle zabere \($0)." },
        plate: { share in
            switch share {
            case .quarter: "asi čtvrtinu talíře"
            case .third: "asi třetinu talíře"
            case .half: "asi polovinu talíře"
            }
        },
        dailyGrams: { days, low, high in
            switch days {
            case .today: "Dnes celkem asi \(low)–\(high) g."
            case .tomorrow: "Zítra celkem asi \(low)–\(high) g."
            case .todayAndTomorrow: "Dnes i zítra asi \(low)–\(high) g za den."
            }
        },
        firstMeal: { "Začni do 2 hodin jídlem s asi \($0) g." },
        dailyPlate: { days, plate in
            switch days {
            case .today: "Dnes ať příloha (rýže, těstoviny, brambory nebo chléb) zabere v každém jídle \(plate)."
            case .tomorrow: "Zítra ať příloha (rýže, těstoviny, brambory nebo chléb) zabere v každém jídle \(plate)."
            case .todayAndTomorrow: "Dnes i zítra ať příloha (rýže, těstoviny, brambory nebo chléb) zabere v každém jídle \(plate)."
            }
        },
        proteinGrams: { "\($0)–\($1) g v každém ze 3–4 jídel denně, celkem asi \($2)–\($3) g. Jedno z jídel si dej před spaním." },
        proteinPlain: { "\($0)–\($1) g v každém ze 3–4 jídel denně, jedno z nich před spaním. Asi \($2) g je \($3)." },
        proteinEveryMeal: "Bílkoviny v každém jídle, jedno z nich před spaním: maso, ryba, vejce, jogurt nebo mléko.",
        breakfast: { "1–2 hodiny před tréninkem lehká snídaně s asi \($0) g sacharidů." },
        breakfastPlain: "1–2 hodiny před tréninkem lehká snídaně, třeba ovesné vločky s mlékem a banán.",
        typicalSweat: { "Za \($0) \(czechPlural($0, one: "minutu", few: "minuty", many: "minut")) hráči obvykle vypotí \($1)." },
        hotNote: "V horku obvykle víc.",
        coolNote: "Platí to i v chladnu.",
        drinkWithMeals: "Pij k jídlu i mezi jídly, dokud nebude moč světlá; velké množství pro jistotu není potřeba.",
        learnOwnLoss: "Kolik ztrácíš ty, ukáže vážení před tréninkem a po něm.",
        learnOwnLossTurnOn: "Kolik ztrácíš ty, ukáže vážení před tréninkem a po něm (Nastavení → Tělesná měření).",
        ownLoss: { "Podle tvých dřívějších vážení odešlo při tomto tréninku asi \($0) tekutin." },
        noRushDrink: "Další jednotka je za víc než den: stačí běžné jídlo a pití.",
        unknownNextDrink: "Další jednotka zatím není naplánovaná: stačí běžné jídlo a pití.",
        smallLossDrink: "To je tak málo, že pití navíc není potřeba: pij k jídlu jako obvykle.",
        weighInDrinksNote: "Pití během tréninku nebo před druhým vážením úbytek zmenšuje.",
        saltNote: "Slané jídlo pomůže vodu v těle udržet.",
        alcoholNote: "Větší množství alkoholu zpomaluje obnovu svalů i doplnění tekutin. Když piješ, nejdřív se najez a napij vody.",
        caffeineNote: "Dnes už bez kávy a energetických nápojů: kofein takhle blízko spánku může spánek zkrátit.",
        portion: { food, n in
            switch food {
            case .rice: "\(n) g vařené rýže"
            case .pasta: "\(n) g vařených těstovin"
            case .potatoes: "\(n) g vařených brambor"
            case .bread: "\(n) g chleba"
            case .oats: "\(n) g ovesných vloček"
            case .banana: "\(n) \(czechPlural(n, one: "banán", few: "banány", many: "banánů"))"
            case .milk: "\(n) ml mléka"
            case .chicken: "\(n) g kuřecích prsou"
            case .eggs: "\(n) \(czechPlural(n, one: "vejce", few: "vejce", many: "vajec"))"
            case .greekYogurt: "\(n) g řeckého jogurtu"
            }
        },
        and: { listCS($0, "a") },
        or: { listCS($0, "nebo") },
        mealTotals: { "\($0) (\($1) g sacharidů, \($2) g bílkovin)" },
        orExample: { "Nebo \($0)" },
        notHungry: { "Nemáš hlad? \($0)" },
        breakfastExample: { "Snídaně: \($0)" },
        hourlyExample: { "Každou hodinu: \($0)" },
        massCheck: "Sedí ještě přibližná hmotnost v Nastavení? Je zadaná přes 3 měsíce.",
        footerMass: "Podle doporučení UEFA (2021) a ACSM (2016) pro tvoji přibližnou hmotnost. Obecná rada pro zdravé sportovce, ne lékařská.",
        footerPlain: "Podle doporučení UEFA (2021) a ACSM (2016). Obecná rada pro zdravé sportovce, ne lékařská.",
        whyLink: "Proč právě tolik?",
        whyTitle: "Proč právě tolik",
        whyRulesTitle: "Jak se množství počítá",
        whyRules: [
            "Doporučení pro sportovce udávají sacharidy a bílkoviny v gramech na kilogram hmotnosti. Football Buddy použije tvoji přibližnou hmotnost zaokrouhlenou na 5 kg, z váhy nebo z Nastavení, a ukáže jen gramy.",
            "Další jednotka do 8 hodin: 1–1,2 g sacharidů na kg každou hodinu nejvýš 4 hodiny, nebo 0,8 g/kg a k tomu 0,2–0,4 g/kg bílkovin (ACSM 2016; ISSN 2017).",
            "8 až 24 hodin: další jídlo do 2 hodin s asi 1 g/kg sacharidů a 0,3–0,4 g/kg bílkovin; před ranní jednotkou snídaně s asi 1 g/kg 1–2 hodiny předem (naše volba v rozmezí 1–4 g/kg z ACSM 2016).",
            "Víc než den: zásoby doplní běžná jídla; denní součet je důležitější než načasování (ACSM 2016).",
            "Sacharidy za den: 3–5 g/kg v lehký den (ACSM 2016), 3–6 g/kg s asi hodinou tréninku, když hraješ jeden zápas týdně (UEFA 2021: může stačit, data elitních hráčů), 6–8 g/kg v den zápasu, den před ním, ve dny se dvěma jednotkami a den po aspoň 60 odehraných minutách jen tehdy, když je tvůj další zápas do 72 hodin (UEFA 2021; 72 hodin je naše volba). Denní součet karta ukazuje jen v tyto dny.",
            "Bílkoviny: 0,3–0,4 g/kg v jídle, 3–4 jídla denně, první do 2 hodin a jedno před spaním; 1,2–2,0 g/kg za den stačí většině sportovců (ACSM 2016; ISSN 2017; UEFA 2021). Bez hmotnosti 20–30 g v jídle.",
            "Tekutiny: 1,25–1,5 l na každý kilogram úbytku mezi váženími (ACSM 2016). Bez vážení: fotbalisté vypotí v průměru 0,94 ± 0,38 l za hodinu (Barnes 2019) a hráči jednoho týmu se na stejném tréninku lišili 2,5krát (Maughan 2005), proto zůstává pásmo široké. Po 3 trénincích s vážením použije Football Buddy tvoji vlastní ztrátu za hodinu.",
            "Pot nese asi 1 g sodíku na litr; slané jídlo pomůže vodu udržet (ACSM 2016).",
            "Žádná čísla o energii: hodinky odhadují výdej energie s chybou přes 20 % (Shcherbina 2017).",
        ],
        whyAlcohol: "Alkohol: asi 1–1,5 g na kg (4–6 piv 0,5 l při 75 kg) zpomalilo v malých laboratorních studiích obnovu svalů; asi 0,5 g/kg vliv nemělo (Barnes 2010, 2011; Parr 2014). UEFA 2021: příležitostně nejvýš 2 jednotky.",
        whyCaffeine: "V jednom pokusu šálek kávy (asi 100 mg kofeinu) nezměnil spánek ani 4 hodiny před spaním. Velká dávka (400 mg) zpozdila usínání i 12 hodin předem a lidé si toho nevšimli (Gardiner 2025, jen muži).",
        whyMinor: [
            "Do 18 let Football Buddy neukazuje množství na kilogram ani nic o alkoholu a kofeinu: místo toho talíř a obyčejné potraviny.",
            "Příloha na části každého talíře, v den zápasu víc; bílkoviny v každém jídle, první do 2 hodin po tréninku (Sports Dietitians Australia 2014; IOC 2010).",
            "Tekutiny: pij k jídlu, dokud nebude moč světlá. Vážení před tréninkem a po něm ukáže tvoji vlastní ztrátu v procentech.",
        ],
        whyFoodsTitle: "Jak gramy vypadají",
        foods100Carbs: { "100 g sacharidů: \($0)." },
        foods25Protein: { "25 g bílkovin: \($0)." },
        whyFoodSource: "Hodnoty potravin: USDA FoodData Central (SR Legacy). Jen obyčejné potraviny; zeleninu a ovoce přidej podle chuti.",
        whySpecialTitle: "Co se hodí vědět",
        whySpecial: [
            "Vegetarián: příklady s mlékem, jogurtem a vejci fungují. Rostlinných bílkovin je potřeba trochu víc a nejlíp fungují kombinované (UEFA 2021); když vynecháváš celé skupiny potravin, pomůže sportovní nutriční terapeut (ACSM 2016).",
            "Malá chuť k jídlu po zápase: pití a malé porce, třeba mléko, jogurt, banán nebo chleba; mléko navíc dobře zavodní (Shirreffs 2007). Při nesnášenlivosti laktózy jiný zdroj bílkovin.",
            "Ženy: stejná množství na kilogram; v průměru o něco méně potu a větší riziko, že vypijí příliš mnoho (ACSM 2016).",
        ],
        disclaimerTitle: "Není to lékařská rada",
        disclaimer: "Obecná rada pro zdravé sportovce, ne lékařská ani dietní. Pokud máš cukrovku, onemocnění ledvin, vysoký tlak nebo alergii na potraviny, nebo se léčíš s poruchou příjmu potravy, řiď se svým lékařem nebo nutričním terapeutem.",
        sourcesTitle: "Zdroje",
        hide: "Skrýt",
        showAll: "Zobrazit vše",
        settingsTitle: "Výživa",
        settingsToggle: "Karta Po tréninku",
        settingsFooter: "Tekutiny, sacharidy a bílkoviny po každé jednotce podle času do další. Nic k počítání a žádné hodnocení jídla; vidíš to jen ty.",
        massTitle: "Přibližná hmotnost",
        massNotSet: "Nezadáno",
        massValue: { "asi \($0) kg" },
        massFooter: "Nepovinné, po 5 kg, jen pro gramy na kartě. Nikde jinde se neukazuje a nikdy se nesdílí. Se zapnutými tělesnými měřeními se místo ní použije váha. Smazat všechna data ji smaže.",
        massSetOn: { "Zadáno \($0)." },
        massBackupToggle: "Zahrnout hmotnost do záloh",
        alcoholToggle: "Poznámka o alkoholu po zápasech",
        vegetarianToggle: "Vegetariánské příklady",
        vegetarianFooter: "Vegetariánské příklady: jídla na kartě vynechají maso. Mění se jen příklady; množství a rady zůstávají stejné.",
        minorSettingsNote: "Do 18 let karta neukazuje množství na kilogram ani nic o alkoholu a kofeinu.",
        ownLossRate: { "Tvoje obvyklá ztráta: asi \($0) za hodinu hry, z posledních \($1) vážení." }
    )
}
