import Foundation

private typealias N = ScoreNumbers

extension ScoreStrings {
    static let pl = ScoreStrings(
        name: "Gotowość do gry",
        outOf100: { "\($0)/100" },
        usualDay: { "Zwykły dzień: \($0)" },
        withLevel: { "\($0) · \($1)" },
        accessibility: { "Gotowość do gry \($0) na 100, \($1), na podstawie \($2) z \($3) wskaźników." },

        todayAbove: { "Dziś \($0), powyżej twojego zwykłego dnia (\($1))." },
        todayNear: { "Dziś \($0), blisko twojego zwykłego dnia (\($1))." },
        todayBelow: { "Dziś \($0), poniżej twojego zwykłego dnia (\($1))." },
        off: { "Dziś \($1): \($0) poza twoją normą, dlatego poniżej \($2)." },
        expectedAfterMatch: { "Typowe u ciebie po meczu: \($0) \($1)." },
        adding: { "Na plus: \($0)." },
        taking: { "Na minus: \($0)." },
        allNearUsual: "Wszystkie wskaźniki są blisko twoich zwykłych wartości.",
        restNearUsual: "Pozostałe wskaźniki są blisko twoich zwykłych wartości.",
        provisional: "Wstępnie: brakuje dzisiejszej ankiety, a ona może jeszcze mocno zmienić liczbę.",
        learning: { needed, have, total in
            "Liczba pojawi się, gdy wynik będzie miało co najmniej \(slavicPlural(needed, one: "1 wskaźnik", few: "\(needed) wskaźniki", many: "\(needed) wskaźników")) (teraz \(have) z \(total))."
        },
        affectedInside: { "Dziś oznaczone jako zmienione, więc przesuwa liczbę tylko w obrębie jej koloru: \($0)." },
        ill: "Źle się czujesz: dziś bez liczby. Odpocznij.",
        changeUp: { "O \($0) więcej niż wczoraj. Największa zmiana: \($1)." },
        changeDown: { "O \($0) mniej niż wczoraj. Największa zmiana: \($1)." },

        barsTitle: { "Punkty względem twojego zwykłego dnia (\($0))" },
        notCounted: "nie liczy się",
        offTag: "poza normą",
        afterMatchTag: "typowe po meczu",
        illName: "choroba",

        trendNote: "Te same wskaźniki co wykresy poniżej, w jednej liczbie.",
        trendCaption: { "Dni z liczbą: \($0). Zielone \($1), pomarańczowe \($2), czerwone \($3)." },
        trendEmpty: "Jeszcze nie ma dnia z liczbą. Pojawi się, gdy wystarczająco wskaźników będzie miało wynik.",
        trendLines: { "Linie przerywane na \($0) i \($1): tam zmienia się kolor." },
        legendNumber: "Liczba",
        legendProvisional: "Bez ankiety",

        metrics: { [polish] }
    )

    static var polish: MetricExplanation {
        MetricExplanation(
            id: "readinessScore",
            title: "Gotowość do gry (0–100)",
            summary: "Cztery wskaźniki sygnalizacji w jednej liczbie: \(N.usual) to twój zwykły dzień.",
            what: "Jedna liczba od 0 do 100 z porannej ankiety, snu z ostatniej nocy, tętna spoczynkowego i, z pasem piersiowym, porannego HRV. Każdy wskaźnik dodaje lub odejmuje punkty względem twoich własnych zwykłych wartości, a karta je pokazuje: \(N.usual) plus te punkty to liczba. To nie jest procent regeneracji ani Readiness od Apple (0–10).",
            why: "Jedną liczbę czyta się szybko, ale może ukryć, który wskaźnik odbiega od normy. Dlatego punkty każdego wskaźnika są zawsze widoczne, a liczba trzyma dokładnie kolory sygnalizacji.",
            howItWorks: "Każdy wskaźnik trafia do pasma, które widzisz na wykresach Regeneracji: 0 to twoja zwykła wartość, −1 linia, poniżej której wskaźnik jest poza normą, +1 górna krawędź pasma. Powyżej nic już nie dodaje. Ankieta waży 1/3, sen 1/3 i serce 1/3 (tętno spoczynkowe i HRV po 1/6; bez pasa tętno spoczynkowe ma całą jedną trzecią). Wskaźnik bez wyniku jest pomijany, a pozostałe dzielą się jego wagą. Liczba to \(N.usual) + \(N.spread) × średnia ważona − \(N.penalty) za każdy wskaźnik poza normą (najwyżej za dwa). Zielony dzień ma więc zawsze \(N.low(.green))–\(N.high(.green)), pomarańczowy \(N.low(.orange))–\(N.high(.orange)), a czerwony \(N.low(.red))–\(N.high(.red)): liczba nigdy nie mówi nic innego niż kolor. Dzień po meczu ankieta jest porównywana ze zwykłym dniem, więc liczba pokazuje, że jesteś mniej świeży, choć kolor może zostać zielony. Liczba pojawia się, gdy wynik ma co najmniej \(slavicPlural(N.minimum, one: "1 wskaźnik", few: "\(N.minimum) wskaźniki", many: "\(N.minimum) wskaźników")); bez dzisiejszej ankiety jest wstępna; w dniu, w którym zaznaczysz chorobę, liczby nie ma. Dzisiejsza sugestia i twoje plany kierują się kolorem, nie liczbą.",
            whatToDo: "Najpierw patrz na kolor, potem na punkty: pokazują, który wskaźnik się zmienił. Zmiany poniżej około \(N.change) punktów z dnia na dzień to głównie szum, dlatego aplikacja komentuje tylko większe. \(N.usual) to twój normalny dzień, a 100 wyjątkowy, nie cel.",
            limits: "Opisuje twoją regenerację względem twojej własnej normy. Nie jest zwalidowana, nie przewiduje wyników, kontuzji ani choroby i nie da się jej porównać z innymi zawodnikami ani z wynikami gotowości od Oura, WHOOP, Garmina czy Apple. Zostaje na twoich urządzeniach i nigdy nie jest udostępniana.",
            evidence: "Żaden złożony wynik gotowości nie został zwalidowany, a producenci nie publikują swoich wzorów. Części opierają się na badaniach: ankieta jest najczulszym wskaźnikiem, a badania z treningiem sterowanym HRV wstrzymywały ciężki trening, gdy wskaźnik był poza normą, zamiast go uśredniać. Liczby \(N.usual), \(N.spread) i \(N.penalty), wagi i minimum to własne wybory aplikacji."
        )
    }
}
