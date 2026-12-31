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
    /// Instead of `settingsFooter` in the store build: no testing, no kick data folder.
    public let settingsFooterInStore: String
    public let turnOff: String
    /// The share row: its title, what there is (sessions, kick recordings) and its place while there is nothing.
    public let shareAll: String
    public let shareCounts: @Sendable (Int, Int) -> String
    public let nothingToShare: String
    /// "Send automatically": the row, what the player agrees to by choosing a folder, and its state.
    public let autoTitle: String
    public let autoText: String
    public let chooseFolder: String
    public let chooseAgain: String
    public let autoOff: String
    public let autoOffNote: String
    /// Files written, files waiting.
    public let autoCounts: @Sendable (Int, Int) -> String
    /// The folder's name and when something was last written into it.
    public let autoLast: @Sendable (String, String) -> String
    public let autoFailed: String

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
                        noticeText: "Your watch keeps short bits of wrist motion around possible kicks to build kick detection. They are kept on your watch and iPhone and in your own backups; they leave your iPhone only if you share them or choose a folder for them. This uses more battery.",
                        settingsFooterInStore: "Your watch keeps short bits of wrist motion around possible kicks to build kick detection. They are kept on your watch and iPhone and in your own backups; they leave your iPhone only if you share them. This uses more battery.",
                        turnOff: "Turn off",
                        shareAll: "Share collected kick data",
                        shareCounts: { "Sessions: \($0) · kick recordings: \($1)" },
                        nothingToShare: "No kick data on this iPhone yet.",
                        autoTitle: "Send automatically",
                        autoText: "Pick a folder once, such as one we shared with you in iCloud Drive, and new kick data is written into it: wrist motion around kicks, date and time, match or training, which wrist, the watch model and a random player number. No name, place or heart rate. Whoever shares the folder sees it. You can turn this off at any time.",
                        chooseFolder: "Choose a folder",
                        chooseAgain: "Choose the folder again",
                        autoOff: "Turn off sending",
                        autoOffNote: "Files already in the folder stay there.",
                        autoCounts: { "Sent: \($0), waiting: \($1)" },
                        autoLast: { "Written to the folder “\($0)”: \($1)" },
                        autoFailed: "Could not write to the folder. It is tried again next time.")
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
                        noticeText: "Hodinky si ukládají krátké úseky pohybu zápěstí kolem možných kopů, aby se vyvinula detekce kopů. Zůstávají v hodinkách, v iPhonu a ve tvých zálohách; z iPhonu odejdou, jen když je nasdílíš nebo pro ně vybereš složku. Víc to bere baterii.",
                        settingsFooterInStore: "Hodinky si ukládají krátké úseky pohybu zápěstí kolem možných kopů, aby se vyvinula detekce kopů. Zůstávají v hodinkách, v iPhonu a ve tvých zálohách; z iPhonu odejdou, jen když je nasdílíš. Víc to bere baterii.",
                        turnOff: "Vypnout",
                        shareAll: "Sdílet nasbíraná data o kopech",
                        shareCounts: { "Tréninky a zápasy: \($0) · nahrávky kopů: \($1)" },
                        nothingToShare: "V tomhle iPhonu zatím nejsou žádná data o kopech.",
                        autoTitle: "Posílat automaticky",
                        autoText: "Jednou vybereš složku, třeba tu, kterou s tebou sdílíme na iCloud Drive, a nová data o kopech se do ní zapisují sama: pohyb zápěstí kolem kopů, datum a čas, zápas nebo trénink, zápěstí, model hodinek a náhodné číslo hráče. Žádné jméno, poloha ani tep. Uvidí je ten, kdo složku sdílí. Kdykoli to můžeš vypnout.",
                        chooseFolder: "Vybrat složku",
                        chooseAgain: "Vybrat složku znovu",
                        autoOff: "Vypnout posílání",
                        autoOffNote: "Soubory, které už ve složce jsou, tam zůstanou.",
                        autoCounts: { "Odesláno: \($0), čeká: \($1)" },
                        autoLast: { "Zapsáno do složky „\($0)“: \($1)" },
                        autoFailed: "Do složky se nepodařilo zapsat. Zkusí se to příště znovu.")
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
                        noticeText: "Deine Uhr speichert kurze Handgelenkbewegungen um mögliche Schüsse, um die Schusserkennung zu entwickeln. Sie bleiben auf Uhr und iPhone und in deinen eigenen Backups; das iPhone verlassen sie nur, wenn du sie teilst oder einen Ordner dafür wählst. Das braucht mehr Akku.",
                        settingsFooterInStore: "Deine Uhr speichert kurze Handgelenkbewegungen um mögliche Schüsse, um die Schusserkennung zu entwickeln. Sie bleiben auf Uhr und iPhone und in deinen eigenen Backups; das iPhone verlassen sie nur, wenn du sie teilst. Das braucht mehr Akku.",
                        turnOff: "Ausschalten",
                        shareAll: "Gesammelte Schussdaten teilen",
                        shareCounts: { "Einheiten: \($0) · Aufnahmen: \($1)" },
                        nothingToShare: "Auf diesem iPhone gibt es noch keine Schussdaten.",
                        autoTitle: "Automatisch senden",
                        autoText: "Wähle einmal einen Ordner, etwa den, den wir in iCloud Drive mit dir geteilt haben. Neue Schussdaten werden dann hineingeschrieben: Handgelenkbewegung um die Schüsse, Datum und Uhrzeit, Spiel oder Training, Handgelenk, Uhrenmodell und eine zufällige Spielernummer. Kein Name, kein Ort, kein Puls. Wer den Ordner teilt, sieht sie. Du kannst das jederzeit ausschalten.",
                        chooseFolder: "Ordner wählen",
                        chooseAgain: "Ordner erneut wählen",
                        autoOff: "Senden ausschalten",
                        autoOffNote: "Dateien, die schon im Ordner liegen, bleiben dort.",
                        autoCounts: { "Gesendet: \($0), wartet: \($1)" },
                        autoLast: { "In den Ordner „\($0)“ geschrieben: \($1)" },
                        autoFailed: "Der Ordner ließ sich nicht beschreiben. Es wird beim nächsten Mal erneut versucht.")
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
                        noticeText: "Ta montre garde de courts mouvements du poignet autour des frappes possibles pour mettre au point la détection. Ils restent sur ta montre, ton iPhone et dans tes propres sauvegardes ; ils ne quittent ton iPhone que si tu les partages ou choisis un dossier pour eux. Cela consomme plus de batterie.",
                        settingsFooterInStore: "Ta montre garde de courts mouvements du poignet autour des frappes possibles pour mettre au point la détection. Ils restent sur ta montre, ton iPhone et dans tes propres sauvegardes ; ils ne quittent ton iPhone que si tu les partages. Cela consomme plus de batterie.",
                        turnOff: "Désactiver",
                        shareAll: "Partager les données de frappe",
                        shareCounts: { "Séances : \($0) · enregistrements : \($1)" },
                        nothingToShare: "Pas encore de données de frappe sur cet iPhone.",
                        autoTitle: "Envoyer automatiquement",
                        autoText: "Choisis une fois un dossier, par exemple celui que nous avons partagé avec toi dans iCloud Drive : les nouvelles données de frappe y sont écrites. Mouvement du poignet autour des frappes, date et heure, match ou entraînement, poignet, modèle de montre et numéro de joueur aléatoire. Ni nom, ni lieu, ni fréquence cardiaque. La personne qui partage le dossier les voit. Tu peux désactiver l’envoi à tout moment.",
                        chooseFolder: "Choisir un dossier",
                        chooseAgain: "Choisir à nouveau le dossier",
                        autoOff: "Désactiver l’envoi",
                        autoOffNote: "Les fichiers déjà dans le dossier y restent.",
                        autoCounts: { "Envoyés : \($0), en attente : \($1)" },
                        autoLast: { "Écrit dans le dossier « \($0) » : \($1)" },
                        autoFailed: "Impossible d’écrire dans le dossier. Nouvel essai la prochaine fois.")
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
                        noticeText: "Tu reloj guarda breves movimientos de muñeca alrededor de posibles golpeos para desarrollar la detección. Se quedan en tu reloj, tu iPhone y tus propias copias de seguridad; solo salen de tu iPhone si los compartes o eliges una carpeta para ellos. Gasta más batería.",
                        settingsFooterInStore: "Tu reloj guarda breves movimientos de muñeca alrededor de posibles golpeos para desarrollar la detección. Se quedan en tu reloj, tu iPhone y tus propias copias de seguridad; solo salen de tu iPhone si los compartes. Gasta más batería.",
                        turnOff: "Desactivar",
                        shareAll: "Compartir datos de golpeo",
                        shareCounts: { "Sesiones: \($0) · grabaciones: \($1)" },
                        nothingToShare: "Aún no hay datos de golpeo en este iPhone.",
                        autoTitle: "Enviar automáticamente",
                        autoText: "Elige una vez una carpeta, por ejemplo la que hemos compartido contigo en iCloud Drive, y los nuevos datos de golpeo se escriben en ella: movimiento de la muñeca alrededor de los golpeos, fecha y hora, partido o entrenamiento, la muñeca, el modelo del reloj y un número de jugador aleatorio. Sin nombre, lugar ni frecuencia cardiaca. Los ve quien comparte la carpeta. Puedes desactivarlo cuando quieras.",
                        chooseFolder: "Elegir carpeta",
                        chooseAgain: "Elegir la carpeta otra vez",
                        autoOff: "Desactivar el envío",
                        autoOffNote: "Los archivos que ya están en la carpeta se quedan allí.",
                        autoCounts: { "Enviados: \($0), en espera: \($1)" },
                        autoLast: { "Escrito en la carpeta «\($0)»: \($1)" },
                        autoFailed: "No se pudo escribir en la carpeta. Se volverá a intentar la próxima vez.")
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
                        noticeText: "Zegarek zapisuje krótkie fragmenty ruchu nadgarstka wokół możliwych kopnięć, aby rozwijać ich wykrywanie. Zostają na zegarku, iPhonie i w twoich kopiach zapasowych; opuszczą iPhone’a tylko, gdy je udostępnisz lub wybierzesz dla nich folder. Zużywa to więcej baterii.",
                        settingsFooterInStore: "Zegarek zapisuje krótkie fragmenty ruchu nadgarstka wokół możliwych kopnięć, aby rozwijać ich wykrywanie. Zostają na zegarku, iPhonie i w twoich kopiach zapasowych; opuszczą iPhone’a tylko, gdy je udostępnisz. Zużywa to więcej baterii.",
                        turnOff: "Wyłącz",
                        shareAll: "Udostępnij zebrane dane o kopnięciach",
                        shareCounts: { "Sesje: \($0) · nagrania: \($1)" },
                        nothingToShare: "Na tym iPhonie nie ma jeszcze danych o kopnięciach.",
                        autoTitle: "Wysyłaj automatycznie",
                        autoText: "Raz wybierasz folder, na przykład ten, który udostępniliśmy ci w iCloud Drive, a nowe dane o kopnięciach są do niego zapisywane: ruch nadgarstka wokół kopnięć, data i godzina, mecz lub trening, nadgarstek, model zegarka i losowy numer gracza. Bez imienia, miejsca i tętna. Widzi je osoba, która udostępnia folder. Możesz to w każdej chwili wyłączyć.",
                        chooseFolder: "Wybierz folder",
                        chooseAgain: "Wybierz folder ponownie",
                        autoOff: "Wyłącz wysyłanie",
                        autoOffNote: "Pliki, które już są w folderze, zostaną tam.",
                        autoCounts: { "Wysłane: \($0), czekają: \($1)" },
                        autoLast: { "Zapisano w folderze „\($0)”: \($1)" },
                        autoFailed: "Nie udało się zapisać w folderze. Kolejna próba następnym razem.")
        }
    }
}
