import Foundation

/// How good the GPS of one recording was, from the share of the active time with a usable fix
/// (`SessionReport.gpsShare`: accurate enough and no long gap). Two levels, split where the season already
/// leaves a match out (`SeasonCalculator.minimumGPSShare`); no new score (research Dec 2026, topic 01, decision C3).
public enum GPSQuality: Sendable, Hashable {
    case good
    case weak

    public init(share: Double) {
        self = share >= SeasonCalculator.minimumGPSShare ? .good : .weak
    }

    /// The level and the whole-percent share to show; `nil` for a recording without GPS.
    public static func assess(share: Double?, hasGPS: Bool) -> (quality: GPSQuality, percent: Int)? {
        guard hasGPS, let share else { return nil }
        return (GPSQuality(share: share), Int((min(1, max(0, share)) * 100).rounded()))
    }
}

/// The GPS quality label, its "Why?" line and the advice on wearing the watch, in the six app languages.
/// Kept apart from `Strings` so this work does not touch the shared tables.
public struct GPSQualityStrings: Sendable {
    public let good: String
    public let weak: String
    public let whyTitle: String
    /// What the share means and why a position error matters.
    public let why: String
    public let wearAdvice: String
    /// The reason for the advice, with how sure it is.
    public let wearWhy: String

    public static var current: GPSQualityStrings { strings(.current) }

    public func label(_ quality: GPSQuality) -> String {
        quality == .good ? good : weak
    }

    static let accuracyMeters = Int(TrackFilter().maxHorizontalAccuracy.rounded())
    static let gapSeconds = Int(TrackFilter().maxGap.rounded())
    static let seasonPercent = SeasonStrings.gpsPercent

    public static func strings(_ language: AppLanguage) -> GPSQualityStrings {
        switch language {
        case .en: .en
        case .cs: .cs
        case .de: .de
        case .fr: .fr
        case .es: .es
        case .pl: .pl
        }
    }

    static let en = GPSQualityStrings(
        good: "GPS: good",
        weak: "GPS: weak",
        whyTitle: "Why?",
        why: "The share of the playing time with a usable GPS position (accurate to \(accuracyMeters) m or better, no gap over \(gapSeconds) s). A position error does not wash out as noise: it shifts the whole track, so distance and speed shift with it. A match below \(seasonPercent) % stays out of the season numbers.",
        wearAdvice: "Wear the watch firmly, close to the wrist bone, on the same arm every time.",
        wearWhy: "The higher on the arm a watch sits, the more the body blocks the signal (a study of watch GPS). The evidence for the exact fit is low to moderate."
    )

    static let cs = GPSQualityStrings(
        good: "GPS: dobrá",
        weak: "GPS: slabá",
        whyTitle: "Proč?",
        why: "Podíl hrací doby s použitelnou polohou GPS (přesnost \(accuracyMeters) m nebo lepší, bez mezery delší než \(gapSeconds) s). Chyba polohy se nezprůměruje jako šum: posune celou stopu, a s ní vzdálenost i rychlost. Zápas pod \(seasonPercent) % se do sezónních čísel nepočítá.",
        wearAdvice: "Nos hodinky pevně, blízko zápěstní kosti, vždy na stejné ruce.",
        wearWhy: "Čím výš na paži hodinky sedí, tím víc signál stíní tělo (studie GPS v hodinkách). Důkazy o přesném nošení jsou slabé až střední."
    )

    static let de = GPSQualityStrings(
        good: "GPS: gut",
        weak: "GPS: schwach",
        whyTitle: "Warum?",
        why: "Der Anteil der Spielzeit mit einer brauchbaren GPS-Position (auf \(accuracyMeters) m genau oder besser, keine Lücke über \(gapSeconds) s). Ein Positionsfehler mittelt sich nicht als Rauschen weg: Er verschiebt die ganze Spur, und damit Distanz und Tempo. Ein Spiel unter \(seasonPercent) % bleibt aus den Saisonzahlen draußen.",
        wearAdvice: "Trag die Uhr fest, nah am Handgelenkknochen und immer am selben Arm.",
        wearWhy: "Je höher am Arm die Uhr sitzt, desto stärker schirmt der Körper das Signal ab (Studie zum GPS von Uhren). Die Belege für den genauen Sitz sind schwach bis mäßig."
    )

    static let fr = GPSQualityStrings(
        good: "GPS : bon",
        weak: "GPS : faible",
        whyTitle: "Pourquoi ?",
        why: "La part du temps de jeu avec une position GPS exploitable (précision de \(accuracyMeters) m ou mieux, sans trou de plus de \(gapSeconds) s). Une erreur de position ne s'annule pas comme un bruit : elle décale toute la trace, et avec elle la distance et la vitesse. Un match sous \(seasonPercent) % reste hors des chiffres de la saison.",
        wearAdvice: "Porte la montre bien serrée, près de l'os du poignet, toujours au même bras.",
        wearWhy: "Plus la montre est haute sur le bras, plus le corps bloque le signal (étude sur le GPS des montres). Les preuves sur la position exacte sont faibles à modérées."
    )

    static let es = GPSQualityStrings(
        good: "GPS: buena",
        weak: "GPS: débil",
        whyTitle: "¿Por qué?",
        why: "La parte del tiempo de juego con una posición GPS utilizable (precisión de \(accuracyMeters) m o mejor, sin huecos de más de \(gapSeconds) s). Un error de posición no se compensa como ruido: desplaza toda la traza, y con ella la distancia y la velocidad. Un partido por debajo del \(seasonPercent) % queda fuera de las cifras de la temporada.",
        wearAdvice: "Lleva el reloj ajustado, cerca del hueso de la muñeca y siempre en el mismo brazo.",
        wearWhy: "Cuanto más arriba en el brazo está el reloj, más bloquea el cuerpo la señal (estudio del GPS de relojes). La evidencia sobre el ajuste exacto es baja a moderada."
    )

    static let pl = GPSQualityStrings(
        good: "GPS: dobry",
        weak: "GPS: słaby",
        whyTitle: "Dlaczego?",
        why: "Część czasu gry z użyteczną pozycją GPS (dokładność \(accuracyMeters) m lub lepsza, bez przerwy dłuższej niż \(gapSeconds) s). Błąd pozycji nie uśrednia się jak szum: przesuwa cały ślad, a razem z nim dystans i prędkość. Mecz poniżej \(seasonPercent) % nie wchodzi do liczb sezonu.",
        wearAdvice: "Noś zegarek ciasno, blisko kości nadgarstka, zawsze na tej samej ręce.",
        wearWhy: "Im wyżej na ramieniu zegarek, tym mocniej ciało blokuje sygnał (badanie GPS w zegarkach). Dowody co do dokładnego ułożenia są słabe do umiarkowanych."
    )
}
