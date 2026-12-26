/// The texts of the Me tab and the one short line a settings section shows; the rest of its explanation is behind ⓘ.
public struct MeStrings: Sendable {
    public let badges: @Sendable (Int) -> String
    public let friends: String
    public let cardStays: String
    public let choiceStays: String
    public let pitchSends: String
    public let kickFile: String
    public let repStays: String
    public let bodyPrivacy: String
    public let nutritionPrivacy: String
    public let painPrivacy: String
    public let notMedical: String
    public let ageFormula: String

    public static var current: MeStrings { strings(.current) }

    public static func strings(_ language: AppLanguage) -> MeStrings {
        switch language {
        case .en: .en
        case .cs: .cs
        case .de: .de
        case .fr: .fr
        case .es: .es
        case .pl: .pl
        }
    }

    static let en = MeStrings(
        badges: { $0 == 0 ? "Badges" : $0 == 1 ? "1 badge" : "\($0) badges" },
        friends: "Friends",
        cardStays: "The card stays on this iPhone.",
        choiceStays: "Stays on this iPhone and in your own backup.",
        pitchSends: "Sends the area around a session to OpenStreetMap, and a new pitch’s centre to Apple.",
        kickFile: "The shared file has no name, place or heart rate.",
        repStays: "Motion stays on your watch and iPhone unless you share it.",
        bodyPrivacy: "Never shared with the community.",
        nutritionPrivacy: "Only you see it.",
        painPrivacy: "Never shared with the community, league or analytics.",
        notMedical: "Not medical advice.",
        ageFormula: "208 − 0.7 × age")

    static let cs = MeStrings(
        badges: { $0 == 0 ? "Odznaky" : "\($0) " + czechPlural($0, one: "odznak", few: "odznaky", many: "odznaků") },
        friends: "Přátelé",
        cardStays: "Karta zůstává v tomto iPhonu.",
        choiceStays: "Zůstává v tomto iPhonu a ve tvé vlastní záloze.",
        pitchSends: "Okolí záznamu posílá do OpenStreetMap a střed nového hřiště Applu.",
        kickFile: "Ve sdíleném souboru není jméno, poloha ani tep.",
        repStays: "Pohyb zůstává v hodinkách a iPhonu, dokud ho nesdílíš.",
        bodyPrivacy: "S komunitou se nikdy nesdílí.",
        nutritionPrivacy: "Vidíš to jen ty.",
        painPrivacy: "Nikdy se nesdílí s komunitou, ligou ani analytikou.",
        notMedical: "Není to lékařská rada.",
        ageFormula: "208 − 0,7 × věk")

    static let de = MeStrings(
        badges: { $0 == 0 ? "Abzeichen" : "\($0) Abzeichen" },
        friends: "Freunde",
        cardStays: "Die Karte bleibt auf diesem iPhone.",
        choiceStays: "Bleibt auf diesem iPhone und in deinem eigenen Backup.",
        pitchSends: "Sendet die Umgebung einer Einheit an OpenStreetMap und die Mitte eines neuen Platzes an Apple.",
        kickFile: "Die geteilte Datei enthält keinen Namen, Ort oder Puls.",
        repStays: "Die Bewegung bleibt auf Uhr und iPhone, bis du sie teilst.",
        bodyPrivacy: "Wird nie mit der Community geteilt.",
        nutritionPrivacy: "Nur du siehst es.",
        painPrivacy: "Nie mit Community, Liga oder Analysediensten geteilt.",
        notMedical: "Keine medizinische Beratung.",
        ageFormula: "208 − 0,7 × Alter")

    static let fr = MeStrings(
        badges: { $0 == 0 ? "Badges" : $0 == 1 ? "1 badge" : "\($0) badges" },
        friends: "Amis",
        cardStays: "La carte reste sur cet iPhone.",
        choiceStays: "Reste sur cet iPhone et dans ta propre sauvegarde.",
        pitchSends: "Envoie les environs d’une séance à OpenStreetMap et le centre d’un nouveau terrain à Apple.",
        kickFile: "Le fichier partagé ne contient ni nom, ni lieu, ni fréquence cardiaque.",
        repStays: "Le mouvement reste sur ta montre et ton iPhone, sauf si tu le partages.",
        bodyPrivacy: "Jamais partagé avec la communauté.",
        nutritionPrivacy: "Visible uniquement par toi.",
        painPrivacy: "Jamais partagé avec la communauté, la ligue ou des outils d’analyse.",
        notMedical: "Ce n’est pas un avis médical.",
        ageFormula: "208 − 0,7 × âge")

    static let es = MeStrings(
        badges: { $0 == 0 ? "Insignias" : $0 == 1 ? "1 insignia" : "\($0) insignias" },
        friends: "Amigos",
        cardStays: "La tarjeta se queda en este iPhone.",
        choiceStays: "Se queda en este iPhone y en tu propia copia de seguridad.",
        pitchSends: "Envía la zona de una sesión a OpenStreetMap y el centro de un campo nuevo a Apple.",
        kickFile: "El archivo compartido no lleva nombre, lugar ni frecuencia cardiaca.",
        repStays: "El movimiento se queda en el reloj y el iPhone si no lo compartes.",
        bodyPrivacy: "Nunca se comparte con la comunidad.",
        nutritionPrivacy: "Solo lo ves tú.",
        painPrivacy: "Nunca se comparte con la comunidad, la liga ni herramientas de análisis.",
        notMedical: "No es un consejo médico.",
        ageFormula: "208 − 0,7 × edad")

    static let pl = MeStrings(
        badges: { $0 == 0 ? "Odznaki" : "\($0) " + slavicPlural($0, one: "odznaka", few: "odznaki", many: "odznak") },
        friends: "Znajomi",
        cardStays: "Karta zostaje na tym iPhonie.",
        choiceStays: "Zostaje na tym iPhonie i w twojej własnej kopii zapasowej.",
        pitchSends: "Wysyła okolicę zapisu do OpenStreetMap, a środek nowego boiska do Apple.",
        kickFile: "W udostępnionym pliku nie ma imienia, miejsca ani tętna.",
        repStays: "Ruch zostaje na zegarku i iPhonie, dopóki go nie udostępnisz.",
        bodyPrivacy: "Nigdy nie jest udostępniane społeczności.",
        nutritionPrivacy: "Widzisz to tylko ty.",
        painPrivacy: "Nigdy nie jest udostępniane społeczności, lidze ani narzędziom analitycznym.",
        notMedical: "To nie jest porada medyczna.",
        ageFormula: "208 − 0,7 × wiek")
}

extension AchievementReport {
    /// Badges alone, without the levels that `earned` adds to them.
    public var badgesEarned: Int {
        achievements.filter(\.isEarned).count
    }
}
