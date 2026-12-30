import Foundation

extension PainStrings {
    static let pl = PainStrings(
        logTitle: "Dziennik bólu",
        anythingHurting: "Coś cię boli?",
        anythingHurtingDetail: "Zapisz, gdzie i jak bardzo. Dzisiejsza sugestia to uwzględni.",
        logPain: "Zapisz ból",
        update: "Aktualizuj",
        gone: "Już nie boli",
        cardNothing: "Nic nie zapisano. Jeśli coś cię boli, zapisz to tutaj.",
        cardRow: { "\($0) · \($1)/10" },
        cardStale: { "\($0): zapisane dwa tygodnie temu lub wcześniej. Jak jest teraz?" },
        footer: "To nie jest porada medyczna. Jeśli ból się utrzymuje lub nasila, zgłoś się do specjalisty.",
        historyTitle: "Wcześniejsze wpisy",

        whereQuestion: "Gdzie boli?",
        figureFront: "Z przodu",
        figureBack: "Z tyłu",
        levelQuestion: "Jak bardzo bolało najmocniej w ostatnich 24 godzinach?",
        level: { "\($0)/10" },
        levelNone: "0 brak bólu",
        levelWorst: "10 najgorszy możliwy",
        onsetQuestion: "Jak to się zaczęło?",
        onsetSudden: "Nagle",
        onsetGradual: "Stopniowo",
        onsetHint: "Nagle znaczy w jednej chwili: przy sprincie, w starciu, przy lądowaniu lub obrocie.",
        sinceQuestion: "Od kiedy?",
        noteTitle: "Notatka (opcjonalnie)",
        notePlaceholder: "Widzisz ją tylko ty. Nie wpisuj danych innych osób.",
        questionsTitle: "Pytania bezpieczeństwa",
        questionsIntro: "Tak lub nie. Te pytania nie mówią, co się dzieje; pokazują, kiedy lekarz lub fizjoterapeuta powinien to obejrzeć.",
        yes: "Tak",
        no: "Nie",
        answerAll: "Odpowiedz na wszystkie pytania, aby zapisać.",
        question: { question, region in
            switch question {
            case .cannotWalk: "Czy od początku nie jesteś w stanie zrobić 4 kroków?"
            case .bonyTenderness:
                region == .knee
                    ? "Czy boli, gdy naciskasz kostny guzek po zewnętrznej stronie tuż pod kolanem albo samą rzepkę?"
                    : "Czy boli, gdy naciskasz kostny guzek po wewnętrznej lub zewnętrznej stronie kostki, kość na zewnętrznym brzegu stopy albo górną część środka stopy?"
            case .kneeBend: "Czy nie możesz zgiąć kolana do kąta prostego (90°)?"
            case .popSwelling: "Czy był słyszalny lub wyczuwalny trzask i czy w ciągu kilku godzin pojawił się obrzęk?"
            case .lockingGivingWay: region == .hip ? "Czy biodro się blokuje lub zacina?" : "Czy kolano się blokuje, zacina lub ucieka?"
            case .numbness: "Drętwienie, mrowienie lub nowe osłabienie w nodze albo stopie?"
            case .saddleNumbness: "Drętwienie wokół narządów płciowych lub pośladków albo nowe problemy z kontrolą lub czuciem pęcherza czy jelit?"
            case .systemic: "Gorączka lub ogólne złe samopoczucie, niewyjaśniona utrata wagi albo ból, który budzi cię w nocy i nie słabnie przy zmianie pozycji?"
            case .hardImpact: "Czy zaczęło się od mocnego upadku lub zderzenia?"
            case .headKnock: "Czy było uderzenie w głowę?"
            case .chestPain: "Podczas wysiłku ból w klatce piersiowej, omdlenie, kołatanie serca lub nietypowa duszność?"
            case .calfKick: "Czy było to jak nagłe kopnięcie w łydkę lub piętę, albo czy łydka jest bez uderzenia spuchnięta, ciepła i zaczerwieniona?"
            }
        },
        flagLabel: { question in
            switch question {
            case .cannotWalk: "nie da się zrobić 4 kroków"
            case .bonyTenderness: "kość boli przy ucisku"
            case .kneeBend: "kolano nie zgina się do 90°"
            case .popSwelling: "trzask z obrzękiem"
            case .lockingGivingWay: "blokowanie lub uciekanie"
            case .numbness: "drętwienie, mrowienie lub osłabienie"
            case .saddleNumbness: "drętwienie pośladków albo problemy z pęcherzem lub jelitami"
            case .systemic: "gorączka, utrata wagi lub nocny ból"
            case .hardImpact: "mocny upadek lub zderzenie"
            case .headKnock: "uderzenie w głowę"
            case .chestPain: "ból w klatce piersiowej lub omdlenie przy wysiłku"
            case .calfKick: "nagłe kopnięcie w łydkę lub spuchnięta, ciepła łydka"
            }
        },
        flagSevere: "ból 7/10 lub więcej",
        flagRising: "ból rośnie z wpisu na wpis",
        list: { joinedList($0, and: "i") },

        emergencyTitle: "Natychmiast wezwij pomoc medyczną",
        emergencyBack: { "Ból pleców razem z drętwieniem wokół pośladków lub nowymi problemami z pęcherzem albo jelitami wymaga pilnej pomocy medycznej. Zadzwoń teraz pod \($0) lub jedź na szpitalny oddział ratunkowy." },
        emergencyChest: { "Ból w klatce piersiowej, omdlenie, kołatanie serca lub nietypowa duszność podczas wysiłku wymagają pilnej pomocy medycznej. Przerwij wysiłek i zadzwoń teraz pod \($0) lub jedź na szpitalny oddział ratunkowy." },
        referralTitle: "Daj to sprawdzić",
        referralBody: { "Coś z twoich odpowiedzi (\($0)) jest powodem, by lekarz lub fizjoterapeuta obejrzał to, zanim zaczniesz trenować tę okolicę. Football Buddy do tego czasu nie planuje dla niej treningu." },
        referralToday: "Daj to sprawdzić jeszcze dziś.",
        headKnockTitle: "Uderzenie w głowę",
        headKnockBody: "Po uderzeniu w głowę lekarz lub fizjoterapeuta powinien cię zbadać, zanim znowu będziesz trenować lub grać, i powiedzieć, kiedy możesz wrócić. Football Buddy do tego czasu nie zaproponuje żadnego treningu.",
        headKnockTimeline: "Brytyjskie wytyczne dla sportu amatorskiego (Concussion Guidelines for Non-Elite (Grassroots) Sport, aktualizacja 2024): daj się zbadać pracownikowi ochrony zdrowia w ciągu 24 godzin; co najmniej 24 godziny bez sportu i treningu. Trening, w którym można dostać w głowę, dopiero po 14 dniach bez objawów, a mecz najwcześniej w dniu 21 (dzień uderzenia to dzień 0). Objawy dłużej niż 28 dni: idź do lekarza. Decyduje lekarz lub fizjoterapeuta; Football Buddy tego nie potrafi.",
        headKnockSigns: "Objawy alarmowe, przy których potrzebna jest pilna pomoc medyczna, w razie potrzeby karetka (te same wytyczne): utrata przytomności, pogarszająca się przytomność, utrata pamięci, narastające splątanie lub rozdrażnienie, zmiana zachowania, nowe kłopoty z mową, czuciem, równowagą, siłą lub podwójne widzenie, drgawki, silny lub narastający ból głowy, powtarzające się wymioty, silny ból szyi, podejrzenie złamania czaszki, wcześniejsza operacja mózgu, zaburzenie krzepnięcia, leki rozrzedzające krew, zatrucie alkoholem lub narkotykami.",
        callNumber: { "Zadzwoń pod \($0)" },
        chestWarningTitle: "Ból w klatce piersiowej lub omdlenie",
        emergencyNumberLine: { "Numer alarmowy: \($0)." },
        recordWarning: "Zapisz i wstrzymaj propozycje treningów",
        clearButton: "Lekarz lub fizjoterapeuta to sprawdził i mogę trenować",
        clearNote: "Zapisywane jest tylko twoje słowo, nic o wizycie.",
        restTitle: "Dziś tylko regeneracja",
        restLevel: { "\($0): \($1)/10. Dzisiejsza sugestia to tylko regeneracja, a dodatki obciążające tę okolicę są pominięte." },
        restWorse: { "\($0): wyraźnie gorzej niż przy ostatnim wpisie. Dzisiejsza sugestia to tylko regeneracja, a dodatki obciążające tę okolicę są pominięte." },
        restNotSettled: { "\($0): rano po treningu się nie uspokoiło. Dzisiejsza sugestia to tylko regeneracja, a dodatki obciążające tę okolicę są pominięte." },
        restSudden: "Zaczęło się nagle w ostatnich dniach: zaktualizuj ten wpis za dwa dni.",
        restCommon: "Regeneracja oznacza brak intensywnej gry w piłkę i dodatków na tę okolicę, a nie leżenie w łóżku. Jeśli w ciągu tygodnia nie będzie wyraźnie lepiej albo się pogorszy, zgłoś się do lekarza lub fizjoterapeuty.",
        mildTitle: "Lżejszy dzień",
        mildBody: { "\($0): \($1)/10. Dzisiejsza sugestia jest o stopień lżejsza, a dodatki obciążające tę okolicę są pominięte." },
        mildKeptTitle: "Bez dodatków obciążających tę okolicę",
        mildCoachTitle: "Porozmawiaj z trenerem",
        mildKeptBody: { "\($0): \($1)/10. Dzisiejsza sugestia się nie zmienia, a dodatki obciążające tę okolicę są pominięte." },
        guardLine: "Jeśli trenujesz, przerwij wszystko, co podnosi ból powyżej 3/10. Jutro rano ankieta zapyta, czy się uspokoiło.",
        painFreeTitle: "Bez bólu",
        painFreeBody: "Oznaczone jako minione. Znowu obowiązuje zwykły plan.",
        clearedLine: "Według twojej informacji lekarz lub fizjoterapeuta to sprawdził.",
        negativeScreen: "Nic z listy bezpieczeństwa nie pasuje, więc aplikacja trzyma się planu ze zmianami powyżej. Nie potrafi powiedzieć, co się dzieje.",
        persistentLine: { "\($0): boli od dwóch tygodni lub dłużej albo wraca. Fizjoterapeuta może to obejrzeć." },

        dayEmergency: "Dziennik bólu: najpierw pomoc medyczna. Dziś bez treningu.",
        dayHeadKnock: "Dziennik bólu: uderzenie w głowę. Bez treningu, dopóki lekarz lub fizjoterapeuta nie pozwoli.",
        dayReferral: { "Dziennik bólu, \($0): daj to sprawdzić lekarzowi lub fizjoterapeucie, zanim zaczniesz to trenować. Do tego czasu tylko regeneracja." },
        dayRest: { "Dziennik bólu, \($0) \($1)/10: dziś tylko regeneracja. Jeśli się utrzymuje, zgłoś się do specjalisty." },
        dayMild: { "Dziennik bólu, \($0) \($1)/10: o stopień lżej, bez dodatków, które to obciążają. Przerwij wszystko, co podnosi ból powyżej 3/10." },
        dayMildKept: { "Dziennik bólu, \($0) \($1)/10: bez dodatków, które to obciążają. Przerwij wszystko, co podnosi ból powyżej 3/10." },
        dayMatch: "Dziś mecz: porozmawiaj z trenerem, zanim zagrasz.",
        dayMatchTomorrow: "Jutro mecz: porozmawiaj z trenerem, zanim zagrasz.",

        statusEmergency: "Natychmiast pomoc medyczna",
        statusReferral: "Daj to sprawdzić",
        statusHeadKnock: "Bez treningu do kontroli",
        statusRest: "Dziś tylko regeneracja",
        statusMild: "Lżejszy dzień, stop powyżej 3/10",
        statusMildKept: "Bez obciążających dodatków, stop powyżej 3/10",
        statusMildCoach: "Porozmawiaj z trenerem, stop powyżej 3/10",

        morningQuestion: { "\($0) po wczorajszym treningu: tak jak wcześniej?" },
        morningSettled: "Tak, jak wcześniej",
        morningWorse: "Nie, gorzej",
        routineGuard: "Masz zapisany ból. Przerwij, gdy przekroczy 3/10; jutro rano ankieta zapyta, jak się czujesz.",
        routineStop: "Stop: ból powyżej 3/10",

        consentIntro: "Przed pierwszym wpisem: co przechowuje dziennik bólu i dlaczego. To dane o zdrowiu, więc jest wyłączony, dopóki się nie zgodzisz.",
        consentRestoreIntro: "Ta kopia zapasowa zawiera dziennik bólu. To dane o zdrowiu, więc wróci tylko wtedy, gdy znowu się zgodzisz. Bez twojej zgody zostanie przywrócona reszta kopii, bez dziennika bólu.",
        consentWhat: "Co: okolica, jak bardzo boli, jak i kiedy się zaczęło, twoje odpowiedzi tak/nie i twoja notatka.",
        consentWhy: "Po co: by powiedzieć ci, kiedy zgłosić się do specjalisty, i by sugestie aplikacji były lżejsze. Nic więcej.",
        consentWhere: "Gdzie: tylko na tym iPhonie i w kopii zapasowej twojego iPhone'a. Nigdy nie jest udostępniany społeczności ani lidze, nigdy nie trafia do narzędzi analitycznych.",
        consentBackup: "Kopie zapasowe: plik kopii, który tworzysz w Ustawieniach, go zawiera. Plik nie ma hasła, więc trzymaj go w prywatnym miejscu.",
        consentDelete: "Usuniesz go w każdej chwili w Ustawieniach. Wycofanie zgody usuwa cały dziennik.",
        consentNotMedical: "Football Buddy to aplikacja fitness, a nie wyrób medyczny. Nie potrafi powiedzieć, co się dzieje.",
        consentAgree: "Zgadzam się",
        consentDecline: "Nie teraz",
        settingsOn: { "Włączony od \($0)" },
        settingsOff: "Wyłączony",
        settingsStart: "Włącz dziennik bólu",
        settingsEntries: { slavicPlural($0, one: "1 wpis", few: "\($0) wpisy", many: "\($0) wpisów") },
        settingsExport: "Eksportuj dziennik bólu (CSV)",
        settingsDelete: "Usuń dziennik bólu",
        settingsWithdraw: "Wycofaj zgodę i usuń",
        settingsFooter: "Zostaje na tym iPhonie, w kopii zapasowej twojego iPhone'a i w kopiach, które tworzysz. Nigdy nie jest udostępniany społeczności, lidze ani narzędziom analitycznym.",
        settingsDeleteConfirm: "Wszystkie wpisy bólu zostaną usunięte z tego iPhone'a. Zapisane kopie zapasowe pozostaną nietknięte."
    )
}
