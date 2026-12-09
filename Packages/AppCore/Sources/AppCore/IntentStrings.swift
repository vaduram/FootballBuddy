import Foundation

/// Answers and messages of the Siri, Shortcuts and Action button actions, in the six app languages.
/// Their titles and phrases live in the apps' string catalogs, where the system reads them.
public struct IntentStrings: Sendable {
    public let watchBusy: String
    public let watchGuidedOpen: String
    public let watchFitnessTestOpen: String
    public let watchBatteryLow: String
    public let openApp: String
    /// The watch's "Today's plan" without a fresh snapshot: only the iPhone app refreshes it (H18).
    public let openPhoneApp: String
    /// Training type, its one-line detail.
    public let plan: @Sendable (_ title: String, _ detail: String) -> String
    /// `WidgetStrings.matchLine`: "vs FK Dubina, home, in 3 days".
    public let nextMatch: @Sendable (String) -> String
    public let checkInOpen: String
    /// U1: the widget's headline as Siri's first sentence: the number and the level's word, already lower-cased for the
    /// middle of a sentence ("Readiness 82, ready.").
    public let readiness: @Sendable (_ score: Int, _ level: String) -> String
    public let noSessions: String
    /// Name, when ("yesterday"), minutes played, distance, sprints, top speed.
    public let lastSession: @Sendable (_ name: String, _ when: String, _ minutes: Int, _ distance: String, _ sprints: Int,
                                       _ topSpeed: String) -> String
    /// Name, when, minutes played: a session without GPS has no distance, sprints or top speed.
    public let lastSessionWithoutGPS: @Sendable (_ name: String, _ when: String, _ minutes: Int) -> String

    public static var current: IntentStrings { strings(.current) }

    public static func strings(_ language: AppLanguage) -> IntentStrings {
        switch language {
        case .en: .en
        case .cs: .cs
        case .de: .de
        case .fr: .fr
        case .es: .es
        case .pl: .pl
        }
    }
}

extension IntentStrings {
    static let en = IntentStrings(
        watchBusy: "A session is already open on the watch.",
        watchGuidedOpen: "A guided workout is open on the watch.",
        watchFitnessTestOpen: "A fitness test is open on the watch.",
        watchBatteryLow: "The battery is too low to record. Charge the watch first.",
        openApp: "Open Football Buddy to see today's plan.",
        openPhoneApp: "Open Football Buddy on your iPhone to see today's plan.",
        plan: { "Today: \($0). \($1)" },
        nextMatch: { "Next match: \($0)." },
        checkInOpen: "Your morning check-in is still open.",
        readiness: { "Readiness \($0), \($1)." },
        noSessions: "No sessions yet.",
        lastSession: { name, when, minutes, distance, sprints, topSpeed in
            "Last session: \(name), \(when). \(minutes) \(simplePlural(minutes, "minute", "minutes")), \(distance), "
                + "\(sprints) \(simplePlural(sprints, "sprint", "sprints")), top speed \(topSpeed)."
        },
        lastSessionWithoutGPS: { name, when, minutes in
            "Last session: \(name), \(when). \(minutes) \(simplePlural(minutes, "minute", "minutes")), no GPS data."
        }
    )

    static let cs = IntentStrings(
        watchBusy: "Na hodinkách už běží jiný záznam.",
        watchGuidedOpen: "Na hodinkách je otevřený vedený trénink.",
        watchFitnessTestOpen: "Na hodinkách je otevřený kondiční test.",
        watchBatteryLow: "Baterie je na záznam moc slabá. Nejdřív hodinky nabij.",
        openApp: "Otevři Football Buddy a uvidíš dnešní plán.",
        openPhoneApp: "Otevři Football Buddy na iPhonu a uvidíš dnešní plán.",
        plan: { "Dnes: \($0). \($1)" },
        nextMatch: { "Další zápas: \($0)." },
        checkInOpen: "Ranní dotazník ještě nemáš vyplněný.",
        readiness: { "Připravenost \($0), \($1)." },
        noSessions: "Zatím žádný trénink.",
        lastSession: { name, when, minutes, distance, sprints, topSpeed in
            "Naposledy: \(name), \(when). \(minutes) \(czechPlural(minutes, one: "minuta", few: "minuty", many: "minut")), "
                + "\(distance), \(sprints) \(czechPlural(sprints, one: "sprint", few: "sprinty", many: "sprintů")), "
                + "nejvyšší rychlost \(topSpeed)."
        },
        lastSessionWithoutGPS: { name, when, minutes in
            "Naposledy: \(name), \(when). \(minutes) \(czechPlural(minutes, one: "minuta", few: "minuty", many: "minut")), "
                + "bez dat z GPS."
        }
    )

    static let de = IntentStrings(
        watchBusy: "Auf der Uhr läuft schon eine Aufzeichnung.",
        watchGuidedOpen: "Auf der Uhr ist eine geführte Einheit offen.",
        watchFitnessTestOpen: "Auf der Uhr ist ein Fitnesstest offen.",
        watchBatteryLow: "Der Akku ist zu schwach für eine Aufzeichnung. Lade die Uhr zuerst.",
        openApp: "Öffne Football Buddy, um den Plan für heute zu sehen.",
        openPhoneApp: "Öffne Football Buddy auf deinem iPhone, um den Plan für heute zu sehen.",
        plan: { "Heute: \($0). \($1)" },
        nextMatch: { "Nächstes Spiel: \($0)." },
        checkInOpen: "Dein Morgen-Check-in ist noch offen.",
        readiness: { "Bereitschaft \($0), \($1)." },
        noSessions: "Noch keine Einheiten.",
        lastSession: { name, when, minutes, distance, sprints, topSpeed in
            "Zuletzt: \(name), \(when). \(minutes) \(simplePlural(minutes, "Minute", "Minuten")), \(distance), "
                + "\(sprints) \(simplePlural(sprints, "Sprint", "Sprints")), Höchstgeschwindigkeit \(topSpeed)."
        },
        lastSessionWithoutGPS: { name, when, minutes in
            "Zuletzt: \(name), \(when). \(minutes) \(simplePlural(minutes, "Minute", "Minuten")), ohne GPS-Daten."
        }
    )

    static let fr = IntentStrings(
        watchBusy: "Un enregistrement est déjà en cours sur la montre.",
        watchGuidedOpen: "Une séance guidée est ouverte sur la montre.",
        watchFitnessTestOpen: "Un test physique est ouvert sur la montre.",
        watchBatteryLow: "La batterie est trop faible pour enregistrer. Recharge d’abord la montre.",
        openApp: "Ouvre Football Buddy pour voir le programme du jour.",
        openPhoneApp: "Ouvre Football Buddy sur ton iPhone pour voir le programme du jour.",
        plan: { "Aujourd’hui : \($0). \($1)" },
        nextMatch: { "Prochain match : \($0)." },
        checkInOpen: "Ton check-in du matin n’est pas encore fait.",
        readiness: { "Forme du jour : \($0), \($1)." },
        noSessions: "Aucune séance pour l’instant.",
        lastSession: { name, when, minutes, distance, sprints, topSpeed in
            "Dernière séance : \(name), \(when). \(minutes) \(minutes <= 1 ? "minute" : "minutes"), \(distance), "
                + "\(sprints) \(sprints <= 1 ? "sprint" : "sprints"), vitesse maximale \(topSpeed)."
        },
        lastSessionWithoutGPS: { name, when, minutes in
            "Dernière séance : \(name), \(when). \(minutes) \(minutes <= 1 ? "minute" : "minutes"), sans données GPS."
        }
    )

    static let es = IntentStrings(
        watchBusy: "Ya hay una sesión en curso en el reloj.",
        watchGuidedOpen: "Hay un entrenamiento guiado abierto en el reloj.",
        watchFitnessTestOpen: "Hay un test físico abierto en el reloj.",
        watchBatteryLow: "La batería está demasiado baja para grabar. Carga primero el reloj.",
        openApp: "Abre Football Buddy para ver el plan de hoy.",
        openPhoneApp: "Abre Football Buddy en tu iPhone para ver el plan de hoy.",
        plan: { "Hoy: \($0). \($1)" },
        nextMatch: { "Próximo partido: \($0)." },
        checkInOpen: "Tu check-in matutino sigue pendiente.",
        readiness: { "Preparación \($0), \($1)." },
        noSessions: "Todavía no hay sesiones.",
        lastSession: { name, when, minutes, distance, sprints, topSpeed in
            "Última sesión: \(name), \(when). \(minutes) \(simplePlural(minutes, "minuto", "minutos")), \(distance), "
                + "\(sprints) \(simplePlural(sprints, "sprint", "sprints")), velocidad máxima \(topSpeed)."
        },
        lastSessionWithoutGPS: { name, when, minutes in
            "Última sesión: \(name), \(when). \(minutes) \(simplePlural(minutes, "minuto", "minutos")), sin datos de GPS."
        }
    )

    static let pl = IntentStrings(
        watchBusy: "Na zegarku trwa już nagrywanie.",
        watchGuidedOpen: "Na zegarku jest otwarty trening z prowadzeniem.",
        watchFitnessTestOpen: "Na zegarku jest otwarty test wydolności.",
        watchBatteryLow: "Bateria jest za słaba, by nagrywać. Najpierw naładuj zegarek.",
        openApp: "Otwórz Football Buddy, aby zobaczyć plan na dziś.",
        openPhoneApp: "Otwórz Football Buddy na iPhonie, aby zobaczyć plan na dziś.",
        plan: { "Dziś: \($0). \($1)" },
        nextMatch: { "Następny mecz: \($0)." },
        checkInOpen: "Poranna ankieta czeka na wypełnienie.",
        readiness: { "Gotowość \($0), \($1)." },
        noSessions: "Jeszcze nie ma treningów.",
        lastSession: { name, when, minutes, distance, sprints, topSpeed in
            "Ostatnio: \(name), \(when). \(minutes) \(slavicPlural(minutes, one: "minuta", few: "minuty", many: "minut")), "
                + "\(distance), \(sprints) \(slavicPlural(sprints, one: "sprint", few: "sprinty", many: "sprintów")), "
                + "prędkość maksymalna \(topSpeed)."
        },
        lastSessionWithoutGPS: { name, when, minutes in
            "Ostatnio: \(name), \(when). \(minutes) \(slavicPlural(minutes, one: "minuta", few: "minuty", many: "minut")), "
                + "bez danych GPS."
        }
    )
}
