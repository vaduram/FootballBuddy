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
    public let shareNote: String
    /// On the watch after saving a recording: the detector's count and the player's own.
    public let found: @Sendable (Int) -> String
    public let yourCount: @Sendable (Int) -> String
    /// In the iPhone's summary of a session.
    public let estimate: @Sendable (Int) -> String
    public let estimateNote: String
    /// Under the kick data switch on the iPhone.
    public let settingsFooter: String
    /// The card shown once before collection starts; its other button is "OK".
    public let noticeTitle: String
    public let noticeText: String
    public let turnOff: String
    /// The share row: its title, what there is (sessions, kick recordings) and its place while there is nothing.
    public let shareAll: String
    public let shareCounts: @Sendable (Int, Int) -> String
    public let nothingToShare: String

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
                        shareNote: "With this on, the watch also offers Record kicks: 3 minutes of one kind of kick. The shared file holds wrist motion, strong kick times, when it was recorded, match or training, which wrist, the watch model and a random player number. No name, no date of birth, no place, no heart rate, no session title.",
                        found: { "Strong kicks found: \($0)" }, yourCount: { "Your count: \($0)" },
                        estimate: { "Strong kicks (estimate): \($0)" },
                        estimateNote: "Long passes and shots together. Short passes are not counted. Tested on one player so far.",
                        settingsFooter: "While the app is being tested, Apple Watch Series 8, Ultra or newer keeps 2-second bursts of wrist motion around possible and strong kicks (a few MB per match, estimate) to build kick detection. Nothing to tap during play. Uses more battery.",
                        noticeTitle: "Kick data while we test",
                        noticeText: "Your watch keeps short bits of wrist motion around possible kicks to build kick detection. They are kept on your watch and iPhone and in your own backups; they reach us only if you share them. This uses more battery.",
                        turnOff: "Turn off",
                        shareAll: "Share collected kick data",
                        shareCounts: { "Sessions: \($0) · kick recordings: \($1)" },
                        nothingToShare: "No kick data on this iPhone yet.")
        case .cs:
            KickStrings(title: "Nahrát kopy", shortPass: "Krátké přihrávky", longPass: "Dlouhé přihrávky", shot: "Střely", noKicks: "Bez kopání",
                        minutes: "3 min", hint: "Vždy jen jeden druh kopu, mezi kopy asi 4 s. Když se natáčíš, po startu třikrát tleskni.",
                        getReady: "Připrav se", stop: "Ukončit", howMany: "Kolik kopů?", save: "Uložit", discard: "Zahodit",
                        saved: "Uloženo. Do iPhonu se to pošle samo.", failed: "Žádný pohyb se nenahrál. Zkus to znovu.",
                        shareNote: "Když je to zapnuté, hodinky nabídnou i Nahrát kopy: 3 minuty jednoho druhu kopu. Sdílený soubor obsahuje pohyb zápěstí, časy silných kopů, kdy se nahrávalo, zápas nebo trénink, zápěstí, model hodinek a náhodné číslo hráče. Žádné jméno, datum narození, polohu, tep ani název tréninku.",
                        found: { "Nalezené silné kopy: \($0)" }, yourCount: { "Tvůj počet: \($0)" },
                        estimate: { "Silné kopy (odhad): \($0)" },
                        estimateNote: "Dlouhé přihrávky a střely dohromady. Krátké přihrávky se nepočítají. Zatím vyzkoušeno na jednom hráči.",
                        settingsFooter: "Během testování si Apple Watch Series 8, Ultra nebo novější ukládají dvouvteřinové úseky pohybu zápěstí kolem možných a silných kopů (odhadem několik MB na zápas), aby se vyvinula detekce kopů. Při hře nic neťukáš. Víc to bere baterii.",
                        noticeTitle: "Data o kopech během testování",
                        noticeText: "Hodinky si ukládají krátké úseky pohybu zápěstí kolem možných kopů, aby se vyvinula detekce kopů. Zůstávají v hodinkách, v iPhonu a ve tvých zálohách; k nám se dostanou, jen když je nasdílíš. Víc to bere baterii.",
                        turnOff: "Vypnout",
                        shareAll: "Sdílet nasbíraná data o kopech",
                        shareCounts: { "Tréninky a zápasy: \($0) · nahrávky kopů: \($1)" },
                        nothingToShare: "V tomhle iPhonu zatím nejsou žádná data o kopech.")
        case .de:
            KickStrings(title: "Schüsse aufnehmen", shortPass: "Kurze Pässe", longPass: "Lange Pässe", shot: "Torschüsse", noKicks: "Ohne Ball treten",
                        minutes: "3 Min.", hint: "Immer nur eine Art, etwa 4 s Pause dazwischen. Für ein Video nach dem Start dreimal klatschen.",
                        getReady: "Mach dich bereit", stop: "Beenden", howMany: "Wie viele?", save: "Sichern", discard: "Verwerfen",
                        saved: "Gesichert. Es geht von selbst auf dein iPhone.", failed: "Keine Bewegung aufgezeichnet. Versuch es noch einmal.",
                        shareNote: "Damit bietet die Uhr auch „Schüsse aufnehmen“ an: 3 Minuten einer Art. Die geteilte Datei enthält die Bewegung des Handgelenks, die Zeiten harter Schüsse, den Aufnahmezeitpunkt, Spiel oder Training, das Handgelenk, das Uhrenmodell und eine zufällige Spielernummer. Keinen Namen, kein Geburtsdatum, keinen Ort, keinen Puls, keinen Titel der Einheit.",
                        found: { "Harte Schüsse erkannt: \($0)" }, yourCount: { "Deine Zahl: \($0)" },
                        estimate: { "Harte Schüsse (Schätzung): \($0)" },
                        estimateNote: "Lange Pässe und Torschüsse zusammen. Kurze Pässe zählen nicht. Bisher mit nur einer Person getestet.",
                        settingsFooter: "Während der Testphase speichert die Apple Watch Series 8, Ultra oder neuer 2 Sekunden lange Handgelenkbewegungen um mögliche und harte Schüsse (geschätzt einige MB pro Spiel), um die Schusserkennung zu entwickeln. Beim Spielen ist nichts zu tippen. Braucht mehr Akku.",
                        noticeTitle: "Schussdaten während des Tests",
                        noticeText: "Deine Uhr speichert kurze Handgelenkbewegungen um mögliche Schüsse, um die Schusserkennung zu entwickeln. Sie bleiben auf Uhr und iPhone und in deinen eigenen Backups; zu uns kommen sie nur, wenn du sie teilst. Das braucht mehr Akku.",
                        turnOff: "Ausschalten",
                        shareAll: "Gesammelte Schussdaten teilen",
                        shareCounts: { "Einheiten: \($0) · Aufnahmen: \($1)" },
                        nothingToShare: "Auf diesem iPhone gibt es noch keine Schussdaten.")
        case .fr:
            KickStrings(title: "Enregistrer des frappes", shortPass: "Passes courtes", longPass: "Passes longues", shot: "Tirs", noKicks: "Sans frappe",
                        minutes: "3 min", hint: "Un seul type à la fois, environ 4 s entre les frappes. Pour une vidéo, tape trois fois dans tes mains après le départ.",
                        getReady: "Prépare-toi", stop: "Arrêter", howMany: "Combien de frappes ?", save: "Enregistrer", discard: "Supprimer",
                        saved: "Enregistré. L’envoi vers ton iPhone est automatique.", failed: "Aucun mouvement enregistré. Réessaie.",
                        shareNote: "La montre propose alors aussi « Enregistrer des frappes » : 3 minutes d’un seul type. Le fichier partagé contient le mouvement du poignet, les moments des frappes puissantes, la date d’enregistrement, match ou entraînement, le poignet, le modèle de montre et un numéro de joueur aléatoire. Ni nom, ni date de naissance, ni lieu, ni fréquence cardiaque, ni titre de séance.",
                        found: { "Frappes puissantes trouvées : \($0)" }, yourCount: { "Ton compte : \($0)" },
                        estimate: { "Frappes puissantes (estimation) : \($0)" },
                        estimateNote: "Passes longues et tirs ensemble. Les passes courtes ne comptent pas. Testé sur une seule personne pour l’instant.",
                        settingsFooter: "Pendant la phase de test, l’Apple Watch Series 8, Ultra ou plus récente garde 2 secondes de mouvement du poignet autour des frappes possibles et puissantes (quelques Mo par match, estimation) pour mettre au point la détection des frappes. Rien à toucher pendant le jeu. Consomme plus de batterie.",
                        noticeTitle: "Données de frappe pendant les tests",
                        noticeText: "Ta montre garde de courts mouvements du poignet autour des frappes possibles pour mettre au point la détection. Ils restent sur ta montre, ton iPhone et dans tes propres sauvegardes ; ils ne nous parviennent que si tu les partages. Cela consomme plus de batterie.",
                        turnOff: "Désactiver",
                        shareAll: "Partager les données de frappe",
                        shareCounts: { "Séances : \($0) · enregistrements : \($1)" },
                        nothingToShare: "Pas encore de données de frappe sur cet iPhone.")
        case .es:
            KickStrings(title: "Grabar golpeos", shortPass: "Pases cortos", longPass: "Pases largos", shot: "Tiros", noKicks: "Sin golpeos",
                        minutes: "3 min", hint: "Un solo tipo cada vez, unos 4 s entre golpeos. Para un vídeo, da tres palmadas tras el inicio.",
                        getReady: "Prepárate", stop: "Parar", howMany: "¿Cuántos golpeos?", save: "Guardar", discard: "Descartar",
                        saved: "Guardado. Pasa solo a tu iPhone.", failed: "No se grabó ningún movimiento. Inténtalo de nuevo.",
                        shareNote: "Con esto, el reloj también ofrece Grabar golpeos: 3 minutos de un solo tipo. El archivo compartido lleva el movimiento de la muñeca, los momentos de los golpeos fuertes, cuándo se grabó, partido o entrenamiento, la muñeca, el modelo del reloj y un número de jugador aleatorio. Sin nombre, fecha de nacimiento, lugar, frecuencia cardiaca ni título de la sesión.",
                        found: { "Golpeos fuertes detectados: \($0)" }, yourCount: { "Tu cuenta: \($0)" },
                        estimate: { "Golpeos fuertes (estimación): \($0)" },
                        estimateNote: "Pases largos y tiros juntos. Los pases cortos no cuentan. De momento solo se ha probado con una persona.",
                        settingsFooter: "Mientras se prueba la app, el Apple Watch Series 8, Ultra o posterior guarda fragmentos de 2 segundos del movimiento de la muñeca alrededor de golpeos posibles y fuertes (unos pocos MB por partido, estimación) para desarrollar la detección de golpeos. No hay que tocar nada al jugar. Gasta más batería.",
                        noticeTitle: "Datos de golpeo durante las pruebas",
                        noticeText: "Tu reloj guarda breves movimientos de muñeca alrededor de posibles golpeos para desarrollar la detección. Se quedan en tu reloj, tu iPhone y tus propias copias de seguridad; solo nos llegan si los compartes. Gasta más batería.",
                        turnOff: "Desactivar",
                        shareAll: "Compartir datos de golpeo",
                        shareCounts: { "Sesiones: \($0) · grabaciones: \($1)" },
                        nothingToShare: "Aún no hay datos de golpeo en este iPhone.")
        case .pl:
            KickStrings(title: "Nagraj kopnięcia", shortPass: "Krótkie podania", longPass: "Długie podania", shot: "Strzały", noKicks: "Bez kopania",
                        minutes: "3 min", hint: "Zawsze jeden rodzaj, około 4 s między kopnięciami. Do wideo klaśnij trzy razy po starcie.",
                        getReady: "Przygotuj się", stop: "Zakończ", howMany: "Ile kopnięć?", save: "Zapisz", discard: "Odrzuć",
                        saved: "Zapisano. Samo trafi na iPhone’a.", failed: "Nie nagrano ruchu. Spróbuj ponownie.",
                        shareNote: "Zegarek pokaże wtedy też Nagraj kopnięcia: 3 minuty jednego rodzaju. Udostępniany plik zawiera ruch nadgarstka, czasy mocnych kopnięć, czas nagrania, mecz lub trening, nadgarstek, model zegarka i losowy numer gracza. Bez imienia, daty urodzenia, miejsca, tętna i nazwy treningu.",
                        found: { "Wykryte mocne kopnięcia: \($0)" }, yourCount: { "Twoja liczba: \($0)" },
                        estimate: { "Mocne kopnięcia (szacunek): \($0)" },
                        estimateNote: "Długie podania i strzały razem. Krótkie podania się nie liczą. Na razie sprawdzone na jednej osobie.",
                        settingsFooter: "W czasie testów Apple Watch Series 8, Ultra lub nowszy zapisuje 2-sekundowe fragmenty ruchu nadgarstka wokół możliwych i mocnych kopnięć (szacunkowo kilka MB na mecz), aby rozwijać ich wykrywanie. W czasie gry nic nie trzeba klikać. Zużywa więcej baterii.",
                        noticeTitle: "Dane o kopnięciach w czasie testów",
                        noticeText: "Zegarek zapisuje krótkie fragmenty ruchu nadgarstka wokół możliwych kopnięć, aby rozwijać ich wykrywanie. Zostają na zegarku, iPhonie i w twoich kopiach zapasowych; trafią do nas tylko, gdy je udostępnisz. Zużywa to więcej baterii.",
                        turnOff: "Wyłącz",
                        shareAll: "Udostępnij zebrane dane o kopnięciach",
                        shareCounts: { "Sesje: \($0) · nagrania: \($1)" },
                        nothingToShare: "Na tym iPhonie nie ma jeszcze danych o kopnięciach.")
        }
    }
}
