import Foundation

private typealias N = ScoreNumbers

extension ScoreStrings {
    static let de = ScoreStrings(
        name: "Fußball-Bereitschaft",
        outOf100: { "\($0)/100" },
        usualDay: { "Üblicher Tag: \($0)" },
        withLevel: { "\($0) · \($1)" },
        accessibility: { "Fußball-Bereitschaft \($0) von 100, \($1), aus \($2) von \($3) Zeichen." },

        todayAbove: { "Heute \($0), über deinem üblichen Tag (\($1))." },
        todayNear: { "Heute \($0), nah an deinem üblichen Tag (\($1))." },
        todayBelow: { "Heute \($0), unter deinem üblichen Tag (\($1))." },
        off: { "Heute \($1): \($0) außerhalb deiner Norm, deshalb unter \($2)." },
        expectedAfterMatch: { "Nach einem Spiel bei dir üblich: \($0) \($1)." },
        adding: { "Pluspunkte: \($0)." },
        taking: { "Minuspunkte: \($0)." },
        allNearUsual: "Alle Zeichen liegen nah an deinen üblichen Werten.",
        restNearUsual: "Die anderen Zeichen liegen nah an deinen üblichen Werten.",
        provisional: "Vorläufig: Der heutige Check-in fehlt und kann die Zahl noch deutlich ändern.",
        learning: { "Die Zahl erscheint, sobald mindestens \($0) Zeichen ein Ergebnis haben (jetzt \($1) von \($2))." },
        affectedInside: { "Heute als beeinflusst markiert, bewegt die Zahl also nur innerhalb ihrer Farbe: \($0)." },
        ill: "Du fühlst dich krank: heute keine Zahl. Ruh dich aus.",
        changeUp: { "\($0) mehr als gestern. Größte Änderung: \($1)." },
        changeDown: { "\($0) weniger als gestern. Größte Änderung: \($1)." },

        barsTitle: { "Punkte gegenüber deinem üblichen Tag (\($0))" },
        notCounted: "zählt nicht",
        offTag: "außerhalb der Norm",
        afterMatchTag: "nach einem Spiel üblich",
        illName: "krank",

        trendNote: "Dieselben Zeichen wie die Diagramme unten, als eine Zahl.",
        trendCaption: { "Tage mit Zahl: \($0). Grün \($1), Orange \($2), Rot \($3)." },
        trendEmpty: "Noch kein Tag mit Zahl. Sie erscheint, sobald genug Zeichen ein Ergebnis haben.",
        trendLines: { "Gestrichelte Linien bei \($0) und \($1): dort wechselt die Farbe." },
        legendNumber: "Zahl",
        legendProvisional: "Ohne Check-in",

        metrics: { [german] }
    )

    static var german: MetricExplanation {
        MetricExplanation(
            id: "readinessScore",
            title: "Fußball-Bereitschaft (0–100)",
            summary: "Die vier Zeichen der Ampel als eine Zahl: \(N.usual) ist dein üblicher Tag.",
            what: "Eine Zahl von 0 bis 100 aus deinem Morgen-Check-in, dem Schlaf der letzten Nacht, deinem Ruhepuls und, mit Brustgurt, deiner Morgen-HRV. Jedes Zeichen gibt oder nimmt Punkte gegenüber deinen eigenen üblichen Werten, und die Karte listet sie auf: \(N.usual) plus diese Punkte ergibt die Zahl. Sie ist kein Erholungsprozentwert und nicht Apples Readiness (0–10).",
            why: "Eine Zahl liest sich schnell, kann aber verbergen, welches Zeichen abweicht. Deshalb sind die Punkte jedes Zeichens immer sichtbar, und die Zahl behält genau die Farben der Ampel.",
            howItWorks: "Jedes Zeichen wird in das Band gelegt, das du in den Erholungsdiagrammen siehst: 0 ist dein üblicher Wert, −1 die Linie, unter der das Zeichen abweicht, +1 der obere Rand des Bands. Darüber kommt nichts mehr dazu. Der Check-in zählt 1/3, der Schlaf 1/3 und das Herz 1/3 (Ruhepuls und HRV je 1/6; ohne Gurt trägt der Ruhepuls das ganze Drittel). Ein Zeichen ohne Ergebnis fällt weg, und die anderen teilen sich sein Gewicht. Die Zahl ist \(N.usual) + \(N.spread) × gewichteter Durchschnitt − \(N.penalty) für jedes abweichende Zeichen (höchstens zwei). Ein grüner Tag liegt so immer bei \(N.low(.green))–\(N.high(.green)), ein oranger bei \(N.low(.orange))–\(N.high(.orange)) und ein roter bei \(N.low(.red))–\(N.high(.red)): Die Zahl sagt nie etwas anderes als die Farbe. Am Tag nach einem Spiel wird der Check-in gegen deinen üblichen Tag gelegt, die Zahl zeigt also, dass du weniger frisch bist, während die Farbe grün bleiben kann. Die Zahl erscheint, sobald mindestens \(N.minimum) Zeichen ein Ergebnis haben; ohne heutigen Check-in ist sie vorläufig; an einem Tag, an dem du dich als krank markierst, gibt es keine Zahl. Der Vorschlag für heute und deine Pläne richten sich nach der Farbe, nicht nach der Zahl.",
            whatToDo: "Lies zuerst die Farbe, dann die Punkte: Sie zeigen, welches Zeichen sich bewegt hat. Änderungen unter etwa \(N.change) Punkten von einem Tag zum nächsten sind meist Rauschen, deshalb kommentiert die App nur größere. \(N.usual) ist dein normaler Tag und 100 ein seltener, kein Ziel.",
            limits: "Sie beschreibt deine Erholung gegenüber deiner eigenen Norm. Sie ist nicht validiert, sagt weder Leistung noch Verletzungen oder Krankheit voraus und lässt sich nicht mit anderen Spielern oder mit Bereitschaftswerten von Oura, WHOOP, Garmin oder Apple vergleichen. Sie bleibt auf deinen Geräten und wird nie geteilt.",
            evidence: "Kein zusammengesetzter Bereitschaftswert ist validiert, und die Hersteller veröffentlichen ihre Formeln nicht. Die Teile folgen der Forschung: Der Check-in ist das empfindlichste Zeichen, und HRV-Studien haben hartes Training zurückgehalten, wenn ein Zeichen abwich, statt es wegzumitteln. Die Zahlen \(N.usual), \(N.spread) und \(N.penalty), die Gewichte und das Minimum sind eigene Entscheidungen der App."
        )
    }
}
