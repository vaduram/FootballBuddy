import Foundation

/// The texts of the reminder counts and thinning (P36), the "when and where" plan (P52), the heatmap legend and the shaded
/// band of the steady-run chart, in the six app languages. Kept apart from the shared tables. Sources (research Dec 2026):
/// the report's chapters 4.6, 5.2 and 6.2 rows 11, 18 and 20; notes 14, 22 and 31.
public struct ReminderPlanStrings: Sendable {
    // Settings: the reminders
    public let remindersTitle: String
    /// "Reminders: 12 sent, 5 acted on, in the last 4 weeks".
    public let remindersCounts: @Sendable (Int, Int) -> String
    /// What "acted on" means.
    public let remindersActed: String
    /// Where the counts live.
    public let remindersOnDevice: String
    /// The thinning rule.
    public let remindersThinning: String
    /// "Coming half as often now: Warm-up, Bedtime."
    public let remindersThinnedNow: @Sendable (String) -> String
    public let kindCheckIn: String
    public let kindWarmUp: String
    public let kindBedtime: String
    public let kindWeeklyReview: String
    public let kindEffort: String
    public let kindPlan: String
    public let kindSupplements: String
    public let kindHomeStrength: String

    // The plan
    public let planTitle: String
    public let planIntro: String
    public let planWhat: String
    public let planWhen: String
    public let planWhere: String
    public let planFallback: String
    public let itemCopenhagen: String
    public let itemNordic: String
    public let itemElevenPlusPart2: String
    public let partMorning: String
    public let partAfternoon: String
    public let partEvening: String
    public let placeHome: String
    public let placeGym: String
    public let placePitch: String
    public let planMake: String
    public let planChange: String
    public let planRemove: String
    public let planSave: String
    /// "Copenhagen exercise · Saturday, morning · Home" from item, day, part of the day and place.
    public let planSummary: @Sendable (String, String, String, String) -> String
    /// "If not then: Sunday, evening".
    public let planFallbackLine: @Sendable (String, String) -> String
    public let planNote: String
    public let planNotificationTitle: String

    // The heatmap legend
    /// The share of the player's time on the pitch the brightest square holds, formatted: "4.2", and the number of squares in the grid.
    public let heatLegend: @Sendable (String, Int) -> String

    // The steady-run chart
    /// Low, high, the runs behind them.
    public let usualBand: @Sendable (Int, Int) -> String

    public func kindName(_ kind: ReminderKind) -> String {
        switch kind {
        case .checkIn: kindCheckIn
        case .warmUp: kindWarmUp
        case .bedtime: kindBedtime
        case .weeklyReview: kindWeeklyReview
        case .effort: kindEffort
        case .plan: kindPlan
        case .supplements: kindSupplements
        case .homeStrength: kindHomeStrength
        }
    }

    public func itemName(_ item: WhenWherePlan.Item) -> String {
        switch item {
        case .copenhagen: itemCopenhagen
        case .nordic: itemNordic
        case .elevenPlusPart2: itemElevenPlusPart2
        }
    }

    public func partName(_ part: WhenWherePlan.Part) -> String {
        switch part {
        case .morning: partMorning
        case .afternoon: partAfternoon
        case .evening: partEvening
        }
    }

    public func placeName(_ place: WhenWherePlan.Place) -> String {
        switch place {
        case .home: placeHome
        case .gym: placeGym
        case .pitch: placePitch
        }
    }

    public static var current: ReminderPlanStrings { strings(.current) }

    public static func strings(_ language: AppLanguage) -> ReminderPlanStrings {
        switch language {
        case .en: .en
        case .cs: .cs
        case .de: .de
        case .fr: .fr
        case .es: .es
        case .pl: .pl
        }
    }

    static let en = ReminderPlanStrings(
        remindersTitle: "Reminders",
        remindersCounts: { "Reminders: \($0) sent, \($1) acted on, in the last 4 weeks" },
        remindersActed: "Acted on means you opened the reminder or did what it asks: filled in that day's check-in, did the warm-up, rated the session or opened the weekly review.",
        remindersOnDevice: "Counted on this iPhone only. Nothing is sent anywhere, and the counts are not in your backups or exports.",
        remindersThinning: "A check-in, warm-up, effort or weekly review reminder you leave alone three times in a row comes half as often until you act on one. Bedtime, plan and supplement reminders are never thinned: the app cannot see whether you followed them. No reminder ever comes more often.",
        remindersThinnedNow: { "Coming half as often now: \($0)." },
        kindCheckIn: "Morning check-in",
        kindWarmUp: "FIFA 11+ on training days",
        kindBedtime: "Bedtime",
        kindWeeklyReview: "Weekly review",
        kindEffort: "Effort rating",
        kindPlan: "Your plan",
        kindSupplements: "Supplements",
        kindHomeStrength: "Home strength",
        planTitle: "A plan for one thing",
        planIntro: "Pick one extra you tend to forget and decide when and where you will do it. In studies of exercise, a plan like this helps only a little. The app promises nothing.",
        planWhat: "What",
        planWhen: "When",
        planWhere: "Where",
        planFallback: "If not then",
        itemCopenhagen: "Copenhagen exercise",
        itemNordic: "Nordic hamstring curl",
        itemElevenPlusPart2: "FIFA 11+ part 2",
        partMorning: "morning",
        partAfternoon: "afternoon",
        partEvening: "evening",
        placeHome: "Home",
        placeGym: "Gym",
        placePitch: "Pitch",
        planMake: "Make a plan",
        planChange: "Change the plan",
        planRemove: "Remove the plan",
        planSave: "Save the plan",
        planSummary: { "\($0) · \($1), \($2) · \($3)" },
        planFallbackLine: { "If not then: \($0), \($1)" },
        planNote: "One quiet reminder a week, on the day you chose, and no more. On a match day or the day before, it moves to the fallback. The app's rules for the day still apply when you open the exercise.",
        planNotificationTitle: "Your plan for this week",
        heatLegend: { "Brighter means more time. The brightest of the \($1) squares of the grid holds \($0) % of your time on the pitch." },
        usualBand: { "Shaded: your usual range, \($0)–\($1) bpm, from your runs in 12 weeks." }
    )

    static let cs = ReminderPlanStrings(
        remindersTitle: "Připomínky",
        remindersCounts: { "Připomínky: \($0) odesláno, \($1) využito, za poslední 4 týdny" },
        remindersActed: "Využito znamená otevřenou připomínku, nebo splněné to, o co žádala: dotazník vyplněný ten den, hotová rozcvička, ohodnocená jednotka nebo otevřené shrnutí týdne.",
        remindersOnDevice: "Počítá se jen v tomto iPhonu. Nic se nikam neposílá a čísla nejsou v zálohách ani exportech.",
        remindersThinning: "Připomínka dotazníku, rozcvičky, hodnocení nebo shrnutí týdne, kterou třikrát za sebou necháš být, chodí o polovinu méně často, dokud na jednu nezareaguješ. Připomínky času do postele, plánu a doplňků se neředí: aplikace nevidí, jestli se jimi řídíš. Žádná připomínka nikdy nechodí častěji.",
        remindersThinnedNow: { "Teď chodí o polovinu méně často: \($0)." },
        kindCheckIn: "Ranní dotazník",
        kindWarmUp: "FIFA 11+ v tréninkové dny",
        kindBedtime: "Čas do postele",
        kindWeeklyReview: "Shrnutí týdne",
        kindEffort: "Hodnocení náročnosti",
        kindPlan: "Tvůj plán",
        kindSupplements: "Doplňky stravy",
        kindHomeStrength: "Síla doma",
        planTitle: "Plán pro jednu věc",
        planIntro: "Vyber jednu věc navíc, na kterou často zapomínáš, a rozhodni, kdy a kde ji uděláš. Ve studiích pohybu takový plán pomáhá jen málo. Aplikace nic neslibuje.",
        planWhat: "Co",
        planWhen: "Kdy",
        planWhere: "Kde",
        planFallback: "Když to nevyjde",
        itemCopenhagen: "Kodaňský cvik",
        itemNordic: "Nordic hamstring curl",
        itemElevenPlusPart2: "FIFA 11+ část 2",
        partMorning: "ráno",
        partAfternoon: "odpoledne",
        partEvening: "večer",
        placeHome: "Doma",
        placeGym: "Posilovna",
        placePitch: "Hřiště",
        planMake: "Vytvořit plán",
        planChange: "Změnit plán",
        planRemove: "Smazat plán",
        planSave: "Uložit plán",
        planSummary: { "\($0) · \($1), \($2) · \($3)" },
        planFallbackLine: { "Když to nevyjde: \($0), \($1)" },
        planNote: "Jedna tichá připomínka týdně, ve vybraný den, a nic navíc. V den zápasu a den před ním se přesune na náhradní termín. Pravidla aplikace pro daný den platí dál, i když cvik otevřeš.",
        planNotificationTitle: "Tvůj plán na tento týden",
        heatLegend: { "Jasnější znamená víc času. Nejjasnější z \($1) políček mřížky drží \($0) % tvého času na hřišti." },
        usualBand: { "Stínované: tvé obvyklé rozpětí, \($0)–\($1) tepů/min, z tvých běhů za 12 týdnů." }
    )

    static let de = ReminderPlanStrings(
        remindersTitle: "Erinnerungen",
        remindersCounts: { "Erinnerungen: \($0) gesendet, \($1) genutzt, in den letzten 4 Wochen" },
        remindersActed: "Genutzt heißt: Du hast die Erinnerung geöffnet oder getan, worum sie bittet: den Check-in des Tages ausgefüllt, das Aufwärmen gemacht, die Einheit bewertet oder den Wochenrückblick geöffnet.",
        remindersOnDevice: "Nur auf diesem iPhone gezählt. Nichts wird irgendwohin gesendet, und die Zahlen sind nicht in deinen Backups oder Exporten.",
        remindersThinning: "Eine Erinnerung an Check-in, Aufwärmen, Belastungsbewertung oder Wochenrückblick, die du dreimal hintereinander ignorierst, kommt nur noch halb so oft, bis du auf eine reagierst. Erinnerungen an Schlafenszeit, Plan und Nahrungsergänzung werden nie seltener: Die App sieht nicht, ob du sie befolgt hast. Keine Erinnerung kommt je öfter.",
        remindersThinnedNow: { "Kommt jetzt halb so oft: \($0)." },
        kindCheckIn: "Morgen-Check-in",
        kindWarmUp: "FIFA 11+ an Trainingstagen",
        kindBedtime: "Schlafenszeit",
        kindWeeklyReview: "Wochenrückblick",
        kindEffort: "Belastungsbewertung",
        kindPlan: "Dein Plan",
        kindSupplements: "Nahrungsergänzung",
        kindHomeStrength: "Kraft zu Hause",
        planTitle: "Ein Plan für eine Sache",
        planIntro: "Such dir ein Extra aus, das du gern vergisst, und lege fest, wann und wo du es machst. In Studien zu Bewegung hilft ein solcher Plan nur wenig. Die App verspricht nichts.",
        planWhat: "Was",
        planWhen: "Wann",
        planWhere: "Wo",
        planFallback: "Wenn nicht, dann",
        itemCopenhagen: "Copenhagen-Übung",
        itemNordic: "Nordic Hamstring Curl",
        itemElevenPlusPart2: "FIFA 11+ Teil 2",
        partMorning: "morgens",
        partAfternoon: "nachmittags",
        partEvening: "abends",
        placeHome: "Zuhause",
        placeGym: "Studio",
        placePitch: "Platz",
        planMake: "Plan erstellen",
        planChange: "Plan ändern",
        planRemove: "Plan löschen",
        planSave: "Plan speichern",
        planSummary: { "\($0) · \($1), \($2) · \($3)" },
        planFallbackLine: { "Wenn nicht, dann: \($0), \($1)" },
        planNote: "Eine leise Erinnerung pro Woche, an dem Tag, den du gewählt hast, und nicht mehr. An einem Spieltag und am Tag davor wechselt sie auf den Ersatztermin. Die Regeln der App für den Tag gelten weiter, wenn du die Übung öffnest.",
        planNotificationTitle: "Dein Plan für diese Woche",
        heatLegend: { "Heller heißt mehr Zeit. Das hellste der \($1) Felder des Rasters enthält \($0) % deiner Zeit auf dem Platz." },
        usualBand: { "Schattiert: dein üblicher Bereich, \($0)–\($1) bpm, aus deinen Läufen in 12 Wochen." }
    )

    static let fr = ReminderPlanStrings(
        remindersTitle: "Rappels",
        remindersCounts: { "Rappels : \($0) envoyés, \($1) suivis, ces 4 dernières semaines" },
        remindersActed: "Suivi veut dire que tu as ouvert le rappel ou fait ce qu'il demande : rempli le check-in du jour, fait l'échauffement, noté la séance ou ouvert le bilan de la semaine.",
        remindersOnDevice: "Compté uniquement sur cet iPhone. Rien n'est envoyé nulle part, et ces chiffres ne sont pas dans tes sauvegardes ni tes exports.",
        remindersThinning: "Un rappel de check-in, d'échauffement, de note d'effort ou de bilan de la semaine que tu ignores trois fois de suite arrive deux fois moins souvent, jusqu'à ce que tu y donnes suite. Les rappels de l'heure du coucher, du plan et des compléments ne sont jamais espacés : l'app ne voit pas si tu les as suivis. Aucun rappel n'arrive jamais plus souvent.",
        remindersThinnedNow: { "Deux fois moins souvent maintenant : \($0)." },
        kindCheckIn: "Check-in du matin",
        kindWarmUp: "FIFA 11+ les jours d'entraînement",
        kindBedtime: "Heure du coucher",
        kindWeeklyReview: "Bilan de la semaine",
        kindEffort: "Note d'effort",
        kindPlan: "Ton plan",
        kindSupplements: "Compléments",
        kindHomeStrength: "Force à la maison",
        planTitle: "Un plan pour une seule chose",
        planIntro: "Choisis un exercice en plus que tu oublies facilement et décide quand et où tu le feras. Dans les études sur l'exercice, un tel plan n'aide que peu. L'app ne promet rien.",
        planWhat: "Quoi",
        planWhen: "Quand",
        planWhere: "Où",
        planFallback: "Sinon",
        itemCopenhagen: "Exercice Copenhague",
        itemNordic: "Nordic hamstring curl",
        itemElevenPlusPart2: "FIFA 11+ partie 2",
        partMorning: "matin",
        partAfternoon: "après-midi",
        partEvening: "soir",
        placeHome: "Maison",
        placeGym: "Salle",
        placePitch: "Terrain",
        planMake: "Faire un plan",
        planChange: "Modifier le plan",
        planRemove: "Supprimer le plan",
        planSave: "Enregistrer le plan",
        planSummary: { "\($0) · \($1), \($2) · \($3)" },
        planFallbackLine: { "Sinon : \($0), \($1)" },
        planNote: "Un seul rappel discret par semaine, le jour que tu as choisi, pas plus. Un jour de match ou la veille, il passe au créneau de secours. Les règles de l'app pour ce jour s'appliquent toujours quand tu ouvres l'exercice.",
        planNotificationTitle: "Ton plan pour cette semaine",
        heatLegend: { "Plus clair veut dire plus de temps. La plus claire des \($1) cases de la grille contient \($0) % de ton temps sur le terrain." },
        usualBand: { "En grisé : ta plage habituelle, \($0)–\($1) bpm, d'après tes courses en 12 semaines." }
    )

    static let es = ReminderPlanStrings(
        remindersTitle: "Recordatorios",
        remindersCounts: { "Recordatorios: \($0) enviados, \($1) atendidos, en las últimas 4 semanas" },
        remindersActed: "Atendido significa que abriste el recordatorio o hiciste lo que pide: rellenar el check-in del día, hacer el calentamiento, valorar la sesión o abrir el resumen semanal.",
        remindersOnDevice: "Se cuenta solo en este iPhone. No se envía nada a ninguna parte y las cifras no están en tus copias ni exportaciones.",
        remindersThinning: "Un recordatorio de check-in, calentamiento, valoración del esfuerzo o resumen semanal que dejas pasar tres veces seguidas llega la mitad de veces, hasta que atiendas uno. Los de la hora de dormir, del plan y de los suplementos nunca se espacian: la app no ve si los seguiste. Ningún recordatorio llega nunca más a menudo.",
        remindersThinnedNow: { "Ahora llega la mitad de veces: \($0)." },
        kindCheckIn: "Check-in matutino",
        kindWarmUp: "FIFA 11+ los días de entrenamiento",
        kindBedtime: "Hora de dormir",
        kindWeeklyReview: "Resumen semanal",
        kindEffort: "Valoración del esfuerzo",
        kindPlan: "Tu plan",
        kindSupplements: "Suplementos",
        kindHomeStrength: "Fuerza en casa",
        planTitle: "Un plan para una sola cosa",
        planIntro: "Elige un extra que sueles olvidar y decide cuándo y dónde lo harás. En los estudios sobre ejercicio, un plan así ayuda solo un poco. La app no promete nada.",
        planWhat: "Qué",
        planWhen: "Cuándo",
        planWhere: "Dónde",
        planFallback: "Si no, entonces",
        itemCopenhagen: "Ejercicio Copenhague",
        itemNordic: "Curl nórdico de isquios",
        itemElevenPlusPart2: "FIFA 11+ parte 2",
        partMorning: "mañana",
        partAfternoon: "tarde",
        partEvening: "noche",
        placeHome: "Casa",
        placeGym: "Gimnasio",
        placePitch: "Campo",
        planMake: "Hacer un plan",
        planChange: "Cambiar el plan",
        planRemove: "Quitar el plan",
        planSave: "Guardar el plan",
        planSummary: { "\($0) · \($1), \($2) · \($3)" },
        planFallbackLine: { "Si no, entonces: \($0), \($1)" },
        planNote: "Un recordatorio discreto por semana, el día que elegiste, y nada más. En día de partido o el día antes, pasa al plan alternativo. Las reglas de la app para ese día siguen valiendo cuando abres el ejercicio.",
        planNotificationTitle: "Tu plan para esta semana",
        heatLegend: { "Más claro significa más tiempo. La más clara de las \($1) casillas de la cuadrícula tiene el \($0) % de tu tiempo en el campo." },
        usualBand: { "Sombreado: tu rango habitual, \($0)–\($1) lpm, según tus carreras en 12 semanas." }
    )

    static let pl = ReminderPlanStrings(
        remindersTitle: "Przypomnienia",
        remindersCounts: { "Przypomnienia: \($0) wysłanych, \($1) wykorzystanych, w ostatnich 4 tygodniach" },
        remindersActed: "Wykorzystane znaczy, że przypomnienie zostało otwarte albo zrobiono to, o co prosi: tego dnia wypełniono ankietę, zrobiono rozgrzewkę, oceniono jednostkę lub otwarto podsumowanie tygodnia.",
        remindersOnDevice: "Liczone tylko na tym iPhonie. Nic nie jest nigdzie wysyłane, a liczby nie trafiają do kopii zapasowych ani eksportów.",
        remindersThinning: "Przypomnienie o ankiecie, rozgrzewce, ocenie wysiłku lub podsumowaniu tygodnia, które trzy razy z rzędu zignorujesz, przychodzi dwa razy rzadziej, dopóki nie zareagujesz na jedno. Przypomnienia o porze snu, planie i suplementach nigdy nie są rzadsze: aplikacja nie widzi, czy je wykonujesz. Żadne przypomnienie nie przychodzi częściej.",
        remindersThinnedNow: { "Teraz przychodzi dwa razy rzadziej: \($0)." },
        kindCheckIn: "Poranna ankieta",
        kindWarmUp: "FIFA 11+ w dni treningowe",
        kindBedtime: "Pora snu",
        kindWeeklyReview: "Podsumowanie tygodnia",
        kindEffort: "Ocena wysiłku",
        kindPlan: "Twój plan",
        kindSupplements: "Suplementy",
        kindHomeStrength: "Siła w domu",
        planTitle: "Plan na jedną rzecz",
        planIntro: "Wybierz jeden dodatek, o którym łatwo zapominasz, i zdecyduj, kiedy i gdzie go zrobisz. W badaniach nad ruchem taki plan pomaga tylko trochę. Aplikacja niczego nie obiecuje.",
        planWhat: "Co",
        planWhen: "Kiedy",
        planWhere: "Gdzie",
        planFallback: "Jeśli nie wyjdzie",
        itemCopenhagen: "Ćwiczenie kopenhaskie",
        itemNordic: "Nordic hamstring curl",
        itemElevenPlusPart2: "FIFA 11+ część 2",
        partMorning: "rano",
        partAfternoon: "po południu",
        partEvening: "wieczorem",
        placeHome: "Dom",
        placeGym: "Siłownia",
        placePitch: "Boisko",
        planMake: "Zrób plan",
        planChange: "Zmień plan",
        planRemove: "Usuń plan",
        planSave: "Zapisz plan",
        planSummary: { "\($0) · \($1), \($2) · \($3)" },
        planFallbackLine: { "Jeśli nie wyjdzie: \($0), \($1)" },
        planNote: "Jedno ciche przypomnienie tygodniowo, w wybranym dniu, i nic więcej. W dniu meczu i dzień przed nim przesuwa się na termin zapasowy. Zasady aplikacji na dany dzień obowiązują dalej, gdy otworzysz ćwiczenie.",
        planNotificationTitle: "Twój plan na ten tydzień",
        heatLegend: { "Jaśniej znaczy więcej czasu. Najjaśniejsze z \($1) pól siatki zawiera \($0) % twojego czasu na boisku." },
        usualBand: { "Zacieniowane: twój zwykły zakres, \($0)–\($1) uderzeń/min, z twoich biegów w 12 tygodni." }
    )
}
