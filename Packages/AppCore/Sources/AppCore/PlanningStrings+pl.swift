import Foundation

private func days(_ n: Int) -> String { slavicPlural(n, one: "\(n) dzień", few: "\(n) dni", many: "\(n) dni") }

extension PlanningStrings {
    static let pl = PlanningStrings(
        easeOffMornings: "Gotowość była poniżej normy w co najmniej \(PlanningNumbers.offLimit) z ostatnich \(PlanningNumbers.offWindow) poranków: lżejszy tydzień, przez 3 dni bez ciężkich dodatków.",
        easeRedTwoMornings: "Dwa poranki z rzędu kilka wskaźników gotowości odbiega od normy: w tym tygodniu tylko jeden trening siłowy i mobilność, i krócej.",
        easeAddBack: "Dwa tygodnie poniżej zwykłego obciążenia, a wskaźniki są w normie: w tym tygodniu wraca jedna sesja.",

        baselineOwn: { "Twój tydzień bazowy: około \($0) (wysiłek × minuty), środek twoich zwykłych tygodni przed przerwą (\(slavicPlural($1, one: "\($1) tydzień", few: "\($1) tygodnie", many: "\($1) tygodni")))." },
        baselineTypical: { "Tydzień bazowy: około \($0), typowy tydzień amatora (dwa treningi i mecz). Po trzech zwykłych tygodniach z aplikacją stanie się twój." },
        weekGoal: { "W tym tygodniu: około \($0)–\($1)." },
        lastWeek: { "W zeszłym tygodniu: \($0)." },
        gateMovesOn: { "W zeszłym tygodniu zrobiłeś \($0) % planu i gotowość się utrzymała, więc plan idzie dalej." },
        gateTooLittle: { "W zeszłym tygodniu było \($0) % planu (dalej od \(PlanningNumbers.completionPercent) %), więc ten tydzień powtarza poziom." },
        gateRedDays: { "W zeszłym tygodniu: \(slavicPlural($0, one: "\($0) poranek", few: "\($0) poranki", many: "\($0) poranków")) z kilkoma wskaźnikami gotowości poza normą, więc ten tydzień powtarza poziom." },
        gateEffort: { "Treningi wydawały ci się na \($0) zamiast zwykłych \($1) na 10, więc ten tydzień powtarza poziom." },
        taperWeek: "Ostatni tydzień: około \(PlanningNumbers.taperCutLow)–\(PlanningNumbers.taperCutHigh) % mniejsza objętość przy tej samej intensywności, żebyś zaczął świeży.",
        driftStart: { "\(days($0)) bez wpisów przed startem: tydzień 1 zaczyna się więc od \(PlanningNumbers.driftPercent) % tygodnia bazowego zamiast \(PlanningNumbers.weekOnePercent) %." },
        compressed: "Tylko trzy tygodnie do pierwszego meczu: plan zachowuje lżejszy ostatni tydzień i ma o jeden tydzień budowania mniej.",
        comebackWeekOne: "Tydzień 1: bez interwałów i nic powyżej wysiłku 6. Cały mecz pasuje od tygodnia 2, gdy masz za sobą dwa treningi drużyny.",
        fitnessMarker: { "Tętno przy \($0) km/h: \($1) → \($2) ud./min od startu (niższe zwykle oznacza lepszą formę)." },
        rechargeWeek: "Tydzień przerwy jest w porządku: lekki ruch tylko wtedy, gdy masz ochotę.",
        keepFitWeek: "Dwie krótkie, mocne sesje w tygodniu utrzymują większość formy biegowej; w badaniach dwa tygodnie pełnego odpoczynku kosztowały zawodników mierzalną część formy.",
        twoMatchWeek: { "Dwa mecze w tym tygodniu (\($0)): bez dodatkowego biegania, obciążenie niosą mecze. Siłownia tylko w dniu odległym o co najmniej trzy dni od obu." },
        lowExposureWeek: "W tym tygodniu bez meczu i ostatnio mało intensywnej piłki: jedna mocna sesja (interwały albo gra na małym boisku) utrzymuje szybkość i formę.",
        repeatedWeek: "powtórzony",
        hardSessions: { "w tym \(slavicPlural($0, one: "\($0) krótka mocna sesja", few: "\($0) krótkie mocne sesje", many: "\($0) krótkich mocnych sesji"))" },

        reasonTaper: { "Ważny mecz za \(days($0))\($1): tydzień przed nim celuje w około \(PlanningNumbers.taperPercent) % zwykłego obciążenia przy tej samej intensywności, więc krótsze sesje i mniej dodatków." },
        reasonTeamCeiling: { "Trening drużyny \(days($0)) przed meczem: idź i trzymaj własny wysiłek na około \($1) % najcięższego treningu tygodnia." },
        reasonSoloActivation: "Samodzielnie: 15–25 minut z 4–6 krótkimi przyspieszeniami na wysiłku 4–5 albo odpoczynek.",
        reasonRedTwoMornings: "Dwa poranki z rzędu kilka wskaźników gotowości odbiega od normy: zrób dzień regeneracji. Dodatki w tym tygodniu to tylko jeden trening siłowy i mobilność.",
        reasonOffMornings: { "Gotowość była poniżej normy w \($0) z ostatnich \(PlanningNumbers.offWindow) poranków: lżejszy tydzień, więc bez dnia głównego i przez najbliższe 3 dni bez ciężkich dodatków." },
        reasonAddBack: "Dwa tygodnie poniżej zwykłego obciążenia, a wskaźniki gotowości są w normie: dziś może znów być mocniejszy trening.",

        taperTrimmed: { "Przycięte przed ważnym meczem: 7 dni przed nim dałoby około \($0); tapering celuje w około \($1)." },
        budgetOverPlan: { "Niżej niż wynika z typu dnia: z treningami drużyny, które jeszcze czekają, ten tydzień dałby około \($0) wobec planu tygodnia około \($1)." },
        teamCeiling: { "Trening drużyny tak blisko meczu: do około \($0), \($1) % twojego głównego dnia treningowego." },

        extrasTrend: "Przez 3 dni bez siłowni i interwałów: gotowość jest poniżej normy.",

        extrasAddBack: "Dwa tygodnie poniżej zwykłego obciążenia, a wskaźniki są w normie: jedna sesja interwałów przywraca intensywność.",

        importantMatch: "Ważny mecz",
        importantMatchFooter: "7 dni przed ważnym meczem celuje w około \(PlanningNumbers.taperPercent) % zwykłego obciążenia przy tej samej intensywności.",

        warmUpModeTraining: { "Trening · \($0) min" },
        warmUpModeMatch: { "Przed meczem · \($0) min" },
        warmUpModeSplit: { "Przed treningiem, podzielona · \($0) min" },
        warmUpModeAfter: { "Po treningu · \($0) min" },
        warmUpFooter: "FIFA 11+ to rozgrzewka piłkarska z najlepszymi dowodami z badań u zawodników amatorów. Dwa razy w tygodniu przed treningiem; przed meczem tylko części biegowe. Podręcznik FIFA 11+ pokazuje każde ćwiczenie.",
        warmUpAfterNote: "Część 2 po treningu, 10 minut. Zrobiona po częściach 1 i 3 przed tym samym treningiem liczy się jako jedna z dwóch pełnych sesji; sama nie. Badanie z udziałem półprofesjonalistów wykazało, że wersja podzielona działała tak samo jak wszystkie trzy części przed treningiem.",
        teamDidWarmUp: "Drużyna zrobiła dziś 11+",
        teamWarmUpCounted: "Rozgrzewka drużyny zaliczona na dziś",
        postTrainingThisWeek: { "Część 2 po treningu w tym tygodniu: \($0)" },
        levelSuggestion: { "\(slavicPlural($0, one: "\($0) rozgrzewka", few: "\($0) rozgrzewki", many: "\($0) rozgrzewek")) od wyboru tego poziomu: spróbuj poziomu \($1) w części 2, jeśli utrzymasz dobrą technikę." },
        lowAdherence: "Od trzech tygodni mniej niż dwa razy w tygodniu: spróbuj na początku każdego treningu drużyny albo poproś trenera, żeby robił ją z całą drużyną.",
        teamLedNoReminders: { "Bez przypomnień (\($0)): twoja drużyna zwykle robi rozgrzewkę." },

        warmUpSummary: "20-minutowa rozgrzewka z najlepszymi dowodami z badań wśród rozgrzewek piłkarskich dla amatorów.",
        warmUpHowItWorks: "Aplikacja liczy pełne rozgrzewki, które w tym tygodniu oznaczysz jako zrobione, także te prowadzone przez drużynę; cel to \(FIFA11Plus.sessionsPerWeek). Przed meczem robi się tylko części 1 i 3 i one się nie liczą. Z włączonym przypomnieniem aplikacja przypomina w dni treningowe, aż osiągniesz cel, ale nie w dniu, w którym drużyna prowadziła rozgrzewkę \(FIFA11Plus.teamLedMinimum) z ostatnich \(FIFA11Plus.teamLedOccasions) razy. \(FIFA11Plus.postTrainingMinutes)-minutowa część 2 po treningu liczy się osobno. Po \(FIFA11Plus.sessionsPerLevel) rozgrzewkach na jednym poziomie aplikacja proponuje kolejny poziom części 2.",
        dayAdviceAddendum: "Przed meczem oznaczonym jako ważny 7 dni przed nim celuje w około \(PlanningNumbers.taperPercent) % zwykłego obciążenia przy tej samej intensywności. Na treningu drużyny dwa dni przed meczem trzymaj własny wysiłek na około \(PlanningNumbers.mdMinus2Percent) % głównego dnia treningowego, dzień przed meczem na około \(PlanningNumbers.mdMinus1Percent) %. Kilka wskaźników poza normą dwa poranki z rzędu oznacza dzień regeneracji; gotowość poniżej normy w \(PlanningNumbers.offLimit) z ostatnich \(PlanningNumbers.offWindow) poranków wyklucza dzień główny i na 3 dni odsuwa ciężkie dodatki. Po \(PlanningNumbers.underLoadDays) dniach wyraźnie poniżej zwykłego obciążenia przy wszystkich wskaźnikach w normie wolny dzień znów może być mocniejszy.",
        metrics: { PlanningStrings.polishMetrics() }
    )

    static func polishMetrics() -> [MetricExplanation] {
        let n = PlanningNumbers.self
        return [
            MetricExplanation(
                id: "trainingPlan",
                title: "Plany treningowe",
                summary: "Plany przygotowań i powrotu oparte na twoich własnych tygodniach sprzed przerwy; idą dalej tylko wtedy, gdy tydzień się udał.",
                what: "Plan ustala dodatki na każdy tydzień (siła, bieganie, mobilność), a w okresie przygotowawczym i po przerwie także cel obciążenia tygodnia: wysiłek × minuty treningów drużyny, meczów i dodatków razem. Cel to część twojego tygodnia bazowego, czyli środka ostatnich 3–4 zwykłych tygodni przed przerwą.",
                why: "Po dwóch do dwunastu tygodniach przerwy zawodnicy tracą wydolność tlenową, wyskok i powtarzane sprinty, a programy na czas przerwy nadrabiają to tylko częściowo. Budowanie od własnego poziomu jest pewniejsze niż stała liczba, a tydzień, który nie wyszedł, lepiej powtórzyć niż przeforsować.",
                howItWorks: "Okres przygotowawczy: tydzień 1 na około \(n.weekOnePercent) % tygodnia bazowego (\(n.driftPercent) % po dziesięciu lub więcej dniach bez wpisu), potem wzrost do \(n.peakPercent) %, każdy tydzień najwyżej 1,3 × średnia wcześniejszych tygodni planu; ostatni tydzień obcina objętość o \(n.taperCutLow)–\(n.taperCutHigh) % i utrzymuje intensywność. Powrót: około 50–60 %, 70–80 % i 90–100 % tygodnia bazowego. Plan idzie dalej tylko wtedy, gdy zeszły tydzień osiągnął \(n.completionPercent) % planu (dodatków lub obciążenia), miał najwyżej jeden poranek z kilkoma wskaźnikami gotowości poza normą, a treningi nie wydawały się o więcej niż \(Format.number(PlanProgress.maximumEffortRise, digits: 1, language: .pl)) punktu cięższe niż przed przerwą; w przeciwnym razie powtarza tydzień. Przerwa zimowa zaczyna się od jednego lub dwóch tygodni wolnego, potem dwie krótkie mocne sesje i jeden lub dwa treningi siłowe w tygodniu.",
                whatToDo: "Zapisuj dodatki i oceniaj treningi: plan ocenia tylko to, co widzi. Powtórzony tydzień to nie porażka, tylko plan dopasowany do twojego tempa.",
                limits: "Żadne badanie nie ustala tempa tygodniowej progresji dla piłkarzy amatorów, a stała reguła 10 % nie wypadła lepiej niż standardowy program w badaniu z początkującymi biegaczami. Proporcje i warunki to domyślne wartości aplikacji. Po kontuzji lub chorobie słuchaj lekarza albo fizjoterapeuty: te plany są na przerwę bez kontuzji.",
                evidence: "Mocne co do tego, że przerwa kosztuje formę, a utrzymana intensywność ją chroni; słabe dla dokładnych proporcji i progów."
            ),
        ]
    }
}
