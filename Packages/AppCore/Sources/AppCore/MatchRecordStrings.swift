import Foundation

/// The texts of the match record: format and type, the rating anchors, the enjoyment question, the rating by result and
/// "I play for fun" (package B7a). Kept apart from `Strings` so this work does not touch the shared tables.
public struct MatchRecordStrings: Sendable {
    public let formatHeading: String
    public let typeHeading: String
    public let format11: String
    public let format9: String
    public let format7: String
    public let format5: String
    public let formatIndoor: String
    public let typeLeague: String
    public let typeFriendly: String
    public let typeVeterans: String
    /// Under the format and type in the diary: where the start values come from and what older matches count as.
    public let setupNote: String
    /// The one line a match without a reference shows (not 11 a side, or veterans).
    public let referenceOnly11: String
    /// Which format the season's per-90 numbers are from, and how many counted matches of other formats are left out.
    public let otherFormatsLeftOut: @Sendable (String, Int) -> String
    public let halfByFormatTitle: String
    public let halfByFormatNote: String
    public let halfByFormatReset: String
    /// Next to the 1-10 scale.
    public let ratingAnchors: String
    public let ratingLater: String
    public let joyQuestion: String
    public let joyScale: String
    public let joyWhy: String
    public let joyLabel: String
    public let mirrorTitle: String
    public let mirrorWin: String
    public let mirrorDraw: String
    public let mirrorLoss: String
    public let mirrorNote: String
    /// "7 matches".
    public let matchesCount: @Sendable (Int) -> String
    public let funTitle: String
    public let funDetail: String
    public let funWhy: String
    /// In the diary in place of the rating.
    public let funOnNote: String
    /// The diary card's prompt when there is no rating to add.
    public let diaryPromptNoRating: String

    public static var current: MatchRecordStrings { strings(.current) }

    public static func strings(_ language: AppLanguage) -> MatchRecordStrings {
        switch language {
        case .en: .en
        case .cs: .cs
        case .de: .de
        case .fr: .fr
        case .es: .es
        case .pl: .pl
        }
    }

    public func format(_ format: MatchFormat) -> String {
        switch format {
        case .elevenASide: format11
        case .nineASide: format9
        case .sevenASide: format7
        case .fiveASide: format5
        case .indoor: formatIndoor
        }
    }

    public func type(_ type: MatchType) -> String {
        switch type {
        case .league: typeLeague
        case .friendly: typeFriendly
        case .veterans: typeVeterans
        }
    }

    static let en = MatchRecordStrings(
        formatHeading: "Format",
        typeHeading: "Type",
        format11: "11 a side", format9: "9 a side", format7: "7 a side", format5: "5 a side", formatIndoor: "Indoor",
        typeLeague: "League", typeFriendly: "Friendly", typeVeterans: "Veterans",
        setupNote: "A new match starts with the format and type of your last one. Matches recorded before this option count as 11 a side, league: change it here if that is wrong.",
        referenceOnly11: "The app's references are for 11-a-side matches only, and we found no GPS study of veterans' matches, so this match has no comparison. The format changes the distance per minute up to twofold: about 50 m/min in recreational indoor 5 a side (Stojanović 2020) and about 72 m/min in recreational 9 a side (Everard 2026), against about 95–113 m/min in one amateur 11-a-side team (Miguel 2022).",
        otherFormatsLeftOut: { format, n in "The per-90 numbers are from your matches in the \(format) format, the one you play most. \(n) \(n == 1 ? "match" : "matches") of other formats \(n == 1 ? "is" : "are") left out." },
        halfByFormatTitle: "Half length by format",
        halfByFormatNote: "Set a half length for a format if it differs. A format you leave alone uses the length above.",
        halfByFormatReset: "One length for all formats",
        ratingAnchors: "1–3 below your level · 4–6 a usual match · 7–8 above your usual · 9–10 one of your best",
        ratingLater: "You can change the rating later, for example the next day.",
        joyQuestion: "How much did you enjoy it?",
        joyScale: "1 = not at all, 5 = a lot. Optional.",
        joyWhy: "Why we ask: in one study of football players aged 16–21, enjoyment was the main predictor of who left organised football (Van Yperen 2022, average age 17.7 years, so for adults this is an assumption). Your answer changes no number and no advice.",
        joyLabel: "Enjoyed",
        mirrorTitle: "Rating by result",
        mirrorWin: "After a win", mirrorDraw: "After a draw", mirrorLoss: "After a loss",
        mirrorNote: "Your average rating for matches that have both a result and a rating. The result pulls a rating: in one study, journalists rated players higher after a match won on penalties, even players who took no kick (Kausel 2019). A result appears from 5 such matches.",
        matchesCount: { n in "\(n) \(n == 1 ? "match" : "matches")" },
        funTitle: "I play for fun",
        funDetail: "After a match there is no rating and no comparison with references or other matches. The recording, the diary and the enjoyment question stay, and the numbers are there when you open the details. Nothing is deleted; you can turn it off any time.",
        funWhy: "Why: in six experiments, people who measured an activity did more of it but enjoyed it less (Etkin 2016; the examples were walking and reading, not sport). That may or may not be true for you.",
        funOnNote: "I play for fun is on, so there is no rating. You can turn it off in Settings.",
        diaryPromptNoRating: "Add minutes, goals and assists. Opponent and result come from the fixture list when it has them."
    )

    static let cs = MatchRecordStrings(
        formatHeading: "Formát",
        typeHeading: "Typ",
        format11: "11 na 11", format9: "9 na 9", format7: "7 na 7", format5: "5 na 5", formatIndoor: "Hala",
        typeLeague: "Mistrovský", typeFriendly: "Přátelský", typeVeterans: "Veteráni",
        setupNote: "Nový zápas začíná s formátem a typem tvého posledního zápasu. Zápasy nahrané před touto volbou se počítají jako 11 na 11, mistrovský: když to neplatí, změň to tady.",
        referenceOnly11: "Reference v aplikaci jsou jen pro zápasy 11 na 11 a GPS studii zápasů veteránů jsme nenašli, proto tenhle zápas nemá srovnání. Formát mění vzdálenost za minutu až dvojnásobně: v rekreační hale 5 na 5 asi 50 m/min (Stojanović 2020), v rekreačním 9 na 9 asi 72 m/min (Everard 2026), v jednom amatérském týmu 11 na 11 asi 95–113 m/min (Miguel 2022).",
        otherFormatsLeftOut: { format, n in "Čísla na 90 minut jsou z tvých zápasů ve formátu \(format), který hraješ nejčastěji. Vynecháno: \(n) \(czechPlural(n, one: "zápas", few: "zápasy", many: "zápasů")) jiného formátu." },
        halfByFormatTitle: "Délka poločasu podle formátu",
        halfByFormatNote: "Když se délka poločasu u některého formátu liší, nastav ji zvlášť. Formát, který neměníš, používá délku výše.",
        halfByFormatReset: "Jedna délka pro všechny formáty",
        ratingAnchors: "1–3 pod tvou úrovní · 4–6 běžný zápas · 7–8 nad tvým obvyklým · 9–10 jeden z tvých nejlepších",
        ratingLater: "Hodnocení můžeš později změnit, třeba druhý den.",
        joyQuestion: "Jak moc tě to bavilo?",
        joyScale: "1 = vůbec, 5 = moc. Nepovinné.",
        joyWhy: "Proč se ptáme: v jedné studii fotbalistů ve věku 16–21 let byla radost ze hry hlavním prediktorem toho, kdo z organizovaného fotbalu odejde (Van Yperen 2022, průměrný věk 17,7 roku, takže pro dospělé je to jen předpoklad). Odpověď nemění žádné číslo ani radu.",
        joyLabel: "Bavilo",
        mirrorTitle: "Hodnocení podle výsledku",
        mirrorWin: "Po výhře", mirrorDraw: "Po remíze", mirrorLoss: "Po prohře",
        mirrorNote: "Tvé průměrné hodnocení u zápasů, které mají výsledek i hodnocení. Výsledek hodnocení táhne: v jedné studii novináři hodnotili hráče lépe po zápase vyhraném na penalty, i ty, kteří žádnou nekopali (Kausel 2019). Výsledek se ukáže od 5 takových zápasů.",
        matchesCount: { n in "\(n) \(czechPlural(n, one: "zápas", few: "zápasy", many: "zápasů"))" },
        funTitle: "Hraju pro radost",
        funDetail: "Po zápase žádné hodnocení a žádné srovnání s referencemi ani s jinými zápasy. Záznam, deník i otázka na radost zůstávají a čísla jsou k dispozici, když otevřeš detail. Nic se nemaže; vypnout to můžeš kdykoli.",
        funWhy: "Proč: v šesti experimentech lidé, kteří něco měřili, to dělali víc, ale méně je to bavilo (Etkin 2016; šlo například o chůzi a čtení, ne o sport). U tebe to platit může, ale nemusí.",
        funOnNote: "Hraju pro radost je zapnuté, proto bez hodnocení. Vypnout to můžeš v Nastavení.",
        diaryPromptNoRating: "Doplň minuty, góly a asistence. Soupeř a výsledek se vezmou z rozpisu, pokud je tam mají."
    )

    static let de = MatchRecordStrings(
        formatHeading: "Format",
        typeHeading: "Art",
        format11: "11 gegen 11", format9: "9 gegen 9", format7: "7 gegen 7", format5: "5 gegen 5", formatIndoor: "Halle",
        typeLeague: "Punktspiel", typeFriendly: "Freundschaftsspiel", typeVeterans: "Alte Herren",
        setupNote: "Ein neues Spiel beginnt mit Format und Art deines letzten Spiels. Spiele, die vor dieser Option aufgezeichnet wurden, zählen als 11 gegen 11, Punktspiel: Ändere das hier, wenn es nicht stimmt.",
        referenceOnly11: "Die Referenzen der App gelten nur für Spiele 11 gegen 11, und eine GPS-Studie zu Spielen der Alten Herren haben wir nicht gefunden, darum hat dieses Spiel keinen Vergleich. Das Format verändert die Distanz pro Minute bis auf das Doppelte: etwa 50 m/min im Freizeitspiel in der Halle 5 gegen 5 (Stojanović 2020) und etwa 72 m/min im Freizeitspiel 9 gegen 9 (Everard 2026), gegenüber etwa 95–113 m/min bei einem Amateurteam im 11 gegen 11 (Miguel 2022).",
        otherFormatsLeftOut: { format, n in "Die Werte pro 90 Minuten stammen aus deinen Spielen im Format \(format), das du am häufigsten spielst. \(n) \(n == 1 ? "Spiel" : "Spiele") in anderen Formaten \(n == 1 ? "ist" : "sind") nicht gezählt." },
        halfByFormatTitle: "Halbzeitlänge je Format",
        halfByFormatNote: "Stelle für ein Format eine eigene Halbzeitlänge ein, wenn sie abweicht. Ein Format, das du nicht änderst, nutzt die Länge oben.",
        halfByFormatReset: "Eine Länge für alle Formate",
        ratingAnchors: "1–3 unter deinem Niveau · 4–6 ein gewöhnliches Spiel · 7–8 über deinem Üblichen · 9–10 eines deiner besten",
        ratingLater: "Du kannst die Bewertung später ändern, zum Beispiel am nächsten Tag.",
        joyQuestion: "Wie viel Spaß hat es dir gemacht?",
        joyScale: "1 = gar nicht, 5 = sehr. Freiwillig.",
        joyWhy: "Warum wir fragen: In einer Studie mit Fußballern von 16 bis 21 Jahren war die Freude am Spiel der wichtigste Prädiktor dafür, wer den organisierten Fußball verlässt (Van Yperen 2022, Durchschnittsalter 17,7 Jahre, für Erwachsene also eine Annahme). Deine Antwort ändert keine Zahl und keinen Rat.",
        joyLabel: "Spaß",
        mirrorTitle: "Bewertung nach Ergebnis",
        mirrorWin: "Nach einem Sieg", mirrorDraw: "Nach einem Unentschieden", mirrorLoss: "Nach einer Niederlage",
        mirrorNote: "Deine durchschnittliche Bewertung bei Spielen mit Ergebnis und Bewertung. Das Ergebnis zieht die Bewertung mit: In einer Studie bewerteten Journalisten Spieler nach einem Sieg im Elfmeterschießen besser, auch Spieler, die keinen Elfmeter geschossen hatten (Kausel 2019). Ein Ergebnis erscheint ab 5 solchen Spielen.",
        matchesCount: { n in "\(n) \(n == 1 ? "Spiel" : "Spiele")" },
        funTitle: "Ich spiele zum Spaß",
        funDetail: "Nach einem Spiel gibt es keine Bewertung und keinen Vergleich mit Referenzen oder anderen Spielen. Aufzeichnung, Tagebuch und die Frage nach dem Spaß bleiben, und die Zahlen sind da, wenn du die Details öffnest. Nichts wird gelöscht; du kannst es jederzeit ausschalten.",
        funWhy: "Warum: In sechs Experimenten taten Menschen, die etwas maßen, mehr davon, hatten aber weniger Freude daran (Etkin 2016; es ging zum Beispiel um Gehen und Lesen, nicht um Sport). Bei dir kann das so sein, muss es aber nicht.",
        funOnNote: "„Ich spiele zum Spaß“ ist an, darum gibt es keine Bewertung. Du kannst es in den Einstellungen ausschalten.",
        diaryPromptNoRating: "Trage Minuten, Tore und Vorlagen ein. Gegner und Ergebnis kommen aus dem Spielplan, wenn er sie hat."
    )

    static let fr = MatchRecordStrings(
        formatHeading: "Format",
        typeHeading: "Type",
        format11: "11 contre 11", format9: "9 contre 9", format7: "7 contre 7", format5: "5 contre 5", formatIndoor: "Salle",
        typeLeague: "Championnat", typeFriendly: "Amical", typeVeterans: "Vétérans",
        setupNote: "Un nouveau match commence avec le format et le type de ton dernier match. Les matchs enregistrés avant cette option comptent comme 11 contre 11, championnat : change-le ici si ce n’est pas le cas.",
        referenceOnly11: "Les références de l’app ne valent que pour les matchs à 11 contre 11, et nous n’avons trouvé aucune étude GPS de matchs de vétérans ; ce match n’a donc pas de comparaison. Le format change la distance par minute jusqu’au double : environ 50 m/min en salle à 5 contre 5 en loisir (Stojanović 2020) et environ 72 m/min à 9 contre 9 en loisir (Everard 2026), contre environ 95–113 m/min dans une équipe amateur à 11 contre 11 (Miguel 2022).",
        otherFormatsLeftOut: { format, n in "Les valeurs sur 90 minutes viennent de tes matchs au format \(format), celui que tu joues le plus. \(n) match\(n <= 1 ? "" : "s") d’un autre format \(n <= 1 ? "est laissé" : "sont laissés") de côté." },
        halfByFormatTitle: "Durée de la mi-temps par format",
        halfByFormatNote: "Règle une durée de mi-temps pour un format si elle diffère. Un format que tu ne changes pas utilise la durée ci-dessus.",
        halfByFormatReset: "Une seule durée pour tous les formats",
        ratingAnchors: "1–3 en dessous de ton niveau · 4–6 un match habituel · 7–8 au-dessus de ton habituel · 9–10 un de tes meilleurs",
        ratingLater: "Tu peux changer la note plus tard, par exemple le lendemain.",
        joyQuestion: "Tu as pris combien de plaisir ?",
        joyScale: "1 = pas du tout, 5 = beaucoup. Facultatif.",
        joyWhy: "Pourquoi on demande : dans une étude de footballeurs de 16 à 21 ans, le plaisir de jouer était le principal prédicteur de ceux qui quittent le football organisé (Van Yperen 2022, âge moyen 17,7 ans, donc pour les adultes c’est une hypothèse). Ta réponse ne change aucun chiffre ni aucun conseil.",
        joyLabel: "Plaisir",
        mirrorTitle: "Note selon le résultat",
        mirrorWin: "Après une victoire", mirrorDraw: "Après un match nul", mirrorLoss: "Après une défaite",
        mirrorNote: "Ta note moyenne pour les matchs qui ont un résultat et une note. Le résultat tire la note : dans une étude, des journalistes notaient mieux les joueurs après un match gagné aux tirs au but, même ceux qui n’avaient tiré aucun penalty (Kausel 2019). Un résultat apparaît à partir de 5 matchs de ce type.",
        matchesCount: { n in "\(n) match\(n <= 1 ? "" : "s")" },
        funTitle: "Je joue pour le plaisir",
        funDetail: "Après un match, il n’y a ni note ni comparaison avec des références ou d’autres matchs. L’enregistrement, le journal et la question sur le plaisir restent, et les chiffres sont là quand tu ouvres le détail. Rien n’est supprimé ; tu peux le désactiver à tout moment.",
        funWhy: "Pourquoi : dans six expériences, les gens qui mesuraient une activité en faisaient plus mais y prenaient moins de plaisir (Etkin 2016 ; il s’agissait par exemple de marche et de lecture, pas de sport). Ça peut être vrai pour toi, ou pas.",
        funOnNote: "« Je joue pour le plaisir » est activé, donc pas de note. Tu peux le désactiver dans Réglages.",
        diaryPromptNoRating: "Ajoute les minutes, les buts et les passes décisives. L’adversaire et le résultat viennent du calendrier quand il les contient."
    )

    static let es = MatchRecordStrings(
        formatHeading: "Formato",
        typeHeading: "Tipo",
        format11: "11 contra 11", format9: "9 contra 9", format7: "7 contra 7", format5: "5 contra 5", formatIndoor: "Sala",
        typeLeague: "Liga", typeFriendly: "Amistoso", typeVeterans: "Veteranos",
        setupNote: "Un partido nuevo empieza con el formato y el tipo de tu último partido. Los partidos grabados antes de esta opción cuentan como 11 contra 11, liga: cámbialo aquí si no es así.",
        referenceOnly11: "Las referencias de la app valen solo para partidos de 11 contra 11, y no hemos encontrado ningún estudio con GPS de partidos de veteranos, así que este partido no tiene comparación. El formato cambia la distancia por minuto hasta el doble: unos 50 m/min en sala de 5 contra 5 recreativo (Stojanović 2020) y unos 72 m/min en 9 contra 9 recreativo (Everard 2026), frente a unos 95–113 m/min en un equipo amateur de 11 contra 11 (Miguel 2022).",
        otherFormatsLeftOut: { format, n in "Los valores por 90 minutos son de tus partidos en formato \(format), el que más juegas. \(n) \(n == 1 ? "partido" : "partidos") de otro formato \(n == 1 ? "queda" : "quedan") fuera." },
        halfByFormatTitle: "Duración de cada parte por formato",
        halfByFormatNote: "Fija una duración para un formato si es distinta. Un formato que no cambies usa la duración de arriba.",
        halfByFormatReset: "Una duración para todos los formatos",
        ratingAnchors: "1–3 por debajo de tu nivel · 4–6 un partido normal · 7–8 por encima de lo habitual · 9–10 uno de tus mejores",
        ratingLater: "Puedes cambiar la valoración más tarde, por ejemplo al día siguiente.",
        joyQuestion: "¿Cuánto lo has disfrutado?",
        joyScale: "1 = nada, 5 = mucho. Opcional.",
        joyWhy: "Por qué lo preguntamos: en un estudio con futbolistas de 16 a 21 años, el disfrute fue el principal predictor de quién deja el fútbol organizado (Van Yperen 2022, edad media 17,7 años, así que para adultos es una suposición). Tu respuesta no cambia ningún número ni consejo.",
        joyLabel: "Disfrute",
        mirrorTitle: "Valoración según el resultado",
        mirrorWin: "Tras una victoria", mirrorDraw: "Tras un empate", mirrorLoss: "Tras una derrota",
        mirrorNote: "Tu valoración media en los partidos que tienen resultado y valoración. El resultado arrastra la valoración: en un estudio, periodistas valoraron mejor a los jugadores tras un partido ganado en los penaltis, incluso a los que no lanzaron ninguno (Kausel 2019). Un resultado aparece a partir de 5 partidos así.",
        matchesCount: { n in "\(n) \(n == 1 ? "partido" : "partidos")" },
        funTitle: "Juego por diversión",
        funDetail: "Después de un partido no hay valoración ni comparación con referencias u otros partidos. La grabación, el diario y la pregunta sobre el disfrute se quedan, y los números están ahí cuando abres el detalle. No se borra nada; puedes desactivarlo cuando quieras.",
        funWhy: "Por qué: en seis experimentos, las personas que medían una actividad hacían más, pero la disfrutaban menos (Etkin 2016; se trataba por ejemplo de caminar y leer, no de deporte). Puede que contigo pase o puede que no.",
        funOnNote: "«Juego por diversión» está activado, así que no hay valoración. Puedes desactivarlo en Ajustes.",
        diaryPromptNoRating: "Añade minutos, goles y asistencias. El rival y el resultado vienen del calendario cuando los tiene."
    )

    static let pl = MatchRecordStrings(
        formatHeading: "Format",
        typeHeading: "Rodzaj",
        format11: "11 na 11", format9: "9 na 9", format7: "7 na 7", format5: "5 na 5", formatIndoor: "Hala",
        typeLeague: "Ligowy", typeFriendly: "Towarzyski", typeVeterans: "Weterani",
        setupNote: "Nowy mecz zaczyna się od formatu i rodzaju twojego ostatniego meczu. Mecze nagrane przed tą opcją liczą się jako 11 na 11, ligowy: zmień to tutaj, jeśli to nieprawda.",
        referenceOnly11: "Referencje w aplikacji dotyczą tylko meczów 11 na 11, a badania GPS meczów weteranów nie znaleźliśmy, więc ten mecz nie ma porównania. Format zmienia dystans na minutę nawet dwukrotnie: około 50 m/min w rekreacyjnej hali 5 na 5 (Stojanović 2020) i około 72 m/min w rekreacyjnym 9 na 9 (Everard 2026), wobec około 95–113 m/min w jednej amatorskiej drużynie 11 na 11 (Miguel 2022).",
        otherFormatsLeftOut: { format, n in "Wartości na 90 minut pochodzą z twoich meczów w formacie \(format), w którym grasz najczęściej. Pominięto: \(n) \(slavicPlural(n, one: "mecz", few: "mecze", many: "meczów")) w innym formacie." },
        halfByFormatTitle: "Długość połowy według formatu",
        halfByFormatNote: "Ustaw długość połowy dla formatu, jeśli się różni. Format, którego nie zmieniasz, używa długości powyżej.",
        halfByFormatReset: "Jedna długość dla wszystkich formatów",
        ratingAnchors: "1–3 poniżej twojego poziomu · 4–6 zwykły mecz · 7–8 powyżej twojej normy · 9–10 jeden z twoich najlepszych",
        ratingLater: "Ocenę możesz zmienić później, na przykład następnego dnia.",
        joyQuestion: "Ile radości dał ci ten mecz?",
        joyScale: "1 = wcale, 5 = bardzo. Nieobowiązkowe.",
        joyWhy: "Dlaczego pytamy: w jednym badaniu piłkarzy w wieku 16–21 lat radość z gry była głównym predyktorem tego, kto odchodzi ze zorganizowanej piłki (Van Yperen 2022, średnia wieku 17,7 roku, więc dla dorosłych to założenie). Twoja odpowiedź nie zmienia żadnej liczby ani rady.",
        joyLabel: "Radość",
        mirrorTitle: "Ocena według wyniku",
        mirrorWin: "Po wygranej", mirrorDraw: "Po remisie", mirrorLoss: "Po porażce",
        mirrorNote: "Twoja średnia ocena z meczów, w których jest i wynik, i ocena. Wynik ciągnie ocenę: w jednym badaniu dziennikarze oceniali zawodników wyżej po meczu wygranym w rzutach karnych, nawet tych, którzy nie strzelali (Kausel 2019). Wynik pojawia się od 5 takich meczów.",
        matchesCount: { n in "\(n) \(slavicPlural(n, one: "mecz", few: "mecze", many: "meczów"))" },
        funTitle: "Gram dla przyjemności",
        funDetail: "Po meczu nie ma oceny ani porównania z referencjami czy innymi meczami. Nagranie, dziennik i pytanie o radość zostają, a liczby są dostępne, gdy otworzysz szczegóły. Nic nie jest usuwane; możesz to wyłączyć w każdej chwili.",
        funWhy: "Dlaczego: w sześciu eksperymentach ludzie, którzy coś mierzyli, robili to częściej, ale mniej ich to cieszyło (Etkin 2016; chodziło na przykład o chodzenie i czytanie, nie o sport). U ciebie może to być prawdą lub nie.",
        funOnNote: "„Gram dla przyjemności” jest włączone, więc nie ma oceny. Możesz to wyłączyć w Ustawieniach.",
        diaryPromptNoRating: "Dodaj minuty, gole i asysty. Rywal i wynik pochodzą z terminarza, jeśli je ma."
    )
}
