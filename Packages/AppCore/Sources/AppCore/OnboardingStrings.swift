/// The few words of the first run and of the sleep card's question; the pictures carry the rest.
public struct OnboardingStrings: Sendable {
    public let healthTitle: String
    public let healthSee: String
    public let example: String
    public let restingHeartRate: String
    public let changeLater: String
    public let birthTitle: String
    public let zonesPicture: String
    public let clubLine: String
    public let matchDay: String
    public let recoveryDay: String
    public let hardDay: String
    public let watchPicture: String
    public let sleepCardHealth: String
    public let choose: String

    public static var current: OnboardingStrings { strings(.current) }

    public static func strings(_ language: AppLanguage) -> OnboardingStrings {
        switch language {
        case .en: .en
        case .cs: .cs
        case .de: .de
        case .fr: .fr
        case .es: .es
        case .pl: .pl
        }
    }

    static let en = OnboardingStrings(
        healthTitle: "Sleep and heart rate from your watch",
        healthSee: "Every morning you'll see this:",
        example: "Example",
        restingHeartRate: "Resting heart rate",
        changeLater: "You can change this any time in the Health app.",
        birthTitle: "What year were you born?",
        zonesPicture: "Your heart rate zones",
        clubLine: "Your matches plan your week.",
        matchDay: "Match",
        recoveryDay: "Recovery",
        hardDay: "Hard",
        watchPicture: "Where you played",
        sleepCardHealth: "See your sleep here.",
        choose: "Choose"
    )

    static let cs = OnboardingStrings(
        healthTitle: "Spánek a tep z hodinek",
        healthSee: "Každé ráno uvidíš tohle:",
        example: "Ukázka",
        restingHeartRate: "Klidový tep",
        changeLater: "Povolení můžeš kdykoli změnit v aplikaci Zdraví.",
        birthTitle: "V kterém roce ses narodil?",
        zonesPicture: "Tvoje tepové zóny",
        clubLine: "Zápasy naplánují tvůj týden.",
        matchDay: "Zápas",
        recoveryDay: "Regenerace",
        hardDay: "Těžký",
        watchPicture: "Kde jsi hrál",
        sleepCardHealth: "Tady uvidíš svůj spánek.",
        choose: "Vybrat"
    )

    static let de = OnboardingStrings(
        healthTitle: "Schlaf und Puls von deiner Uhr",
        healthSee: "Das siehst du jeden Morgen:",
        example: "Beispiel",
        restingHeartRate: "Ruhepuls",
        changeLater: "Du kannst das jederzeit in der Health-App ändern.",
        birthTitle: "In welchem Jahr bist du geboren?",
        zonesPicture: "Deine Herzfrequenzzonen",
        clubLine: "Deine Spiele planen deine Woche.",
        matchDay: "Spiel",
        recoveryDay: "Erholung",
        hardDay: "Hart",
        watchPicture: "Wo du gespielt hast",
        sleepCardHealth: "Hier siehst du deinen Schlaf.",
        choose: "Wählen"
    )

    static let fr = OnboardingStrings(
        healthTitle: "Sommeil et pouls depuis ta montre",
        healthSee: "Chaque matin, tu verras ceci :",
        example: "Exemple",
        restingHeartRate: "Fréquence cardiaque au repos",
        changeLater: "Tu peux changer cela à tout moment dans l'app Santé.",
        birthTitle: "En quelle année es-tu né ?",
        zonesPicture: "Tes zones de fréquence cardiaque",
        clubLine: "Tes matchs organisent ta semaine.",
        matchDay: "Match",
        recoveryDay: "Récup",
        hardDay: "Intense",
        watchPicture: "Où tu as joué",
        sleepCardHealth: "Ton sommeil s'affichera ici.",
        choose: "Choisir"
    )

    static let es = OnboardingStrings(
        healthTitle: "Sueño y pulso desde tu reloj",
        healthSee: "Cada mañana verás esto:",
        example: "Ejemplo",
        restingHeartRate: "Frecuencia cardíaca en reposo",
        changeLater: "Puedes cambiarlo cuando quieras en la app Salud.",
        birthTitle: "¿En qué año naciste?",
        zonesPicture: "Tus zonas de frecuencia cardíaca",
        clubLine: "Tus partidos organizan tu semana.",
        matchDay: "Partido",
        recoveryDay: "Recuperación",
        hardDay: "Duro",
        watchPicture: "Dónde jugaste",
        sleepCardHealth: "Aquí verás tu sueño.",
        choose: "Elegir"
    )

    static let pl = OnboardingStrings(
        healthTitle: "Sen i tętno z zegarka",
        healthSee: "Każdego ranka zobaczysz to:",
        example: "Przykład",
        restingHeartRate: "Tętno spoczynkowe",
        changeLater: "Możesz to zmienić w każdej chwili w aplikacji Zdrowie.",
        birthTitle: "W którym roku się urodziłeś?",
        zonesPicture: "Twoje strefy tętna",
        clubLine: "Mecze planują twój tydzień.",
        matchDay: "Mecz",
        recoveryDay: "Regeneracja",
        hardDay: "Ciężki",
        watchPicture: "Gdzie grałeś",
        sleepCardHealth: "Tu zobaczysz swój sen.",
        choose: "Wybierz"
    )
}
