import Foundation

/// The texts of Football Buddy Plus: the shop sheet, the locked cards and the row in Me.
public struct PlusStrings: Sendable {
    public let headline: String
    public let title: @Sendable (PlusFeature) -> String
    public let line: @Sendable (PlusFeature) -> String
    public let staysFree: String
    public let year: @Sendable (String) -> String
    public let month: @Sendable (String) -> String
    public let freeMonth: String
    public let renews: String
    /// Opens Apple's sheet for an offer code.
    public let enterCode: String
    public let restore: String
    public let nothingToRestore: String
    public let manage: String
    public let terms: String
    public let privacy: String
    public let unavailable: String
    public let tryAgain: String
    public let pending: String
    public let failed: String
    public let active: String
    public let early: String
    public let partOfPlus: String
    public let see: String
    public let close: String

    /// The product's name, the same in every language.
    public static let name = "Football Buddy Plus"

    public static var current: PlusStrings { strings(.current) }

    public static func strings(_ language: AppLanguage) -> PlusStrings {
        switch language {
        case .en: .en
        case .cs: .cs
        case .de: .de
        case .fr: .fr
        case .es: .es
        case .pl: .pl
        }
    }

    static let en = PlusStrings(
        headline: "More detail and a plan for your own training",
        title: {
            switch $0 {
            case .trainingPlan: "Training plans"
            case .season: "Season and long trends"
            case .readinessDetail: "Readiness in detail"
            case .replay: "Match replay"
            case .gymProgress: "Gym progress"
            case .ownRuns: "Your own runs"
            case .testTrends: "Tests over time"
            case .longMobility: "Long mobility sets"
            case .meals: "Meals by what you burned"
            case .watchScreen: "Your watch screen"
            case .widgets: "More widgets"
            }
        },
        line: {
            switch $0 {
            case .trainingPlan: "Several weeks ahead, also for the off-season"
            case .season: "Season numbers, weekly review and trends past 4 weeks"
            case .readinessDetail: "Every sign behind the number and how it changes"
            case .replay: "Your movement and sprints on the pitch"
            case .gymProgress: "The next weight and a chart for every exercise"
            case .ownRuns: "Intervals, a target time and saved runs"
            case .testTrends: "Repeat a test and compare it with the last one"
            case .longMobility: "Full sets when you have more time"
            case .meals: "Plates and grams after a match or training"
            case .watchScreen: "Choose the numbers you see while playing"
            case .widgets: "My week and Last session on the home screen"
            }
        },
        staysFree: "Recording, today’s readiness, warnings and all your data stay free.",
        year: { "\($0) a year" }, month: { "\($0) a month" },
        freeMonth: "First month free",
        renews: "Renews by itself until you cancel it in your Apple Account at least 24 hours before the period ends.",
        enterCode: "Enter a code", restore: "Restore purchases", nothingToRestore: "No earlier purchase was found for this Apple Account.",
        manage: "Manage subscription", terms: "Terms of use", privacy: "Privacy",
        unavailable: "The App Store can’t be reached right now.", tryAgain: "Try again",
        pending: "The purchase is waiting for approval.", failed: "The purchase didn’t go through. Nothing was charged.",
        active: "You have Plus. Thank you!", early: "You were here from the start, so Plus is yours for good.",
        partOfPlus: "Part of Plus", see: "See Plus", close: "Close")

    static let cs = PlusStrings(
        headline: "Víc podrobností a plán pro tvůj vlastní trénink",
        title: {
            switch $0 {
            case .trainingPlan: "Tréninkové plány"
            case .season: "Sezóna a dlouhé trendy"
            case .readinessDetail: "Připravenost podrobně"
            case .replay: "Přehrání zápasu"
            case .gymProgress: "Pokrok v posilovně"
            case .ownRuns: "Vlastní běhy"
            case .testTrends: "Testy v čase"
            case .longMobility: "Dlouhé sestavy mobility"
            case .meals: "Jídlo podle výdeje"
            case .watchScreen: "Vlastní obrazovka hodinek"
            case .widgets: "Další widgety"
            }
        },
        line: {
            switch $0 {
            case .trainingPlan: "Několik týdnů dopředu, i na přestávku mezi sezónami"
            case .season: "Čísla sezóny, týdenní ohlédnutí a trendy nad 4 týdny"
            case .readinessDetail: "Všechno, co za číslem stojí, a jak se mění"
            case .replay: "Tvůj pohyb a sprinty na hřišti"
            case .gymProgress: "Další váha a graf u každého cviku"
            case .ownRuns: "Intervaly, cílový čas a uložené běhy"
            case .testTrends: "Zopakuj test a porovnej ho s minulým"
            case .longMobility: "Celé sestavy, když máš víc času"
            case .meals: "Talíře a gramy po zápase nebo tréninku"
            case .watchScreen: "Vyber si čísla, která při hře vidíš"
            case .widgets: "Můj týden a Poslední výkon na ploše"
            }
        },
        staysFree: "Nahrávání, dnešní připravenost, varování a všechna tvoje data zůstávají zdarma.",
        year: { "\($0) za rok" }, month: { "\($0) za měsíc" },
        freeMonth: "První měsíc zdarma",
        renews: "Obnovuje se samo, dokud ho nezrušíš v účtu Apple nejpozději 24 hodin před koncem období.",
        enterCode: "Zadat kód", restore: "Obnovit nákupy", nothingToRestore: "K tomuto účtu Apple se žádný dřívější nákup nenašel.",
        manage: "Spravovat předplatné", terms: "Podmínky použití", privacy: "Soukromí",
        unavailable: "App Store teď není dostupný.", tryAgain: "Zkusit znovu",
        pending: "Nákup čeká na schválení.", failed: "Nákup se nepovedl. Nic se nestrhlo.",
        active: "Máš Plus. Díky!", early: "Jsi tu od začátku, takže máš Plus napořád.",
        partOfPlus: "Součást Plus", see: "Zobrazit Plus", close: "Zavřít")

    static let de = PlusStrings(
        headline: "Mehr Details und ein Plan für dein eigenes Training",
        title: {
            switch $0 {
            case .trainingPlan: "Trainingspläne"
            case .season: "Saison und lange Trends"
            case .readinessDetail: "Bereitschaft im Detail"
            case .replay: "Spiel als Film"
            case .gymProgress: "Fortschritt im Gym"
            case .ownRuns: "Eigene Läufe"
            case .testTrends: "Tests im Verlauf"
            case .longMobility: "Lange Mobility-Einheiten"
            case .meals: "Essen nach Verbrauch"
            case .watchScreen: "Deine Watch-Ansicht"
            case .widgets: "Mehr Widgets"
            }
        },
        line: {
            switch $0 {
            case .trainingPlan: "Mehrere Wochen voraus, auch für die Pause"
            case .season: "Saisonzahlen, Wochenrückblick und Trends über 4 Wochen hinaus"
            case .readinessDetail: "Alles hinter der Zahl und wie es sich ändert"
            case .replay: "Deine Wege und Sprints auf dem Platz"
            case .gymProgress: "Das nächste Gewicht und eine Kurve für jede Übung"
            case .ownRuns: "Intervalle, Zielzeit und gespeicherte Läufe"
            case .testTrends: "Test wiederholen und mit dem letzten vergleichen"
            case .longMobility: "Ganze Einheiten, wenn du mehr Zeit hast"
            case .meals: "Teller und Gramm nach Spiel oder Training"
            case .watchScreen: "Wähle die Zahlen, die du beim Spielen siehst"
            case .widgets: "Meine Woche und Letzte Einheit auf dem Home-Bildschirm"
            }
        },
        staysFree: "Aufzeichnen, die Bereitschaft von heute, Warnungen und alle deine Daten bleiben kostenlos.",
        year: { "\($0) pro Jahr" }, month: { "\($0) pro Monat" },
        freeMonth: "Erster Monat gratis",
        renews: "Verlängert sich von selbst, bis du es spätestens 24 Stunden vor Ablauf in deinem Apple Account kündigst.",
        enterCode: "Code eingeben", restore: "Käufe wiederherstellen", nothingToRestore: "Für diesen Apple Account wurde kein früherer Kauf gefunden.",
        manage: "Abo verwalten", terms: "Nutzungsbedingungen", privacy: "Datenschutz",
        unavailable: "Der App Store ist gerade nicht erreichbar.", tryAgain: "Erneut versuchen",
        pending: "Der Kauf wartet auf Genehmigung.", failed: "Der Kauf hat nicht geklappt. Es wurde nichts abgebucht.",
        active: "Du hast Plus. Danke!", early: "Du bist von Anfang an dabei, deshalb gehört Plus dir für immer.",
        partOfPlus: "Teil von Plus", see: "Plus ansehen", close: "Schließen")

    static let fr = PlusStrings(
        headline: "Plus de détails et un plan pour ton propre entraînement",
        title: {
            switch $0 {
            case .trainingPlan: "Plans d’entraînement"
            case .season: "Saison et longues tendances"
            case .readinessDetail: "Forme du jour en détail"
            case .replay: "Match rejoué"
            case .gymProgress: "Progrès en salle"
            case .ownRuns: "Tes propres courses"
            case .testTrends: "Tests dans le temps"
            case .longMobility: "Séances de mobilité longues"
            case .meals: "Repas selon la dépense"
            case .watchScreen: "Ton écran de montre"
            case .widgets: "Plus de widgets"
            }
        },
        line: {
            switch $0 {
            case .trainingPlan: "Plusieurs semaines à l’avance, même à l’intersaison"
            case .season: "Chiffres de la saison, bilan de la semaine et tendances au-delà de 4 semaines"
            case .readinessDetail: "Tout ce qui explique le chiffre et son évolution"
            case .replay: "Tes déplacements et tes sprints sur le terrain"
            case .gymProgress: "La prochaine charge et une courbe par exercice"
            case .ownRuns: "Fractionné, temps visé et courses enregistrées"
            case .testTrends: "Refais un test et compare-le au dernier"
            case .longMobility: "Des séances complètes quand tu as plus de temps"
            case .meals: "Assiettes et grammes après un match ou un entraînement"
            case .watchScreen: "Choisis les chiffres que tu vois en jouant"
            case .widgets: "Ma semaine et Dernière séance sur l’écran d’accueil"
            }
        },
        staysFree: "L’enregistrement, la forme du jour, les alertes et toutes tes données restent gratuits.",
        year: { "\($0) par an" }, month: { "\($0) par mois" },
        freeMonth: "Premier mois gratuit",
        renews: "Se renouvelle tout seul jusqu’à ce que tu l’annules dans ton compte Apple, au moins 24 heures avant la fin de la période.",
        enterCode: "Saisir un code", restore: "Restaurer les achats", nothingToRestore: "Aucun achat précédent trouvé pour ce compte Apple.",
        manage: "Gérer l’abonnement", terms: "Conditions d’utilisation", privacy: "Confidentialité",
        unavailable: "L’App Store est injoignable pour le moment.", tryAgain: "Réessayer",
        pending: "L’achat attend une approbation.", failed: "L’achat n’a pas abouti. Rien n’a été débité.",
        active: "Tu as Plus. Merci !", early: "Tu es là depuis le début : Plus est à toi pour toujours.",
        partOfPlus: "Inclus dans Plus", see: "Voir Plus", close: "Fermer")

    static let es = PlusStrings(
        headline: "Más detalle y un plan para tu propio entrenamiento",
        title: {
            switch $0 {
            case .trainingPlan: "Planes de entrenamiento"
            case .season: "Temporada y tendencias largas"
            case .readinessDetail: "Tu preparación en detalle"
            case .replay: "Repetición del partido"
            case .gymProgress: "Progreso en el gimnasio"
            case .ownRuns: "Tus propias carreras"
            case .testTrends: "Pruebas en el tiempo"
            case .longMobility: "Sesiones largas de movilidad"
            case .meals: "Comida según tu gasto"
            case .watchScreen: "Tu pantalla del reloj"
            case .widgets: "Más widgets"
            }
        },
        line: {
            switch $0 {
            case .trainingPlan: "Varias semanas por delante, también en el parón"
            case .season: "Cifras de la temporada, resumen semanal y tendencias de más de 4 semanas"
            case .readinessDetail: "Todo lo que hay detrás del número y cómo cambia"
            case .replay: "Tu movimiento y tus esprints en el campo"
            case .gymProgress: "El próximo peso y una gráfica por ejercicio"
            case .ownRuns: "Intervalos, tiempo objetivo y carreras guardadas"
            case .testTrends: "Repite una prueba y compárala con la última"
            case .longMobility: "Sesiones completas cuando tienes más tiempo"
            case .meals: "Platos y gramos tras un partido o entrenamiento"
            case .watchScreen: "Elige los números que ves mientras juegas"
            case .widgets: "Mi semana y Última sesión en la pantalla de inicio"
            }
        },
        staysFree: "Grabar, tu preparación de hoy, los avisos y todos tus datos siguen siendo gratis.",
        year: { "\($0) al año" }, month: { "\($0) al mes" },
        freeMonth: "Primer mes gratis",
        renews: "Se renueva solo hasta que lo canceles en tu cuenta de Apple, al menos 24 horas antes de que acabe el periodo.",
        enterCode: "Introducir un código", restore: "Restaurar compras", nothingToRestore: "No hay compras anteriores en esta cuenta de Apple.",
        manage: "Gestionar suscripción", terms: "Condiciones de uso", privacy: "Privacidad",
        unavailable: "Ahora no se puede conectar con el App Store.", tryAgain: "Reintentar",
        pending: "La compra espera aprobación.", failed: "La compra no se completó. No se ha cobrado nada.",
        active: "Tienes Plus. ¡Gracias!", early: "Estás aquí desde el principio, así que Plus es tuyo para siempre.",
        partOfPlus: "Parte de Plus", see: "Ver Plus", close: "Cerrar")

    static let pl = PlusStrings(
        headline: "Więcej szczegółów i plan na twój własny trening",
        title: {
            switch $0 {
            case .trainingPlan: "Plany treningowe"
            case .season: "Sezon i długie trendy"
            case .readinessDetail: "Gotowość w szczegółach"
            case .replay: "Odtworzenie meczu"
            case .gymProgress: "Postępy na siłowni"
            case .ownRuns: "Własne biegi"
            case .testTrends: "Testy w czasie"
            case .longMobility: "Długie zestawy mobilności"
            case .meals: "Jedzenie według wydatku"
            case .watchScreen: "Własny ekran zegarka"
            case .widgets: "Więcej widżetów"
            }
        },
        line: {
            switch $0 {
            case .trainingPlan: "Kilka tygodni naprzód, także na przerwę między rundami"
            case .season: "Liczby sezonu, przegląd tygodnia i trendy ponad 4 tygodnie"
            case .readinessDetail: "Wszystko, co stoi za liczbą, i jak się zmienia"
            case .replay: "Twój ruch i sprinty na boisku"
            case .gymProgress: "Następny ciężar i wykres każdego ćwiczenia"
            case .ownRuns: "Interwały, czas docelowy i zapisane biegi"
            case .testTrends: "Powtórz test i porównaj go z ostatnim"
            case .longMobility: "Pełne zestawy, gdy masz więcej czasu"
            case .meals: "Talerze i gramy po meczu lub treningu"
            case .watchScreen: "Wybierz liczby, które widzisz podczas gry"
            case .widgets: "Mój tydzień i Ostatnia sesja na ekranie początkowym"
            }
        },
        staysFree: "Nagrywanie, dzisiejsza gotowość, ostrzeżenia i wszystkie twoje dane pozostają bezpłatne.",
        year: { "\($0) za rok" }, month: { "\($0) za miesiąc" },
        freeMonth: "Pierwszy miesiąc za darmo",
        renews: "Odnawia się samo, dopóki nie anulujesz go na koncie Apple co najmniej 24 godziny przed końcem okresu.",
        enterCode: "Wpisz kod", restore: "Przywróć zakupy", nothingToRestore: "Na tym koncie Apple nie znaleziono wcześniejszego zakupu.",
        manage: "Zarządzaj subskrypcją", terms: "Warunki użytkowania", privacy: "Prywatność",
        unavailable: "App Store jest teraz niedostępny.", tryAgain: "Spróbuj ponownie",
        pending: "Zakup czeka na zatwierdzenie.", failed: "Zakup się nie udał. Nic nie pobrano.",
        active: "Masz Plus. Dzięki!", early: "Jesteś tu od początku, więc Plus jest twój na zawsze.",
        partOfPlus: "Część Plus", see: "Zobacz Plus", close: "Zamknij")
}
