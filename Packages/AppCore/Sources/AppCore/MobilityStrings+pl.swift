import Foundation

extension MobilityStrings {
    static let pl = MobilityStrings(
        sectionTitle: "Mobilność i joga",
        sectionFooter: "Serie, które wybierasz sam, każda z dokładnym czasem. Przed treningiem i dzień przed meczem tylko ćwiczenia w ruchu.",
        byArea: "Według partii ciała",
        byAreaDetail: "Krótka i długa seria dla każdej z 9 partii",
        wholeSets: "Całe serie",
        wholeSetsDetail: "Przed treningiem, po meczu, wieczór, rano, joga, oddech",
        areasFooter: "Krótka: jedna runda, żeby się rozruszać. Długa: dwie rundy albo napnij–rozluźnij. Zakres ruchu rośnie, gdy robisz długą wersję co najmniej 5 dni w tygodniu przez 2–4 tygodnie; potem utrzymasz go 2–3 razy w tygodniu.",
        wholeSetsFooter: "Czas liczy każde przytrzymanie, każdą zmianę strony (5 s) i każde przejście do następnego ćwiczenia (15 s), dokładnie tak, jak odlicza zegarek.",
        shortFitsToday: "Dziś: krótka wersja",
        length: { length in
            switch length {
            case .short: "Krótka"
            case .long: "Długa"
            case .extended: "Najdłuższa"
            }
        },

        exercisesTitle: "Ćwiczenia",
        dynamicOnly: "Cały czas w ruchu, bez statycznego przytrzymania: pasuje też przed treningiem.",
        breakdownWork: { "\($0) s ćwiczeń" },
        breakdownSwitches: { "\($0) × \($1) s na zmianę strony" },
        breakdownMoves: { "\($0) × \($1) s na przejście do następnego ćwiczenia" },
        breakdownCountdown: { "\($0) s odliczania" },
        omitted: { "Bez ćwiczeń na partie z dziennika bólu: \($0)." },

        howTitle: "Jak",
        mistakeTitle: "Częsty błąd",
        takeCareTitle: "Uwaga",

        alternating: "naprzemiennie",
        pnfDose: { "\($0) \(slavicPlural($0, one: "runda", few: "rundy", many: "rund")): naciskaj \($1) s, puść \($2) s, rozciągaj \($3) s" },
        breaths: { "\($0) \(slavicPlural($0, one: "oddech", few: "oddechy", many: "oddechów"))" },
        breathPattern: { "wdech \($0) s, wydech \($1) s" },
        boxPattern: { "wdech \($0) s, wstrzymaj, wydech, wstrzymaj" },

        area: polishArea,
        setTitle: { id in
            switch id {
            case .preTraining: "Przed treningiem (dynamiczna)"
            case .recovery: "Po meczu lub treningu"
            case .morning: "Rano"
            case .evening: "Wieczorne wyciszenie"
            case .yoga: "Joga"
            case .breathing: "Oddech"
            case .roller: "Wałek do masażu"
            default: id.area.map(polishArea) ?? ""
            }
        },
        setPurpose: { id in
            switch id {
            case .hips: "Zginacze bioder, pośladki i rotacja w biodrze."
            case .groin: "Wewnętrzna strona ud, stopniowo do szerszej postawy."
            case .hamstrings: "Tył ud, od ruchu do przytrzymania."
            case .calvesAnkles: "Zgięcie w kostce i oba mięśnie łydki."
            case .quads: "Przód ud i zginacze bioder."
            case .lowerBack: "Ruch w odcinku lędźwiowym i spokojne pozycje."
            case .thoracic: "Rotacja i otwieranie górnej części pleców."
            case .shoulders: "Krążenia ramion, ręce nad głowę, klatka piersiowa."
            case .neck: "Delikatny ruch szyi i krążenia barków."
            case .preTraining: "Rozgrzewka w ruchu przed własnym treningiem, siłownią albo zanim wyjdziesz na trening."
            case .recovery: "Spokojne przytrzymania po meczu lub treningu, dla samopoczucia i ruchu."
            case .morning: "Krótki flow, żeby rano się rozruszać."
            case .evening: "Pozycje na podłodze i wolny oddech przed snem."
            case .yoga: "Joga na wolny dzień: flow, pozycje stojące i na podłodze, relaks."
            case .breathing: "Wolne oddychanie, około 6 oddechów na minutę."
            case .roller: "Wałkowanie łydek, ud i górnej części pleców, dla odczucia."
            }
        },
        setWhy: { id in
            switch id {
            case .preTraining:
                "Rozciąganie w ruchu tuż przed wysiłkiem nie pogarsza wyników i może trochę pomóc. Statyczne przytrzymanie 60 s lub dłużej na mięsień obniża siłę i moc o kilka procent, dlatego tu go nie ma. Przed treningiem drużyny rozgrzewką pozostaje FIFA 11+."
            case .recovery:
                "Dla samopoczucia i ruchu. W badaniach rozciąganie po wysiłku nie przywróciło szybciej siły i nie zmniejszyło bolesności mięśni w kolejnych 3 dniach."
            case .morning:
                "Ruch w pełnym zakresie go utrzymuje. Zalecenia uznają codzienne rozciąganie za najlepsze, a liczą się też przytrzymania 10–30 s. Krótkie codzienne serie sumują się w ciągu tygodnia."
            case .evening:
                "Spokojne pozycje na podłodze i długi wydech pomagają się wyciszyć. W małym badaniu 15 min wolnego oddychania przed snem przez 30 dni poprawiło to, jak ludzie oceniali swój sen. Pomaga się wyciszyć, niektórym też zasnąć, ale snu nie gwarantuje."
            case .yoga:
                "W małym badaniu sportowców akademickich 10 tygodni jogi 2 razy w tygodniu poprawiło gibkość i równowagę. U zawodowych piłkarzy 12 tygodni dodatkowej jogi nie spowolniło sprintów ani zmian kierunku (streszczenie z kongresu). W badaniach joga była tak samo bezpieczna jak zwykłe ćwiczenia."
            case .breathing:
                "Oddychanie około 6 razy na minutę podnosi zmienność rytmu serca w trakcie i krótko po. W jednym badaniu 15 min przed snem przez 30 dni poprawiło ocenę snu. Po ciężkich interwałach nie przyspieszyło regeneracji, więc aplikacja proponuje je do wyciszenia, a nie do regeneracji."
            case .roller:
                "Wałek zwiększył zakres ruchu mniej więcej tak jak rozciąganie i nie zmniejszył siły przed wysiłkiem. Ta seria jest tylko dla odczucia: badania nie wykazują zapobiegania ani szybszej regeneracji."
            default:
                "Każde rozciąganie daje większy zakres ruchu zaraz po nim. Z tygodniami zakres rośnie, gdy rozciągasz się regularnie co najmniej 2 tygodnie; statyczne przytrzymania i napnij–rozluźnij zwiększają go bardziej niż wymachy. W badaniach działało około 5 min tygodniowo na mięsień, co najmniej 5 dni w tygodniu. Badania nie pokazują nic więcej, więc aplikacja nic więcej nie obiecuje."
            }
        },
        kind: { kind in
            switch kind {
            case .dynamic: "Dynamiczne"
            case .staticHold: "Statyczne przytrzymanie"
            case .pnf: "Napnij–rozluźnij"
            case .yoga: "Joga"
            case .breathing: "Oddech"
            case .roller: "Wałek"
            }
        },
        equipment: { equipment in
            switch equipment {
            case .mat: "Mata"
            case .band: "Guma lub ręcznik"
            case .roller: "Wałek"
            case .wall: "Ściana"
            case .wallOrChair: "Ściana lub krzesło"
            case .support: "Coś do przytrzymania"
            case .sofaOrWall: "Kanapa lub ściana"
            case .doorway: "Framuga drzwi"
            }
        },
        caution: { caution in
            switch caution {
            case .kneePad: "Podłóż coś miękkiego pod kolana. Jeśli nacisk na kolano przeszkadza, pomiń ćwiczenie."
            case .deepKnee: "Głębokie zgięcie kolana: jeśli kolano nieprzyjemnie uciska, wybierz łatwiejszą wersję."
            case .headDown: "Głowa w dole: wstawaj powoli, może zakręcić się w głowie."
            case .neckGently: "Szyja tylko delikatnie. Nie ciągnij ręką, nie krąż głową do tyłu."
            case .breath: "Nie wstrzymuj oddechu na siłę. Gdy kręci się w głowie, oddychaj normalnie."
            case .roller: "Nie roluj kości, stawów ani dołu podkolanowego. Tylko nacisk, który dobrze znosisz."
            }
        },
        cautionStop: "Tylko do lekkiego ciągnięcia. Ostry ból, mrowienie, drętwienie albo zawroty głowy: przerwij.",
        cautionProfessional: "Jeśli lekarz lub fizjoterapeuta kazał ci unikać jakiejś pozycji, liczy się jego zdanie.",
        exercise: polishMobilityExercise,

        blockNothingToday: "Dziennik bólu: dziś żadnych propozycji treningu.",
        blockMatchDay: "Dzień meczu: tylko oddech albo krótkie wieczorne wyciszenie.",
        blockDynamicOnly: "Jutro mecz: dziś tylko serie w ruchu i oddech, bez statycznego przytrzymania.",
        blockDayLimit: { "Jutro mecz: dziś najwyżej \($0) min mobilności." },
        blockTooSoon: "Na tę wersję za wcześnie po meczu: krótka pasuje.",
        blockGentleOnly: "Dziś tylko regeneracja: tylko delikatne serie (po meczu, wieczór, oddech, krótkie serie partii).",
        noteAfterTeam: "Dzień treningu drużyny: zrób to po treningu. Przed treningiem aplikacja trzyma się ćwiczeń w ruchu.",
        noteTeamWarmUp: "Przed treningiem drużyny twoją rozgrzewką pozostaje FIFA 11+. Ta seria jest na twój własny trening albo zanim wyjdziesz z domu.",
        noteNotTraining: "Wyciszenie, nie trening: w dniu meczu w porządku.",
        noteDayLimit: { "Jutro mecz: dziś łącznie najwyżej \($0) min mobilności." },

        sideLeft: "Lewa strona",
        sideRight: "Prawa strona",
        otherSide: "Druga strona",
        breatheIn: "Wdech",
        holdBreath: "Wstrzymaj",
        breatheOut: "Wydech",
        pnfPress: "Lekko naciskaj",
        pnfLetGo: "Puść",
        pnfStretch: "Rozciągnij trochę dalej"
    )
}

private func polishArea(_ area: MobilityArea) -> String {
    switch area {
    case .hips: "Biodra"
    case .groin: "Pachwiny"
    case .hamstrings: "Tył ud"
    case .calvesAnkles: "Łydki i kostki"
    case .quads: "Przód ud"
    case .lowerBack: "Odcinek lędźwiowy"
    case .thoracic: "Górna część pleców"
    case .shoulders: "Barki"
    case .neck: "Szyja"
    }
}

// swiftlint:disable:next cyclomatic_complexity function_body_length
private func polishMobilityExercise(_ id: MobilityExerciseID) -> MobilityExerciseText {
    typealias T = MobilityExerciseText
    switch id {
    case .legSwings:
        return T("Wymachy nóg w przód i w tył",
                 "Stań bokiem do ściany, ręka na ścianie. Wymachuj wyprostowaną nogą w przód i w tył, za każdym razem trochę szerzej.",
                 "Kołysanie tułowiem, wygięcie lędźwi przy wymachu w tył.")
    case .hipOpener:
        return T("Otwieranie bramy",
                 "Unieś kolano na wysokość bioder, wyprowadź je w bok i postaw stopę. Stój prosto.",
                 "Przechylanie się na stronę nogi podporowej.")
    case .hipSwitch9090:
        return T("Przełożenie 90/90",
                 "Siad, oba kolana zgięte pod kątem prostym, jedno z przodu, drugie z boku. Przełóż oba kolana na drugą stronę. Plecy proste, ręce możesz oprzeć za sobą.",
                 "Okrągłe plecy, gwałtowne opadanie kolan.")
    case .kneelingHipFlexor:
        return T("Zginacze bioder w klęku",
                 "Klęk na jednym kolanie, druga stopa z przodu. Podwiń miednicę i napnij pośladek nogi z tyłu. Poczujesz to z przodu biodra.",
                 "Wygięte lędźwie i pochylenie zamiast podwinięcia miednicy.")
    case .figureFour:
        return T("Czwórka w leżeniu",
                 "Połóż się na plecach. Kostkę jednej nogi połóż na kolanie drugiej i przyciągnij dolne udo do klatki. Jeśli górne kolano uciska, trzymaj dolną nogę dalej.",
                 "Unoszenie głowy i barków, dociskanie kolana ręką.")
    case .pigeon:
        return T("Gołąb",
                 "Z klęku podpartego przesuń jedno kolano do ręki, piszczel ukośnie. Tylna noga wyprostowana. Oprzyj się na dłoniach lub przedramionach. Łatwiejsza wersja: czwórka w leżeniu.",
                 "Miednica opada na stronę przedniej nogi, nacisk na kolano.")
    case .worldsGreatestStretch:
        return T("Wykrok z rotacją",
                 "Duży wykrok. Rękę po stronie przedniej nogi połóż na podłodze i zbliż łokieć do stopy. Potem obróć tę rękę do sufitu i patrz za nią. Powrót i jeszcze raz.",
                 "Opadające tylne kolano, okrągłe plecy.")
    case .gluteBridge:
        return T("Mostek biodrowy",
                 "Leżenie na plecach, kolana zgięte. Unieś biodra, napnij pośladki, chwilę przytrzymaj, powoli opuść.",
                 "Wygięcie lędźwi zamiast unoszenia pośladkami.")
    case .sideLungeShift:
        return T("Przenoszenie ciężaru na boki",
                 "Szeroki rozkrok. Przenieś ciężar na jedną nogę i ugnij ją, druga zostaje prosta. Obie stopy na podłodze. Schodź niżej stopniowo.",
                 "Pięta ugiętej nogi się unosi, kolano ucieka do środka.")
    case .rockingAdductor:
        return T("Kołysanie przywodzicieli",
                 "W klęku podpartym wyprostuj jedną nogę w bok, stopa na podłodze. Powoli przesuwaj miednicę do tyłu w stronę pięty i z powrotem.",
                 "Okrągłe plecy, kołysanie dalej, niż jest przyjemnie.")
    case .butterfly:
        return T("Motyl",
                 "Siad, stopy złączone podeszwami, kolana na boki. Proste plecy, lekki skłon z bioder.",
                 "Dociskanie kolan rękami, zaokrąglona klatka.")
    case .butterflyContractRelax:
        return T("Motyl, napnij–rozluźnij",
                 "Pozycja motyla, dłonie po wewnętrznej stronie kolan. Przez 6 s lekko naciskaj kolanami na dłonie, mniej więcej z jedną czwartą siły. Przez 3 s puść. Potem 20 s rozciągaj trochę dalej. Trzy rundy.",
                 "Nacisk z całej siły, wstrzymany oddech przy nacisku.")
    case .seatedStraddle:
        return T("Rozkrok w siadzie",
                 "Siad, nogi szeroko, palce do góry. Pochyl się z bioder z prostymi plecami, ręce przed sobą. Kolana mogą być lekko ugięte.",
                 "Zaokrąglanie pleców zamiast skłonu z bioder.")
    case .frog:
        return T("Żaba",
                 "Na przedramionach i kolanach, kolana szeroko, piszczele równolegle. Powoli przesuwaj miednicę do tyłu. Mocna pozycja: nigdy jako pierwsze ćwiczenie serii.",
                 "Opadająca miednica, wygięte lędźwie.")
    case .inchworm:
        return T("Gąsienica",
                 "Ze stania zrób skłon i połóż dłonie na podłodze (kolana mogą być ugięte). Przejdź dłońmi do podporu. Potem małymi krokami podejdź stopami do dłoni.",
                 "Wygięte lędźwie w podporze.")
    case .straightLegKicks:
        return T("Wymachy prostą nogą",
                 "W marszu unieś prostą nogę przed siebie i sięgnij do niej przeciwną ręką. Wysokość zwiększaj stopniowo.",
                 "Okrągłe plecy, wymach z całej siły do oporu.")
    case .lyingHamstring:
        return T("Tył uda w leżeniu z gumą",
                 "Leżenie na plecach, guma na stopie. Unoś prostą nogę, aż poczujesz lekkie ciągnięcie; druga noga leży. Mrowienie do łydki lub stopy: zwolnij i przerwij.",
                 "Unosi się miednica; kolano mocno ugięte (lekko jest w porządku).")
    case .hamstringContractRelax:
        return T("Tył uda, napnij–rozluźnij",
                 "Pozycja jak w leżeniu z gumą. Przez 6 s naciskaj piętą w dół na gumę, mniej więcej z jedną czwartą siły. Przez 3 s puść. Przez 20 s przyciągnij nogę trochę wyżej. Trzy rundy na każdą nogę.",
                 "Nacisk z całej siły.")
    case .downwardDog:
        return T("Pies z głową w dół",
                 "Z klęku podpartego unieś biodra w górę i w tył. Długie plecy, pięty do podłogi tylko tak daleko, jak się da; kolana mogą być ugięte.",
                 "Okrągłe plecy przez wyprostowane na siłę kolana, barki przy uszach.")
    case .forwardFold:
        return T("Skłon w staniu",
                 "Stań z luźnymi kolanami. Skłon z bioder, głowa i ręce swobodnie zwisają.",
                 "Dociąganie sprężynowaniem.")
    case .ankleCircles:
        return T("Krążenia stopą",
                 "Stań na jednej nodze; możesz się przytrzymać. Palcami drugiej stopy rysuj duże koła w obie strony.",
                 "Małe, szybkie kółka.")
    case .kneeToWall:
        return T("Kolano do ściany",
                 "Wykrok przodem do ściany, przednia stopa trochę od niej. Pchaj kolano nad palcami w stronę ściany; pięta zostaje na podłodze.",
                 "Pięta się unosi, kolano ucieka do środka.")
    case .wallCalfStraight:
        return T("Łydka przy ścianie, proste kolano",
                 "Ręce na ścianie, tylna noga prosta, pięta na podłodze, palce prosto. Przesuń biodra do ściany.",
                 "Palce wykręcone na zewnątrz, uniesiona pięta.")
    case .wallCalfBent:
        return T("Łydka przy ścianie, ugięte kolano",
                 "Jak z prostym kolanem, ale ugnij tylne kolano i zejdź niżej. Poczujesz to niżej w łydce.",
                 "Pięta się unosi.")
    case .downDogPedal:
        return T("Pies z głową w dół, pedałowanie",
                 "W psie z głową w dół na zmianę ugnij jedno kolano i dociśnij piętę drugiej nogi do podłogi.",
                 "Sprężynowanie.")
    case .calfRoll:
        return T("Wałek, łydki",
                 "Siad, łydka na wałku, unieś biodra. Powoli roluj od pięty do miejsca pod kolanem.",
                 "Szybkie rolowanie, przejeżdżanie przez dół podkolanowy.")
    case .walkingQuadPull:
        return T("Przyciąganie pięty w marszu",
                 "W marszu chwyć grzbiet stopy i przyciągnij piętę do pośladka. Kolana razem, na nodze podporowej wspięcie na palce.",
                 "Pochylanie się, wygięte lędźwie.")
    case .standingQuad:
        return T("Przód uda w staniu",
                 "Stań na jednej nodze, chwyć grzbiet drugiej stopy i przyciągnij piętę do pośladka. Podwiń miednicę, kolana razem.",
                 "Kolano ucieka do przodu lub w bok, wygięte lędźwie.")
    case .couchStretch:
        return T("Rozciąganie przy kanapie",
                 "Klęk, grzbiet tylnej stopy oparty o kanapę lub ścianę, przednia noga w wykroku. Podwiń miednicę i stopniowo prostuj tułów. Łatwiejsza wersja: przód uda w staniu.",
                 "Wygięte lędźwie.")
    case .lowLunge:
        return T("Niski wykrok",
                 "Wykrok, tylne kolano na podłodze. Przesuń biodra w przód i w dół. Ręce na przednim kolanie albo w górze.",
                 "Wygięte lędźwie, przednie kolano ucieka na bok.")
    case .quadRoll:
        return T("Wałek, przód uda",
                 "Podpór na przedramionach, udo na wałku. Powoli roluj od biodra do miejsca nad kolanem.",
                 "Wygięte lędźwie, rolowanie przez kolano.")
    case .catCow:
        return T("Koci grzbiet",
                 "Klęk podparty. Z wydechem zaokrąglij plecy i opuść głowę. Z wdechem powoli wygnij plecy i unieś głowę. Ruch zaczyna się od miednicy.",
                 "Ruch tylko głową, za szybkie tempo.")
    case .pelvicTilt:
        return T("Podwijanie miednicy",
                 "Leżenie na plecach, kolana zgięte. Lekko dociśnij lędźwie do podłogi, potem pozwól im się lekko wygiąć.",
                 "Odrywanie miednicy od podłogi.")
    case .kneesToChest:
        return T("Kolana do klatki",
                 "Leżenie na plecach, obejmij kolana i przyciągnij je do klatki. Możesz się delikatnie kołysać.",
                 "Unoszenie głowy.")
    case .lyingTwist:
        return T("Skręt w leżeniu",
                 "Leżenie na plecach, ugięte kolana połóż na jedną stronę, ręce w bok, głowę obróć w drugą stronę. Barki zostają na podłodze.",
                 "Dociskanie kolan do podłogi na siłę.")
    case .childsPose:
        return T("Pozycja dziecka",
                 "Klęk, usiądź na piętach, połóż tułów na udach, ręce przed sobą lub wzdłuż ciała. Oddychaj w plecy. Łatwiejsza wersja: kolana szerzej, poduszka między pośladkami a piętami.",
                 "Wstrzymany oddech, spięte barki.")
    case .sphinx:
        return T("Sfinks",
                 "Leżenie na brzuchu, oparcie na przedramionach, łokcie pod barkami. Klatka do przodu, barki z dala od uszu, pośladki luźne. Jeśli wygięcie w lędźwiach przeszkadza, pomiń ćwiczenie.",
                 "Zaciskanie pośladków.")
    case .openBook:
        return T("Otwarta książka",
                 "Leżenie na boku, kolana zgięte przed sobą. Przenieś górną rękę łukiem na drugą stronę; wzrok podąża za dłonią. Kolana zostają razem.",
                 "Kolana się rozjeżdżają, a miednica obraca się z ręką.")
    case .threadTheNeedle:
        return T("Nawlekanie igły",
                 "Klęk podparty. Przełóż jedną rękę pod drugą, aż bark oprze się o podłogę. Potem obróć ją w górę do sufitu.",
                 "Miednica ucieka w bok.")
    case .quadrupedRotation:
        return T("Rotacja w klęku podpartym",
                 "W klęku podpartym lub z pośladkami na piętach, jedna ręka za głową. Skieruj łokieć w dół do drugiej ręki, potem obróć go w górę do sufitu.",
                 "Obracanie w lędźwiach zamiast w klatce.")
    case .thoracicRoll:
        return T("Wałek, górna część pleców",
                 "Leżenie na plecach, wałek w poprzek pod łopatkami, ręce za głową. Lekko odchyl się do tyłu na wałku. Potem przesuń wałek trochę wyżej lub niżej.",
                 "Wałek pod lędźwiami, odchylanie głowy do tyłu.")
    case .armCircles:
        return T("Krążenia ramion",
                 "Stań i rób duże koła prostymi rękami, barki nisko: 10 do przodu, 10 do tyłu.",
                 "Unoszenie barków do uszu.")
    case .wallSlides:
        return T("Ślizgi po ścianie",
                 "Plecy przy ścianie, przedramiona na ścianie w kształcie W. Powoli przesuwaj je w górę do Y i z powrotem, łopatki w dół.",
                 "Lędźwie odklejają się od ściany.")
    case .bandPassThrough:
        return T("Przekładanie gumy nad głową",
                 "Trzymaj gumę szerokim chwytem. Przenieś proste ręce nad głową za plecy i z powrotem. Chwyt zwężaj tylko tak, żeby było cały czas wygodnie.",
                 "Uginanie łokci, wyginanie lędźwi.")
    case .crossBodyShoulder:
        return T("Ręka przez klatkę",
                 "Drugą ręką przyciągnij prostą rękę przez klatkę piersiową. Bark w dół.",
                 "Tułów obraca się za ręką.")
    case .doorwayChest:
        return T("Mięsień piersiowy w drzwiach",
                 "Przedramię na framudze, łokieć na wysokości barku. Mały krok w przód, klatkę obracaj od ręki. Mrowienie do dłoni: przerwij.",
                 "Bark wysuwa się do przodu w stronę ucha.")
    case .puppyPose:
        return T("Szczeniak",
                 "Klęk podparty. Przesuwaj dłonie do przodu; biodra zostają nad kolanami, klatka w stronę podłogi.",
                 "Wygięte lędźwie, zwisająca głowa.")
    case .chinTuck:
        return T("Cofanie brody",
                 "Usiądź lub stań prosto. Cofnij brodę prosto do tyłu (podwójny podbródek), przytrzymaj 2 s, puść.",
                 "Opuszczanie głowy zamiast cofania.")
    case .headTurns:
        return T("Powolne obroty głowy",
                 "Powoli obróć głowę w prawo, do środka, w lewo. Tylko w wygodnym zakresie.",
                 "Szybkie obroty, krążenie głową do tyłu.")
    case .neckSideBend:
        return T("Skłon głowy w bok",
                 "Ucho do barku, drugi bark ciągnij w dół. Rękę tylko połóż na głowie, nie ciągnij. Mrowienie do ręki: przerwij.",
                 "Ciągnięcie ręką, uniesiony bark.")
    case .shoulderRolls:
        return T("Krążenia barków do tyłu",
                 "Barki w górę, do tyłu i w dół płynnym kołem.",
                 "Małe, szybkie kółka.")
    case .sunSalutation:
        return T("Powitanie słońca",
                 "Stań. Wdech, ręce w górę. Wydech, skłon. Wdech, pół skłonu z prostymi plecami. Wydech, krok w tył do podporu i opuść kolana i klatkę na podłogę. Wdech, kobra. Wydech, pies z głową w dół na 5 oddechów. Krok w przód, skłon, z wdechem w górę, z wydechem ręce w dół. Kolana mogą zostać na podłodze.",
                 "Pośpiech, wygięte lędźwie w podporze.")
    case .warriorTwo:
        return T("Wojownik II",
                 "Szeroki rozkrok, przednia stopa do przodu, tylna lekko do środka. Ugnij przednie kolano nad kostką, ręce w bok, wzrok nad przednią dłonią.",
                 "Kolano ucieka do środka, tułów pochyla się do przodu.")
    case .triangle:
        return T("Trójkąt",
                 "Szeroki rozkrok jak w wojowniku, obie nogi proste. Przesuń tułów nad przednią nogę i pochyl się w bok. Dolna ręka na goleni, górna do sufitu.",
                 "Skłon w przód zamiast w bok.")
    case .lizard:
        return T("Jaszczurka",
                 "Głęboki wykrok, obie dłonie po wewnętrznej stronie przedniej stopy, tylne kolano na podłodze. Biodra nisko, jeśli się da, przedramiona na podłogę.",
                 "Okrągłe plecy.")
    case .tree:
        return T("Drzewo",
                 "Stań na jednej nodze, stopa drugiej na łydce lub udzie, nie na kolanie. Ręce przy klatce lub w górze, wzrok w jeden punkt.",
                 "Stopa naciska na kolano, biodro wypchnięte w bok.")
    case .happyBaby:
        return T("Szczęśliwe dziecko",
                 "Leżenie na plecach, chwyć stopy lub golenie, kolana w stronę pach. Lędźwie zostają na podłodze; delikatnie się kołysz.",
                 "Unoszenie głowy i miednicy.")
    case .legsUpTheWall:
        return T("Nogi na ścianie",
                 "Połóż się bokiem przy ścianie i przełóż nogi w górę na ścianę. Pośladki przy ścianie lub kawałek od niej, ręce luźno.",
                 "Szybkie wstawanie.")
    case .finalRelaxation:
        return T("Relaks końcowy",
                 "Leżenie na plecach, ręce wzdłuż ciała, dłonie do góry. Oddychaj swobodnie. Po kolei rozluźnij twarz, barki, ręce, brzuch i nogi.",
                 "Spięta szczęka i barki.")
    case .slowBreathing:
        return T("Wolne oddychanie",
                 "Siad lub leżenie. Wdech nosem przez 4 s do brzucha, wydech 6 s. Nie podczas jazdy samochodem ani w wodzie.",
                 "Wielkie wdechy na siłę, unoszenie barków.")
    case .longExhale:
        return T("Długi wydech",
                 "Jak wolne oddychanie, tylko z dłuższym wydechem: wdech 4 s, wydech 8 s. Jeśli 8 s to za dużo, wydychaj 6 s.",
                 "Wielkie wdechy na siłę, unoszenie barków.")
    case .boxBreathing:
        return T("Oddech kwadratowy",
                 "Wdech 4 s, wstrzymaj 4 s, wydech 4 s, wstrzymaj 4 s. Nigdy nie wstrzymuj dłużej niż 4 s.",
                 "Wstrzymywanie oddechu na siłę.")
    case .bodyScan:
        return T("Skanowanie ciała",
                 "Połóż się. Po kolei zauważ stopy, łydki, uda, miednicę, brzuch, dłonie, barki i twarz i rozluźnij każdą partię.",
                 "Pośpiech.")
    }
}
