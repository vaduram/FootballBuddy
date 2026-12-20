import Foundation

private func days(_ n: Int) -> String { "\(n) \(slavicPlural(n, one: "dzień", few: "dni", many: "dni"))" }
private func matches(_ n: Int) -> String { "\(n) \(slavicPlural(n, one: "mecz", few: "mecze", many: "meczów"))" }
private func mornings(_ n: Int) -> String { "\(n) \(slavicPlural(n, one: "poranek", few: "poranki", many: "poranków"))" }
private func measurements(_ n: Int) -> String { "\(n) \(slavicPlural(n, one: "pomiar", few: "pomiary", many: "pomiarów"))" }
private func cap(_ text: String) -> String { text.prefix(1).uppercased() + text.dropFirst() }
private func afterMatch(_ offset: Int) -> String { offset == 1 ? "dzień po meczu" : "drugi dzień po meczu" }

extension ReadinessStrings {
    static let pl = ReadinessStrings(
        checkInLearningSpan: { "Dziś \($0)/25. Uczę się twojej normy: ankiety obejmują \($1) dni, potrzebuję \($2)." },
        checkInExpectedAfterMatch: { "Dziś \($0)/25. \(cap(afterMatch($3))) masz zwykle \($1)–\($2): zgodnie z oczekiwaniami." },
        checkInBelowPostMatch: { "Dziś \($0)/25, mniej niż zwykle \(afterMatch($3)) (\($1)–\($2))." },
        checkInLowestItem: { "Najniżej: \($0) \($1)/5." },
        checkInFocal: { "\(cap($0)) \($1)/5, zwykle \($2)." },
        playedDaysAgo: { $0 == 1 ? "Wczoraj był mecz." : "Przedwczoraj był mecz." },

        sleepShortNight: { last, usual in
            "Ostatnia noc \(last)" + (usual.map { " (zwykle \($0))" } ?? "")
                + ". Sen 6 godzin lub krócej obniża wydolność średnio o kilka procent, najbardziej po południu i wieczorem."
        },
        sleepDebt: { "Ostatnia noc \($0). W ostatnich 3 nocach zabrakło \($1) do twojej potrzeby około \($2)." },
        sleepExpectedAfterEveningMatch: { "Ostatnia noc \($0): po wieczornych meczach śpisz zwykle \($1)–\($2), więc zgodnie z oczekiwaniami." },
        sleepDebtAfterEveningMatch: { "Mimo to w ostatnich 3 nocach zabrakło \($0) do twojej potrzeby około \($1)." },

        restingAcute: { "\($0) ud./min, powyżej twojej normy \($2)–\($3) w \($1) z ostatnich 3 dni." },
        restingAcuteCause: "Taki wzrost częściej wiąże się z chorobą, alkoholem, słabym snem, upałem lub stresem niż z treningiem.",
        restingSustained: { "Średnia z 7 dni \($0) ud./min, powyżej twojej normy \($1)–\($2)." },
        restingNormal: { "Średnia z 7 dni \($0) ud./min, norma \($1)–\($2)." },
        restingFromStrap: "Z porannego pomiaru pasem piersiowym.",

        hrvLearningSpan: { "Uczę się twojego zwykłego HRV: pomiary obejmują \($0) dni, potrzebuję \($1)." },
        hrvNotEnoughThisWeek: { n, needed, last in
            "Za mało pomiarów w tym tygodniu (\(n) z \(needed))" + (last.map { "; ostatni \($0) ms" } ?? "") + "."
        },
        hrvLow: { "Średnia z 7 dni \($0) ms, poniżej twojej normy \($1)–\($2) ms." },
        hrvAlsoSharpDrop: "Dziś i wczoraj wyraźnie niżej.",
        hrvSharpDrop: { "Dziś \($0) ms i wczoraj \($1) ms, oba wyraźnie poniżej twojej normy \($2)–\($3) ms." },
        hrvHigh: { "Średnia z 7 dni \($0) ms, powyżej twojej normy \($1)–\($2) ms. Nie liczy się jako odchylenie." },
        hrvNormal: { "Średnia z 7 dni \($0) ms, norma \($1)–\($2) ms." },
        hrvFewThisWeek: { "\(measurements($0)) w tym tygodniu; wiarygodne od \($1)." },

        illRest: "Źle się czujesz: odpocznij i sprawdź jutro ponownie. Dzisiejszy dzień nie wlicza się do twojej normy.",
        reasonIll: "W ankiecie zaznaczono, że źle się czujesz: dziś odpocznij i sprawdź jutro ponownie.",
        signNames: [.wellness: "ankieta", .sleep: "sen", .restingHR: "tętno spoczynkowe", .hrv: "HRV"],
        causes: [
            "alcohol": "3 lub więcej drinków wczoraj",
            "eveningMatch": "wczorajszy wieczorny mecz",
            "match": "wczorajszy mecz",
            "shortNight": "krótka noc",
        ],
        sharedCause: { signs, cause in cap("\(signs) odbiegają od normy, najpewniej z jednej wspólnej przyczyny: \(cause).") },
        joinAnd: { names in
            names.count <= 1 ? names.first ?? "" : names.dropLast().joined(separator: ", ") + " i " + (names.last ?? "")
        },
        offForDays: { "\(cap($0)) poza normą \(days($1)) z rzędu." },
        provisional: "Wstępnie: wypełnij ankietę, najczulszy wskaźnik.",
        basedOn: { "Na podstawie \($0) z \($1) wskaźników." },

        needGoodRange: { "Twoje dobre noce: \($0)–\($1)." },
        planBanking: { "Mecz za dwa dni: dziś i jutro \($0) minut wcześniej do łóżka, to trochę zapasu snu." },
        planEveningMatchTonight: "Dziś wieczorny mecz: późniejsze zaśnięcie po nim to norma, jutrzejszy plan to nadrobi.",
        planAfterEveningMatch: { "Po wczorajszym wieczornym meczu: dziś \($0) minut wcześniej, a jeśli dzień pozwala, pomoże 20–45-minutowa drzemka wczesnym popołudniem." },
        planWeekDebt: { "W ostatnich 7 nocach zabrakło ci \($0) do twojej potrzeby. Badania sugerują, że około czterech dni nieco dłuższych nocy odrabia 1 godzinę." },
        planEarlyKickoff: "Lepiej wcześniej do łóżka niż skracać koniec nocy: wczesne wstawanie kosztuje więcej wydolności niż późne zaśnięcie.",

        recoveryNeed: { "potrzeba \($0)" },
        recoveryExpectedDays: { "\($0)× zgodnie z oczekiwaniami po meczu" },

        lateMeasurement: { "Pomiar \($0) minut po przebudzeniu. Zaraz po przebudzeniu, na leżąco, twój trend pozostaje porównywalny." },

        patternClear: "Wyraźne w twoich danych.",
        patternHint: "Sygnał, jeszcze nie wyraźny.",
        habitualShortSleep: { "Twoja średnia z ostatnich \($1) nocy to \($0). Konsensus dotyczący snu sportowców uznaje mniej niż 7 godzin jako nawyk za zbyt mało; problemem nie jest jedna krótka noc, tylko nawyk." },
        hrvAfterMatch: { percent, back, n in
            "Dzień po meczu twoje HRV jest o \(percent) % poniżej normy"
                + (back <= 4 ? ", wraca do normy w dniu \(back)" : " i w 4. dniu wciąż niżej") + " (\(matches(n)))."
        },
        restingAfterMatch: { bpm, back, n in
            "Dzień po meczu twoje tętno spoczynkowe jest o \(bpm) ud./min powyżej normy"
                + (back <= 4 ? ", wraca do normy w dniu \(back)" : " i w 4. dniu wciąż wyżej") + " (\(matches(n)))."
        },
        loadNextMorning: { "Po najcięższej jednej trzeciej dni twoja poranna ankieta jest o \($0) pkt niżej niż po najlżejszej (\($1) i \($2) dni)." },

        caffeineTitle: "Późna kofeina",
        condOneOrTwo: "po 1–2 drinkach",
        condThreeOrMore: "po 3 lub więcej drinkach",
        metricCheckInWithoutStress: "Ankieta bez pytania o stres",
        habitHRV: { cond, percent, with, without in
            "HRV następnego ranka \(cond): o \(abs(percent)) % \(percent >= 0 ? "niższe" : "wyższe") niż bez (\(mornings(with)) i \(mornings(without)))."
        },
        habitHeartRate: { cond, bpm, with, without in
            "Tętno następnego ranka \(cond): o \(abs(bpm)) ud./min \(bpm >= 0 ? "wyższe" : "niższe") niż bez (\(mornings(with)) i \(mornings(without)))."
        },
        habitGroupMornings: { "\($0) \($1) (\(mornings($2)))" },
        habitWeekendOnly: "Większość tych poranków przypadła na weekend, więc porównuję je tylko z porankami weekendowymi.",
        habitContextAlcohol: "W dużych badaniach więcej alkoholu wiązało się z niższym nocnym HRV i wyższym tętnem, nawet przy małych ilościach.",
        habitNeedMore: { "Za mało poranków: co najmniej \($2) z i \($2) bez (teraz \($0) i \($1))." },
        habitExcluded: "Dni choroby są pominięte w obu grupach. Poranki po meczu też, chyba że większość wieczorów z alkoholem przypada po meczu i takich poranków z alkoholem i bez jest dość.",
        condAlcoholAfterMatch: "po meczu z alkoholem",
        condNoAlcoholAfterMatch: "po meczu bez",
        habitAfterMatchOnly: "Większość wieczorów z alkoholem przypadała po meczu, więc poranki po meczu porównuję tylko ze sobą.",
        habitNeedMoreAfterMatch: { "Za mało poranków po meczach: co najmniej \($2) z alkoholem i \($2) bez (teraz \($0) i \($1))." },
        habitAlcoholSleepWeak: "Długość snu słabo pokazuje alkohol: przegląd 27 badań u zdrowych dorosłych uznał jego wpływ na długość snu za niepewny, więc brak wyraźnej różnicy nie oznacza braku wpływu.",
        eveningMatchExpected: "Po wieczornym meczu noc bywa krótsza, tętno wyższe, a HRV niższe. To jest oczekiwane.",
        eveningMatchWithAlcohol: "Wczoraj był wieczorny mecz i na wczoraj zapisano alkohol. Po wieczornym meczu noc bywa krótsza, tętno wyższe, a HRV niższe; po alkoholu tętno bywa wyższe, a HRV niższe. Liczby z ostatniej nocy nie mówią, które z dwóch to było.",
        hrvExpectedAfterEveningMatch: "Po wieczornym meczu jest to oczekiwane i obok tętna nie liczy się jako drugi sygnał poza normą.",

        recoveryCheckInAbove: "Ostatnia wartość powyżej twojego zwykłego zakresu",
        recoveryCheckInFocal: "Ostatnia wartość: jedna odpowiedź wyraźnie poniżej zwykłej",
        recoverySleepDebt: "Poniżej twojej potrzeby snu w ostatnich 3 nocach",
        recoverySleepExpected: "Ostatnia noc zgodnie z oczekiwaniami po wieczornym meczu",
        recoverySleepLonger: "Ostatnia noc dłuższa niż zwykle",
        recoveryRestingAcute: { "Powyżej twojego zwykłego zakresu w \($0) z ostatnich 3 dni" },
        recoveryRestingBelow: "Średnia z 7 dni poniżej twojego zwykłego zakresu (nie liczy się jako odchylenie)",
        recoveryHRVSharpDrop: "Dziś i wczoraj wyraźnie poniżej twojej normy",
        recoveryHRVAbove: "Średnia z 7 dni powyżej twojego zwykłego zakresu (nie liczy się jako odchylenie)",

        recoveryDayInside: "W twoim zwykłym zakresie",
        recoveryDayAbove: "Powyżej twojego zwykłego zakresu",
        recoveryDayBelow: "Poniżej twojego zwykłego zakresu",
        recoveryDayBelowNotOff: "Poniżej twojego zwykłego zakresu (nie liczy się jako odchylenie)",
        recoveryDayFocal: "Jedna odpowiedź wyraźnie poniżej zwykłej",
        recoveryDayBelowPostMatch: "Niżej niż zwykle po meczu",
        recoveryDayExpectedAfterMatch: "Niżej, jak zwykle po meczu",
        recoveryDayShortNight: { "Krótka noc: \($0) lub mniej" },
        recoveryDaySleepBelowUsual: { "Poniżej \($0) i o ponad \($1) mniej niż zwykle" },
        recoveryDaySleepExpected: "Zgodnie z oczekiwaniami po wieczornym meczu",
        recoveryDaySleepLonger: "Dłuższa niż zwykle",
        recoveryDayHRVSharpDrop: "Tego ranka i poprzedniego wyraźnie poniżej twojej normy",
        recoveryDayLearning: "Wciąż uczę się twojej normy",
        recoveryDayNotJudged: "Bez oceny: za mało wartości w ostatnich 7 dniach"
    )
}
