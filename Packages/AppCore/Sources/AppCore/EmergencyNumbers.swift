import Foundation

/// The emergency numbers for the region the device is set to, which is not the app's language. A region is listed only with
/// an official source (read 30 Dec 2026); every other one gets `fallback`, and the texts add "or your local emergency number".
public enum EmergencyNumbers {
    public static var deviceCountry: String? { Locale.current.region?.identifier }

    public static let fallback = ["112"]

    // 112 works everywhere in the EU: https://digital-strategy.ec.europa.eu/en/policies/112
    private static let europeanUnion = ["AT", "BE", "BG", "CY", "CZ", "DE", "DK", "EE", "ES", "FI", "FR", "GR", "HR", "HU",
                                        "IE", "IT", "LT", "LU", "LV", "MT", "NL", "PL", "PT", "RO", "SE", "SI", "SK"]

    /// The ambulance's own number first where the source names one.
    private static let listed: [String: [String]] = {
        var numbers = Dictionary(uniqueKeysWithValues: europeanUnion.map { ($0, ["112"]) })
        // https://portal.gov.cz/en/sluzby-vs/emergency-calls-S2824
        numbers["CZ"] = ["155", "112"]
        // https://www.112.is/en
        numbers["IS"] = ["112"]
        // https://www.llv.li/serviceportal2/amtsstellen/amt-fuer-soziale-dienste/benvenuti-nel-liechtenstein-2010-.pdf
        numbers["LI"] = ["112"]
        // https://www.helsenorge.no/en/healthcare/ (113), https://www.politiet.no/en/english/contact-the-police (112)
        numbers["NO"] = ["113", "112"]
        // https://www.ch.ch/en/safety-and-justice/emergencies-and-danger/
        numbers["CH"] = ["144", "112"]
        // https://www.gov.uk/guidance/999-and-112-the-uks-national-emergency-numbers
        numbers["GB"] = ["999", "112"]
        // https://www.gov.uk/foreign-travel-advice/usa/getting-help
        numbers["US"] = ["911"]
        // https://www.gov.uk/foreign-travel-advice/canada/getting-help
        numbers["CA"] = ["911"]
        // https://www.gov.uk/foreign-travel-advice/australia/getting-help
        numbers["AU"] = ["000"]
        // https://www.police.govt.nz/call-111
        numbers["NZ"] = ["111"]
        return numbers
    }()

    public static func numbers(country: String?) -> [String] {
        country.flatMap { listed[$0] } ?? fallback
    }

    /// The numbers as a sentence says them: "999 or 112", or "112 (or your local emergency number)" for a region without a
    /// source.
    public static func phrase(country: String?, language: AppLanguage) -> String {
        guard let numbers = country.flatMap({ listed[$0] }) else {
            let local = switch language {
            case .en: "or your local emergency number"
            case .cs: "nebo místní tísňové číslo"
            case .de: "oder deine örtliche Notrufnummer"
            case .fr: "ou ton numéro d’urgence local"
            case .es: "o tu número de emergencias local"
            case .pl: "lub lokalny numer alarmowy"
            }
            return "\(fallback[0]) (\(local))"
        }
        let or = switch language {
        case .en: "or"
        case .cs: "nebo"
        case .de: "oder"
        case .fr: "ou"
        case .es: "o"
        case .pl: "lub"
        }
        return numbers.joined(separator: " \(or) ")
    }
}
