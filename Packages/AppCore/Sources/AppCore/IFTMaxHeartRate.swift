import Foundation

/// What the app does with the highest heart rate of a 30-15 test, and the sentence the player gets for it
/// (research Dec 2026, package D6a, decision P45; docs/research/algorithms/FITNESS.md §2.5). Computed when the result
/// is shown; nothing is stored. The app cannot tell a run to exhaustion from an early stop, so no sentence says the
/// test was maximal: they say what the zones do and that the value is a measured maximum only after a run to exhaustion.
public struct IFTMaxHeartRateNote: Sendable, Equatable {
    public enum Effect: Sendable, Equatable {
        /// The zones use this value as the maximum.
        case becomesMaximum
        /// Another session of the last 12 months was higher; the maximum stays at that value (bpm).
        case earlierHigher(Int)
        /// Automatic source, and the test is not above the age estimate (bpm): the zones keep the estimate.
        case ageEstimateKept(Int)
        /// The age estimate or a custom number is chosen: the zones keep using it.
        case settingKept
    }

    /// Highest sustained heart rate of the test, bpm: the value `PlayerProfile` learns from.
    public let peak: Int
    public let effect: Effect
    /// Heart rate came from the wrist sensor, which is less exact at full effort.
    public let wristSensor: Bool

    public init(peak: Int, effect: Effect, wristSensor: Bool) {
        self.peak = peak
        self.effect = effect
        self.wristSensor = wristSensor
    }

    /// `nil` unless the result is a finished 30-15 test with a heart rate, run within the profile's 12 months.
    /// `peak` is `SessionSummary.sustainedMaxHeartRate ?? maxHeartRate`; `profileMaximum` is `PlayerProfile.maxHeartRate`.
    public static func make(outcome: FitnessTestOutcome, peak: Double?, testDate: Date, now: Date, settings: AppSettings,
                            profileMaximum: Double?, currentYear: Int) -> IFTMaxHeartRateNote? {
        guard outcome.kind == .ift3015, outcome.complete, let peak, peak > 0,
              testDate >= now.addingTimeInterval(-Double(PlayerProfile.windowDays) * 86_400) else { return nil }
        let shown = Int(peak.rounded())
        let wrist = outcome.effectiveHeartRateSource != .strap
        func note(_ effect: Effect) -> IFTMaxHeartRateNote { IFTMaxHeartRateNote(peak: shown, effect: effect, wristSensor: wrist) }
        let measured = profileMaximum ?? 0
        let estimate = settings.estimatedMaxHeartRate(currentYear: currentYear)
        switch settings.maxHeartRateSource {
        case .estimate, .custom:
            return note(.settingKept)
        case .automatic where measured <= estimate:
            return note(.ageEstimateKept(Int(estimate.rounded())))
        case .automatic, .measured:
            guard measured > 0 else { return note(.ageEstimateKept(Int(estimate.rounded()))) }
            return measured > peak + 0.5 ? note(.earlierHigher(Int(measured.rounded()))) : note(.becomesMaximum)
        }
    }
}

/// The 30-15 result's heart-rate texts and the Settings line, in the six app languages.
public struct IFTMaxStrings: Sendable {
    /// "Highest heart rate held in the test: 189 bpm", with the number.
    public let peakLine: @Sendable (Int) -> String
    public let becomesMaximum: String
    /// The maximum that stays, bpm.
    public let earlierHigher: @Sendable (Int) -> String
    /// The age estimate that stays, bpm.
    public let ageEstimateKept: @Sendable (Int) -> String
    public let settingKept: String
    public let cautionWrist: String
    public let cautionStrap: String
    /// Settings → Heart rate, under the choice of the maximum.
    public let settingsLine: String

    public static var current: IFTMaxStrings { strings(.current) }

    public static func strings(_ language: AppLanguage) -> IFTMaxStrings {
        switch language {
        case .en: en
        case .cs: cs
        case .de: de
        case .fr: fr
        case .es: es
        case .pl: pl
        }
    }

    public func effect(_ note: IFTMaxHeartRateNote) -> String {
        switch note.effect {
        case .becomesMaximum: becomesMaximum
        case .earlierHigher(let bpm): earlierHigher(bpm)
        case .ageEstimateKept(let bpm): ageEstimateKept(bpm)
        case .settingKept: settingKept
        }
    }

    public func caution(_ note: IFTMaxHeartRateNote) -> String { note.wristSensor ? cautionWrist : cautionStrap }

    static let en = IFTMaxStrings(
        peakLine: { "Highest heart rate held in the test: \($0) bpm" },
        becomesMaximum: "Your zones use this as your maximum. It is a measured maximum only if you ran until you could not keep up.",
        earlierHigher: { "A session in the last 12 months was higher, so your maximum stays at \($0) bpm." },
        ageEstimateKept: { "This is not above the age estimate of \($0) bpm, so your zones keep the estimate. It is a measured maximum only if you ran until you could not keep up." },
        settingKept: "Your zones keep the maximum you chose in Settings, Heart rate: the age estimate or your own number. Choose Automatic there to let a test like this set it.",
        cautionWrist: "The value can be a few beats under your true maximum. The wrist sensor is less exact at high intensity, so one reading at full effort can be wrong. A chest strap is more reliable.",
        cautionStrap: "The value can be a few beats under your true maximum.",
        settingsLine: "One session is enough when it is a 30-15 test or was recorded with a chest strap. A 30-15 test gives a measured maximum only if you ran until you could not keep up."
    )

    static let cs = IFTMaxStrings(
        peakLine: { "Nejvyšší tep držený v testu: \($0) tepů/min" },
        becomesMaximum: "Zóny berou tuto hodnotu jako tvé maximum. Naměřené maximum je to jen tehdy, když běh trval, dokud to šlo stíhat.",
        earlierHigher: { "Jiný záznam z posledních 12 měsíců byl vyšší, takže tvé maximum zůstává \($0) tepů/min." },
        ageEstimateKept: { "Není to nad odhadem podle věku, \($0) tepů/min, takže zóny zůstávají u odhadu. Naměřené maximum je to jen tehdy, když běh trval, dokud to šlo stíhat." },
        settingKept: "Zóny zůstávají u maxima zvoleného v Nastavení, Tep: odhad podle věku nebo vlastní číslo. Zvol tam Automaticky, aby ho mohl nastavit takový test.",
        cautionWrist: "Hodnota může být o pár tepů pod tvým skutečným maximem. Snímač na zápěstí je při vysoké zátěži méně přesný, takže jedno čtení naplno může být špatně. Hrudní pás je spolehlivější.",
        cautionStrap: "Hodnota může být o pár tepů pod tvým skutečným maximem.",
        settingsLine: "Jeden záznam stačí, když je to test 30-15 nebo záznam s hrudním pásem. Naměřené maximum dá test 30-15 jen tehdy, když běh trval, dokud to šlo stíhat."
    )

    static let de = IFTMaxStrings(
        peakLine: { "Höchster im Test gehaltener Puls: \($0) bpm" },
        becomesMaximum: "Deine Zonen nutzen das als dein Maximum. Ein gemessenes Maximum ist es nur, wenn du gelaufen bist, bis du nicht mehr mithalten konntest.",
        earlierHigher: { "Eine Einheit der letzten 12 Monate war höher, dein Maximum bleibt deshalb bei \($0) bpm." },
        ageEstimateKept: { "Das liegt nicht über der Schätzung nach Alter von \($0) bpm, deine Zonen behalten die Schätzung. Ein gemessenes Maximum ist es nur, wenn du gelaufen bist, bis du nicht mehr mithalten konntest." },
        settingKept: "Deine Zonen behalten das Maximum, das du in den Einstellungen unter Herzfrequenz gewählt hast: die Schätzung nach Alter oder deine eigene Zahl. Wähle dort Automatisch, damit ein solcher Test es setzt.",
        cautionWrist: "Der Wert kann einige Schläge unter deinem wahren Maximum liegen. Der Sensor am Handgelenk ist bei hoher Intensität weniger genau, ein einzelner Wert bei voller Belastung kann falsch sein. Ein Brustgurt ist zuverlässiger.",
        cautionStrap: "Der Wert kann einige Schläge unter deinem wahren Maximum liegen.",
        settingsLine: "Eine Einheit genügt, wenn sie ein 30-15-Test war oder mit Brustgurt aufgezeichnet wurde. Ein gemessenes Maximum gibt der 30-15-Test nur, wenn du gelaufen bist, bis du nicht mehr mithalten konntest."
    )

    static let fr = IFTMaxStrings(
        peakLine: { "Fréquence cardiaque la plus haute tenue pendant le test : \($0) bpm" },
        becomesMaximum: "Tes zones prennent cette valeur comme maximum. C'est un maximum mesuré seulement si tu as couru jusqu'à ne plus pouvoir suivre.",
        earlierHigher: { "Une séance des 12 derniers mois était plus haute : ton maximum reste à \($0) bpm." },
        ageEstimateKept: { "Ce n'est pas au-dessus de l'estimation par l'âge de \($0) bpm : tes zones gardent l'estimation. C'est un maximum mesuré seulement si tu as couru jusqu'à ne plus pouvoir suivre." },
        settingKept: "Tes zones gardent le maximum choisi dans Réglages, Fréquence cardiaque : l'estimation par l'âge ou ton propre chiffre. Choisis Automatique pour qu'un test comme celui-ci le fixe.",
        cautionWrist: "La valeur peut être de quelques battements sous ton vrai maximum. Le capteur au poignet est moins précis à haute intensité : une seule mesure à plein effort peut être fausse. Une ceinture pectorale est plus fiable.",
        cautionStrap: "La valeur peut être de quelques battements sous ton vrai maximum.",
        settingsLine: "Une seule séance suffit si c'est un test 30-15 ou si elle a été enregistrée avec une ceinture pectorale. Le test 30-15 donne un maximum mesuré seulement si tu as couru jusqu'à ne plus pouvoir suivre."
    )

    static let es = IFTMaxStrings(
        peakLine: { "Pulso más alto mantenido en el test: \($0) ppm" },
        becomesMaximum: "Tus zonas usan esto como tu máximo. Es un máximo medido solo si corriste hasta no poder seguir.",
        earlierHigher: { "Una sesión de los últimos 12 meses fue más alta, así que tu máximo se queda en \($0) ppm." },
        ageEstimateKept: { "No supera la estimación por edad de \($0) ppm, así que tus zonas mantienen la estimación. Es un máximo medido solo si corriste hasta no poder seguir." },
        settingKept: "Tus zonas mantienen el máximo que elegiste en Ajustes, Frecuencia cardiaca: la estimación por edad o tu propio número. Elige Automático ahí para que un test así lo fije.",
        cautionWrist: "El valor puede quedar unos latidos por debajo de tu máximo real. El sensor de la muñeca es menos exacto a alta intensidad, así que una sola lectura a tope puede ser errónea. Una banda de pecho es más fiable.",
        cautionStrap: "El valor puede quedar unos latidos por debajo de tu máximo real.",
        settingsLine: "Basta una sesión si es un test 30-15 o se grabó con una banda de pecho. El test 30-15 da un máximo medido solo si corriste hasta no poder seguir."
    )

    static let pl = IFTMaxStrings(
        peakLine: { "Najwyższe tętno utrzymane w teście: \($0) ud./min" },
        becomesMaximum: "Twoje strefy używają tej wartości jako maksimum. Jest to zmierzone maksimum tylko wtedy, gdy bieg trwał, dopóki dało się nadążać.",
        earlierHigher: { "Inny zapis z ostatnich 12 miesięcy był wyższy, więc twoje maksimum zostaje na \($0) ud./min." },
        ageEstimateKept: { "To nie więcej niż szacunek z wieku, \($0) ud./min, więc strefy zostają przy szacunku. Jest to zmierzone maksimum tylko wtedy, gdy bieg trwał, dopóki dało się nadążać." },
        settingKept: "Strefy zostają przy maksimum wybranym w Ustawieniach, Tętno: szacunek z wieku albo twoja liczba. Wybierz tam Automatycznie, żeby taki test je ustawił.",
        cautionWrist: "Wartość może być o kilka uderzeń poniżej twojego prawdziwego maksimum. Czujnik na nadgarstku jest mniej dokładny przy dużej intensywności, więc pojedynczy odczyt przy pełnym wysiłku może być błędny. Pas piersiowy jest pewniejszy.",
        cautionStrap: "Wartość może być o kilka uderzeń poniżej twojego prawdziwego maksimum.",
        settingsLine: "Wystarczy jeden zapis, jeśli to test 30-15 albo zapis z pasem piersiowym. Test 30-15 daje zmierzone maksimum tylko wtedy, gdy bieg trwał, dopóki dało się nadążać."
    )
}
