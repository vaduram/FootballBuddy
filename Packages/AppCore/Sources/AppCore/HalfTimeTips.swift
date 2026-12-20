import Foundation

/// The two optional lines on the watch's half-time screen and the one vibration during the break (package D3b, decisions C15 and
/// C25). Off by default (`AppSettings.halfTimeTips`), a match only, and decided here so the watch view only reads the result.
public enum HalfTimeTips {
    /// What the half-time screen may show. The texts are `HalfTimeTipStrings`.
    public enum Line: Sendable, Equatable {
        /// Drink and, if there is something sweet, eat it. No amount on the watch.
        case drink
        /// A few minutes of easy jogging before the second half; `now` once the break has lasted `nudgeAfter`.
        case warmUp(now: Bool)
    }

    /// The vibration comes this long after the break began. Our choice: an amateur break lasts 10 to 15 minutes and the watch does
    /// not know when the referee restarts the game, so 7 minutes leaves the player about 3 minutes (the length of the second
    /// line) before an early restart. The abstract of Mohr 2004 gives no duration (docs/research/NUTRITION.md 1.9).
    public static let nudgeAfter: TimeInterval = 7 * 60

    /// No vibration later than this after the break began. Our choice: a watch that came back from a stopped app, or a break
    /// confirmed very late, is not at the point the nudge is meant for.
    public static let nudgeLatest: TimeInterval = 20 * 60

    /// The lines for `secondsSinceHalfTime`; none unless the player switched them on and the session is a match.
    public static func lines(optionOn: Bool?, kind: SessionKind, secondsSinceHalfTime: TimeInterval) -> [Line] {
        guard enabled(optionOn: optionOn, kind: kind) else { return [] }
        return [.drink, .warmUp(now: secondsSinceHalfTime >= nudgeAfter)]
    }

    /// What the recording is doing when the nudge is asked about.
    public struct NudgeInput: Sendable, Equatable {
        public var optionOn: Bool?
        public var kind: SessionKind
        public var state: SessionRecorder.State
        public var secondsSinceHalfTime: TimeInterval
        /// The "Half-time?" prompt is open: the break has not been confirmed.
        public var breakPromptOpen: Bool
        /// The vibration of this break has played.
        public var alreadyPlayed: Bool

        public init(optionOn: Bool?, kind: SessionKind, state: SessionRecorder.State, secondsSinceHalfTime: TimeInterval,
                    breakPromptOpen: Bool, alreadyPlayed: Bool) {
            self.optionOn = optionOn
            self.kind = kind
            self.state = state
            self.secondsSinceHalfTime = secondsSinceHalfTime
            self.breakPromptOpen = breakPromptOpen
            self.alreadyPlayed = alreadyPlayed
        }
    }

    /// Whether the one vibration of this break plays now. Never during play, after the second half started or the session ended,
    /// while the prompt is unanswered, or a second time.
    public static func shouldNudge(_ input: NudgeInput) -> Bool {
        guard enabled(optionOn: input.optionOn, kind: input.kind),
              case .betweenPeriods = input.state,
              !input.breakPromptOpen, !input.alreadyPlayed,
              input.secondsSinceHalfTime >= nudgeAfter, input.secondsSinceHalfTime < nudgeLatest else { return false }
        return true
    }

    private static func enabled(optionOn: Bool?, kind: SessionKind) -> Bool { kind == .match && optionOn == true }
}

/// The switch on the iPhone and the two lines on the watch, in the six app languages. French addresses the player with "tu"; the
/// Czech and Polish texts use no verb form that marks the player's gender. No amount, no calories, no injury word.
public struct HalfTimeTipStrings: Sendable {
    public let switchTitle: String
    public let switchNote: String
    public let drink: String
    public let warmUp: String
    public let now: String

    public static var current: HalfTimeTipStrings { strings(.current) }

    public static func strings(_ language: AppLanguage) -> HalfTimeTipStrings {
        switch language {
        case .en: .en
        case .cs: .cs
        case .de: .de
        case .fr: .fr
        case .es: .es
        case .pl: .pl
        }
    }

    public func text(for line: HalfTimeTips.Line) -> String {
        switch line {
        case .drink: drink
        case .warmUp: warmUp
        }
    }

    static let en = HalfTimeTipStrings(
        switchTitle: "Half-time tips on the watch",
        switchNote: "Shows two short lines on the watch at half-time and vibrates once during the break; matches only. Easy jogging before the second half can help your speed at its start.",
        drink: "Drink, and eat something sweet if you have it.",
        warmUp: "Before the 2nd half: about 3 min of easy jogging.",
        now: "Now"
    )

    static let cs = HalfTimeTipStrings(
        switchTitle: "Tipy v poločase na hodinkách",
        switchNote: "Na hodinkách ukáže v poločase dva krátké řádky a během pauzy jednou zavibruje; jen v zápase. Lehký klus před druhým poločasem může pomoct rychlosti na jeho začátku.",
        drink: "Napij se a dej si něco sladkého, když to máš.",
        warmUp: "Před 2. poločasem: asi 3 min lehkého klusu.",
        now: "Teď"
    )

    static let de = HalfTimeTipStrings(
        switchTitle: "Halbzeit-Tipps auf der Uhr",
        switchNote: "Zeigt in der Halbzeit zwei kurze Zeilen auf der Uhr und vibriert in der Pause einmal; nur im Spiel. Lockeres Traben vor der zweiten Halbzeit kann der Schnelligkeit an ihrem Anfang helfen.",
        drink: "Trink etwas und iss etwas Süßes, wenn du es hast.",
        warmUp: "Vor der 2. Halbzeit: etwa 3 Min. locker traben.",
        now: "Jetzt"
    )

    static let fr = HalfTimeTipStrings(
        switchTitle: "Conseils de mi-temps sur la montre",
        switchNote: "Affiche deux lignes courtes sur la montre à la mi-temps et vibre une fois pendant la pause ; seulement en match. Un footing léger avant la seconde mi-temps peut aider ta vitesse à la reprise.",
        drink: "Bois, et mange quelque chose de sucré si tu en as.",
        warmUp: "Avant la 2e mi-temps : environ 3 min de footing léger.",
        now: "Maintenant"
    )

    static let es = HalfTimeTipStrings(
        switchTitle: "Consejos del descanso en el reloj",
        switchNote: "Muestra dos líneas cortas en el reloj durante el descanso y vibra una vez en la pausa; solo en partidos. Un trote suave antes de la segunda parte puede ayudar a tu velocidad al reanudar.",
        drink: "Bebe, y come algo dulce si tienes.",
        warmUp: "Antes de la 2.ª parte: unos 3 min de trote suave.",
        now: "Ahora"
    )

    static let pl = HalfTimeTipStrings(
        switchTitle: "Wskazówki w przerwie na zegarku",
        switchNote: "Pokazuje na zegarku dwie krótkie linijki w przerwie i raz wibruje podczas przerwy; tylko w meczu. Lekki trucht przed drugą połową może pomóc w szybkości na jej początku.",
        drink: "Napij się i zjedz coś słodkiego, jeśli masz.",
        warmUp: "Przed 2. połową: ok. 3 min lekkiego truchtu.",
        now: "Teraz"
    )
}
