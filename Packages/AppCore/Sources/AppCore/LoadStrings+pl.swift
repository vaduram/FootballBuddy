import Foundation

private func hardDays(_ n: Int) -> String { "\(n) \(slavicPlural(n, one: "ciężki dzień", few: "ciężkie dni", many: "ciężkich dni"))" }

extension LoadStrings {
    static let pl = LoadStrings(
        reasonStreakLight: { "\(hardDays($0)) z rzędu (\($1)): dziś tylko lekko." },
        reasonStreakRecovery: { "Pora na dzień wolny: \(hardDays($0)) z rzędu (\($1)). Spokojny ruch jest w porządku." },
        reasonFatigueLight: { "Ostatnie treningi wciąż zostawiają około \($0) % zmęczenia z poranka po typowym meczu: dziś tylko lekko." },
        reasonFatigueRecovery: { "Pora na dzień wolny: po ostatnich treningach jesteś tak zmęczony jak rano po meczu albo bardziej (\($0) %)." },
        reasonLegsLight: { "Nogi wciąż niosą około \($0) % szybkiego biegania i przyspieszeń z poranka po typowym meczu: dziś tylko lekko." },
        reasonLegsRecovery: { "Pora na dzień wolny: nogi niosą tyle szybkiego biegania co rano po meczu albo więcej (\($0) %)." },
        reasonCoping: "Wszystkie twoje wskaźniki gotowości są w normie, więc zamiast odpoczynku wystarczy lekki trening.",
        reasonSignOff: "Do tego jeden wskaźnik gotowości odbiega od normy: zrób dzień regeneracji.",
        reasonMatchAfterStreak: { "\(hardDays($0)) z rzędu przed dzisiejszym meczem: jutro dzień wolny." },

        reasonTopUp: { "Wczoraj grałeś \($0) min: dziś pasuje dodatkowy, dobrowolny trening z umiarkowanym wysiłkiem." },
        reasonTeamAfterMatch: "Trening drużyny dwa dni po meczu: idź, z umiarkowanym własnym wysiłkiem.",
        reasonTeamHardDay: "Dzisiejszy trening drużyny to najcięższa jednostka twojego tygodnia.",
        reasonTeamNormalDay: "Dzisiejszy trening drużyny to zwykła jednostka, nie najcięższa w tygodniu.",
        reasonFreeDay: "Dziś bez treningu drużyny: dobrowolna jednostka z umiarkowanym wysiłkiem albo odpoczynek.",
        reasonNoPlanKnown: "Nie znam meczu ani planu treningów, więc dziś jest dzień umiarkowany. Dodaj je, a plan będzie dokładniejszy.",
        reasonUsualHardWeekday: "W ten dzień tygodnia zwykle trenujesz najciężej.",
        reasonMatchInDaysPlain: { days, opponent in
            "Mecz za \(days) \(days == 1 ? "dzień" : "dni")\(opponent)."
        },
        reasonTeamOwnEffort: { "Na treningu drużyny trzymaj własny wysiłek w okolicy \($0)–\($1) na 10: odpuść najcięższe ćwiczenie lub grę, dziś bez dodatków i powiedz trenerowi." },
        reasonTeamRecovery: "Jeśli idziesz na trening drużyny, zrób rozgrzewkę, a resztę bardzo lekko; dziś bez dodatków.",
        weekdays: ["nd", "pn", "wt", "śr", "czw", "pt", "sob"],
        dayWithMatch: { "\($0) mecz" },

        hardMinutesRange: { "w tym \($0)–\($1) ciężkich minut" },
        hardMinutesMax: { "najwyżej \($0) ciężkich minut" },
        hardMinutesBursts: { "najwyżej \($0) ciężkich minut, w krótkich odcinkach" },
        hardMinutesNone: "bez ciężkich minut",
        highSpeedRange: { "szybki bieg \($0)–\($1) typowego meczu" },
        highSpeedMax: { "szybki bieg do \($0) typowego meczu" },
        budgetLowered: { "Mniej niż sam ten typ dnia: z treningami drużyny, które jeszcze przed tobą, ten tydzień doszedłby do około \($0) wobec zwykłych \($1)." },
        fatigueLowered: "Obniżone z powodu ciężkich dni za tobą.",

        hardDaysTitle: "Ciężkie dni",
        hardDaysWeek: { "\(hardDays($0)) w ostatnich 7 dniach" },
        hardDaysUsual: { "zwykle \($0)" },
        hardDaysStreak: { "\($0) z rzędu do wczoraj" },
        ledgerNote: "Obciążenie liczy, ile trenowałeś, ciężkie dni – jak mocno. Cztery lekkie treningi mogą dać obciążenie dwóch ciężkich, ale nie zmęczą cię tak samo i nie utrzymają szybkości tak samo.",
        noHardDays: "Nic ciężkiego w ostatnich 7 dniach: jeden ciężki trening utrzymuje szybkość i formę.",
        manyHardDays: { "Więcej ciężkich dni niż zwykle (\($0), zwykle \($1)), choć obciążenie wygląda normalnie." },
        manyHardDaysLoadHigh: { "Więcej ciężkich dni niż zwykle (\($0), zwykle \($1)), a obciążenie też jest wyraźnie powyżej zwykłego." },
        manyHardDaysPlain: { "Więcej ciężkich dni niż zwykle (\($0), zwykle \($1))." },
        freshnessLine: { "Pozostałe zmęczenie: około \($0) % poranka po twoim typowym meczu." },
        freshnessLow: "Pozostałe zmęczenie: niskie, jesteś wypoczęty.",
        freshnessTypical: "Według typowych czasów regeneracji, dopóki aplikacja nie pozna twoich z porannych ankiet.",
        freshnessPersonal: { "Czasy regeneracji dopasowane do twoich porannych ankiet po treningu (\($0))." },

        sessionRated: { "Obciążenie \($0): wysiłek \($1) × \($2) min." },
        sessionFromHeartRate: { "Obciążenie około \($0), oszacowane z tętna: oceń wysiłek, będzie dokładniej." },
        sessionFromHeartRateApprox: { "Obciążenie około \($0), przybliżone, oszacowane z tętna z nadgarstka: oceń wysiłek, będzie dokładniej." },
        sessionFromDuration: { "Obciążenie około \($0), oszacowane z czasu trwania: oceń wysiłek, będzie dokładniej." },
        sessionHardMinutes: { "\($0) ciężkich minut dało \($1) % obciążenia tętna." },
        sessionNoHardMinutes: "Według tętna bez ciężkich minut.",
        sessionHighSpeed: { "Szybki bieg: \($0) twojego typowego meczu." },
        sessionHighSpeedTypical: { "Szybki bieg: \($0) typowego meczu amatorskiego (twojego po trzech meczach)." },
        sensorOptical: "Obciążenie tętnem z nadgarstka jest przybliżone: czujnik jest mniej dokładny przy wysokiej intensywności.",
        sensorOpticalWhy: "Błędy tętna rosną w obciążeniu: z tym samym czujnikiem EKG w kamizelce zamiast w pasie piersiowym błąd tętna 3,3 % zamienił się w błąd 9,0 % w obciążeniu tętnem, czyli TRIMP (Parak 2021, jedno badanie producenta czujnika). Ocena wysiłku zostaje główną liczbą obciążenia.",
        restingAssumed: "Tętno spoczynkowe przyjmuję jako 60 ud./min, dopóki Zdrowie nie ma go z dwóch tygodni.",

        metrics: { LoadStrings.polishMetrics($0) },
        dayAdviceAddendum: { "Ciężkie dni z rzędu: od \($0), albo przy pozostałym zmęczeniu bliskim porankowi po meczu, dzień jest najwyżej lekki; od \($1), albo przy większym zmęczeniu niż po meczu, staje się dniem regeneracji. Bez bliskiego meczu najcięższy trening drużyny jest dniem głównym, pozostałe to zwykłe jednostki, a wolne dni są dobrowolne. W dni treningu drużyny propozycja mówi, jak mocno trenować; nigdy nie zastępuje treningu trenera." },
        extrasRestDay: "Po ciężkich dniach pora na odpoczynek: dziś najwyżej mobilność.",
        extrasNoHard: "Dziś i jutro bez siłowni i interwałów: niech ciężkie dni najpierw odpuszczą."
    )

    static func polishMetrics(_ limits: StreakLimits = .typical) -> [MetricExplanation] {
        let n = LoadGuideNumbers.self
        return [
            MetricExplanation(
                id: "heartRateLoad",
                title: "Obciążenie tętna i ciężkie minuty",
                summary: "Nie każda minuta waży tyle samo: tętno pokazuje, które minuty treningu były ciężkie.",
                what: "Na podstawie tętna aplikacja waży każdą sekundę treningu: im wyżej jest ono między tętnem spoczynkowym a maksymalnym, tym bardziej liczy się ta minuta. Ciężkie minuty to te powyżej \(n.hardReservePercent) % tego zakresu. Z GPS szybki bieg (od 19,8 km/h) i przyspieszenia porównuje się z twoim typowym meczem.",
                why: "Wysiłek × minuty to jedna średnia z całego treningu, więc 30 minut taktyki i 20 minut biegania kondycyjnego się zlewają. W ważeniu tętnem minuta na 90 % zakresu liczy się prawie cztery razy bardziej niż minuta na 50 %. Szybki bieg najbardziej męczy nogi, a ocena wysiłku oddaje go tylko częściowo.",
                howItWorks: "Głównym obciążeniem zostaje wysiłek × minuty. Trening bez oceny wysiłku dostaje oszacowanie z tętna według twojego własnego stosunku wysiłku × minut do obciążenia tętna (środkowa wartość twoich ocenionych treningów z tętnem, gdy jest ich \(LoadCalibration.minimumRatioSessions); wcześniej typowa wartość) i jest oznaczony jako szacunek. Bez tętna szacunek wynika z czasu trwania. Tętno liczy się tylko przy małych lukach i bez nieprawdopodobnych skoków. Tętno spoczynkowe aplikacja bierze z Apple Zdrowie (60 ud./min, dopóki nie ma \(LoadCalibration.restingMinimumDays) dni).",
                whatToDo: "Dalej oceniaj wysiłek: to wciąż najpewniejsza liczba. Jeśli trenujesz ze strefami lub interwałami albo robisz test sprawności, z pasem piersiowym lub optycznym czujnikiem na ramię ciężkie minuty są dokładniejsze niż z nadgarstka; do reszty wystarczy zegarek.",
                limits: "Czujnik na nadgarstku jest mniej dokładny przy wysokiej intensywności, czyli w minutach, które liczą się najbardziej, a upał podnosi tętno. GPS zegarka zaniża krótkie sprinty i przyspieszenia, więc porównuj się tylko ze sobą, na tym samym urządzeniu. Ważenie to ogólny wzór, a nie twoja własna krzywa z laboratorium.",
                evidence: "Mocne dla wysiłku × minut. Ważenie tętnem to opublikowany wzór, a sumowanie pomiar po pomiarze odpowiada opublikowanej metodzie. Progi i porównanie z meczem to domyślne wartości aplikacji."
            ),
            MetricExplanation(
                id: "freshness",
                title: "Pozostałe zmęczenie",
                summary: "Ile z ostatnich treningów wciąż w sobie niesiesz, w porównaniu z porankiem po typowym meczu.",
                what: "Każdy trening zostawia zmęczenie, które znika w kolejnych dniach. Aplikacja sumuje, ile go zostało dziś rano, i porównuje to z porankiem po twoim typowym meczu: 100 % oznacza mniej więcej takie zmęczenie jak po meczu.",
                why: "Regeneracja trwa około dnia po lekkim treningu, co najmniej dwa po ciężkim i trzy lub więcej po meczu. Dlatego dwa lub trzy ciężkie dni z rzędu się sumują, nawet jeśli każdy osobno był w porządku.",
                howItWorks: "To, co zostało, zmniejsza się o połowę w około \(n.halfLife(.easy)) godzin po lekkim treningu, \(n.halfLife(.moderate)) godzin po umiarkowanym i \(n.halfLife(.hard)) godzin po ciężkim; szybki bieg i przyspieszenia znikają wolniej (\(n.mechanicalHalfLife) godzin). Od \(n.lightPercent) % dzisiejsza propozycja jest najwyżej lekka, od \(n.recoveryPercent) % to dzień regeneracji, chyba że wszystkie wskaźniki gotowości są w normie. Po \(FatigueCalibration.minimumCheckIns) porannych ankietach po treningu aplikacja dopasowuje tempo twojej regeneracji do twoich odpowiedzi.",
                whatToDo: "Używaj tego do rozmieszczenia ciężkich treningów: po dwóch ciężkich dniach lekki dzień pozwala zmęczeniu opaść. Wypełniaj poranną ankietę, żeby aplikacja poznała, jak szybko się regenerujesz.",
                limits: "Czasy regeneracji pochodzą z badań, głównie wytrenowanych i zawodowych piłkarzy, a nie z twojego ciała, dopóki aplikacja nie nauczy się z twoich ankiet. Trening bez zegarka i treningi bez oceny sprawiają, że wyglądasz na bardziej wypoczętego, niż jesteś. Opisuje zmęczenie; nie przewiduje kontuzji.",
                evidence: "Umiarkowane co do tego, jak długo trwa regeneracja; słabe dla dokładnych czasów i progów, które są domyślnymi wartościami aplikacji."
            ),
            MetricExplanation(
                id: "hardDays",
                title: "Ciężkie dni",
                summary: "Jak ciężki był twój tydzień, liczone osobno od tego, ile trenowałeś.",
                what: "Dzień jest ciężki, gdy był w nim mecz trwający \(Int(HardDays.matchMinutes)) minut lub dłużej, trening z wysiłkiem \(HardDays.hardEffort) lub wyższym trwający co najmniej \(Int(HardDays.hardEffortMinutes)) minut albo obciążenie dnia równe co najmniej \(n.matchSharePercent) % twojego typowego meczu. Liczy się też \(Int(HardDays.heartRateHardMinutes)) lub więcej ciężkich minut według tętna, z oceną wysiłku lub bez niej.",
                why: "Cztery lekkie treningi mogą dać to samo obciążenie co dwa ciężkie, ale nie zmęczą cię tak samo i nie utrzymają szybkości i formy tak samo. Dlatego aplikacja prowadzi dwa liczniki: obciążenie dla tego, ile, i ciężkie dni dla tego, jak mocno.",
                howItWorks: "Ciężkie dni z rzędu: od \(limits.light) dzisiejsza propozycja jest najwyżej lekka, od \(limits.recovery) pora na dzień wolny. Te granice wynikają z modelu pozostałego zmęczenia, więc oba nigdy sobie nie przeczą, i przesuwają się o dzień, gdy aplikacja pozna, jak szybko się regenerujesz. W dzień treningu drużyny aplikacja nigdy nie każe go opuścić: mówi, jak mocno tam trenować i czy dodać coś jeszcze.",
                whatToDo: "Ciężkie dni ciężko, lekkie lekko. Gdy trener robi ciężki trening w dzień, w który aplikacja proponuje lekko, trenuj, ale odpuść najcięższe ćwiczenie i dodatki.",
                limits: "Żadne badanie nie sprawdziło w piłce amatorskiej reguły typu „po trzech ciężkich dniach odpoczynek”; to ostrożna wartość domyślna z badań nad regeneracją. Mecze i treningi, których nie nagrałeś, się nie liczą.",
                evidence: "Umiarkowane co do tego, że dla zmęczenia i formy intensywność liczy się bardziej niż objętość; słabe dla dokładnej definicji i granic, które są domyślnymi wartościami aplikacji."
            ),
        ]
    }
}
