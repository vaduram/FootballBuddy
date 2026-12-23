import Foundation

// The texts of the player's own runs (MyRun.swift), on the watch and the iPhone. One table for all six languages.

public struct MyRunStrings: Sendable {
    public let run: String
    public let quickGoals: String
    public let openGoal: String
    public let openHint: String
    public let time: String
    public let distance: String
    public let calories: String
    public let pacer: String
    public let pacerHint: String
    public let myRuns: String
    public let noRuns: String
    public let newRun: String
    public let editRun: String
    public let name: String
    public let start: String
    public let save: String
    public let cancel: String
    public let saveToMyRuns: String
    public let savedToMyRuns: String
    public let full: @Sendable (Int) -> String
    public let runAgain: String
    public let rename: String
    public let duplicate: String
    public let delete: String
    public let deleteQuestion: @Sendable (String) -> String
    public let deleteNote: String
    public let copyName: @Sendable (String) -> String
    public let work: String
    public let recovery: String
    public let warmUp: String
    public let coolDown: String
    public let repeats: @Sendable (Int) -> String
    public let addStep: String
    public let addBlock: String
    public let removeBlock: String
    public let duplicateStep: String
    public let removeStep: String
    public let moveUp: String
    public let moveDown: String
    public let stepType: String
    public let endsBy: String
    public let endTap: String
    public let target: String
    public let noTarget: String
    public let paceTarget: String
    public let heartTarget: String
    public let fastest: String
    public let slowest: String
    public let from: String
    public let to: String
    public let inTime: String
    public let estimate: @Sendable (String) -> String
    public let openLength: String
    public let plusOpen: @Sendable (String) -> String
    public let totalLabel: String
    public let next: String
    public let goalReached: String
    public let runDone: String
    public let keepRunning: String
    public let halfway: String
    public let kmSplit: @Sendable (Int, String) -> String
    public let ahead: @Sendable (String) -> String
    public let behind: @Sendable (String) -> String
    public let onPace: String
    public let noCalories: String
    public let kcalNote: String
    public let nowShort: String
    public let avgShort: String
    public let splits: String
    public let kilometer: @Sendable (Int) -> String
    public let lastSetting: String
    public let sentToWatch: String
    public let cardSubtitle: String
    public let intervals: String

    public static var current: MyRunStrings { strings(.current) }

    public static func strings(_ language: AppLanguage) -> MyRunStrings {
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

extension MyRunStrings {
    static let en = MyRunStrings(
        run: "Run",
        quickGoals: "Quick goals",
        openGoal: "Open goal",
        openHint: "Runs until you end it.",
        time: "Time",
        distance: "Distance",
        calories: "Calories",
        pacer: "Pace goal",
        pacerHint: "A distance in a time: the watch shows ahead or behind.",
        myRuns: "My runs",
        noRuns: "Nothing saved yet. Build a run, or save one after you run it.",
        newRun: "Build a run",
        editRun: "Edit run",
        name: "Name",
        start: "Start",
        save: "Save",
        cancel: "Cancel",
        saveToMyRuns: "Save to My runs",
        savedToMyRuns: "In My runs",
        full: { "My runs is full (\($0)). Delete one first." },
        runAgain: "Run again",
        rename: "Rename",
        duplicate: "Duplicate",
        delete: "Delete",
        deleteQuestion: { "Delete “\($0)”?" },
        deleteNote: "It goes from the iPhone and the watch. Finished runs stay.",
        copyName: { "\($0) (copy)" },
        work: "Run",
        recovery: "Recovery",
        warmUp: "Warm-up",
        coolDown: "Cool-down",
        repeats: { "Repeat \($0)×" },
        addStep: "Add step",
        addBlock: "Add block",
        removeBlock: "Remove block",
        duplicateStep: "Duplicate step",
        removeStep: "Remove step",
        moveUp: "Move up",
        moveDown: "Move down",
        stepType: "Kind",
        endsBy: "Ends by",
        endTap: "A tap",
        target: "Target",
        noTarget: "None",
        paceTarget: "Pace",
        heartTarget: "Heart rate",
        fastest: "Fastest",
        slowest: "Slowest",
        from: "From",
        to: "To",
        inTime: "In",
        estimate: { "About \($0)" },
        openLength: "No set length",
        plusOpen: { "\($0) + open" },
        totalLabel: "Total",
        next: "Next",
        goalReached: "Goal reached",
        runDone: "All steps done",
        keepRunning: "Carry on as long as you like, then End.",
        halfway: "Halfway",
        kmSplit: { "km \($0) · \($1)" },
        ahead: { "\($0) ahead" },
        behind: { "\($0) behind" },
        onPace: "On pace",
        noCalories: "No calories from Health. End the run yourself.",
        kcalNote: "Calories are the watch’s estimate; wrist devices can be off by more than 20 %.",
        nowShort: "now",
        avgShort: "avg",
        splits: "Kilometre splits",
        kilometer: { "km \($0)" },
        lastSetting: "Turn the crown",
        sentToWatch: "The run is on its way to the watch.",
        cardSubtitle: "Open goal, time, distance, your own runs",
        intervals: "Intervals"
    )

    static let cs = MyRunStrings(
        run: "Běh",
        quickGoals: "Rychlé cíle",
        openGoal: "Bez cíle",
        openHint: "Běží, dokud ho neukončíš.",
        time: "Čas",
        distance: "Vzdálenost",
        calories: "Kalorie",
        pacer: "Cílový čas",
        pacerHint: "Vzdálenost za čas: hodinky ukazují náskok nebo ztrátu.",
        myRuns: "Moje běhy",
        noRuns: "Zatím tu nic není. Sestav si běh, nebo ho ulož po doběhnutí.",
        newRun: "Sestavit běh",
        editRun: "Upravit běh",
        name: "Název",
        start: "Začít",
        save: "Uložit",
        cancel: "Zrušit",
        saveToMyRuns: "Uložit do Mých běhů",
        savedToMyRuns: "Je v Mých bězích",
        full: { "Moje běhy jsou plné (\($0)). Nejdřív nějaký smaž." },
        runAgain: "Běžet znovu",
        rename: "Přejmenovat",
        duplicate: "Duplikovat",
        delete: "Smazat",
        deleteQuestion: { "Smazat „\($0)“?" },
        deleteNote: "Zmizí z iPhonu i z hodinek. Doběhnuté běhy zůstanou.",
        copyName: { "\($0) (kopie)" },
        work: "Běh",
        recovery: "Volně",
        warmUp: "Rozklus",
        coolDown: "Vyklusání",
        repeats: { "Opakovat \($0)×" },
        addStep: "Přidat úsek",
        addBlock: "Přidat blok",
        removeBlock: "Odebrat blok",
        duplicateStep: "Zkopírovat úsek",
        removeStep: "Odebrat úsek",
        moveUp: "Posunout nahoru",
        moveDown: "Posunout dolů",
        stepType: "Druh",
        endsBy: "Končí",
        endTap: "Ťuknutím",
        target: "Cíl tempa a tepu",
        noTarget: "Žádný",
        paceTarget: "Tempo",
        heartTarget: "Tep",
        fastest: "Nejrychleji",
        slowest: "Nejpomaleji",
        from: "Od",
        to: "Do",
        inTime: "Za čas",
        estimate: { "Asi \($0)" },
        openLength: "Bez dané délky",
        plusOpen: { "\($0) + volně" },
        totalLabel: "Celkem",
        next: "Další",
        goalReached: "Cíl splněn",
        runDone: "Plán hotov",
        keepRunning: "Běž dál, jak chceš, pak ťukni na Ukončit.",
        halfway: "Polovina",
        kmSplit: { "\($0). km · \($1)" },
        ahead: { "Náskok \($0)" },
        behind: { "Ztráta \($0)" },
        onPace: "Přesně v tempu",
        noCalories: "Ze Zdraví nejdou kalorie. Ukonči běh sám.",
        kcalNote: "Kalorie jsou odhad hodinek; u zápěstí se mohou mýlit o víc než 20 %.",
        nowShort: "teď",
        avgShort: "prům.",
        splits: "Kilometrové mezičasy",
        kilometer: { "\($0). km" },
        lastSetting: "Otoč korunkou",
        sentToWatch: "Běh je na cestě do hodinek.",
        cardSubtitle: "Bez cíle, čas, vzdálenost, vlastní běhy",
        intervals: "Intervaly"
    )

    static let de = MyRunStrings(
        run: "Laufen",
        quickGoals: "Schnellziele",
        openGoal: "Freies Ziel",
        openHint: "Läuft, bis du ihn beendest.",
        time: "Zeit",
        distance: "Distanz",
        calories: "Kalorien",
        pacer: "Zielzeit",
        pacerHint: "Strecke in einer Zeit: Die Uhr zeigt Vorsprung oder Rückstand.",
        myRuns: "Meine Läufe",
        noRuns: "Noch nichts gespeichert. Stell einen Lauf zusammen oder speichere einen nach dem Laufen.",
        newRun: "Lauf zusammenstellen",
        editRun: "Lauf bearbeiten",
        name: "Name",
        start: "Start",
        save: "Sichern",
        cancel: "Abbrechen",
        saveToMyRuns: "In „Meine Läufe“ sichern",
        savedToMyRuns: "In „Meine Läufe“",
        full: { "„Meine Läufe“ ist voll (\($0)). Lösche zuerst einen." },
        runAgain: "Noch einmal laufen",
        rename: "Umbenennen",
        duplicate: "Duplizieren",
        delete: "Löschen",
        deleteQuestion: { "„\($0)“ löschen?" },
        deleteNote: "Er verschwindet von iPhone und Uhr. Absolvierte Läufe bleiben.",
        copyName: { "\($0) (Kopie)" },
        work: "Laufen",
        recovery: "Erholung",
        warmUp: "Einlaufen",
        coolDown: "Auslaufen",
        repeats: { "\($0)× wiederholen" },
        addStep: "Abschnitt hinzufügen",
        addBlock: "Block hinzufügen",
        removeBlock: "Block entfernen",
        duplicateStep: "Abschnitt kopieren",
        removeStep: "Abschnitt entfernen",
        moveUp: "Nach oben",
        moveDown: "Nach unten",
        stepType: "Art",
        endsBy: "Endet nach",
        endTap: "Tippen",
        target: "Vorgabe",
        noTarget: "Keine",
        paceTarget: "Tempo",
        heartTarget: "Puls",
        fastest: "Schnellstens",
        slowest: "Langsamstens",
        from: "Von",
        to: "Bis",
        inTime: "In",
        estimate: { "Etwa \($0)" },
        openLength: "Ohne feste Länge",
        plusOpen: { "\($0) + offen" },
        totalLabel: "Gesamt",
        next: "Weiter",
        goalReached: "Ziel erreicht",
        runDone: "Alles geschafft",
        keepRunning: "Lauf weiter, so lange du magst, dann Beenden.",
        halfway: "Halbzeit",
        kmSplit: { "km \($0) · \($1)" },
        ahead: { "\($0) vorn" },
        behind: { "\($0) zurück" },
        onPace: "Im Tempo",
        noCalories: "Keine Kalorien aus Health. Beende den Lauf selbst.",
        kcalNote: "Kalorien sind eine Schätzung der Uhr; am Handgelenk oft mehr als 20 % daneben.",
        nowShort: "jetzt",
        avgShort: "Ø",
        splits: "Kilometerzeiten",
        kilometer: { "km \($0)" },
        lastSetting: "Krone drehen",
        sentToWatch: "Der Lauf ist unterwegs zur Uhr.",
        cardSubtitle: "Frei, Zeit, Distanz, eigene Läufe",
        intervals: "Intervalle"
    )

    static let fr = MyRunStrings(
        run: "Course",
        quickGoals: "Objectifs rapides",
        openGoal: "Sans objectif",
        openHint: "Elle dure jusqu’à ce que tu l’arrêtes.",
        time: "Temps",
        distance: "Distance",
        calories: "Calories",
        pacer: "Temps visé",
        pacerHint: "Une distance en un temps : la montre montre ton avance ou ton retard.",
        myRuns: "Mes courses",
        noRuns: "Rien d’enregistré. Compose une course ou enregistres-en une après l’avoir faite.",
        newRun: "Composer une course",
        editRun: "Modifier la course",
        name: "Nom",
        start: "Démarrer",
        save: "Enregistrer",
        cancel: "Annuler",
        saveToMyRuns: "Enregistrer dans Mes courses",
        savedToMyRuns: "Dans Mes courses",
        full: { "Mes courses est plein (\($0)). Supprimes-en une d’abord." },
        runAgain: "Recourir",
        rename: "Renommer",
        duplicate: "Dupliquer",
        delete: "Supprimer",
        deleteQuestion: { "Supprimer « \($0) » ?" },
        deleteNote: "Elle disparaît de l’iPhone et de la montre. Les courses faites restent.",
        copyName: { "\($0) (copie)" },
        work: "Course",
        recovery: "Récup",
        warmUp: "Échauffement",
        coolDown: "Retour au calme",
        repeats: { "Répéter \($0)×" },
        addStep: "Ajouter une partie",
        addBlock: "Ajouter un bloc",
        removeBlock: "Retirer le bloc",
        duplicateStep: "Copier la partie",
        removeStep: "Retirer la partie",
        moveUp: "Monter",
        moveDown: "Descendre",
        stepType: "Type",
        endsBy: "Se termine par",
        endTap: "Un appui",
        target: "Cible",
        noTarget: "Aucune",
        paceTarget: "Allure",
        heartTarget: "Fréquence cardiaque",
        fastest: "Au plus vite",
        slowest: "Au plus lent",
        from: "De",
        to: "À",
        inTime: "En",
        estimate: { "Environ \($0)" },
        openLength: "Sans durée fixe",
        plusOpen: { "\($0) + libre" },
        totalLabel: "Total",
        next: "Suite",
        goalReached: "Objectif atteint",
        runDone: "Tout est fait",
        keepRunning: "Continue autant que tu veux, puis Terminer.",
        halfway: "À mi-chemin",
        kmSplit: { "km \($0) · \($1)" },
        ahead: { "\($0) d’avance" },
        behind: { "\($0) de retard" },
        onPace: "Dans les temps",
        noCalories: "Pas de calories depuis Santé. Termine la course toi-même.",
        kcalNote: "Les calories sont une estimation de la montre ; au poignet, l’écart peut dépasser 20 %.",
        nowShort: "actuel",
        avgShort: "moy.",
        splits: "Temps au kilomètre",
        kilometer: { "km \($0)" },
        lastSetting: "Tourne la couronne",
        sentToWatch: "La course part vers la montre.",
        cardSubtitle: "Libre, temps, distance, tes courses",
        intervals: "Fractionné"
    )

    static let es = MyRunStrings(
        run: "Carrera",
        quickGoals: "Objetivos rápidos",
        openGoal: "Sin objetivo",
        openHint: "Sigue hasta que la termines.",
        time: "Tiempo",
        distance: "Distancia",
        calories: "Calorías",
        pacer: "Tiempo objetivo",
        pacerHint: "Una distancia en un tiempo: el reloj muestra si vas por delante o por detrás.",
        myRuns: "Mis carreras",
        noRuns: "Aún no hay nada. Crea una carrera o guarda una después de correrla.",
        newRun: "Crear carrera",
        editRun: "Editar carrera",
        name: "Nombre",
        start: "Empezar",
        save: "Guardar",
        cancel: "Cancelar",
        saveToMyRuns: "Guardar en Mis carreras",
        savedToMyRuns: "En Mis carreras",
        full: { "Mis carreras está lleno (\($0)). Borra una antes." },
        runAgain: "Correr otra vez",
        rename: "Renombrar",
        duplicate: "Duplicar",
        delete: "Borrar",
        deleteQuestion: { "¿Borrar «\($0)»?" },
        deleteNote: "Desaparece del iPhone y del reloj. Las carreras hechas se quedan.",
        copyName: { "\($0) (copia)" },
        work: "Carrera",
        recovery: "Recuperación",
        warmUp: "Calentamiento",
        coolDown: "Vuelta a la calma",
        repeats: { "Repetir \($0)×" },
        addStep: "Añadir tramo",
        addBlock: "Añadir bloque",
        removeBlock: "Quitar bloque",
        duplicateStep: "Copiar tramo",
        removeStep: "Quitar tramo",
        moveUp: "Subir",
        moveDown: "Bajar",
        stepType: "Tipo",
        endsBy: "Termina por",
        endTap: "Un toque",
        target: "Objetivo",
        noTarget: "Ninguno",
        paceTarget: "Ritmo",
        heartTarget: "Pulso",
        fastest: "Más rápido",
        slowest: "Más lento",
        from: "Desde",
        to: "Hasta",
        inTime: "En",
        estimate: { "Unos \($0)" },
        openLength: "Sin duración fija",
        plusOpen: { "\($0) + libre" },
        totalLabel: "Total",
        next: "Siguiente",
        goalReached: "Objetivo cumplido",
        runDone: "Todo hecho",
        keepRunning: "Sigue lo que quieras y pulsa Terminar.",
        halfway: "A mitad",
        kmSplit: { "km \($0) · \($1)" },
        ahead: { "\($0) por delante" },
        behind: { "\($0) por detrás" },
        onPace: "En ritmo",
        noCalories: "No llegan calorías de Salud. Termina la carrera tú.",
        kcalNote: "Las calorías son una estimación del reloj; en la muñeca pueden fallar más del 20 %.",
        nowShort: "ahora",
        avgShort: "media",
        splits: "Parciales por km",
        kilometer: { "km \($0)" },
        lastSetting: "Gira la corona",
        sentToWatch: "La carrera va camino del reloj.",
        cardSubtitle: "Libre, tiempo, distancia, tus carreras",
        intervals: "Intervalos"
    )

    static let pl = MyRunStrings(
        run: "Bieg",
        quickGoals: "Szybkie cele",
        openGoal: "Bez celu",
        openHint: "Trwa, aż go zakończysz.",
        time: "Czas",
        distance: "Dystans",
        calories: "Kalorie",
        pacer: "Czas na dystans",
        pacerHint: "Dystans w czasie: zegarek pokazuje przewagę lub stratę.",
        myRuns: "Moje biegi",
        noRuns: "Na razie pusto. Ułóż bieg albo zapisz go po treningu.",
        newRun: "Ułóż bieg",
        editRun: "Edytuj bieg",
        name: "Nazwa",
        start: "Start",
        save: "Zapisz",
        cancel: "Anuluj",
        saveToMyRuns: "Zapisz w Moich biegach",
        savedToMyRuns: "Jest w Moich biegach",
        full: { "Moje biegi są pełne (\($0)). Najpierw któryś usuń." },
        runAgain: "Pobiegnij znowu",
        rename: "Zmień nazwę",
        duplicate: "Powiel",
        delete: "Usuń",
        deleteQuestion: { "Usunąć „\($0)”?" },
        deleteNote: "Zniknie z iPhone’a i zegarka. Ukończone biegi zostają.",
        copyName: { "\($0) (kopia)" },
        work: "Bieg",
        recovery: "Przerwa",
        warmUp: "Rozgrzewka",
        coolDown: "Schłodzenie",
        repeats: { "Powtórz \($0)×" },
        addStep: "Dodaj odcinek",
        addBlock: "Dodaj blok",
        removeBlock: "Usuń blok",
        duplicateStep: "Kopiuj odcinek",
        removeStep: "Usuń odcinek",
        moveUp: "W górę",
        moveDown: "W dół",
        stepType: "Rodzaj",
        endsBy: "Kończy się",
        endTap: "Dotknięciem",
        target: "Cel",
        noTarget: "Brak",
        paceTarget: "Tempo",
        heartTarget: "Tętno",
        fastest: "Najszybciej",
        slowest: "Najwolniej",
        from: "Od",
        to: "Do",
        inTime: "W czasie",
        estimate: { "Około \($0)" },
        openLength: "Bez ustalonej długości",
        plusOpen: { "\($0) + dowolnie" },
        totalLabel: "Razem",
        next: "Dalej",
        goalReached: "Cel osiągnięty",
        runDone: "Wszystko zrobione",
        keepRunning: "Biegnij dalej, ile chcesz, potem Zakończ.",
        halfway: "Połowa",
        kmSplit: { "\($0). km · \($1)" },
        ahead: { "\($0) przewagi" },
        behind: { "\($0) straty" },
        onPace: "W tempie",
        noCalories: "Brak kalorii ze Zdrowia. Zakończ bieg samodzielnie.",
        kcalNote: "Kalorie to szacunek zegarka; na nadgarstku błąd może przekraczać 20 %.",
        nowShort: "teraz",
        avgShort: "śr.",
        splits: "Międzyczasy",
        kilometer: { "\($0). km" },
        lastSetting: "Obróć koronkę",
        sentToWatch: "Bieg leci na zegarek.",
        cardSubtitle: "Bez celu, czas, dystans, własne biegi",
        intervals: "Interwały"
    )
}
