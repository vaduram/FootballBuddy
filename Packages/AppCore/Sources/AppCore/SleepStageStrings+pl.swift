import Foundation

private func nights(_ n: Int) -> String { "\(n) \(slavicPlural(n, one: "noc", few: "noce", many: "nocy"))" }

extension SleepStageStrings {
    static let pl = SleepStageStrings(
        awake: "Czuwanie",
        rem: "REM",
        core: "Lekki",
        deep: "Głęboki",
        awakeInSentence: "czuwanie",
        remInSentence: "sen REM",
        coreInSentence: "sen lekki",
        deepInSentence: "sen głęboki",

        minutes: { "\($0) min" },
        share: { "\($0) % snu" },
        usual: { "zwykle \($0)–\($1)" },
        firstHalf: { "\($0) % z tego w pierwszej połowie nocy" },
        weekAbove: { "Ostatnie 7 nocy: więcej niż zwykle (mediana \($0))" },
        weekBelow: { "Ostatnie 7 nocy: mniej niż zwykle (mediana \($0))" },
        shorterNights: { "Te noce były też krótsze (mediana \($0), zwykle \($1)). Krótsza noc zabiera głównie sen REM i lekki (Brunner 1990, eksperyment)." },
        intro: "Ostatnia noc w szacunku twojego urządzenia. Stuknij fazę, aby zobaczyć, do czego służy i co jej pomaga.",
        accuracyNote: "Fazy są szacowane na podstawie ruchu, znacznie mniej dokładnie niż całkowity czas snu; sen głęboki często wychodzi krótszy niż w laboratorium snu. Jedna noc mówi niewiele, dlatego aplikacja porównuje tylko twoje własne noce z tego samego urządzenia.",
        estimateNote: "Fazy to tylko przybliżony szacunek z ruchu.",
        gaugeNote: "Pas: zwykle. Kropka: ostatnia noc.",

        learning: { "Uczę się twojego zwykłego zakresu dla każdej fazy: jeszcze \(nights($0)) z fazami." },
        noStages: "Ostatnia noc nie ma faz snu w Apple Zdrowie, tylko całkowity czas. Fazy zapisują Apple Watch z watchOS 9 lub nowszym oraz niektóre inne urządzenia. Wszystko inne na tej stronie działa także bez nich.",
        noStagesSource: { "Twoje noce z \($0) nie mają faz snu w Apple Zdrowie, tylko całkowity czas. Fazy zapisują Apple Watch z watchOS 9 lub nowszym oraz niektóre inne urządzenia. Wszystko inne na tej stronie działa także bez nich." },
        noStagesLastNight: "Ostatnia noc nie ma zapisanych faz snu, tylko całkowity czas. Apple Watch zapisuje fazy tylko wtedy, gdy śpisz dłużej niż 3 godziny.",

        shorter: { "o \($0) min krótszy" },
        longer: { "o \($0) min dłuższy" },
        patternHeavyDrinks: { "Po 3 lub więcej drinkach twój \($0) był \($1) niż po wieczorach bez alkoholu (\($2) vs \(nights($3)))." },
        patternDrinks: { "Po wieczorach z alkoholem twój \($0) był \($1) niż po wieczorach bez niego (\($2) vs \(nights($3)))." },
        patternEveningMatch: { "Po wieczornych meczach twój \($0) był \($1) niż w inne noce (\($2) vs \(nights($3)))." },
        patternMatch: { "Po dniach meczowych twój \($0) był \($1) niż w inne noce (\($2) vs \(nights($3)))." },
        patternCaffeine: { "Po późnej kofeinie twój \($0) był \($1) niż bez niej (\($2) vs \(nights($3)))." },

        awakeSummary: "Krótkie przebudzenia po zaśnięciu.",
        awakeWhat: "Krótkie przebudzenia w nocy są normalne i często się ich nie pamięta. W laboratoriach snu zdrowi dorośli w wieku 20–50 lat po pierwszym zaśnięciu czuwali łącznie około pół godziny, z każdą dekadą życia nieco dłużej. Zegarek liczy tylko czas między zaśnięciem a ostatecznym przebudzeniem i część czuwania przeocza.",
        awakeHelps: [
            "Sypialnia, w której nie jest gorąco i duszno (Okamoto-Mizuno 2012, przegląd).",
            "Kofeina tylko wcześniej w ciągu dnia (Gardiner 2023, metaanaliza).",
        ],
        awakeDisrupts: [
            "Kofeina po południu lub wieczorem: średnio o 12 min więcej czuwania po zaśnięciu (Gardiner 2023, metaanaliza).",
            "Upał w sypialni (Okamoto-Mizuno 2012, przegląd).",
            "Alkohol: druga połowa nocy jest bardziej niespokojna (Ebrahim 2013, przegląd).",
        ],
        awakeEvidence: "Mocne dowody, że krótkie przebudzenia są normalne i że kofeina wydłuża czuwanie; umiarkowane dla upału. Źródła: Apple 2025, Robbins 2024 i Boulos 2019 (dane z laboratoriów snu), Gardiner 2023, Okamoto-Mizuno 2012.",
        remSummary: "Faza marzeń sennych, głównie w drugiej połowie nocy.",
        remWhat: "W fazie REM mięśnie są rozluźnione, oczy szybko się poruszają, a mózg jest prawie tak aktywny jak na jawie. Dłuższe okresy REM przychodzą nad ranem, więc noc skrócona wczesnym budzikiem traci głównie REM; po krótkiej nocy REM wraca w ciągu jednej lub dwóch kolejnych nocy. Naukowcy przypuszczają, że REM pomaga pamięci i przetwarzaniu emocji, ale to wciąż hipoteza.",
        remHelps: [
            "Pełna noc ze zwykłą porą wstawania: najwięcej REM przychodzi w ostatnich godzinach (Brunner 1990, eksperyment).",
            "Mało alkoholu wieczorem albo wcale (Gardiner 2025, metaanaliza).",
            "Gdy to możliwe, kończenie ciężkiego treningu co najmniej 2 godziny przed snem: w badaniach sen nie był wtedy zaburzony (Frimpong 2021, metaanaliza).",
        ],
        remDisrupts: [
            "Alkohol: REM pojawia się później i jest go mniej, już od około 2 drinków i z każdym kolejnym bardziej (Gardiner 2025, metaanaliza).",
            "Skrócona noc (Brunner 1990, eksperyment).",
            "Ciężki trening kończący się tuż przed snem: średnio nieco mniej REM (Frimpong 2021, metaanaliza).",
            "Wielogodzinne czytanie na świecącym tablecie przed snem: mniej REM i później (Chang 2015, mały eksperyment).",
        ],
        remEvidence: "Mocne dowody, że alkohol i krótkie noce zmniejszają REM; umiarkowane dla późnego ciężkiego treningu; słabe dla dokładnej roli REM w pamięci i emocjach. Źródła: Gardiner 2025, Brunner 1990, Frimpong 2021, Chang 2015, Walker i van der Helm 2009.",
        coreSummary: "Sen lekki, największa część nocy.",
        coreWhat: "Core to nazwa, którą Apple nadaje lekkiemu snowi (fazy N1 i N2). Zwykle zajmuje ponad połowę nocy i jest normalnym snem, a nie gorszym. Krótkie wyładowania aktywności mózgu, wrzeciona senne, wiążą się w badaniach laboratoryjnych z uczeniem się ruchów, ale przegląd 34 badań nie znalazł dowodu, że sam sen poprawia uczenie ruchowe. Zegarki zaliczają tu źle rozpoznane minuty innych faz, więc sen lekki wygląda na dłuższy, niż jest.",
        coreHelps: [
            "Pełna noc: krótka noc zabiera sen lekki razem z REM (Brunner 1990, eksperyment).",
        ],
        coreDisrupts: [
            "Skrócona noc (Brunner 1990, eksperyment).",
            "Późna kofeina: więcej najpłytszego snu i więcej przebudzeń (Gardiner 2023, metaanaliza).",
        ],
        coreEvidence: "Mocne dowody, że sen lekki to największa faza i że krótkie noce go zmniejszają; słabe, że więcej go oznacza lepszą naukę techniki. Źródła: Apple 2025, Brunner 1990, Walker 2002, Pan i Rickard 2015 (metaanaliza).",
        deepSummary: "Najgłębsza faza, głównie w pierwszej połowie nocy.",
        deepWhat: "Sen głęboki (sen wolnofalowy, faza N3) to faza, z której najtrudniej się obudzić; przychodzi głównie w pierwszych godzinach nocy. Towarzyszy mu największe nocne wydzielanie hormonu wzrostu. To, że sen głęboki przyspiesza regenerację mięśni, jest hipotezą, której u sportowców nie wykazano. Po krótkiej nocy organizm najpierw chroni sen głęboki i odrabia go następnej nocy.",
        deepHelps: [
            "Dość czasu na sen: sen głęboki zostaje zachowany i odrobiony po krótkiej nocy (Brunner 1990, eksperyment).",
            "Ruch, także wieczorem: średnio nieco więcej snu głębokiego (Stutz 2019, metaanaliza).",
            "Sypialnia, w której nie jest gorąco i duszno (Okamoto-Mizuno 2012, przegląd).",
        ],
        deepDisrupts: [
            "Kofeina późno w ciągu dnia: średnio o 11 min mniej snu głębokiego i o 45 min mniej snu w sumie. Szacunek z modelu daje dla kawy (około 107 mg) około 9 godzin przed snem, a dla napoju przedtreningowego (około 220 mg) około 13 godzin; duża dawka może zaburzyć sen nawet 12 godzin wcześniej (Gardiner 2023, metaanaliza; Gardiner 2025, badanie).",
            "Upał z wilgocią w sypialni (Okamoto-Mizuno 2012, przegląd).",
            "Alkohol dodaje snu głębokiego na początku nocy, ale zaburza drugą połowę (Ebrahim 2013, przegląd).",
        ],
        deepEvidence: "Mocne dowody, że sen głęboki przychodzi wcześnie i jest odrabiany po krótkim śnie, oraz na jego związek z hormonem wzrostu; słabe, że naprawia mięśnie. Źródła: Brunner 1990, Van Cauter 2000, Gardiner 2023, Stutz 2019, Halson 2014.",
        accuracy: "Apple Watch szacuje fazy na podstawie ruchu nadgarstka i oddechu, a nie fal mózgowych. W badaniach laboratoryjnych pokazywał sen głęboki o 25–43 min krótszy, a lekki o 45–59 min dłuższy niż laboratorium snu; dla jednej nocy błąd może sięgać godziny lub więcej. Inne urządzenia mylą się w innych kierunkach. Porównuj tygodnie nocy z tego samego urządzenia, a nie pojedyncze noce (Apple 2025, Robbins 2024, Schyvens 2025)."
    )
}
