import Foundation

extension SleepProfileStrings {
    static let pl = SleepProfileStrings(
        sleepSettingsTitle: "Sen",
        needQuestion: "Ile godzin snu potrzebujesz do dobrego wypoczynku?",
        needQuestionNote: "Twoja odpowiedź jest punktem wyjścia planu snu, dopóki aplikacja nie ma dość twoich nocy. Potem pokazuje się obok wartości z twoich nocy, gdy różnią się o godzinę lub więcej. Plan nigdy nie schodzi poniżej 7 ani nie przekracza 10 godzin. Zostaje na tym iPhonie i w twojej własnej kopii zapasowej.",
        needNotSure: "Nie wiem",
        needAnswered: "Twoja potrzeba snu to twoja własna odpowiedź, dopóki zegarek nie zapisze tygodnia twoich nocy.",
        needCheck: { answer, computed in "Twoja odpowiedź: około \(answer). Z twoich nocy wychodzi około \(computed). Plan opiera się na twoich nocach." },
        worksShifts: "Pracuję zmianowo",
        worksShiftsNote: "Regularność jest wtedy pokazywana tylko jako informacja, nigdy jako cel. Oznacz noce po nocnej zmianie w przeglądzie snu: nie wchodzą do twojego zwykłego zakresu.",
        markNightTitle: "Oznacz noc",
        markNightNote: "Oznaczona noc nie wchodzi do zwykłego zakresu, potrzeby snu, zwykłej pory wstawania ani regularności. Odsypianie jest w porządku i nigdy nie liczy się przeciwko tobie.",
        labelNightShift: "Nocna zmiana",
        labelUnusual: "Nietypowa noc",
        labelNone: "Bez oznaczenia",
        markedNight: { "Ostatnia noc \($0): oznaczona przez ciebie, więc nie jest porównywana ze zwykłą i nie liczy się." },
        regularityTitle: "Regularność",
        regularityLearning: "Średnie pory pokażą się po tygodniu zapisanych nocy.",
        regularityAverages: { fall, wake in "W ostatnich czterech tygodniach zwykle zasypiasz około \(fall), a budzisz się około \(wake)." },
        regularityVariation: { "W ostatnich dwunastu tygodniach pora zasypiania zmieniała się z nocy na noc o około \($0) min (odchylenie standardowe)." },
        regularityVariationLater: "To, jak bardzo pora zasypiania zmienia się z nocy na noc, pokaże się po około sześciu tygodniach nocy.",
        regularityLeftOut: "Oznaczone przez ciebie noce nie wchodzą do obliczeń.",
        regularityNote: "To informacja o twoich własnych nocach, nie cel.",
        regularityShiftNote: "Twoje pory wynikają ze zmian i mogą mocno różnić się z nocy na noc. To informacja, nie cel.",
        departureLabel: "Godzina wyjazdu",
        departureNone: "Nie podano",
        departureNote: "Przy meczu wyjazdowym plan snu trzyma wtedy 3 godziny między pobudką a wyjazdem, jeśli to wcześniej niż według reguły startu meczu. To szacunek, nie sprawdzona reguła. Nie dodaje żadnego przypomnienia.",
        planDeparture: { "Wyjazd o \($0) prawdopodobnie wymaga wcześniejszej pobudki: plan trzyma 3 godziny między pobudką a wyjazdem, tak jak przed pierwszym gwizdkiem. To szacunek, nie sprawdzona reguła." },
        stagesNewAlgorithm: { major, date in "Od \(date) zegarek ma watchOS \(major), którego algorytm snu prawdopodobnie różni się od poprzedniego, więc zwykły zakres faz zaczyna się od nowa." },
        stagesShow: "Pokaż fazy snu",
        stagesHide: "Ukryj fazy snu",
        matchDayOff: { list, line in capitalisedSentence("\(list) poza twoją normą, więc poniżej \(line).") }
    )
}
