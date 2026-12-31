import Foundation

/// What the watch does and shows during a match (package B8, decision C22), kept apart from the views so it can be tested.
public enum WatchPlayPolicy {
    /// The notice about the referee comes before a match recording, once, whatever the match type: the watch does not know
    /// the type when the match starts (the diary asks afterwards), and the Laws of the Game hold in a friendly too.
    public static func needsRefereeNotice(_ kind: SessionKind, alreadySeen: Bool) -> Bool { kind == .match && !alreadySeen }

    /// Water Lock goes on after a match or training starts, after each half starts and after a pause, unless the player turned
    /// it off. `nil`: an older phone, which cannot turn it off either, so the screen stays open.
    public static func locksScreen(optionOn: Bool?) -> Bool { optionOn == true }

    /// A guided run or ride that goes on by itself. Strength, mobility and steps that wait for a tap need the screen; an open
    /// end in the last step does not.
    public static func locksScreen(_ activity: WorkoutActivity, blocks: [GuidedBlock], optionOn: Bool?) -> Bool {
        optionOn == true && (activity == .running || activity == .cycling) && !blocks.dropLast().contains(where: \.waitsForTap)
    }

    /// The note about wearing the watch in a match is for a player whose profile position is goalkeeper; it is information next
    /// to what the app already says about the watch, blocks nothing and has no switch. The watch does not know the position
    /// (`WatchSettings` carries none), so only the iPhone shows it.
    public static func showsGoalkeeperNote(_ position: PlayingPosition?) -> Bool { position == .goalkeeper }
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
    /// `aboutData` for a build that searches no pitch.
    public let aboutDataWithoutPitchLookup: String
    /// Shown only in a build with the community.
    public let aboutCommunity: String
    public let noticesHeader: String
    public let refereeLink: String
    public let wearLink: String
    public let wearTitle: String
    public let goalkeeperWear: String
    public let goalkeeperNote: String
    public let waterLockTitle: String
    public let waterLockNote: String

    public static var current: WatchPlayStrings { strings(.current) }

    /// The goalkeeper note for `position`, or `nil` for every other position and for none set.
    public func positionNote(for position: PlayingPosition?) -> String? {
        WatchPlayPolicy.showsGoalkeeperNote(position) ? goalkeeperNote : nil
    }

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
        aboutData: "Your data stay on your watch and iPhone; workouts are also saved to Apple Health. The app sends something out only in these cases: the weather and pitch lookups, if you agree to them; Apple's map, when you open the pitch editor; a club calendar link, if you add one; and whatever you choose to share.",
        aboutDataWithoutPitchLookup: "Your data stay on your watch and iPhone; workouts are also saved to Apple Health. The app sends something out only in these cases: the weather lookup, if you agree to it; Apple's map, when you open the pitch editor; a club calendar link, if you add one; and whatever you choose to share.",
        aboutCommunity: "If you join the community, your profile and weekly totals go to Apple's iCloud, where other players can see them.",
        noticesHeader: "More",
        refereeLink: "The watch in a league match",
        wearLink: "Wearing the watch",
        wearTitle: "Wearing the watch",
        goalkeeperWear: "Goalkeepers: consider a heart rate chest strap and the watch off your hand during matches.",
        goalkeeperNote: "For goalkeepers: among professionals, hand, wrist and forearm injuries are more common in goalkeepers than in outfield players. We know of no measurement of whether a watch changes that. If you dive a lot, you may prefer to play matches without the watch on your wrist. The diary, the effort rating and the weekly plan work without a recording.",
        waterLockTitle: "Lock the watch screen during activities",
        waterLockNote: "When a match, training, run or ride starts, the watch turns on Water Lock, as for swimming, so nothing is pressed by accident. While it is on, the watch does not respond to touch: to pause or end, press and hold the Digital Crown first. After a pause it locks again. The gym, mobility, the 30-15 test and runs with a step you end by a tap stay unlocked. Only watches that support Water Lock."
    )

    static let cs = WatchPlayStrings(
        refereeTitle: "Před ligovým zápasem",
        referee: "Pravidla fotbalu (pravidlo 4) hráčům nedovolují elektronická zařízení jiná než sledovací systémy schválené soutěží. V ligovém zápase rozhoduje rozhodčí, jestli hodinky smíš mít na ruce, proto se zeptej před výkopem. Aplikace funguje i bez hodinek: hodnocení úsilí a deník po zápase.",
        refereeStart: "Začít zápas",
        aboutTitle: "Co aplikace je a není",
        aboutIs: "Football Buddy je deník a pomůcka pro trénink amatérského hráče.",
        aboutEstimates: "Čísla z hodinek na zápěstí jsou odhady: GPS jednou za sekundu, tep ze zápěstí.",
        aboutNotMedical: "Není to zdravotnický prostředek. Nediagnostikuje, neléčí a nepředpovídá zranění a nenahrazuje lékaře, fyzioterapeuta ani trenéra.",
        aboutData: "Tvoje data zůstávají v hodinkách a v iPhonu; tréninky se ukládají i do Apple Zdraví. Ven aplikace něco posílá jen v těchto případech: hledání počasí a hřiště, když s ním souhlasíš; mapa Applu, když otevřeš editor hřiště; odkaz na kalendář klubu, když ho přidáš; a to, co se rozhodneš sdílet.",
        aboutDataWithoutPitchLookup: "Tvoje data zůstávají v hodinkách a v iPhonu; tréninky se ukládají i do Apple Zdraví. Ven aplikace něco posílá jen v těchto případech: zjišťování počasí, když s ním souhlasíš; mapa Applu, když otevřeš editor hřiště; odkaz na kalendář klubu, když ho přidáš; a to, co se rozhodneš sdílet.",
        aboutCommunity: "Když se přidáš do komunity, tvůj profil a týdenní součty jdou do iCloudu od Applu, kde je vidí ostatní hráči.",
        noticesHeader: "Další",
        refereeLink: "Hodinky v ligovém zápase",
        wearLink: "Nošení hodinek",
        wearTitle: "Nošení hodinek",
        goalkeeperWear: "Brankáři: zvaž hrudní pás na tep a hodinky mimo ruku během zápasů.",
        goalkeeperNote: "Pro brankáře: u profesionálů jsou zranění ruky, zápěstí a předloktí častější u brankářů než u hráčů v poli. O žádném měření, jestli to hodinky mění, nevíme. Když se často vrháš po míči, možná budeš chtít hrát zápasy bez hodinek na zápěstí. Deník, hodnocení úsilí i týdenní plán fungují bez záznamu.",
        waterLockTitle: "Zamknout displej hodinek při aktivitě",
        waterLockNote: "Když začne zápas, trénink, běh nebo jízda na kole, hodinky zapnou Water Lock jako při plavání, aby se nic nezmáčklo omylem. Dokud je zapnutý, hodinky na dotek nereagují: před pauzou nebo koncem nejdřív stiskni a podrž digitální korunku. Po pauze se zase zamknou. Posilovna, mobilita, test 30-15 a běhy s krokem, který končíš ťuknutím, zůstávají odemčené. Jen pro hodinky, které Water Lock podporují."
    )

    static let de = WatchPlayStrings(
        refereeTitle: "Vor einem Ligaspiel",
        referee: "Die Fußballregeln (Regel 4) erlauben Spielern keine elektronischen Geräte außer Tracking-Systemen, die der Wettbewerb zugelassen hat. In einem Ligaspiel entscheidet der Schiedsrichter, ob du die Uhr tragen darfst, frag also vor dem Anpfiff. Die App funktioniert auch ohne die Uhr: die Anstrengungsbewertung und das Tagebuch nach dem Spiel.",
        refereeStart: "Spiel starten",
        aboutTitle: "Was die App ist und was nicht",
        aboutIs: "Football Buddy ist ein Tagebuch und eine Trainingshilfe für Amateurspieler.",
        aboutEstimates: "Die Zahlen einer Uhr am Handgelenk sind Schätzungen: GPS einmal pro Sekunde, Herzfrequenz vom Handgelenk.",
        aboutNotMedical: "Sie ist kein Medizinprodukt. Sie diagnostiziert und behandelt nichts und sagt keine Verletzungen voraus, und sie ersetzt keinen Arzt, Physiotherapeuten oder Trainer.",
        aboutData: "Deine Daten bleiben auf deiner Uhr und deinem iPhone; Trainings werden auch in Apple Health gesichert. Nach außen schickt die App nur in diesen Fällen etwas: das Abrufen von Wetter und Spielfeld, wenn du zustimmst; die Karte von Apple, wenn du den Spielfeld-Editor öffnest; einen Vereinskalender-Link, wenn du einen hinzufügst; und das, was du teilen möchtest.",
        aboutDataWithoutPitchLookup: "Deine Daten bleiben auf deiner Uhr und deinem iPhone; Trainings werden auch in Apple Health gesichert. Nach außen schickt die App nur in diesen Fällen etwas: der Wetterabruf, wenn du zustimmst; die Karte von Apple, wenn du den Spielfeld-Editor öffnest; einen Vereinskalender-Link, wenn du einen hinzufügst; und das, was du teilen möchtest.",
        aboutCommunity: "Wenn du der Community beitrittst, gehen dein Profil und deine Wochensummen in Apples iCloud, wo andere Spieler sie sehen können.",
        noticesHeader: "Mehr",
        refereeLink: "Die Uhr im Ligaspiel",
        wearLink: "Die Uhr tragen",
        wearTitle: "Die Uhr tragen",
        goalkeeperWear: "Torhüter: Zieh einen Herzfrequenz-Brustgurt in Betracht und trag die Uhr im Spiel nicht am Handgelenk.",
        goalkeeperNote: "Für Torhüter: Bei Profis sind Verletzungen an Hand, Handgelenk und Unterarm bei Torhütern häufiger als bei Feldspielern. Uns ist keine Messung bekannt, ob eine Uhr daran etwas ändert. Wenn du oft hechtest, spielst du Spiele vielleicht lieber ohne die Uhr am Handgelenk. Das Tagebuch, die Anstrengungsbewertung und der Wochenplan funktionieren auch ohne Aufzeichnung.",
        waterLockTitle: "Uhr-Display bei Aktivitäten sperren",
        waterLockNote: "Wenn ein Spiel, Training, Lauf oder eine Radeinheit beginnt, schaltet die Uhr Water Lock ein, wie beim Schwimmen, damit nichts versehentlich gedrückt wird. Solange es an ist, reagiert die Uhr nicht auf Berührung: Halte vor Pause oder Ende zuerst die Digital Crown gedrückt. Nach einer Pause sperrt sie wieder. Kraft, Mobilität, der 30-15-Test und Läufe mit einem Schritt, den du per Tippen beendest, bleiben entsperrt. Nur für Uhren, die Water Lock unterstützen."
    )

    static let fr = WatchPlayStrings(
        refereeTitle: "Avant un match de championnat",
        referee: "Les Lois du jeu (Loi 4) n’autorisent pas les joueurs à porter des appareils électroniques autres que les systèmes de suivi approuvés par la compétition. Dans un match de championnat, c’est l’arbitre qui décide si tu peux porter la montre : demande-lui avant le coup d’envoi. L’appli fonctionne aussi sans la montre : la note d’effort et le journal après le match.",
        refereeStart: "Commencer le match",
        aboutTitle: "Ce que l’appli est et n’est pas",
        aboutIs: "Football Buddy est un journal et une aide à l’entraînement pour un joueur amateur.",
        aboutEstimates: "Les chiffres d’une montre au poignet sont des estimations : GPS une fois par seconde, fréquence cardiaque mesurée au poignet.",
        aboutNotMedical: "Ce n’est pas un dispositif médical. Elle ne pose pas de diagnostic, ne soigne pas et ne prédit pas les blessures, et elle ne remplace ni un médecin, ni un kiné, ni un entraîneur.",
        aboutData: "Tes données restent sur ta montre et ton iPhone ; les entraînements sont aussi enregistrés dans Santé. L’appli n’envoie quelque chose à l’extérieur que dans ces cas : la recherche de la météo et du terrain, si tu l’acceptes ; la carte d’Apple, quand tu ouvres l’éditeur de terrain ; un lien vers le calendrier du club, si tu en ajoutes un ; et ce que tu choisis de partager.",
        aboutDataWithoutPitchLookup: "Tes données restent sur ta montre et ton iPhone ; les entraînements sont aussi enregistrés dans Santé. L’appli n’envoie quelque chose à l’extérieur que dans ces cas : la recherche de la météo, si tu l’acceptes ; la carte d’Apple, quand tu ouvres l’éditeur de terrain ; un lien vers le calendrier du club, si tu en ajoutes un ; et ce que tu choisis de partager.",
        aboutCommunity: "Si tu rejoins la communauté, ton profil et tes totaux hebdomadaires vont dans iCloud d’Apple, où d’autres joueurs peuvent les voir.",
        noticesHeader: "Plus",
        refereeLink: "La montre en match de championnat",
        wearLink: "Porter la montre",
        wearTitle: "Porter la montre",
        goalkeeperWear: "Gardiens : pense à une ceinture cardiaque et à la montre hors du poignet pendant les matchs.",
        goalkeeperNote: "Pour les gardiens : chez les professionnels, les blessures à la main, au poignet et à l’avant-bras sont plus fréquentes chez les gardiens que chez les joueurs de champ. Nous ne connaissons aucune mesure indiquant si une montre y change quelque chose. Si tu plonges souvent, tu préfères peut-être jouer les matchs sans la montre au poignet. Le journal, la note d’effort et le plan de la semaine fonctionnent sans enregistrement.",
        waterLockTitle: "Verrouiller l’écran de la montre pendant l’activité",
        waterLockNote: "Quand un match, un entraînement, une course ou une sortie à vélo commence, la montre active Water Lock, comme pour la natation, pour que rien ne soit touché par erreur. Tant qu’il est actif, la montre ne réagit pas au toucher : avant une pause ou la fin, appuie d’abord longuement sur la Digital Crown. Après une pause, elle se verrouille à nouveau. La musculation, la mobilité, le test 30-15 et les courses avec une étape que tu termines en touchant l’écran restent déverrouillés. Seulement pour les montres qui gèrent Water Lock."
    )

    static let es = WatchPlayStrings(
        refereeTitle: "Antes de un partido de liga",
        referee: "Las Reglas de Juego (Regla 4) no permiten a los jugadores llevar dispositivos electrónicos distintos de los sistemas de seguimiento aprobados por la competición. En un partido de liga, el árbitro decide si puedes llevar el reloj, así que pregúntale antes del saque inicial. La app también funciona sin el reloj: la valoración del esfuerzo y el diario después del partido.",
        refereeStart: "Empezar el partido",
        aboutTitle: "Qué es y qué no es la app",
        aboutIs: "Football Buddy es un diario y una ayuda de entrenamiento para jugadores aficionados.",
        aboutEstimates: "Los números de un reloj de muñeca son estimaciones: GPS una vez por segundo, pulso medido en la muñeca.",
        aboutNotMedical: "No es un producto sanitario. No diagnostica, no trata y no predice lesiones, y no sustituye a un médico, a un fisioterapeuta ni a un entrenador.",
        aboutData: "Tus datos se quedan en tu reloj y en tu iPhone; los entrenamientos también se guardan en Salud. La app solo envía algo al exterior en estos casos: la búsqueda de tiempo y campo, si das tu permiso; el mapa de Apple, cuando abres el editor del campo; un enlace al calendario del club, si lo añades; y lo que decidas compartir.",
        aboutDataWithoutPitchLookup: "Tus datos se quedan en tu reloj y en tu iPhone; los entrenamientos también se guardan en Salud. La app solo envía algo al exterior en estos casos: la búsqueda del tiempo, si das tu permiso; el mapa de Apple, cuando abres el editor del campo; un enlace al calendario del club, si lo añades; y lo que decidas compartir.",
        aboutCommunity: "Si te unes a la comunidad, tu perfil y tus totales semanales van a iCloud de Apple, donde otros jugadores pueden verlos.",
        noticesHeader: "Más",
        refereeLink: "El reloj en un partido de liga",
        wearLink: "Llevar el reloj",
        wearTitle: "Llevar el reloj",
        goalkeeperWear: "Porteros: considera una banda de pulso en el pecho y el reloj fuera de la mano durante los partidos.",
        goalkeeperNote: "Para porteros: entre los profesionales, las lesiones de mano, muñeca y antebrazo son más frecuentes en los porteros que en los jugadores de campo. No conocemos ninguna medición de si un reloj cambia eso. Si te lanzas al suelo a menudo, quizá prefieras jugar los partidos sin el reloj en la muñeca. El diario, la valoración del esfuerzo y el plan semanal funcionan sin grabación.",
        waterLockTitle: "Bloquear la pantalla del reloj en las actividades",
        waterLockNote: "Cuando empieza un partido, un entrenamiento, una carrera o una sesión de bici, el reloj activa Water Lock, como al nadar, para que nada se pulse por error. Mientras está activo, el reloj no responde al tacto: antes de pausar o terminar, mantén pulsada la corona Digital Crown. Después de una pausa se bloquea otra vez. El gimnasio, la movilidad, el test 30-15 y las carreras con un paso que terminas con un toque quedan sin bloquear. Solo para relojes compatibles con Water Lock."
    )

    static let pl = WatchPlayStrings(
        refereeTitle: "Przed meczem ligowym",
        referee: "Przepisy gry (Przepis 4) nie pozwalają zawodnikom na urządzenia elektroniczne inne niż systemy śledzenia zatwierdzone przez rozgrywki. W meczu ligowym sędzia decyduje, czy możesz mieć zegarek, więc zapytaj przed pierwszym gwizdkiem. Aplikacja działa też bez zegarka: ocena wysiłku i dziennik po meczu.",
        refereeStart: "Zacznij mecz",
        aboutTitle: "Czym aplikacja jest, a czym nie",
        aboutIs: "Football Buddy to dziennik i pomoc treningowa dla amatorskiego piłkarza.",
        aboutEstimates: "Liczby z zegarka na nadgarstku to szacunki: GPS raz na sekundę, tętno z nadgarstka.",
        aboutNotMedical: "To nie jest wyrób medyczny. Nie diagnozuje, nie leczy i nie przewiduje kontuzji, i nie zastępuje lekarza, fizjoterapeuty ani trenera.",
        aboutData: "Twoje dane zostają na zegarku i w iPhonie; treningi zapisują się też w aplikacji Zdrowie. Aplikacja wysyła coś na zewnątrz tylko w tych przypadkach: wyszukiwanie pogody i boiska, jeśli się na nie zgodzisz; mapa Apple, gdy otwierasz edytor boiska; link do kalendarza klubu, jeśli go dodasz; oraz to, co zdecydujesz się udostępnić.",
        aboutDataWithoutPitchLookup: "Twoje dane zostają na zegarku i w iPhonie; treningi zapisują się też w aplikacji Zdrowie. Aplikacja wysyła coś na zewnątrz tylko w tych przypadkach: sprawdzanie pogody, jeśli się na nie zgodzisz; mapa Apple, gdy otwierasz edytor boiska; link do kalendarza klubu, jeśli go dodasz; oraz to, co zdecydujesz się udostępnić.",
        aboutCommunity: "Jeśli dołączysz do społeczności, twój profil i tygodniowe sumy trafią do iCloud firmy Apple, gdzie mogą je zobaczyć inni zawodnicy.",
        noticesHeader: "Więcej",
        refereeLink: "Zegarek w meczu ligowym",
        wearLink: "Noszenie zegarka",
        wearTitle: "Noszenie zegarka",
        goalkeeperWear: "Bramkarze: rozważ pas piersiowy do tętna i zegarek poza ręką podczas meczów.",
        goalkeeperNote: "Dla bramkarzy: u profesjonalistów kontuzje dłoni, nadgarstka i przedramienia zdarzają się częściej u bramkarzy niż u zawodników z pola. Nie znamy żadnego pomiaru, czy zegarek cokolwiek w tym zmienia. Jeśli często rzucasz się na piłkę, możesz wolić grać mecze bez zegarka na nadgarstku. Dziennik, ocena wysiłku i plan tygodnia działają bez nagrania.",
        waterLockTitle: "Blokuj ekran zegarka podczas aktywności",
        waterLockNote: "Gdy zaczyna się mecz, trening, bieg lub jazda na rowerze, zegarek włącza Water Lock, jak przy pływaniu, żeby nic nie nacisnęło się przypadkiem. Dopóki jest włączony, zegarek nie reaguje na dotyk: przed pauzą lub końcem najpierw przytrzymaj Digital Crown. Po pauzie blokuje się znowu. Siłownia, mobilność, test 30-15 i biegi z krokiem kończonym dotknięciem pozostają odblokowane. Tylko dla zegarków, które obsługują Water Lock."
    )
}
