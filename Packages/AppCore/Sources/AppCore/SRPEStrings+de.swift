import Foundation

extension SRPEStrings {
    static let de = SRPEStrings(
        lateMark: "Später ergänzt",
        lateWhy: "Warum? Eine Bewertung, die mehr als 48 Stunden nach der Einheit abgegeben wird, ist markiert, weil die Erinnerung an die Anstrengung verblasst. Bei 38 Jugendlichen war die Bewertung nach 24 Stunden fast gleich wie die sofortige (r = 0,98); nach 72 Stunden nicht mehr (r = 0,73). Eine Studie, nur Abstract: Scantlebury 2018. Die 48-Stunden-Grenze ist unsere Wahl. Die Bewertung zählt weiterhin voll.",
        lateCount: { "Später ergänzte Bewertungen: \($0)" },
        unrecordedTitle: "Hast du ohne die Uhr trainiert?",
        unrecordedBody: "Eine Einheit ohne Aufzeichnung fehlt in deiner Wochenbelastung. Trage sie mit Dauer und Anstrengung nach.",
        unrecordedPlanned: { "Keine Aufzeichnung beim geplanten Training: \($0)." },
        addSession: "Einheit hinzufügen",
        addSessionTitle: "Einheit ohne Uhr",
        sessionStart: "Beginn",
        sessionLength: "Dauer",
        sessionEffort: "Wie anstrengend war es?",
        minutesValue: { "\($0) Min." },
        byHand: "Von Hand ergänzt, ohne Aufzeichnung",
        returnShare: { "Die letzten 7 Tage sind \($0) % deiner üblichen Woche vor der Pause." },
        hardDayOutside: "Harter Tag außerhalb des Fußballs",
        hardDayOutsideNote: "Nur eine Notiz für dich. Sie ändert keine Zahl und keinen Rat."
    )
}
