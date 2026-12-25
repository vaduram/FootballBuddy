import Foundation

extension HomeStrengthStrings {
    static let pl = HomeStrengthStrings(
        title: "Siła w domu",
        intro: "Wybierz partie, które chcesz wzmocnić.",
        sameForEveryone: "Ogólna siła i równowaga, takie same dla każdego.",
        withWhat: "Z gumą, z rzeczami z domu albo bez niczego.",
        ownWeight: "Własna waga",
        equipment: { item in
            switch item {
            case .longBand: "Długa guma"
            case .miniBand: "Mini guma (pętla)"
            case .household: "Rzeczy z domu (ściana, stopień, krzesło, plecak, ręcznik)"
            }
        },
        load: { load in
            switch load {
            case .ownWeight: "Własna waga"
            case .band: "Z gumą"
            case .backpack: "Z plecakiem"
            case .heelsOnChair: "Pięty na krześle"
            }
        },
        bandUnderFoot: "Długa pętla pod przednią stopą i przez barki.",
        bandInHands: "Długa pętla pod stopą podporową, drugi koniec w dłoniach.",
        bandOnKnees: "Mini guma tuż nad kolanami.",
        backpackOnBack: "Plecak na plecach.",
        backpackOnHips: "Plecak na biodrach, przytrzymuj go rękami.",
        heelsOnChair: "Pięty na stabilnym krześle lub kanapie przy ścianie.",
        exercise: { exercise in
            switch exercise {
            case .ankleEversionPress: HomeExerciseText(
                "Usiądź i naciskaj zewnętrzną krawędzią stopy na ścianę lub drugą stopę, nie ruszając nią.",
                "Pracuje tylko stopa, kolano się nie rusza.")
            case .ankleEversionBand: HomeExerciseText(
                "Usiądź z pętlą wokół obu przodostopi, skręć jedną stopę na zewnątrz i wróć powoli.",
                "Pięta zostaje na podłodze.")
            case .adductorSqueeze: HomeExerciseText(
                "Połóż się na plecach i ściśnij kolanami poduszkę lub pięści.",
                "Zwiększaj siłę przez 2 sekundy i oddychaj dalej.")
            case .bandAdduction: HomeExerciseText(
                "Stań bokiem do niskiego mocowania z pętlą na bliższej kostce i przeciągnij tę nogę przed drugą.",
                "Stój prosto i wracaj powoli.")
            case .sideLyingAbduction: HomeExerciseText(
                "Połóż się na boku i unieś górną nogę.",
                "Palce do przodu, noga lekko z tyłu.")
            case .bandSideWalk: HomeExerciseText(
                "Z pętlą nad kolanami rób w półprzysiadzie małe kroki w bok.",
                "Kolana na zewnątrz, stopy się nie stykają.")
            case .bridgeWalkout: HomeExerciseText(
                "Z mostka odchodź piętami małymi krokami i wróć.",
                "Biodra zostają w górze.")
            case .slidingLegCurl: HomeExerciseText(
                "W mostku z piętami na ręczniku na gładkiej podłodze wysuń stopy i przyciągnij je z powrotem.",
                "Biodra w górze, powoli przy wysuwaniu.")
            case .bandLegCurl: HomeExerciseText(
                "Połóż się na brzuchu z pętlą wokół obu kostek, jedną stopę trzymaj nieruchomo, a drugą piętę przyciągnij do pośladków.",
                "Biodra zostają na podłodze.")
            default: nil
            }
        },
        noSwap: "Tu nie ma innej możliwości.",
        warmUpNote: "Zacznij od 2 minut marszu w miejscu.",
        effortNote: "Lekkie też musi działać: kończ serię z zapasem 2–3 powtórzeń.",
        secondsEach: { "każde około \($0) s" },
        stopNote: "Przerwij przy bólu powyżej 3 na 10, nagłym ostrym bólu, zawrotach głowy, bólu w klatce piersiowej lub niezwykłej duszności oraz gdy technika się sypie. Przy obrzęku, utykaniu lub chorobie opuść trening.",
        bandSafety: "Przed każdym treningiem sprawdź gumę, także przy mocowaniu, czy nie ma nacięć, pęknięć i dziur; uszkodzoną wyrzuć. Nie rozciągaj jej bardziej niż do trzykrotnej długości, nie wieszaj na niej ciężaru ciała, nie puszczaj napiętej i trzymaj ją z dala od twarzy; producenci zalecają też ochronę oczu. Ruszaj się powoli i przechowuj ją w chłodzie, suchu i bez słońca. Wiele gum zawiera lateks: przy alergii na lateks użyj gumy bez lateksu albo żadnej.",
        anchorSafety: "Zamocuj gumę do nieruchomego, ciężkiego przedmiotu, który się nie przewróci, nie przesunie i jej nie przetnie, albo użyj kotwy drzwiowej na zamkniętych na klucz drzwiach. Nigdy do klamki, krzesła ani kaloryfera. Sprawdź powolnym pociągnięciem i obserwuj mocowanie w trakcie serii.",
        householdSafety: "Oprzyj krzesło lub kanapę o ścianę, użyj suchego stopnia z poręczą, ślizgaj ręcznik tylko po gładkiej podłodze i ćwicz równowagę przy ścianie. Zamknij plecak i zacznij od 3–5 kg.",
        askFirst: "Zanim zaczniesz, zapytaj lekarza lub fizjoterapeutę, jeśli masz chorobę serca, wysokie ciśnienie, bóle w klatce piersiowej, zawroty głowy lub omdlenia; inną przewlekłą chorobę albo bierzesz na nią leki; dolegliwości kości, stawów, mięśni lub ścięgien teraz lub w ostatnich 12 miesiącach, które ruch mógłby nasilić, albo jesteś niedawno po operacji; albo jeśli jesteś w ciąży, masz ćwiczyć tylko pod nadzorem lub od dawna nie ćwiczysz.",
        blockAreaRecently: "Tę partię ćwiczono dziś lub wczoraj.",
        blockWeekDone: "Domowe treningi siłowe na ten tydzień są zrobione.",
        blockNordic: "Nordic dziś lub wczoraj, więc ten trening czeka.",
        blockGymLegs: "Za blisko treningu nóg na siłowni.",
        blockCopenhagen: "Ćwiczenie kopenhaskie jest już dziś zrobione.")
}
