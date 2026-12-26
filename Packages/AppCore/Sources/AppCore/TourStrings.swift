import Foundation

/// The pages of the app tour, in the order they are shown.
public enum TourPageID: String, CaseIterable, Sendable {
    case today, sessions, training, form, me, watch, numbers, start
}

public struct TourPage: Sendable {
    public let title: String
    public let points: [String]
}

/// A word the app shows numbers under, and what it means in one sentence.
public struct TourTerm: Sendable {
    public let name: String
    public let meaning: String
}

/// The first-run tour. Tab, button and screen names repeat the ones in the iPhone app's string catalog.
public struct TourStrings: Sendable {
    public let openRow: String
    public let skip: String
    public let back: String
    public let next: String
    public let finish: String
    public let example: String
    public let pageOf: @Sendable (Int, Int) -> String
    /// Tab name.
    public let inTab: @Sendable (String) -> String
    public let today: TourPage
    public let sessions: TourPage
    public let training: TourPage
    public let form: TourPage
    public let me: TourPage
    public let watch: TourPage
    /// Its points are empty: `terms` are its content.
    public let numbers: TourPage
    public let terms: [TourTerm]
    public let numbersNote: String
    public let start: TourPage

    public func page(_ id: TourPageID) -> TourPage {
        switch id {
        case .today: today
        case .sessions: sessions
        case .training: training
        case .form: form
        case .me: me
        case .watch: watch
        case .numbers: numbers
        case .start: start
        }
    }

    public static var current: TourStrings { strings(.current) }

    public static func strings(_ language: AppLanguage) -> TourStrings {
        switch language {
        case .en: en
        case .cs: cs
        case .de: de
        case .fr: fr
        case .es: es
        case .pl: pl
        }
    }

    private static let en = TourStrings(
        openRow: "App tour", skip: "Skip", back: "Back", next: "Next", finish: "Let's go", example: "Example",
        pageOf: { "Page \($0) of \($1)" },
        inTab: { "You'll find it in the \($0) tab" },
        today: TourPage(title: "How you are today", points: [
            "Last night's sleep, your readiness and your recovery.",
            "Today's plan: what training fits, with your matches in mind.",
            "The morning check-in is here too. The cards change order during the day.",
        ]),
        sessions: TourPage(title: "Your training and matches", points: [
            "What you've done: matches, training, runs and gym.",
            "Tap a session to see its details.",
            "The match schedule and weekly review are at the bottom; + adds things by hand.",
        ]),
        training: TourPage(title: "What to do next", points: [
            "Your week is at the top, with tiles of what to train under it.",
            "Under Tests: the fitness test and the camera tests for jump and sprint.",
            "Further down: your own runs, team training and the training plan.",
        ]),
        form: TourPage(title: "How it changes over time", points: [
            "Trends over weeks: load, top speed, match distance.",
            "Recovery: your signs against your own usual range.",
            "Personal records and achievements.",
        ]),
        me: TourPage(title: "Profile and settings", points: [
            "Your player card: tap it to add a photo and name.",
            "Settings in groups, such as Profile and zones or Watch and match.",
            "Backup is under Health and data. This tour is under About the app.",
        ]),
        watch: TourPage(title: "Record on your watch", points: [
            "Open Football Buddy on your Apple Watch and choose Match or Training.",
            "Your iPhone can stay in the locker room: the watch records on its own.",
            "The session arrives when the phone is near again.",
        ]),
        numbers: TourPage(title: "What the numbers mean", points: []),
        terms: [
            TourTerm(name: "Readiness 0–100", meaning: "Your recovery today against your own normal; 85 is your usual day."),
            TourTerm(name: "Load", meaning: "Your effort from 1 to 10 times the minutes of the session."),
            TourTerm(name: "Usual range", meaning: "Where your own values normally are; you're never compared with others here."),
            TourTerm(name: "HRV", meaning: "How much the time between heartbeats varies; for readiness, measured in the morning with a chest strap."),
            TourTerm(name: "Resting heart rate", meaning: "Your heart rate at rest; it often rises a few beats when you're tired."),
            TourTerm(name: "Sprint", meaning: "Running above your sprint speed for at least 2 seconds; the speed is under Speed zones."),
        ],
        numbersNote: "At first the app is still learning your usual values. The numbers describe; they don't diagnose or predict injuries.",
        start: TourPage(title: "Three first steps", points: [
            "Wear your watch to bed, with Sleep turned on.",
            "In the morning, answer the five check-in questions on Today.",
            "Record your first training: choose Training on the watch.",
        ])
    )

    private static let cs = TourStrings(
        openRow: "Prohlídka aplikace", skip: "Přeskočit", back: "Zpět", next: "Další", finish: "Jdeme na to", example: "Ukázka",
        pageOf: { "Stránka \($0) z \($1)" },
        inTab: { "Najdeš to na záložce \($0)" },
        today: TourPage(title: "Jak na tom dnes jsi", points: [
            "Spánek z poslední noci, připravenost a regenerace.",
            "Dnešní plán: jaký trénink se hodí, i s ohledem na zápasy.",
            "Je tu i ranní dotazník. Karty během dne mění pořadí.",
        ]),
        sessions: TourPage(title: "Tvoje tréninky a zápasy", points: [
            "Co máš za sebou: zápasy, tréninky, běhy i posilování.",
            "Ťukni na záznam a uvidíš podrobnosti.",
            "Dole je rozpis zápasů a týdenní ohlédnutí; přes + přidáš věci ručně.",
        ]),
        training: TourPage(title: "Co dělat dál", points: [
            "Nahoře je tvůj týden a pod ním dlaždice, co můžeš trénovat.",
            "V části Testy je kondiční test a kamerové testy skoku a sprintu.",
            "Níž jsou vlastní běhy, týmový trénink a tréninkový plán.",
        ]),
        form: TourPage(title: "Jak se to vyvíjí", points: [
            "Trendy za týdny: zátěž, nejvyšší rychlost, vzdálenost v zápasech.",
            "Regenerace: tvoje ukazatele proti tvému obvyklému pásmu.",
            "Osobní rekordy a odznaky.",
        ]),
        me: TourPage(title: "Profil a nastavení", points: [
            "Tvoje hráčská karta: ťukni na ni a přidej fotku a jméno.",
            "Nastavení po skupinách, třeba Profil a zóny nebo Hodinky a zápas.",
            "Záloha je ve skupině Zdraví a data. Tahle prohlídka je v O aplikaci.",
        ]),
        watch: TourPage(title: "Nahrávej na hodinkách", points: [
            "Na Apple Watch otevři Football Buddy a vyber Zápas nebo Trénink.",
            "iPhone může zůstat v šatně: hodinky nahrávají samy.",
            "Záznam dorazí, až bude telefon zase poblíž.",
        ]),
        numbers: TourPage(title: "Co znamenají čísla", points: []),
        terms: [
            TourTerm(name: "Připravenost 0–100", meaning: "Tvoje dnešní regenerace proti tvému normálu; 85 je tvůj běžný den."),
            TourTerm(name: "Zátěž", meaning: "Úsilí od 1 do 10 krát minuty tréninku nebo zápasu."),
            TourTerm(name: "Obvyklé pásmo", meaning: "Kde se tvoje hodnoty běžně drží; s ostatními tě tu nikdo nesrovnává."),
            TourTerm(name: "HRV", meaning: "Jak moc kolísá čas mezi údery srdce; pro připravenost se měří ráno hrudním pásem."),
            TourTerm(name: "Klidový tep", meaning: "Tep v klidu; při únavě bývá o pár úderů vyšší."),
            TourTerm(name: "Sprint", meaning: "Běh nad tvou sprinterskou rychlostí aspoň 2 sekundy; tu rychlost najdeš v Rychlostních zónách."),
        ],
        numbersNote: "Zpočátku se aplikace tvoje obvyklé hodnoty teprve učí. Čísla popisují, neurčují diagnózu ani nepředpovídají zranění.",
        start: TourPage(title: "Tři první kroky", points: [
            "Vezmi si hodinky i na spaní a měj zapnutý režim Spánek.",
            "Ráno odpověz na záložce Dnes na pět otázek ranního dotazníku.",
            "Nahraj první trénink: na hodinkách vyber Trénink.",
        ])
    )

    private static let de = TourStrings(
        openRow: "App-Rundgang", skip: "Überspringen", back: "Zurück", next: "Weiter", finish: "Los geht’s", example: "Beispiel",
        pageOf: { "Seite \($0) von \($1)" },
        inTab: { "Du findest es im Tab \($0)" },
        today: TourPage(title: "Wie es dir heute geht", points: [
            "Dein Schlaf der letzten Nacht, deine Bereitschaft und Erholung.",
            "Der Plan für heute: welches Training passt, mit Blick auf deine Spiele.",
            "Auch der Morgen-Check-in ist hier. Die Karten wechseln im Tagesverlauf die Reihenfolge.",
        ]),
        sessions: TourPage(title: "Deine Trainings und Spiele", points: [
            "Was du gemacht hast: Spiele, Trainings, Läufe und Kraft.",
            "Tippe auf eine Einheit, um die Details zu sehen.",
            "Unten: Spielplan und Wochenrückblick; mit + fügst du selbst etwas hinzu.",
        ]),
        training: TourPage(title: "Was als Nächstes ansteht", points: [
            "Oben deine Woche, darunter Kacheln, was du trainieren kannst.",
            "Unter Tests: der Fitnesstest und die Kameratests für Sprung und Sprint.",
            "Weiter unten: eigene Läufe, Mannschaftstraining und Trainingsplan.",
        ]),
        form: TourPage(title: "Wie es sich entwickelt", points: [
            "Trends über Wochen: Belastung, Höchsttempo, Laufstrecke im Spiel.",
            "Erholung: deine Werte gegen deinen eigenen üblichen Bereich.",
            "Persönliche Bestwerte und Erfolge.",
        ]),
        me: TourPage(title: "Profil und Einstellungen", points: [
            "Deine Spielerkarte: tippe darauf für Foto und Name.",
            "Einstellungen in Gruppen, etwa Profil und Zonen oder Uhr und Spiel.",
            "Das Backup ist unter Gesundheit und Daten. Dieser Rundgang unter Über die App.",
        ]),
        watch: TourPage(title: "Aufnehmen mit der Uhr", points: [
            "Öffne Football Buddy auf der Apple Watch und wähle Spiel oder Training.",
            "Das iPhone kann in der Kabine bleiben: Die Uhr zeichnet allein auf.",
            "Die Einheit kommt an, sobald das Telefon wieder in der Nähe ist.",
        ]),
        numbers: TourPage(title: "Was die Zahlen bedeuten", points: []),
        terms: [
            TourTerm(name: "Bereitschaft 0–100", meaning: "Deine Erholung heute gegen dein eigenes Normal; 85 ist dein üblicher Tag."),
            TourTerm(name: "Belastung", meaning: "Deine Anstrengung von 1 bis 10 mal die Minuten der Einheit."),
            TourTerm(name: "Üblicher Bereich", meaning: "Wo deine eigenen Werte normalerweise liegen; hier wirst du nicht mit anderen verglichen."),
            TourTerm(name: "HRV", meaning: "Wie stark die Zeit zwischen Herzschlägen schwankt; für die Bereitschaft morgens mit Brustgurt gemessen."),
            TourTerm(name: "Ruhepuls", meaning: "Dein Puls in Ruhe; bei Müdigkeit liegt er oft ein paar Schläge höher."),
            TourTerm(name: "Sprint", meaning: "Mindestens 2 Sekunden schneller als dein Sprinttempo; das Tempo steht unter Tempozonen."),
        ],
        numbersNote: "Am Anfang lernt die App deine üblichen Werte noch. Die Zahlen beschreiben; sie stellen keine Diagnose und sagen keine Verletzungen voraus.",
        start: TourPage(title: "Drei erste Schritte", points: [
            "Trag die Uhr auch nachts, mit eingeschaltetem Schlafmodus.",
            "Beantworte morgens unter Heute die fünf Fragen des Check-ins.",
            "Nimm dein erstes Training auf: Wähle Training auf der Uhr.",
        ])
    )

    private static let fr = TourStrings(
        openRow: "Visite de l’app", skip: "Passer", back: "Retour", next: "Suivant", finish: "C’est parti", example: "Exemple",
        pageOf: { "Page \($0) sur \($1)" },
        inTab: { "Tu le trouves dans l’onglet \($0)" },
        today: TourPage(title: "Comment tu vas aujourd’hui", points: [
            "Ton sommeil de la nuit, ta forme du jour et ta récupération.",
            "Le plan du jour : l’entraînement qui convient, en tenant compte de tes matchs.",
            "Le check-in du matin est là aussi. Les cartes changent d’ordre dans la journée.",
        ]),
        sessions: TourPage(title: "Tes entraînements et matchs", points: [
            "Ce que tu as fait : matchs, entraînements, courses et musculation.",
            "Touche une séance pour voir le détail.",
            "En bas : calendrier des matchs et bilan de la semaine ; + ajoute à la main.",
        ]),
        training: TourPage(title: "Que faire ensuite", points: [
            "Ta semaine en haut, puis des tuiles : quoi travailler.",
            "Dans Tests : le test physique et les tests caméra de saut et de sprint.",
            "Plus bas : tes courses, les entraînements d’équipe et le plan d’entraînement.",
        ]),
        form: TourPage(title: "Comment ça évolue", points: [
            "Tendances sur des semaines : charge, vitesse max, distance en match.",
            "Récupération : tes indicateurs face à ta plage habituelle.",
            "Tes records personnels et tes succès.",
        ]),
        me: TourPage(title: "Profil et réglages", points: [
            "Ta carte de joueur : touche-la pour ajouter photo et nom.",
            "Les réglages par groupes, comme Profil et zones ou Montre et match.",
            "La sauvegarde est dans Santé et données. Cette visite, dans À propos de l’app.",
        ]),
        watch: TourPage(title: "Enregistre avec ta montre", points: [
            "Ouvre Football Buddy sur ton Apple Watch et choisis Match ou Entraînement.",
            "Ton iPhone peut rester au vestiaire : la montre enregistre seule.",
            "La séance arrive quand le téléphone est de nouveau à proximité.",
        ]),
        numbers: TourPage(title: "Ce que disent les chiffres", points: []),
        terms: [
            TourTerm(name: "Forme du jour 0–100", meaning: "Ta récupération du jour face à ta normale ; 85, c’est ta journée habituelle."),
            TourTerm(name: "Charge", meaning: "Ton effort de 1 à 10 multiplié par les minutes de la séance."),
            TourTerm(name: "Plage habituelle", meaning: "Là où tes propres valeurs se situent d’ordinaire ; ici, aucune comparaison avec les autres."),
            TourTerm(name: "VFC (HRV)", meaning: "La variation du temps entre les battements ; pour la forme, mesurée le matin avec une ceinture thoracique."),
            TourTerm(name: "FC au repos", meaning: "Ton rythme cardiaque au repos ; avec la fatigue, il monte souvent de quelques battements."),
            TourTerm(name: "Sprint", meaning: "Courir au-dessus de ta vitesse de sprint au moins 2 secondes ; elle est dans Zones de vitesse."),
        ],
        numbersNote: "Au début, l’app apprend encore tes valeurs habituelles. Les chiffres décrivent ; ils ne posent aucun diagnostic et ne prédisent pas les blessures.",
        start: TourPage(title: "Trois premiers pas", points: [
            "Garde ta montre pour dormir, avec le mode Sommeil activé.",
            "Le matin, réponds aux cinq questions du check-in dans Aujourd’hui.",
            "Enregistre ton premier entraînement : choisis Entraînement sur la montre.",
        ])
    )

    private static let es = TourStrings(
        openRow: "Recorrido por la app", skip: "Omitir", back: "Atrás", next: "Siguiente", finish: "Vamos", example: "Ejemplo",
        pageOf: { "Página \($0) de \($1)" },
        inTab: { "Lo encuentras en la pestaña \($0)" },
        today: TourPage(title: "Cómo estás hoy", points: [
            "Tu sueño de anoche, tu preparación y tu recuperación.",
            "El plan de hoy: qué entrenamiento encaja, teniendo en cuenta tus partidos.",
            "Aquí está también el check-in matutino. Las tarjetas cambian de orden durante el día.",
        ]),
        sessions: TourPage(title: "Tus entrenamientos y partidos", points: [
            "Lo que has hecho: partidos, entrenamientos, carreras y gimnasio.",
            "Toca una sesión para ver los detalles.",
            "Abajo: calendario de partidos y resumen semanal; con + añades a mano.",
        ]),
        training: TourPage(title: "Qué hacer ahora", points: [
            "Arriba tu semana y debajo, fichas con lo que puedes entrenar.",
            "En Pruebas: el test físico y las pruebas con cámara de salto y sprint.",
            "Más abajo: tus carreras, los entrenamientos del equipo y el plan de entrenamiento.",
        ]),
        form: TourPage(title: "Cómo va cambiando", points: [
            "Tendencias de semanas: carga, velocidad máxima, distancia en partidos.",
            "Recuperación: tus indicadores frente a tu rango habitual.",
            "Récords personales y logros.",
        ]),
        me: TourPage(title: "Perfil y ajustes", points: [
            "Tu carta de jugador: tócala para añadir foto y nombre.",
            "Ajustes por grupos, como Perfil y zonas o Reloj y partido.",
            "La copia de seguridad está en Salud y datos. Este recorrido, en Acerca de la app.",
        ]),
        watch: TourPage(title: "Graba con el reloj", points: [
            "Abre Football Buddy en tu Apple Watch y elige Partido o Entrenamiento.",
            "El iPhone puede quedarse en el vestuario: el reloj graba solo.",
            "La sesión llega cuando el teléfono vuelve a estar cerca.",
        ]),
        numbers: TourPage(title: "Qué significan los números", points: []),
        terms: [
            TourTerm(name: "Preparación 0–100", meaning: "Tu recuperación de hoy frente a lo normal en ti; 85 es un día habitual."),
            TourTerm(name: "Carga", meaning: "Tu esfuerzo de 1 a 10 multiplicado por los minutos de la sesión."),
            TourTerm(name: "Rango habitual", meaning: "Donde suelen estar tus propios valores; aquí no se te compara con nadie."),
            TourTerm(name: "VFC (HRV)", meaning: "Cuánto varía el tiempo entre latidos; para la preparación se mide por la mañana con banda de pecho."),
            TourTerm(name: "FC en reposo", meaning: "Tu pulso en reposo; con cansancio suele subir unos latidos."),
            TourTerm(name: "Sprint", meaning: "Correr por encima de tu velocidad de sprint al menos 2 segundos; la ves en Zonas de velocidad."),
        ],
        numbersNote: "Al principio la app todavía aprende tus valores habituales. Los números describen; no diagnostican ni predicen lesiones.",
        start: TourPage(title: "Tres primeros pasos", points: [
            "Duerme con el reloj puesto y el modo Sueño activado.",
            "Por la mañana, responde en Hoy a las cinco preguntas del check-in.",
            "Graba tu primer entrenamiento: elige Entrenamiento en el reloj.",
        ])
    )

    private static let pl = TourStrings(
        openRow: "Przewodnik po aplikacji", skip: "Pomiń", back: "Wstecz", next: "Dalej", finish: "Zaczynamy", example: "Przykład",
        pageOf: { "Strona \($0) z \($1)" },
        inTab: { "Znajdziesz to w zakładce \($0)" },
        today: TourPage(title: "Jak się dziś masz", points: [
            "Sen z ostatniej nocy, gotowość i regeneracja.",
            "Plan na dziś: jaki trening pasuje, z uwzględnieniem meczów.",
            "Jest tu też poranna ankieta. Karty zmieniają kolejność w ciągu dnia.",
        ]),
        sessions: TourPage(title: "Twoje treningi i mecze", points: [
            "Co już za tobą: mecze, treningi, biegi i siłownia.",
            "Stuknij wpis, aby zobaczyć szczegóły.",
            "Na dole terminarz meczów i przegląd tygodnia; przez + dodasz coś ręcznie.",
        ]),
        training: TourPage(title: "Co robić dalej", points: [
            "U góry twój tydzień, pod nim kafelki z tym, co można trenować.",
            "W sekcji Testy: test wydolności oraz testy skoku i sprintu z kamerą.",
            "Niżej: własne biegi, trening drużyny i plan treningowy.",
        ]),
        form: TourPage(title: "Jak to się zmienia", points: [
            "Trendy z tygodni: obciążenie, prędkość maksymalna, dystans w meczach.",
            "Regeneracja: twoje wskaźniki na tle twojego zwykłego zakresu.",
            "Rekordy osobiste i odznaki.",
        ]),
        me: TourPage(title: "Profil i ustawienia", points: [
            "Twoja karta zawodnika: stuknij ją, aby dodać zdjęcie i imię.",
            "Ustawienia w grupach, np. Profil i strefy albo Zegarek i mecz.",
            "Kopia zapasowa jest w Zdrowie i dane. Ten przewodnik w O aplikacji.",
        ]),
        watch: TourPage(title: "Nagrywaj na zegarku", points: [
            "Otwórz Football Buddy na Apple Watch i wybierz Mecz lub Trening.",
            "iPhone może zostać w szatni: zegarek nagrywa sam.",
            "Zapis dotrze, gdy telefon znów będzie w pobliżu.",
        ]),
        numbers: TourPage(title: "Co oznaczają liczby", points: []),
        terms: [
            TourTerm(name: "Gotowość 0–100", meaning: "Twoja dzisiejsza regeneracja na tle twojej normy; 85 to twój zwykły dzień."),
            TourTerm(name: "Obciążenie", meaning: "Wysiłek od 1 do 10 razy minuty treningu lub meczu."),
            TourTerm(name: "Zwykły zakres", meaning: "Tam, gdzie zwykle są twoje wartości; tu nikt nie porównuje cię z innymi."),
            TourTerm(name: "HRV", meaning: "Jak bardzo zmienia się czas między uderzeniami serca; do gotowości mierzone rano pasem na klatkę."),
            TourTerm(name: "Tętno spoczynkowe", meaning: "Tętno w spoczynku; przy zmęczeniu często rośnie o kilka uderzeń."),
            TourTerm(name: "Sprint", meaning: "Bieg powyżej twojej prędkości sprintu przez co najmniej 2 sekundy; znajdziesz ją w Strefy prędkości."),
        ],
        numbersNote: "Na początku aplikacja dopiero uczy się twoich zwykłych wartości. Liczby opisują; nie stawiają diagnozy i nie przewidują kontuzji.",
        start: TourPage(title: "Trzy pierwsze kroki", points: [
            "Śpij w zegarku z włączonym trybem snu.",
            "Rano odpowiedz w zakładce Dziś na pięć pytań ankiety.",
            "Nagraj pierwszy trening: wybierz Trening na zegarku.",
        ])
    )
}
