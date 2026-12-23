import Foundation

/// The texts of the blood oxygen card on Recovery and the match-day row, in the six app languages. "Most people have
/// 95–100 %" is Apple's (https://support.apple.com/en-us/120358). Slow breathing is offered to calm down, never to raise
/// the number (SENSORS_AND_SAMPLING.md 1.3). French addresses the player with "tu"; no gendered past tense.
public struct BloodOxygenStrings: Sendable {
    public let title: String
    public let percent: @Sendable (Int) -> String
    public let usual: @Sendable (Int, Int) -> String
    public let usualLater: @Sendable (Int) -> String
    public let lastNight: @Sendable (String) -> String
    public let empty: String
    public let notToday: String
    public let measureNow: String
    public let howTo: String
    public let lowHint: String
    public let followUp: @Sendable (String, String, Int) -> String
    public let stepSit: String
    public let stepBreathe: @Sendable (Int) -> String
    public let stepMeasure: String
    public let warmUp: String
    public let warmUpAction: String
    public let breathing: String
    public let breathingNote: String
    public let footer: String

    public static var current: BloodOxygenStrings { strings(.current) }

    public static func strings(_ language: AppLanguage) -> BloodOxygenStrings {
        switch language {
        case .en: en
        case .cs: cs
        case .de: de
        case .fr: fr
        case .es: es
        case .pl: pl
        }
    }

    private static let en = BloodOxygenStrings(
        title: "Blood oxygen",
        percent: { "\($0)%" },
        usual: { "Your usual: \($0)–\($1)%" },
        usualLater: { "Your usual range shows after readings on \($0) days." },
        lastNight: { "Last night's average: \($0)" },
        empty: "Nothing here yet. Measure in the Blood Oxygen app on an Apple Watch Series 6 or later or Ultra (not SE), and let Football Buddy read it in Health.",
        notToday: "No reading today",
        measureNow: "Measure now",
        howTo: "Open Blood Oxygen on your watch. Sit still, wrist flat on a table or your lap, watch face up. Tap Start and wait 15 seconds. Needs Series 6 or later or Ultra, not SE. Football Buddy can't start it for you.",
        lowHint: "A low number is often movement, cold hands or a loose strap. If low values repeat or you feel unwell, ask a doctor.",
        followUp: { "\($0) → \($1), \($2) min later" },
        stepSit: "Sit still, warm your hand, wear the strap snug.",
        stepBreathe: { "Slow breathing, \($0) minutes." },
        stepMeasure: "Measure again on the watch.",
        warmUp: "Before a match or training, the warm-up is what gets your breathing and blood flow going.",
        warmUpAction: "Open the warm-up",
        breathing: "Calm down before a match or training: slow breathing",
        breathingNote: "It's for calm, not for a higher number: healthy blood at low altitude is already nearly full of oxygen.",
        footer: "Most people have 95–100%, some are normally lower. Not for medical use. It doesn't change your readiness or load.")

    private static let cs = BloodOxygenStrings(
        title: "Okysličení krve",
        percent: { "\($0) %" },
        usual: { "Tvoje obvyklé: \($0)–\($1) %" },
        usualLater: { "Obvyklé rozmezí se ukáže, až budeš mít hodnoty ze \($0) dní." },
        lastNight: { "Průměr z poslední noci: \($0)" },
        empty: "Zatím tu nic není. Změř se v aplikaci Kyslík v krvi na Apple Watch Series 6 a novějších nebo Ultra (ne SE) a povol Football Buddy čtení ve Zdraví.",
        notToday: "Dnes bez měření",
        measureNow: "Změřit teď",
        howTo: "Otevři na hodinkách Kyslík v krvi. Seď v klidu, zápěstí polož naplocho na stůl nebo na nohu, displejem nahoru. Klepni na Start a počkej 15 sekund. Potřebuješ Series 6 a novější nebo Ultra, ne SE. Football Buddy měření spustit neumí.",
        lowHint: "Nízké číslo bývá často z pohybu, studených rukou nebo volného řemínku. Když se nízké hodnoty opakují nebo ti není dobře, zeptej se lékaře.",
        followUp: { "\($0) → \($1), o \($2) min později" },
        stepSit: "Seď v klidu, zahřej si ruku a řemínek utáhni, aby hodinky přiléhaly.",
        stepBreathe: { "Pomalé dýchání, \($0) minuty." },
        stepMeasure: "Změř se na hodinkách znovu.",
        warmUp: "Před zápasem nebo tréninkem rozproudí dech a krev rozcvička.",
        warmUpAction: "Otevřít rozcvičku",
        breathing: "Zklidni se před zápasem nebo tréninkem: pomalé dýchání",
        breathingNote: "Je to pro klid, ne pro vyšší číslo: zdravá krev v nížině je kyslíkem skoro plná i tak.",
        footer: "Většina lidí má 95–100 %, někdo má běžně méně. Neslouží k lékařským účelům. Připravenost ani zátěž nemění.")

    private static let de = BloodOxygenStrings(
        title: "Blutsauerstoff",
        percent: { "\($0) %" },
        usual: { "Bei dir üblich: \($0)–\($1) %" },
        usualLater: { "Dein üblicher Bereich erscheint nach Messungen an \($0) Tagen." },
        lastNight: { "Schnitt der letzten Nacht: \($0)" },
        empty: "Noch nichts da. Miss in der App Blutsauerstoff auf einer Apple Watch Series 6 oder neuer oder Ultra (nicht SE) und erlaube Football Buddy das Lesen in Health.",
        notToday: "Heute keine Messung",
        measureNow: "Jetzt messen",
        howTo: "Öffne Blutsauerstoff auf der Uhr. Sitz still, Handgelenk flach auf dem Tisch oder Oberschenkel, Display nach oben. Tippe auf Start und warte 15 Sekunden. Nötig ist Series 6 oder neuer oder Ultra, nicht SE. Football Buddy kann die Messung nicht starten.",
        lowHint: "Ein niedriger Wert liegt oft an Bewegung, kalten Händen oder lockerem Armband. Wenn niedrige Werte sich wiederholen oder du dich unwohl fühlst, frag ärztlichen Rat.",
        followUp: { "\($0) → \($1), \($2) Min. später" },
        stepSit: "Sitz still, wärm deine Hand, trag das Armband eng anliegend.",
        stepBreathe: { "Langsam atmen, \($0) Minuten." },
        stepMeasure: "Miss noch einmal mit der Uhr.",
        warmUp: "Vor Spiel oder Training bringt das Aufwärmen Atmung und Kreislauf in Gang.",
        warmUpAction: "Aufwärmen öffnen",
        breathing: "Vor Spiel oder Training runterkommen: langsam atmen",
        breathingNote: "Das ist für die Ruhe, nicht für eine höhere Zahl: gesundes Blut ist im Flachland schon fast voll mit Sauerstoff.",
        footer: "Die meisten haben 95–100 %, manche sind normal darunter. Nicht für medizinische Zwecke. Bereitschaft und Belastung ändert der Wert nicht.")

    private static let fr = BloodOxygenStrings(
        title: "Oxygène dans le sang",
        percent: { "\($0) %" },
        usual: { "D'habitude chez toi : \($0)–\($1) %" },
        usualLater: { "Ta plage habituelle s'affiche après des mesures sur \($0) jours." },
        lastNight: { "Moyenne de la nuit dernière : \($0)" },
        empty: "Rien pour l'instant. Mesure dans l'app Oxygène sanguin sur une Apple Watch Series 6 ou plus récente ou Ultra (pas SE) et autorise Football Buddy à la lire dans Santé.",
        notToday: "Pas de mesure aujourd'hui",
        measureNow: "Mesurer maintenant",
        howTo: "Ouvre Oxygène sanguin sur ta montre. Reste immobile, poignet à plat sur une table ou ta cuisse, écran vers le haut. Touche Démarrer et attends 15 secondes. Il faut une Series 6 ou plus récente ou une Ultra, pas une SE. Football Buddy ne peut pas lancer la mesure.",
        lowHint: "Un chiffre bas vient souvent d'un mouvement, de mains froides ou d'un bracelet trop lâche. Si les valeurs basses se répètent ou si tu ne te sens pas bien, demande à un médecin.",
        followUp: { "\($0) → \($1), \($2) min plus tard" },
        stepSit: "Reste immobile, réchauffe ta main, serre bien le bracelet.",
        stepBreathe: { "Respiration lente, \($0) minutes." },
        stepMeasure: "Mesure à nouveau sur la montre.",
        warmUp: "Avant un match ou un entraînement, c'est l'échauffement qui lance ta respiration et ta circulation.",
        warmUpAction: "Ouvrir l'échauffement",
        breathing: "Te calmer avant un match ou un entraînement : respiration lente",
        breathingNote: "C'est pour le calme, pas pour un chiffre plus haut : à basse altitude, un sang en bonne santé est déjà presque plein d'oxygène.",
        footer: "La plupart des gens ont 95–100 %, certains sont normalement plus bas. Pas à usage médical. Ça ne change ni ta forme du jour ni ta charge.")

    private static let es = BloodOxygenStrings(
        title: "Oxígeno en sangre",
        percent: { "\($0) %" },
        usual: { "Lo habitual en ti: \($0)–\($1) %" },
        usualLater: { "Tu rango habitual aparece tras medir en \($0) días." },
        lastNight: { "Media de anoche: \($0)" },
        empty: "Aún no hay nada. Mide en la app Oxígeno en Sangre de un Apple Watch Series 6 o posterior o Ultra (no SE) y deja que Football Buddy lo lea en Salud.",
        notToday: "Hoy sin medición",
        measureNow: "Medir ahora",
        howTo: "Abre Oxígeno en Sangre en el reloj. Quédate quieto, con la muñeca plana sobre una mesa o el muslo y la pantalla hacia arriba. Toca Iniciar y espera 15 segundos. Hace falta Series 6 o posterior o Ultra, no SE. Football Buddy no puede iniciar la medición.",
        lowHint: "Un número bajo suele deberse a movimiento, manos frías o la correa floja. Si los valores bajos se repiten o te encuentras mal, consulta a un médico.",
        followUp: { "\($0) → \($1), \($2) min después" },
        stepSit: "Quédate quieto, calienta la mano y ajusta bien la correa.",
        stepBreathe: { "Respiración lenta, \($0) minutos." },
        stepMeasure: "Vuelve a medir en el reloj.",
        warmUp: "Antes de un partido o entrenamiento, el calentamiento es lo que activa la respiración y la circulación.",
        warmUpAction: "Abrir el calentamiento",
        breathing: "Calmarte antes de un partido o entrenamiento: respiración lenta",
        breathingNote: "Es para la calma, no para subir el número: a poca altitud, la sangre sana ya está casi llena de oxígeno.",
        footer: "La mayoría tiene 95–100 %, algunas personas tienen menos de forma normal. No es para uso médico. No cambia tu preparación ni tu carga.")

    private static let pl = BloodOxygenStrings(
        title: "Tlen we krwi",
        percent: { "\($0) %" },
        usual: { "Zwykle u ciebie: \($0)–\($1) %" },
        usualLater: { "Zwykły zakres pojawi się po pomiarach z \($0) dni." },
        lastNight: { "Średnia z ostatniej nocy: \($0)" },
        empty: "Jeszcze nic tu nie ma. Zmierz w aplikacji Tlen we krwi na Apple Watch Series 6 lub nowszym albo Ultra (nie SE) i pozwól Football Buddy czytać to w Zdrowiu.",
        notToday: "Dziś bez pomiaru",
        measureNow: "Zmierz teraz",
        howTo: "Otwórz na zegarku Tlen we krwi. Siedź spokojnie, nadgarstek płasko na stole lub udzie, tarczą do góry. Stuknij Start i poczekaj 15 sekund. Potrzebny jest Series 6 lub nowszy albo Ultra, nie SE. Football Buddy nie potrafi uruchomić pomiaru.",
        lowHint: "Niski wynik to często ruch, zimne ręce albo luźny pasek. Jeśli niskie wartości się powtarzają albo źle się czujesz, zapytaj lekarza.",
        followUp: { "\($0) → \($1), \($2) min później" },
        stepSit: "Siedź spokojnie, ogrzej dłoń, zapnij pasek tak, by zegarek przylegał.",
        stepBreathe: { "Wolne oddychanie, \($0) minuty." },
        stepMeasure: "Zmierz na zegarku jeszcze raz.",
        warmUp: "Przed meczem lub treningiem oddech i krążenie rozkręca rozgrzewka.",
        warmUpAction: "Otwórz rozgrzewkę",
        breathing: "Wycisz się przed meczem lub treningiem: wolne oddychanie",
        breathingNote: "To dla spokoju, nie dla wyższej liczby: zdrowa krew na nizinach i tak jest prawie pełna tlenu.",
        footer: "Większość ludzi ma 95–100 %, niektórzy normalnie mniej. Nie służy do celów medycznych. Nie zmienia gotowości ani obciążenia.")
}
