import Foundation

/// The kick recorder on the watch and its row in the iPhone's settings.
public struct KickStrings: Sendable {
    public let title: String
    let shortPass, longPass, shot, noKicks: String
    public let minutes: String
    /// Under the list: how to do it.
    public let hint: String
    public let getReady: String
    public let stop: String
    public let howMany: String
    public let save: String
    public let discard: String
    public let saved: String
    public let failed: String
    public let share: @Sendable (Int) -> String
    /// In place of the share row while no file has arrived.
    public let noRecordings: String
    public let shareNote: String
    /// On the watch after saving a recording: the detector's count and the player's own.
    public let found: @Sendable (Int) -> String
    public let yourCount: @Sendable (Int) -> String
    /// In the iPhone's summary of a session.
    public let estimate: @Sendable (Int) -> String
    public let estimateNote: String

    public func title(_ drill: KickDrill) -> String {
        switch drill {
        case .shortPass: shortPass
        case .longPass: longPass
        case .shot: shot
        case .noKicks: noKicks
        }
    }

    public static var current: KickStrings { strings(.current) }

    public static func strings(_ language: AppLanguage) -> KickStrings {
        switch language {
        case .en:
            KickStrings(title: "Record kicks", shortPass: "Short passes", longPass: "Long passes", shot: "Shots", noKicks: "No kicks",
                        minutes: "3 min", hint: "One kind of kick at a time, about 4 s between kicks. For a video, clap three times after the start.",
                        getReady: "Get ready", stop: "Stop", howMany: "How many kicks?", save: "Save", discard: "Discard",
                        saved: "Saved. It goes to your iPhone by itself.", failed: "No motion was recorded. Try it again.",
                        share: { "Share kick recordings (\($0))" },
                        noRecordings: "No kick recordings on this iPhone yet.",
                        shareNote: "With this on, the watch also offers Record kicks: 3 minutes of one kind of kick. The files hold wrist motion only, no heart rate and no place.",
                        found: { "Strong kicks found: \($0)" }, yourCount: { "Your count: \($0)" },
                        estimate: { "Strong kicks (estimate): \($0)" },
                        estimateNote: "Long passes and shots together. Short passes are not counted. Tested on one player so far.")
        case .cs:
            KickStrings(title: "Nahrát kopy", shortPass: "Krátké přihrávky", longPass: "Dlouhé přihrávky", shot: "Střely", noKicks: "Bez kopání",
                        minutes: "3 min", hint: "Vždy jen jeden druh kopu, mezi kopy asi 4 s. Když se natáčíš, po startu třikrát tleskni.",
                        getReady: "Připrav se", stop: "Ukončit", howMany: "Kolik kopů?", save: "Uložit", discard: "Zahodit",
                        saved: "Uloženo. Do iPhonu se to pošle samo.", failed: "Žádný pohyb se nenahrál. Zkus to znovu.",
                        share: { "Sdílet nahrávky kopů (\($0))" },
                        noRecordings: "V tomhle iPhonu zatím nejsou žádné nahrávky kopů.",
                        shareNote: "Když je to zapnuté, hodinky nabídnou i Nahrát kopy: 3 minuty jednoho druhu kopu. V souborech je jen pohyb zápěstí, žádný tep ani poloha.",
                        found: { "Nalezené silné kopy: \($0)" }, yourCount: { "Tvůj počet: \($0)" },
                        estimate: { "Silné kopy (odhad): \($0)" },
                        estimateNote: "Dlouhé přihrávky a střely dohromady. Krátké přihrávky se nepočítají. Zatím vyzkoušeno na jednom hráči.")
        case .de:
            KickStrings(title: "Schüsse aufnehmen", shortPass: "Kurze Pässe", longPass: "Lange Pässe", shot: "Torschüsse", noKicks: "Ohne Ball treten",
                        minutes: "3 Min.", hint: "Immer nur eine Art, etwa 4 s Pause dazwischen. Für ein Video nach dem Start dreimal klatschen.",
                        getReady: "Mach dich bereit", stop: "Beenden", howMany: "Wie viele?", save: "Sichern", discard: "Verwerfen",
                        saved: "Gesichert. Es geht von selbst auf dein iPhone.", failed: "Keine Bewegung aufgezeichnet. Versuch es noch einmal.",
                        share: { "Aufnahmen teilen (\($0))" },
                        noRecordings: "Auf diesem iPhone gibt es noch keine Aufnahmen.",
                        shareNote: "Damit bietet die Uhr auch „Schüsse aufnehmen“ an: 3 Minuten einer Art. Die Dateien enthalten nur die Bewegung des Handgelenks, keinen Puls und keinen Ort.",
                        found: { "Harte Schüsse erkannt: \($0)" }, yourCount: { "Deine Zahl: \($0)" },
                        estimate: { "Harte Schüsse (Schätzung): \($0)" },
                        estimateNote: "Lange Pässe und Torschüsse zusammen. Kurze Pässe zählen nicht. Bisher mit nur einer Person getestet.")
        case .fr:
            KickStrings(title: "Enregistrer des frappes", shortPass: "Passes courtes", longPass: "Passes longues", shot: "Tirs", noKicks: "Sans frappe",
                        minutes: "3 min", hint: "Un seul type à la fois, environ 4 s entre les frappes. Pour une vidéo, tape trois fois dans tes mains après le départ.",
                        getReady: "Prépare-toi", stop: "Arrêter", howMany: "Combien de frappes ?", save: "Enregistrer", discard: "Supprimer",
                        saved: "Enregistré. L’envoi vers ton iPhone est automatique.", failed: "Aucun mouvement enregistré. Réessaie.",
                        share: { "Partager les frappes (\($0))" },
                        noRecordings: "Pas encore de frappes enregistrées sur cet iPhone.",
                        shareNote: "La montre propose alors aussi « Enregistrer des frappes » : 3 minutes d’un seul type. Les fichiers ne contiennent que le mouvement du poignet, ni fréquence cardiaque ni lieu.",
                        found: { "Frappes puissantes trouvées : \($0)" }, yourCount: { "Ton compte : \($0)" },
                        estimate: { "Frappes puissantes (estimation) : \($0)" },
                        estimateNote: "Passes longues et tirs ensemble. Les passes courtes ne comptent pas. Testé sur une seule personne pour l’instant.")
        case .es:
            KickStrings(title: "Grabar golpeos", shortPass: "Pases cortos", longPass: "Pases largos", shot: "Tiros", noKicks: "Sin golpeos",
                        minutes: "3 min", hint: "Un solo tipo cada vez, unos 4 s entre golpeos. Para un vídeo, da tres palmadas tras el inicio.",
                        getReady: "Prepárate", stop: "Parar", howMany: "¿Cuántos golpeos?", save: "Guardar", discard: "Descartar",
                        saved: "Guardado. Pasa solo a tu iPhone.", failed: "No se grabó ningún movimiento. Inténtalo de nuevo.",
                        share: { "Compartir golpeos (\($0))" },
                        noRecordings: "Aún no hay golpeos grabados en este iPhone.",
                        shareNote: "Con esto, el reloj también ofrece Grabar golpeos: 3 minutos de un solo tipo. Los archivos solo llevan el movimiento de la muñeca, sin frecuencia cardiaca ni lugar.",
                        found: { "Golpeos fuertes detectados: \($0)" }, yourCount: { "Tu cuenta: \($0)" },
                        estimate: { "Golpeos fuertes (estimación): \($0)" },
                        estimateNote: "Pases largos y tiros juntos. Los pases cortos no cuentan. De momento solo se ha probado con una persona.")
        case .pl:
            KickStrings(title: "Nagraj kopnięcia", shortPass: "Krótkie podania", longPass: "Długie podania", shot: "Strzały", noKicks: "Bez kopania",
                        minutes: "3 min", hint: "Zawsze jeden rodzaj, około 4 s między kopnięciami. Do wideo klaśnij trzy razy po starcie.",
                        getReady: "Przygotuj się", stop: "Zakończ", howMany: "Ile kopnięć?", save: "Zapisz", discard: "Odrzuć",
                        saved: "Zapisano. Samo trafi na iPhone’a.", failed: "Nie nagrano ruchu. Spróbuj ponownie.",
                        share: { "Udostępnij nagrania kopnięć (\($0))" },
                        noRecordings: "Na tym iPhonie nie ma jeszcze nagrań kopnięć.",
                        shareNote: "Zegarek pokaże wtedy też Nagraj kopnięcia: 3 minuty jednego rodzaju. Pliki zawierają tylko ruch nadgarstka, bez tętna i miejsca.",
                        found: { "Wykryte mocne kopnięcia: \($0)" }, yourCount: { "Twoja liczba: \($0)" },
                        estimate: { "Mocne kopnięcia (szacunek): \($0)" },
                        estimateNote: "Długie podania i strzały razem. Krótkie podania się nie liczą. Na razie sprawdzone na jednej osobie.")
        }
    }
}
