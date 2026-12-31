/// What is wrong with a recording that is running on the watch. The live screen shows one short line: the worst first.
public enum RecordingNotice: String, Sendable, CaseIterable {
    /// The recording cannot be written: a crash would lose it.
    case storageFull
    /// Another app ended the workout: the watch may stop measuring with the wrist down.
    case interrupted
    case gpsOff
    /// "Precise Location" is off: fixes are kilometres apart.
    case gpsCoarse
    case healthOff

    public enum GPS: Sendable {
        case fine, off, coarse
    }

    public static func worst(storageFull: Bool, interrupted: Bool, gps: GPS, healthOff: Bool) -> RecordingNotice? {
        if storageFull { return .storageFull }
        if interrupted { return .interrupted }
        switch gps {
        case .off: return .gpsOff
        case .coarse: return .gpsCoarse
        case .fine: return healthOff ? .healthOff : nil
        }
    }

    public func text(_ strings: RecordingNoticeStrings = .current) -> String {
        switch self {
        case .storageFull: strings.storageFull
        case .interrupted: strings.interrupted
        case .gpsOff: strings.gpsOff
        case .gpsCoarse: strings.gpsCoarse
        case .healthOff: strings.healthOff
        }
    }
}

public struct RecordingNoticeStrings: Sendable {
    /// Beside the title of the live screen: two words at most.
    public let storageFull: String
    public let interrupted: String
    public let gpsOff: String
    public let gpsCoarse: String
    public let healthOff: String
    /// Asked once the app is on screen again after another app ended the workout.
    public let resumeQuestion: String
    public let resumeDetail: String
    public let resume: String
    public let notNow: String
    /// The result screen when the watch could not store the recording.
    public let notSaved: String
    public let tryAgain: String
    public let discard: String
    /// On the summary of a run whose app stopped before the end.
    public let stoppedEarly: String

    public static var current: RecordingNoticeStrings { strings(.current) }

    public static func strings(_ language: AppLanguage) -> RecordingNoticeStrings {
        switch language {
        case .en: .en
        case .cs: .cs
        case .de: .de
        case .fr: .fr
        case .es: .es
        case .pl: .pl
        }
    }

    public var all: [String] {
        [storageFull, interrupted, gpsOff, gpsCoarse, healthOff, resumeQuestion, resumeDetail, resume, notNow, notSaved, tryAgain, discard, stoppedEarly]
    }

    static let en = RecordingNoticeStrings(
        storageFull: "Watch full", interrupted: "Interrupted", gpsOff: "GPS off", gpsCoarse: "GPS imprecise", healthOff: "Health off",
        resumeQuestion: "Resume tracking?", resumeDetail: "Another app stopped the workout.", resume: "Resume", notNow: "Not now",
        notSaved: "Not saved. Free up space on the watch, then try again.", tryAgain: "Try again", discard: "Discard recording",
        stoppedEarly: "The app stopped early. Saved up to that point.")
    static let cs = RecordingNoticeStrings(
        storageFull: "Plné hodinky", interrupted: "Přerušeno", gpsOff: "GPS vypnutá", gpsCoarse: "GPS nepřesná", healthOff: "Zdraví vypnuté",
        resumeQuestion: "Pokračovat v měření?", resumeDetail: "Trénink ukončila jiná aplikace.", resume: "Pokračovat", notNow: "Teď ne",
        notSaved: "Neuloženo. Uvolni místo v hodinkách a zkus to znovu.", tryAgain: "Zkusit znovu", discard: "Zahodit záznam",
        stoppedEarly: "Aplikace se předčasně ukončila. Uloženo je vše do té chvíle.")
    static let de = RecordingNoticeStrings(
        storageFull: "Uhr voll", interrupted: "Unterbrochen", gpsOff: "GPS aus", gpsCoarse: "GPS ungenau", healthOff: "Health aus",
        resumeQuestion: "Weiter messen?", resumeDetail: "Eine andere App hat das Workout beendet.", resume: "Weiter", notNow: "Nicht jetzt",
        notSaved: "Nicht gespeichert. Schaffe Platz auf der Uhr und versuche es erneut.", tryAgain: "Erneut versuchen",
        discard: "Aufzeichnung verwerfen",
        stoppedEarly: "Die App wurde vorzeitig beendet. Bis dahin ist alles gespeichert.")
    static let fr = RecordingNoticeStrings(
        storageFull: "Montre pleine", interrupted: "Interrompu", gpsOff: "GPS coupé", gpsCoarse: "GPS imprécis", healthOff: "Santé désactivée",
        resumeQuestion: "Reprendre la mesure ?", resumeDetail: "Une autre app a arrêté l’entraînement.", resume: "Reprendre",
        notNow: "Pas maintenant", notSaved: "Non enregistré. Libère de l’espace sur la montre, puis réessaie.", tryAgain: "Réessayer",
        discard: "Supprimer la séance",
        stoppedEarly: "L’app s’est arrêtée avant la fin. Tout est enregistré jusque-là.")
    static let es = RecordingNoticeStrings(
        storageFull: "Reloj lleno", interrupted: "Interrumpido", gpsOff: "GPS apagado", gpsCoarse: "GPS impreciso", healthOff: "Salud apagado",
        resumeQuestion: "¿Seguir midiendo?", resumeDetail: "Otra app detuvo el entrenamiento.", resume: "Seguir", notNow: "Ahora no",
        notSaved: "No guardado. Libera espacio en el reloj e inténtalo de nuevo.", tryAgain: "Reintentar", discard: "Descartar grabación",
        stoppedEarly: "La app se cerró antes de tiempo. Todo hasta ese momento está guardado.")
    static let pl = RecordingNoticeStrings(
        storageFull: "Zegarek pełny", interrupted: "Przerwano", gpsOff: "GPS wyłączony", gpsCoarse: "GPS niedokładny",
        healthOff: "Zdrowie wyłączone", resumeQuestion: "Mierzyć dalej?", resumeDetail: "Inna aplikacja zakończyła trening.",
        resume: "Wznów", notNow: "Nie teraz", notSaved: "Nie zapisano. Zwolnij miejsce w zegarku i spróbuj ponownie.",
        tryAgain: "Spróbuj ponownie", discard: "Odrzuć nagranie",
        stoppedEarly: "Aplikacja zakończyła się za wcześnie. Zapisano wszystko do tego momentu.")
}
