import Foundation

extension SRPEStrings {
    static let pl = SRPEStrings(
        lateMark: "Dodane później",
        lateWhy: "Dlaczego? Ocena podana później niż 48 godzin po treningu jest oznaczona, bo pamięć wysiłku słabnie. U 38 nastolatków ocena po 24 godzinach była prawie taka sama jak podana od razu (r = 0,98); po 72 godzinach już nie (r = 0,73). Jedno badanie, tylko abstrakt: Scantlebury 2018. Granica 48 godzin to nasz wybór. Ocena nadal liczy się w całości.",
        lateCount: { "Oceny dodane później: \($0)" },
        unrecordedTitle: "Był trening bez zegarka?",
        unrecordedBody: "Trening bez zapisu nie wchodzi do twojego tygodniowego obciążenia. Dodaj go z czasem trwania i tym, jak był ciężki.",
        unrecordedPlanned: { "Brak zapisu planowanego treningu: \($0)." },
        addSession: "Dodaj trening",
        addSessionTitle: "Trening bez zegarka",
        sessionStart: "Początek",
        sessionLength: "Czas trwania",
        sessionEffort: "Jak ciężko było?",
        minutesValue: { "\($0) min" },
        byHand: "Dodane ręcznie, bez zapisu",
        returnShare: { "Ostatnie 7 dni to \($0) % twojego zwykłego tygodnia sprzed przerwy." },
        hardDayOutside: "Ciężki dzień poza piłką",
        hardDayOutsideNote: "Tylko notatka dla ciebie. Nie zmienia żadnej liczby ani rady."
    )
}
