import Foundation

/// What the watch does and shows during a match (package B8, decision C22), kept apart from the views so it can be tested.
public enum WatchPlayPolicy {
    /// The live sprint count is for training only. During a match it invites a look at the wrist while playing; the count
    /// comes at half-time and at the end.
    public static func showsLiveSprints(_ kind: SessionKind) -> Bool { kind != .match }

    /// The notice about the referee comes before a match recording, once. The match type "friendly" is not in the app yet;
    /// when it is, a friendly skips the notice here.
    public static func needsRefereeNotice(_ kind: SessionKind, alreadySeen: Bool) -> Bool { kind == .match && !alreadySeen }

    /// Water Lock goes on after a match starts, and after each half starts, only when the player chose it; a training never.
    public static func locksScreen(_ kind: SessionKind, optionOn: Bool?) -> Bool { kind == .match && optionOn == true }
}

/// The notice about the Laws of the Game, the screen "What the app is and is not", the goalkeeper line and the Water Lock option,
/// in the six app languages.
/// The notice never says the watch is allowed and never says to cover it. It names no national association: the rule texts
/// differ by country, and only the Czech and the German ones were checked.
public struct WatchPlayStrings: Sendable {
    public let refereeTitle: String
    public let referee: String
    public let refereeStart: String
    public let aboutTitle: String
    public let aboutIs: String
    public let aboutEstimates: String
    public let aboutNotMedical: String
    public let aboutData: String
    public let noticesHeader: String
    public let refereeLink: String
    public let wearLink: String
    public let wearTitle: String
    public let goalkeeperWear: String
    public let waterLockTitle: String
    public let waterLockNote: String

    public static var current: WatchPlayStrings { strings(.current) }

    public static func strings(_ language: AppLanguage) -> WatchPlayStrings {
        switch language {
        case .en: .en
        case .cs: .cs
        case .de: .de
        case .fr: .fr
        case .es: .es
        case .pl: .pl
        }
    }

    static let en = WatchPlayStrings(
        refereeTitle: "Before a league match",
        referee: "The Laws of the Game (Law 4) do not allow players electronic devices other than tracking systems approved by the competition. In a league match the referee decides whether you may wear the watch, so ask before kick-off. The app also works without the watch: the effort rating and the diary after the match.",
        refereeStart: "Start the match",
        aboutTitle: "What the app is and is not",
        aboutIs: "Football Buddy is a diary and a training aid for an amateur player.",
        aboutEstimates: "The numbers from a wrist watch are estimates: GPS once a second, heart rate from the wrist.",
        aboutNotMedical: "It is not a medical device. It does not diagnose, treat or predict injuries, and it does not replace a doctor, a physiotherapist or a coach.",
        aboutData: "Your data stay on your watch and iPhone. Only the optional weather and pitch lookups you agree to, a club calendar link you add and files you share yourself send anything out.",
        noticesHeader: "More",
        refereeLink: "The watch in a league match",
        wearLink: "Wearing the watch",
        wearTitle: "Wearing the watch",
        goalkeeperWear: "Goalkeepers: consider a heart rate chest strap and the watch off your hand during matches.",
        waterLockTitle: "Water Lock in matches",
        waterLockNote: "When a match starts, the watch turns on Water Lock, so rain, sweat and tackles do not touch the screen. While it is on, the watch does not respond to touch, so Pause, Half-time and End need the screen unlocked. Only you can unlock it: press and hold the Digital Crown. Only watches that support Water Lock. Whether it helps in football is untested."
    )

    static let cs = WatchPlayStrings(
        refereeTitle: "Před ligovým zápasem",
        referee: "Pravidla fotbalu (pravidlo 4) hráčům nedovolují elektronická zařízení jiná než sledovací systémy schválené soutěží. V ligovém zápase rozhoduje rozhodčí, jestli hodinky smíš mít na ruce, proto se zeptej před výkopem. Aplikace funguje i bez hodinek: hodnocení úsilí a deník po zápase.",
        refereeStart: "Začít zápas",
        aboutTitle: "Co aplikace je a není",
        aboutIs: "Football Buddy je deník a pomůcka pro trénink amatérského hráče.",
        aboutEstimates: "Čísla z hodinek na zápěstí jsou odhady: GPS jednou za sekundu, tep ze zápěstí.",
        aboutNotMedical: "Není to zdravotnický prostředek. Nediagnostikuje, neléčí a nepředpovídá zranění a nenahrazuje lékaře, fyzioterapeuta ani trenéra.",
        aboutData: "Tvoje data zůstávají v hodinkách a v iPhonu. Ven něco posílá jen volitelné hledání počasí a hřiště, se kterým souhlasíš, odkaz na kalendář klubu, který přidáš, a soubory, které sdílíš sám.",
        noticesHeader: "Další",
        refereeLink: "Hodinky v ligovém zápase",
        wearLink: "Nošení hodinek",
        wearTitle: "Nošení hodinek",
        goalkeeperWear: "Brankáři: zvaž hrudní pás na tep a hodinky mimo ruku během zápasů.",
        waterLockTitle: "Water Lock v zápase",
        waterLockNote: "Po začátku zápasu hodinky zapnou Water Lock, aby se displeje nedotýkal déšť, pot ani souboje. Dokud je zapnutý, hodinky na dotek nereagují, takže Pauza, Poločas a Konec potřebují odemčený displej. Odemknout ho můžeš jen ty: stiskni a podrž digitální korunku. Jen pro hodinky, které Water Lock podporují. Jestli to ve fotbale pomáhá, nikdo netestoval."
    )

    static let de = WatchPlayStrings(
        refereeTitle: "Vor einem Ligaspiel",
        referee: "Die Fußballregeln (Regel 4) erlauben Spielern keine elektronischen Geräte außer Tracking-Systemen, die der Wettbewerb zugelassen hat. In einem Ligaspiel entscheidet der Schiedsrichter, ob du die Uhr tragen darfst, frag also vor dem Anpfiff. Die App funktioniert auch ohne die Uhr: die Anstrengungsbewertung und das Tagebuch nach dem Spiel.",
        refereeStart: "Spiel starten",
        aboutTitle: "Was die App ist und was nicht",
        aboutIs: "Football Buddy ist ein Tagebuch und eine Trainingshilfe für Amateurspieler.",
        aboutEstimates: "Die Zahlen einer Uhr am Handgelenk sind Schätzungen: GPS einmal pro Sekunde, Herzfrequenz vom Handgelenk.",
        aboutNotMedical: "Sie ist kein Medizinprodukt. Sie diagnostiziert und behandelt nichts und sagt keine Verletzungen voraus, und sie ersetzt keinen Arzt, Physiotherapeuten oder Trainer.",
        aboutData: "Deine Daten bleiben auf deiner Uhr und deinem iPhone. Nur das freiwillige Abrufen von Wetter und Spielfeld, dem du zustimmst, ein Vereinskalender-Link, den du hinzufügst, und Dateien, die du selbst teilst, schicken etwas nach außen.",
        noticesHeader: "Mehr",
        refereeLink: "Die Uhr im Ligaspiel",
        wearLink: "Die Uhr tragen",
        wearTitle: "Die Uhr tragen",
        goalkeeperWear: "Torhüter: Zieh einen Herzfrequenz-Brustgurt in Betracht und trag die Uhr im Spiel nicht am Handgelenk.",
        waterLockTitle: "Water Lock im Spiel",
        waterLockNote: "Wenn ein Spiel beginnt, schaltet die Uhr Water Lock ein, damit Regen, Schweiß und Zweikämpfe das Display nicht berühren. Solange es an ist, reagiert die Uhr nicht auf Berührung, daher brauchen Pause, Halbzeit und Beenden ein entsperrtes Display. Nur du kannst es entsperren: Digital Crown gedrückt halten. Nur für Uhren, die Water Lock unterstützen. Ob es im Fußball hilft, ist nicht getestet."
    )

    static let fr = WatchPlayStrings(
        refereeTitle: "Avant un match de championnat",
        referee: "Les Lois du jeu (Loi 4) n’autorisent pas les joueurs à porter des appareils électroniques autres que les systèmes de suivi approuvés par la compétition. Dans un match de championnat, c’est l’arbitre qui décide si tu peux porter la montre : demande-lui avant le coup d’envoi. L’appli fonctionne aussi sans la montre : la note d’effort et le journal après le match.",
        refereeStart: "Commencer le match",
        aboutTitle: "Ce que l’appli est et n’est pas",
        aboutIs: "Football Buddy est un journal et une aide à l’entraînement pour un joueur amateur.",
        aboutEstimates: "Les chiffres d’une montre au poignet sont des estimations : GPS une fois par seconde, fréquence cardiaque mesurée au poignet.",
        aboutNotMedical: "Ce n’est pas un dispositif médical. Elle ne pose pas de diagnostic, ne soigne pas et ne prédit pas les blessures, et elle ne remplace ni un médecin, ni un kiné, ni un entraîneur.",
        aboutData: "Tes données restent sur ta montre et ton iPhone. Seuls la recherche facultative de la météo et du terrain que tu acceptes, un lien de calendrier du club que tu ajoutes et les fichiers que tu partages toi-même envoient quelque chose à l’extérieur.",
        noticesHeader: "Plus",
        refereeLink: "La montre en match de championnat",
        wearLink: "Porter la montre",
        wearTitle: "Porter la montre",
        goalkeeperWear: "Gardiens : pense à une ceinture cardiaque et à la montre hors du poignet pendant les matchs.",
        waterLockTitle: "Water Lock en match",
        waterLockNote: "Quand un match commence, la montre active Water Lock, pour que la pluie, la sueur et les contacts ne touchent pas l’écran. Tant qu’il est actif, la montre ne réagit pas au toucher : Pause, Mi-temps et Terminer demandent un écran déverrouillé. Toi seul peux le déverrouiller : appuie longuement sur la Digital Crown. Seulement pour les montres qui gèrent Water Lock. Son utilité au football n’a pas été testée."
    )

    static let es = WatchPlayStrings(
        refereeTitle: "Antes de un partido de liga",
        referee: "Las Reglas de Juego (Regla 4) no permiten a los jugadores llevar dispositivos electrónicos distintos de los sistemas de seguimiento aprobados por la competición. En un partido de liga, el árbitro decide si puedes llevar el reloj, así que pregúntale antes del saque inicial. La app también funciona sin el reloj: la valoración del esfuerzo y el diario después del partido.",
        refereeStart: "Empezar el partido",
        aboutTitle: "Qué es y qué no es la app",
        aboutIs: "Football Buddy es un diario y una ayuda de entrenamiento para jugadores aficionados.",
        aboutEstimates: "Los números de un reloj de muñeca son estimaciones: GPS una vez por segundo, pulso medido en la muñeca.",
        aboutNotMedical: "No es un producto sanitario. No diagnostica, no trata y no predice lesiones, y no sustituye a un médico, a un fisioterapeuta ni a un entrenador.",
        aboutData: "Tus datos se quedan en tu reloj y en tu iPhone. Solo la búsqueda opcional de tiempo y campo a la que das tu permiso, un enlace de calendario del club que añades y los archivos que compartes tú mismo envían algo al exterior.",
        noticesHeader: "Más",
        refereeLink: "El reloj en un partido de liga",
        wearLink: "Llevar el reloj",
        wearTitle: "Llevar el reloj",
        goalkeeperWear: "Porteros: considera una banda de pulso en el pecho y el reloj fuera de la mano durante los partidos.",
        waterLockTitle: "Water Lock en partidos",
        waterLockNote: "Cuando empieza un partido, el reloj activa Water Lock para que la lluvia, el sudor y los choques no toquen la pantalla. Mientras está activo, el reloj no responde al tacto, así que Pausa, Descanso y Terminar necesitan la pantalla desbloqueada. Solo tú puedes desbloquearlo: mantén pulsada la corona Digital Crown. Solo para relojes compatibles con Water Lock. Si ayuda en el fútbol, no está probado."
    )

    static let pl = WatchPlayStrings(
        refereeTitle: "Przed meczem ligowym",
        referee: "Przepisy gry (Przepis 4) nie pozwalają zawodnikom na urządzenia elektroniczne inne niż systemy śledzenia zatwierdzone przez rozgrywki. W meczu ligowym sędzia decyduje, czy możesz mieć zegarek, więc zapytaj przed pierwszym gwizdkiem. Aplikacja działa też bez zegarka: ocena wysiłku i dziennik po meczu.",
        refereeStart: "Zacznij mecz",
        aboutTitle: "Czym aplikacja jest, a czym nie",
        aboutIs: "Football Buddy to dziennik i pomoc treningowa dla amatorskiego piłkarza.",
        aboutEstimates: "Liczby z zegarka na nadgarstku to szacunki: GPS raz na sekundę, tętno z nadgarstka.",
        aboutNotMedical: "To nie jest wyrób medyczny. Nie diagnozuje, nie leczy i nie przewiduje kontuzji, i nie zastępuje lekarza, fizjoterapeuty ani trenera.",
        aboutData: "Twoje dane zostają na zegarku i w iPhonie. Na zewnątrz coś wysyłają tylko opcjonalne wyszukiwanie pogody i boiska, na które się zgadzasz, dodany przez ciebie link do kalendarza klubu i pliki, które sam udostępniasz.",
        noticesHeader: "Więcej",
        refereeLink: "Zegarek w meczu ligowym",
        wearLink: "Noszenie zegarka",
        wearTitle: "Noszenie zegarka",
        goalkeeperWear: "Bramkarze: rozważ pas piersiowy do tętna i zegarek poza ręką podczas meczów.",
        waterLockTitle: "Water Lock w meczu",
        waterLockNote: "Gdy zaczyna się mecz, zegarek włącza Water Lock, żeby deszcz, pot i starcia nie dotykały ekranu. Dopóki jest włączony, zegarek nie reaguje na dotyk, więc Pauza, Przerwa i Koniec wymagają odblokowanego ekranu. Tylko ty możesz go odblokować: przytrzymaj Digital Crown. Tylko dla zegarków, które obsługują Water Lock. Czy pomaga w piłce nożnej, nie zostało sprawdzone."
    )
}
