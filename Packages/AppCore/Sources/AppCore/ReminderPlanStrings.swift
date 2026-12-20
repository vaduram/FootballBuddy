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
    /// The share of the player's time on the pitch the brightest square holds, formatted: "4.2".
    public let heatLegend: @Sendable (String) -> String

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
        remindersActed: "Acted on means you opened the reminder, or filled in that day's check-in.",
        remindersOnDevice: "Counted on this iPhone only. Nothing is sent anywhere, and the counts are not in your backups or exports.",
        remindersThinning: "A reminder you leave alone three times in a row comes half as often, until you open one. It never comes more often.",
        remindersThinnedNow: { "Coming half as often now: \($0)." },
        kindCheckIn: "Check-in",
        kindWarmUp: "Warm-up",
        kindBedtime: "Bedtime",
        kindWeeklyReview: "Weekly review",
        kindEffort: "Effort rating",
        kindPlan: "Your plan",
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
        heatLegend: { "Brighter means more time. The brightest square holds \($0) % of your time on the pitch." },
        usualBand: { "Shaded: your usual range, \($0)–\($1) bpm, from your runs in 12 weeks." }
    )

    static let cs = ReminderPlanStrings(
        remindersTitle: "Připomínky",
        remindersCounts: { "Připomínky: \($0) odesláno, \($1) využito, za poslední 4 týdny" },
        remindersActed: "Využito znamená, že jsi připomínku otevřel, nebo jsi ten den vyplnil dotazník.",
        remindersOnDevice: "Počítá se jen v tomto iPhonu. Nic se nikam neposílá a čísla nejsou v zálohách ani exportech.",
        remindersThinning: "Připomínka, kterou třikrát za sebou necháš být, chodí poloviční rychlostí, dokud jednu neotevřeš. Nikdy nechodí častěji.",
        remindersThinnedNow: { "Teď chodí poloviční rychlostí: \($0)." },
        kindCheckIn: "Dotazník",
        kindWarmUp: "Rozcvička",
        kindBedtime: "Večerka",
        kindWeeklyReview: "Týdenní přehled",
        kindEffort: "Hodnocení náročnosti",
        kindPlan: "Tvůj plán",
        planTitle: "Plán pro jednu věc",
        planIntro: "Vyber jednu věc navíc, na kterou rád zapomínáš, a rozhodni, kdy a kde ji uděláš. Ve studiích pohybu takový plán pomáhá jen málo. Aplikace nic neslibuje.",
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
        planNote: "Jedna tichá připomínka týdně, v den, který sis vybral, a nic navíc. V den zápasu a den před ním se přesune na náhradní termín. Pravidla aplikace pro daný den platí dál, i když cvik otevřeš.",
        planNotificationTitle: "Tvůj plán na tento týden",
        heatLegend: { "Jasnější znamená víc času. Nejjasnější čtverec drží \($0) % tvého času na hřišti." },
        usualBand: { "Stínované: tvé obvyklé rozpětí, \($0)–\($1) tepů/min, z tvých běhů za 12 týdnů." }
    )

    static let de = ReminderPlanStrings(
        remindersTitle: "Erinnerungen",
        remindersCounts: { "Erinnerungen: \($0) gesendet, \($1) genutzt, in den letzten 4 Wochen" },
        remindersActed: "Genutzt heißt: Du hast die Erinnerung geöffnet oder an dem Tag den Check-in ausgefüllt.",
        remindersOnDevice: "Nur auf diesem iPhone gezählt. Nichts wird irgendwohin gesendet, und die Zahlen sind nicht in deinen Backups oder Exporten.",
        remindersThinning: "Eine Erinnerung, die du dreimal hintereinander ignorierst, kommt nur noch halb so oft, bis du eine öffnest. Sie kommt nie öfter.",
        remindersThinnedNow: { "Kommt jetzt halb so oft: \($0)." },
        kindCheckIn: "Check-in",
        kindWarmUp: "Aufwärmen",
        kindBedtime: "Schlafenszeit",
        kindWeeklyReview: "Wochenrückblick",
        kindEffort: "Belastungsbewertung",
        kindPlan: "Dein Plan",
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
        heatLegend: { "Heller heißt mehr Zeit. Das hellste Feld enthält \($0) % deiner Zeit auf dem Platz." },
        usualBand: { "Schattiert: dein üblicher Bereich, \($0)–\($1) bpm, aus deinen Läufen in 12 Wochen." }
    )

    static let fr = ReminderPlanStrings(
        remindersTitle: "Rappels",
        remindersCounts: { "Rappels : \($0) envoyés, \($1) suivis, ces 4 dernières semaines" },
        remindersActed: "Suivi veut dire que tu as ouvert le rappel, ou rempli le check-in ce jour-là.",
        remindersOnDevice: "Compté uniquement sur cet iPhone. Rien n'est envoyé nulle part, et ces chiffres ne sont pas dans tes sauvegardes ni tes exports.",
        remindersThinning: "Un rappel que tu ignores trois fois de suite arrive deux fois moins souvent, jusqu'à ce que tu en ouvres un. Il n'arrive jamais plus souvent.",
        remindersThinnedNow: { "Deux fois moins souvent maintenant : \($0)." },
        kindCheckIn: "Check-in",
        kindWarmUp: "Échauffement",
        kindBedtime: "Heure du coucher",
        kindWeeklyReview: "Bilan de la semaine",
        kindEffort: "Note d'effort",
        kindPlan: "Ton plan",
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
        heatLegend: { "Plus clair veut dire plus de temps. Le carré le plus clair contient \($0) % de ton temps sur le terrain." },
        usualBand: { "En grisé : ta plage habituelle, \($0)–\($1) bpm, d'après tes courses en 12 semaines." }
    )

    static let es = ReminderPlanStrings(
        remindersTitle: "Recordatorios",
        remindersCounts: { "Recordatorios: \($0) enviados, \($1) atendidos, en las últimas 4 semanas" },
        remindersActed: "Atendido significa que abriste el recordatorio o rellenaste el check-in ese día.",
        remindersOnDevice: "Se cuenta solo en este iPhone. No se envía nada a ninguna parte y las cifras no están en tus copias ni exportaciones.",
        remindersThinning: "Un recordatorio que dejas pasar tres veces seguidas llega la mitad de veces, hasta que abras uno. Nunca llega más a menudo.",
        remindersThinnedNow: { "Ahora llega la mitad de veces: \($0)." },
        kindCheckIn: "Check-in",
        kindWarmUp: "Calentamiento",
        kindBedtime: "Hora de dormir",
        kindWeeklyReview: "Resumen semanal",
        kindEffort: "Valoración del esfuerzo",
        kindPlan: "Tu plan",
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
        heatLegend: { "Más claro significa más tiempo. El cuadrado más claro tiene el \($0) % de tu tiempo en el campo." },
        usualBand: { "Sombreado: tu rango habitual, \($0)–\($1) lpm, según tus carreras en 12 semanas." }
    )

    static let pl = ReminderPlanStrings(
        remindersTitle: "Przypomnienia",
        remindersCounts: { "Przypomnienia: \($0) wysłanych, \($1) wykorzystanych, w ostatnich 4 tygodniach" },
        remindersActed: "Wykorzystane znaczy, że otworzyłeś przypomnienie albo tego dnia wypełniłeś ankietę.",
        remindersOnDevice: "Liczone tylko na tym iPhonie. Nic nie jest nigdzie wysyłane, a liczby nie trafiają do kopii zapasowych ani eksportów.",
        remindersThinning: "Przypomnienie, które trzy razy z rzędu zignorujesz, przychodzi dwa razy rzadziej, dopóki jednego nie otworzysz. Nigdy nie przychodzi częściej.",
        remindersThinnedNow: { "Teraz przychodzi dwa razy rzadziej: \($0)." },
        kindCheckIn: "Ankieta",
        kindWarmUp: "Rozgrzewka",
        kindBedtime: "Pora snu",
        kindWeeklyReview: "Przegląd tygodnia",
        kindEffort: "Ocena wysiłku",
        kindPlan: "Twój plan",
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
        planNote: "Jedno ciche przypomnienie tygodniowo, w dniu, który wybrałeś, i nic więcej. W dniu meczu i dzień przed nim przesuwa się na termin zapasowy. Zasady aplikacji na dany dzień obowiązują dalej, gdy otworzysz ćwiczenie.",
        planNotificationTitle: "Twój plan na ten tydzień",
        heatLegend: { "Jaśniej znaczy więcej czasu. Najjaśniejszy kwadrat zawiera \($0) % twojego czasu na boisku." },
        usualBand: { "Zacieniowane: twój zwykły zakres, \($0)–\($1) uderzeń/min, z twoich biegów w 12 tygodni." }
    )
}
