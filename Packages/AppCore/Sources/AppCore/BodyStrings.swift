import Foundation

extension L10n {
    /// Text for the opt-in body measurements in the current language.
    public static var body: BodyStrings { body(.current) }

    public static func body(_ language: AppLanguage) -> BodyStrings {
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

/// Every text of the body measurements. Neutral on purpose (docs/research/BODY_COMPOSITION.md):
/// no targets, no "ideal" or "healthy" values, no BMI, nothing called good or bad; the wording tests
/// check every language. Adding a field forces every language to fill it in.
public struct BodyStrings: Sendable {
    public let title: String
    public let intro: String
    public let massTitle: String
    public let fatTitle: String
    public let leanTitle: String
    /// A number already formatted for the language.
    public let kg: @Sendable (String) -> String
    public let percent: @Sendable (String) -> String
    /// Lowest and highest litres.
    public let litres: @Sendable (String, String) -> String
    /// The value with its unit.
    public let weekAverage: @Sendable (String) -> String
    /// The value with its unit, the day.
    public let latest: @Sendable (String, String) -> String
    /// The change with its unit, the weeks.
    public let up: @Sendable (String, Int) -> String
    public let down: @Sendable (String, Int) -> String
    /// The band with its unit, the weeks.
    public let aboutTheSame: @Sendable (String, Int) -> String
    public let needsMore: @Sendable (Int) -> String
    public let legendReadings: String
    public let legendAverage: String
    /// Under the body fat and lean mass charts.
    public let estimateNote: String
    public let accuracyTitle: String
    public let accuracyNote: String
    public let tipsTitle: String
    public let tips: [String]
    public let noReadings: String
    public let massOnly: String
    public let fluidTitle: String
    public let fluidHowTo: String
    /// Kilograms with unit, percent with unit.
    public let fluidLoss: @Sendable (String, String) -> String
    public let fluidNoLoss: String
    /// The litres range with its unit.
    public let fluidDrink: @Sendable (String) -> String
    public let fluidAboveTwoPercent: String
    public let fluidSource: String
    public let morningTitle: String
    /// The percent with its unit.
    public let morningDrop: @Sendable (String) -> String
    public let morningInfoOnly: String
    public let settingsToggle: String
    public let settingsFooter: String
    public let backupToggle: String
    public let backupFooter: String
    public let sourceTitle: String
    public let sourceAutomatic: String
    public let sourceFooter: String
    public let turnOff: String
    public let trendsNoReadings: String
}

extension BodyStrings {
    public func title(_ metric: BodyMetric) -> String {
        switch metric {
        case .mass: massTitle
        case .fatPercentage: fatTitle
        case .leanMass: leanTitle
        }
    }

    /// "78.4 kg", "17,2 %".
    public func value(_ metric: BodyMetric, _ value: Double, language: AppLanguage = .current) -> String {
        let number = Format.number(value, digits: 1, language: language)
        return metric == .fatPercentage ? percent(number) : kg(number)
    }

    /// The trend line under a card's value, or what is missing for one.
    public func change(_ trend: BodyTrend, language: AppLanguage = .current) -> String {
        guard let change = trend.change, let direction = trend.direction else { return needsMore(trend.weeks) }
        switch direction {
        case .up: return up(value(trend.metric, abs(change), language: language), trend.weeks)
        case .down: return down(value(trend.metric, abs(change), language: language), trend.weeks)
        case .aboutTheSame:
            return aboutTheSame(value(trend.metric, BodyTrends.steadyBand(trend.metric), language: language), trend.weeks)
        }
    }

    /// What happened in one session and what to drink, one line each.
    public func fluidLines(_ loss: SweatLoss, language: AppLanguage = .current) -> [String] {
        guard loss.isLoss, let litresRange = loss.fluidLitres else { return [fluidNoLoss] }
        var lines = [
            fluidLoss(kg(Format.number(loss.lossKg, digits: 1, language: language)),
                      percent(Format.number(loss.percentOfBodyMass, digits: 1, language: language))),
            fluidDrink(litres(Format.number(litresRange.lowerBound, digits: 1, language: language),
                              Format.number(litresRange.upperBound, digits: 1, language: language))),
        ]
        if loss.isAboveTwoPercent { lines.append(fluidAboveTwoPercent) }
        return lines
    }

    public func morning(_ note: MorningWeightNote, language: AppLanguage = .current) -> String {
        morningDrop(percent(Format.number(note.dropPercent, digits: 1, language: language)))
    }
}

private func weeksEN(_ n: Int) -> String { "\(n) \(simplePlural(n, "week", "weeks"))" }
private func weeksCS(_ n: Int) -> String { "\(n) \(czechPlural(n, one: "týden", few: "týdny", many: "týdnů"))" }
private func weeksDE(_ n: Int) -> String { "\(n) \(simplePlural(n, "Woche", "Wochen"))" }
private func weeksFR(_ n: Int) -> String { "\(n) \(n > 1 ? "semaines" : "semaine")" }
private func weeksES(_ n: Int) -> String { "\(n) \(simplePlural(n, "semana", "semanas"))" }
/// Genitive after "w ciągu" / "z": 1 tygodnia, 2 tygodni, 5 tygodni.
private func weeksPL(_ n: Int) -> String { "\(n) \(n == 1 ? "tygodnia" : "tygodni")" }

extension BodyStrings {
    static let en = BodyStrings(
        title: "Body",
        intro: "Readings your scale saves to Apple Health, as trends over weeks. Only you see them: they are never shared with the community.",
        massTitle: "Body mass",
        fatTitle: "Body fat",
        leanTitle: "Lean mass",
        kg: { "\($0) kg" },
        percent: { "\($0)%" },
        litres: { "\($0)–\($1) L" },
        weekAverage: { "7-day average \($0)" },
        latest: { "Last reading \($0) · \($1)" },
        up: { "Up \($0) over \(weeksEN($1))" },
        down: { "Down \($0) over \(weeksEN($1))" },
        aboutTheSame: { "About the same over \(weeksEN($1)) (within \($0))" },
        needsMore: { "Not enough readings for a trend over \(weeksEN($0)) yet: weigh in at least once a week." },
        legendReadings: "Single readings",
        legendAverage: "7-day average",
        estimateNote: "An estimate: read the trend over weeks, not single readings.",
        accuracyTitle: "How exact is this?",
        accuracyNote: "The scale measures body mass to about 0.1 kg, but body mass itself swings by 1–2 kg within a day with water and food. Body fat and lean mass are estimates from a weak current through your feet: one reading can be several percentage points off and moves with how much water you carry. Look at the trend over weeks, not single readings.",
        tipsTitle: "How to weigh",
        tips: [
            "Weigh in the morning, after the toilet and before eating or drinking.",
            "Same scale, barefoot, on a hard floor; not right after training, a sauna or a big meal.",
            "Once a week is enough for a trend; the 7-day average evens out single days.",
        ],
        noReadings: "No body measurements in Apple Health yet. A smart scale saves them there once you allow Apple Health in the scale's app; you can also enter body mass in the Health app.",
        massOnly: "Your scale saves only body mass to Apple Health, so there is no body fat or lean mass here.",
        fluidTitle: "Fluid after sessions",
        fluidHowTo: "Weigh on the same scale up to 2 hours before and after a session, in the same dry clothes and before drinking afterwards, to see how much fluid you lost.",
        fluidLoss: { "\($0) lighter after the session (\($1) of body mass)" },
        fluidNoLoss: "No difference between the two weigh-ins.",
        fluidDrink: { "Drink about \($0) over the next few hours, with a meal or a salty snack." },
        fluidAboveTwoPercent: "That is more than 2% of body mass, where performance can start to drop: next time drink a little during breaks.",
        fluidSource: "Rule of thumb from sports nutrition guidelines (ACSM): replace about 1.25–1.5 L for every kilogram lost. Drinks during the session are not counted, so the sweat itself was a little more.",
        morningTitle: "Morning body mass",
        morningDrop: { "This morning you weigh \($0) less than your usual morning reading. Often that is just less water in the body: drink through the morning and watch your thirst and the colour of your urine." },
        morningInfoOnly: "For information only: one reading says little, and it does not change your readiness.",
        settingsToggle: "Body measurements",
        settingsFooter: "Reads body mass, body fat and lean mass that a smart scale saves to Apple Health, for trends and fluid lost in sessions. Off by default and never shared with the community. Delete all data turns it off; Apple Health keeps its measurements.",
        backupToggle: "Include in backups",
        backupFooter: "Measurements go into your backup files only when this is on. Football Buddy keeps no copy of its own, except measurements restored from a backup, which Delete all data removes.",
        sourceTitle: "Scale",
        sourceAutomatic: "Automatic",
        sourceFooter: "Automatic uses the scale that measured on the most days. Two scales are never mixed within a day or within a before-and-after pair.",
        turnOff: "Turn off body measurements",
        trendsNoReadings: "No readings yet"
    )

    static let cs = BodyStrings(
        title: "Tělo",
        intro: "Údaje, které tvoje váha ukládá do aplikace Zdraví, jako trendy za týdny. Vidíš je jen ty: s komunitou se nikdy nesdílejí.",
        massTitle: "Hmotnost",
        fatTitle: "Tělesný tuk",
        leanTitle: "Beztuková hmota",
        kg: { "\($0) kg" },
        percent: { "\($0) %" },
        litres: { "\($0)–\($1) l" },
        weekAverage: { "Průměr za 7 dní \($0)" },
        latest: { "Poslední měření \($0) · \($1)" },
        up: { "O \($0) víc za \(weeksCS($1))" },
        down: { "O \($0) méně za \(weeksCS($1))" },
        aboutTheSame: { "Za \(weeksCS($1)) zhruba stejně (rozdíl pod \($0))" },
        needsMore: { "Na trend za \(weeksCS($0)) zatím chybí měření: važ se aspoň jednou týdně." },
        legendReadings: "Jednotlivá měření",
        legendAverage: "Průměr za 7 dní",
        estimateNote: "Jde o odhad: sleduj trend za týdny, ne jednotlivá měření.",
        accuracyTitle: "Jak je to přesné?",
        accuracyNote: "Váha měří hmotnost zhruba na 0,1 kg, jenže hmotnost sama během dne kolísá o 1–2 kg podle vody a jídla. Tělesný tuk a beztukovou hmotu váha jen odhaduje ze slabého proudu přes chodidla: jedno měření se může o několik procentních bodů mýlit a mění se s tím, kolik máš v těle vody. Sleduj trend za týdny, ne jednotlivá měření.",
        tipsTitle: "Jak se vážit",
        tips: [
            "Važ se ráno po záchodě, před jídlem a pitím.",
            "Stejná váha, naboso, na tvrdé podlaze; ne hned po tréninku, sauně nebo velkém jídle.",
            "Na trend stačí jednou týdně; průměr za 7 dní vyrovná jednotlivé dny.",
        ],
        noReadings: "V aplikaci Zdraví zatím nejsou žádná tělesná měření. Chytrá váha je tam uloží, když v její aplikaci povolíš Apple Zdraví; hmotnost můžeš zadat i ručně v aplikaci Zdraví.",
        massOnly: "Tvoje váha ukládá do aplikace Zdraví jen hmotnost, tělesný tuk ani beztuková hmota tu proto nejsou.",
        fluidTitle: "Tekutiny po tréninku",
        fluidHowTo: "Zvaž se na stejné váze do 2 hodin před tréninkem i po něm, ve stejném suchém oblečení a ještě před pitím, a uvidíš, kolik tekutin ti ubylo.",
        fluidLoss: { "Po tréninku o \($0) méně (\($1) hmotnosti)" },
        fluidNoLoss: "Mezi oběma váženími žádný rozdíl.",
        fluidDrink: { "Během několika příštích hodin vypij zhruba \($0), k jídlu nebo se slanou svačinou." },
        fluidAboveTwoPercent: "To je přes 2 % hmotnosti, kdy už může klesat výkon: příště se o přestávkách trochu napij.",
        fluidSource: "Pravidlo ze sportovní výživy (ACSM): za každý kilogram úbytku doplnit zhruba 1,25–1,5 l. Pití během tréninku se nepočítá, potu tedy bylo ještě o něco víc.",
        morningTitle: "Ranní hmotnost",
        morningDrop: { "Dnes ráno vážíš o \($0) méně než obvykle ráno. Často je to jen méně vody v těle: přes dopoledne průběžně pij a sleduj žízeň a barvu moči." },
        morningInfoOnly: "Jen pro informaci: jedno měření řekne málo a připravenost to nemění.",
        settingsToggle: "Tělesná měření",
        settingsFooter: "Čte hmotnost, tělesný tuk a beztukovou hmotu, které chytrá váha ukládá do aplikace Zdraví, pro trendy a úbytek tekutin při tréninku. Ve výchozím stavu vypnuto a s komunitou se nikdy nesdílí. Smazat všechna data volbu vypne; aplikace Zdraví si svá měření ponechá.",
        backupToggle: "Zahrnout do záloh",
        backupFooter: "Měření se do záložních souborů dostanou jen se zapnutou volbou. Football Buddy si vlastní kopii nedělá, kromě měření obnovených ze zálohy, která odstraní Smazat všechna data.",
        sourceTitle: "Váha",
        sourceAutomatic: "Automaticky",
        sourceFooter: "Automaticky se použije váha, která měřila nejvíc dní. Dvě váhy se nikdy nemíchají v jednom dni ani v jedné dvojici před a po.",
        turnOff: "Vypnout tělesná měření",
        trendsNoReadings: "Zatím žádná měření"
    )

    static let de = BodyStrings(
        title: "Körper",
        intro: "Werte, die deine Waage in Health speichert, als Trend über Wochen. Nur du siehst sie: Sie werden nie mit der Community geteilt.",
        massTitle: "Körpergewicht",
        fatTitle: "Körperfett",
        leanTitle: "Fettfreie Masse",
        kg: { "\($0) kg" },
        percent: { "\($0) %" },
        litres: { "\($0)–\($1) l" },
        weekAverage: { "7-Tage-Schnitt \($0)" },
        latest: { "Letzte Messung \($0) · \($1)" },
        up: { "\($0) mehr in \(weeksDE($1))" },
        down: { "\($0) weniger in \(weeksDE($1))" },
        aboutTheSame: { "In \(weeksDE($1)) etwa gleich (unter \($0))" },
        needsMore: { "Für einen Trend über \(weeksDE($0)) fehlen noch Messungen: Wiege dich mindestens einmal pro Woche." },
        legendReadings: "Einzelmessungen",
        legendAverage: "7-Tage-Schnitt",
        estimateNote: "Eine Schätzung: Achte auf den Trend über Wochen, nicht auf einzelne Messungen.",
        accuracyTitle: "Wie genau ist das?",
        accuracyNote: "Die Waage misst das Gewicht auf etwa 0,1 kg genau, doch das Gewicht selbst schwankt im Lauf eines Tages um 1–2 kg mit Wasser und Essen. Körperfett und fettfreie Masse schätzt die Waage über einen schwachen Strom durch die Füße: Eine Messung kann um mehrere Prozentpunkte danebenliegen und ändert sich mit deinem Wasserhaushalt. Achte auf den Trend über Wochen, nicht auf einzelne Messungen.",
        tipsTitle: "So wiegst du dich",
        tips: [
            "Morgens wiegen, nach der Toilette und vor dem Essen und Trinken.",
            "Gleiche Waage, barfuß, auf hartem Boden; nicht direkt nach Training, Sauna oder einer großen Mahlzeit.",
            "Einmal pro Woche reicht für einen Trend; der 7-Tage-Schnitt gleicht einzelne Tage aus.",
        ],
        noReadings: "Noch keine Körpermessungen in Health. Eine smarte Waage speichert sie dort, sobald du in ihrer App Apple Health erlaubst; das Gewicht kannst du auch in der Health-App eintragen.",
        massOnly: "Deine Waage speichert nur das Gewicht in Health, daher gibt es hier kein Körperfett und keine fettfreie Masse.",
        fluidTitle: "Flüssigkeit nach dem Training",
        fluidHowTo: "Wiege dich bis zu 2 Stunden vor und nach einer Einheit auf derselben Waage, in denselben trockenen Sachen und vor dem Trinken danach, dann siehst du, wie viel Flüssigkeit du verloren hast.",
        fluidLoss: { "\($0) leichter nach der Einheit (\($1) des Körpergewichts)" },
        fluidNoLoss: "Zwischen den beiden Messungen kein Unterschied.",
        fluidDrink: { "Trink in den nächsten Stunden etwa \($0), zu einer Mahlzeit oder mit einem salzigen Snack." },
        fluidAboveTwoPercent: "Das sind mehr als 2 % des Körpergewichts, ab da kann die Leistung sinken: Trink nächstes Mal in den Pausen etwas.",
        fluidSource: "Faustregel aus der Sporternährung (ACSM): pro verlorenem Kilogramm etwa 1,25–1,5 l ersetzen. Getränke während der Einheit sind nicht eingerechnet, der Schweiß war also etwas mehr.",
        morningTitle: "Morgengewicht",
        morningDrop: { "Heute Morgen wiegst du \($0) weniger als sonst morgens. Oft ist das einfach weniger Wasser im Körper: Trink über den Vormittag verteilt und achte auf Durst und Urinfarbe." },
        morningInfoOnly: "Nur zur Information: Eine Messung sagt wenig und ändert deine Bereitschaft nicht.",
        settingsToggle: "Körpermessungen",
        settingsFooter: "Liest Gewicht, Körperfett und fettfreie Masse, die eine smarte Waage in Health speichert, für Trends und den Flüssigkeitsverlust im Training. Standardmäßig aus und nie mit der Community geteilt. „Alle Daten löschen“ schaltet es aus; Health behält seine Messungen.",
        backupToggle: "In Backups aufnehmen",
        backupFooter: "Messungen kommen nur in deine Backup-Dateien, wenn das an ist. Football Buddy behält keine eigene Kopie, außer aus einem Backup wiederhergestellten Messungen, die „Alle Daten löschen“ entfernt.",
        sourceTitle: "Waage",
        sourceAutomatic: "Automatisch",
        sourceFooter: "Automatisch nimmt die Waage, die an den meisten Tagen gemessen hat. Zwei Waagen werden nie innerhalb eines Tages oder eines Vorher-nachher-Paars gemischt.",
        turnOff: "Körpermessungen ausschalten",
        trendsNoReadings: "Noch keine Messungen"
    )

    static let fr = BodyStrings(
        title: "Corps",
        intro: "Les mesures que votre balance enregistre dans Santé, en tendance sur plusieurs semaines. Vous seul les voyez : elles ne sont jamais partagées avec la communauté.",
        massTitle: "Masse corporelle",
        fatTitle: "Masse grasse",
        leanTitle: "Masse maigre",
        kg: { "\($0) kg" },
        percent: { "\($0) %" },
        litres: { "\($0)–\($1) L" },
        weekAverage: { "Moyenne sur 7 jours \($0)" },
        latest: { "Dernière mesure \($0) · \($1)" },
        up: { "En hausse de \($0) en \(weeksFR($1))" },
        down: { "En baisse de \($0) en \(weeksFR($1))" },
        aboutTheSame: { "À peu près stable en \(weeksFR($1)) (moins de \($0))" },
        needsMore: { "Pas encore assez de mesures pour une tendance sur \(weeksFR($0)) : pesez-vous au moins une fois par semaine." },
        legendReadings: "Mesures isolées",
        legendAverage: "Moyenne sur 7 jours",
        estimateNote: "Une estimation : regardez la tendance sur plusieurs semaines, pas les mesures isolées.",
        accuracyTitle: "Quelle précision ?",
        accuracyNote: "La balance mesure la masse à environ 0,1 kg près, mais la masse elle-même varie de 1 à 2 kg dans la journée avec l'eau et les repas. La masse grasse et la masse maigre sont estimées à partir d'un faible courant qui passe par les pieds : une mesure peut s'écarter de plusieurs points et change avec votre hydratation. Regardez la tendance sur plusieurs semaines, pas les mesures isolées.",
        tipsTitle: "Comment se peser",
        tips: [
            "Pesez-vous le matin, après être passé aux toilettes et avant de manger ou de boire.",
            "Même balance, pieds nus, sur un sol dur ; pas juste après l'entraînement, le sauna ou un gros repas.",
            "Une fois par semaine suffit pour une tendance ; la moyenne sur 7 jours lisse les jours isolés.",
        ],
        noReadings: "Aucune mesure corporelle dans Santé pour l'instant. Une balance connectée les y enregistre dès que vous autorisez Apple Santé dans son app ; vous pouvez aussi saisir votre masse dans l'app Santé.",
        massOnly: "Votre balance n'enregistre que la masse dans Santé ; il n'y a donc ni masse grasse ni masse maigre ici.",
        fluidTitle: "Liquides après les séances",
        fluidHowTo: "Pesez-vous sur la même balance jusqu'à 2 heures avant et après une séance, dans les mêmes vêtements secs et avant de boire, pour voir combien de liquide vous avez perdu.",
        fluidLoss: { "\($0) de moins après la séance (\($1) de la masse corporelle)" },
        fluidNoLoss: "Aucune différence entre les deux pesées.",
        fluidDrink: { "Buvez environ \($0) dans les heures qui viennent, avec un repas ou un en-cas salé." },
        fluidAboveTwoPercent: "C'est plus de 2 % de la masse corporelle, seuil à partir duquel la performance peut baisser : la prochaine fois, buvez un peu pendant les pauses.",
        fluidSource: "Repère de la nutrition du sport (ACSM) : remplacer environ 1,25–1,5 L par kilogramme perdu. Les boissons prises pendant la séance ne sont pas comptées, la sueur était donc un peu plus importante.",
        morningTitle: "Masse du matin",
        morningDrop: { "Ce matin, vous pesez \($0) de moins que d'habitude le matin. Souvent, c'est simplement moins d'eau dans le corps : buvez au fil de la matinée et surveillez la soif et la couleur des urines." },
        morningInfoOnly: "À titre d'information : une seule mesure dit peu de chose et ne change pas votre forme du jour.",
        settingsToggle: "Mesures corporelles",
        settingsFooter: "Lit la masse, la masse grasse et la masse maigre qu'une balance connectée enregistre dans Santé, pour les tendances et les pertes de liquide en séance. Désactivé par défaut et jamais partagé avec la communauté. « Supprimer toutes les données » le désactive ; Santé conserve ses mesures.",
        backupToggle: "Inclure dans les sauvegardes",
        backupFooter: "Les mesures n'entrent dans vos fichiers de sauvegarde que si cette option est activée. Football Buddy n'en garde aucune copie, sauf les mesures restaurées depuis une sauvegarde, que « Supprimer toutes les données » retire.",
        sourceTitle: "Balance",
        sourceAutomatic: "Automatique",
        sourceFooter: "En automatique, la balance qui a mesuré le plus de jours est utilisée. Deux balances ne sont jamais mélangées dans une même journée ni dans une même paire avant/après.",
        turnOff: "Désactiver les mesures corporelles",
        trendsNoReadings: "Pas encore de mesures"
    )

    static let es = BodyStrings(
        title: "Cuerpo",
        intro: "Las mediciones que tu báscula guarda en Salud, como tendencia a lo largo de semanas. Solo tú las ves: nunca se comparten con la comunidad.",
        massTitle: "Masa corporal",
        fatTitle: "Grasa corporal",
        leanTitle: "Masa magra",
        kg: { "\($0) kg" },
        percent: { "\($0) %" },
        litres: { "\($0)–\($1) l" },
        weekAverage: { "Media de 7 días \($0)" },
        latest: { "Última medición \($0) · \($1)" },
        up: { "\($0) más en \(weeksES($1))" },
        down: { "\($0) menos en \(weeksES($1))" },
        aboutTheSame: { "Más o menos igual en \(weeksES($1)) (menos de \($0))" },
        needsMore: { "Aún faltan mediciones para una tendencia de \(weeksES($0)): pésate al menos una vez por semana." },
        legendReadings: "Mediciones sueltas",
        legendAverage: "Media de 7 días",
        estimateNote: "Es una estimación: fíjate en la tendencia de varias semanas, no en mediciones sueltas.",
        accuracyTitle: "¿Qué precisión tiene?",
        accuracyNote: "La báscula mide la masa con unos 0,1 kg de precisión, pero la propia masa varía 1–2 kg a lo largo del día con el agua y la comida. La grasa corporal y la masa magra se estiman con una corriente débil que pasa por los pies: una medición puede desviarse varios puntos y cambia con el agua que tengas en el cuerpo. Fíjate en la tendencia de varias semanas, no en mediciones sueltas.",
        tipsTitle: "Cómo pesarte",
        tips: [
            "Pésate por la mañana, después de ir al baño y antes de comer o beber.",
            "Misma báscula, sin calzado, sobre suelo duro; no justo después de entrenar, de la sauna o de una comida grande.",
            "Una vez por semana basta para ver la tendencia; la media de 7 días suaviza los días sueltos.",
        ],
        noReadings: "Todavía no hay mediciones corporales en Salud. Una báscula inteligente las guarda ahí cuando permites Apple Salud en su app; también puedes introducir tu masa en la app Salud.",
        massOnly: "Tu báscula solo guarda la masa en Salud, así que aquí no hay grasa corporal ni masa magra.",
        fluidTitle: "Líquido tras las sesiones",
        fluidHowTo: "Pésate en la misma báscula hasta 2 horas antes y después de una sesión, con la misma ropa seca y antes de beber, para ver cuánto líquido perdiste.",
        fluidLoss: { "\($0) menos tras la sesión (\($1) de la masa corporal)" },
        fluidNoLoss: "Ninguna diferencia entre las dos pesadas.",
        fluidDrink: { "Bebe unos \($0) en las próximas horas, con una comida o un tentempié salado." },
        fluidAboveTwoPercent: "Es más del 2 % de la masa corporal, a partir de donde el rendimiento puede bajar: la próxima vez bebe un poco en los descansos.",
        fluidSource: "Pauta de la nutrición deportiva (ACSM): reponer unos 1,25–1,5 l por cada kilo perdido. Lo que bebiste durante la sesión no se cuenta, así que el sudor fue algo mayor.",
        morningTitle: "Masa por la mañana",
        morningDrop: { "Esta mañana pesas \($0) menos que tu medición habitual de la mañana. A menudo es solo menos agua en el cuerpo: bebe a lo largo de la mañana y fíjate en la sed y el color de la orina." },
        morningInfoOnly: "Solo informativo: una medición dice poco y no cambia tu preparación.",
        settingsToggle: "Mediciones corporales",
        settingsFooter: "Lee la masa, la grasa corporal y la masa magra que una báscula inteligente guarda en Salud, para las tendencias y el líquido perdido en las sesiones. Desactivado por defecto y nunca se comparte con la comunidad. «Eliminar todos los datos» lo desactiva; Salud conserva sus mediciones.",
        backupToggle: "Incluir en las copias",
        backupFooter: "Las mediciones solo entran en tus archivos de copia de seguridad si esto está activado. Football Buddy no guarda copia propia, salvo las mediciones restauradas de una copia, que «Eliminar todos los datos» quita.",
        sourceTitle: "Báscula",
        sourceAutomatic: "Automático",
        sourceFooter: "En automático se usa la báscula que midió más días. Nunca se mezclan dos básculas en un mismo día ni en un mismo par antes/después.",
        turnOff: "Desactivar las mediciones corporales",
        trendsNoReadings: "Aún no hay mediciones"
    )

    static let pl = BodyStrings(
        title: "Ciało",
        intro: "Pomiary, które Twoja waga zapisuje w aplikacji Zdrowie, jako trend z kilku tygodni. Widzisz je tylko Ty: nigdy nie są udostępniane społeczności.",
        massTitle: "Masa ciała",
        fatTitle: "Tkanka tłuszczowa",
        leanTitle: "Masa beztłuszczowa",
        kg: { "\($0) kg" },
        percent: { "\($0)%" },
        litres: { "\($0)–\($1) l" },
        weekAverage: { "Średnia z 7 dni \($0)" },
        latest: { "Ostatni pomiar \($0) · \($1)" },
        up: { "Więcej o \($0) w ciągu \(weeksPL($1))" },
        down: { "Mniej o \($0) w ciągu \(weeksPL($1))" },
        aboutTheSame: { "Mniej więcej bez zmian w ciągu \(weeksPL($1)) (poniżej \($0))" },
        needsMore: { "Za mało pomiarów na trend z \(weeksPL($0)): waż się co najmniej raz w tygodniu." },
        legendReadings: "Pojedyncze pomiary",
        legendAverage: "Średnia z 7 dni",
        estimateNote: "To szacunek: patrz na trend z tygodni, nie na pojedyncze pomiary.",
        accuracyTitle: "Jak dokładne to jest?",
        accuracyNote: "Waga mierzy masę z dokładnością do około 0,1 kg, ale sama masa zmienia się w ciągu dnia o 1–2 kg zależnie od wody i jedzenia. Tkankę tłuszczową i masę beztłuszczową waga szacuje ze słabego prądu płynącego przez stopy: pojedynczy pomiar może się mylić o kilka punktów procentowych i zmienia się z nawodnieniem. Patrz na trend z tygodni, nie na pojedyncze pomiary.",
        tipsTitle: "Jak się ważyć",
        tips: [
            "Waż się rano, po toalecie, przed jedzeniem i piciem.",
            "Ta sama waga, boso, na twardej podłodze; nie zaraz po treningu, saunie ani dużym posiłku.",
            "Na trend wystarczy raz w tygodniu; średnia z 7 dni wyrównuje pojedyncze dni.",
        ],
        noReadings: "W aplikacji Zdrowie nie ma jeszcze pomiarów ciała. Inteligentna waga zapisze je tam, gdy w jej aplikacji zezwolisz na Apple Zdrowie; masę ciała możesz też wpisać w aplikacji Zdrowie.",
        massOnly: "Twoja waga zapisuje w aplikacji Zdrowie tylko masę ciała, więc nie ma tu tkanki tłuszczowej ani masy beztłuszczowej.",
        fluidTitle: "Płyny po treningu",
        fluidHowTo: "Zważ się na tej samej wadze do 2 godzin przed treningiem i po nim, w tym samym suchym ubraniu i przed piciem, a zobaczysz, ile płynów ubyło.",
        fluidLoss: { "\($0) mniej po treningu (\($1) masy ciała)" },
        fluidNoLoss: "Brak różnicy między dwoma ważeniami.",
        fluidDrink: { "W ciągu kilku najbliższych godzin wypij około \($0), do posiłku albo ze słoną przekąską." },
        fluidAboveTwoPercent: "To ponad 2% masy ciała, od tego progu wydolność może spadać: następnym razem wypij trochę w przerwach.",
        fluidSource: "Zasada z żywienia w sporcie (ACSM): uzupełnić około 1,25–1,5 l na każdy utracony kilogram. Picie w trakcie treningu nie jest liczone, więc potu było trochę więcej.",
        morningTitle: "Poranna masa ciała",
        morningDrop: { "Dziś rano ważysz o \($0) mniej niż zwykle rano. Często to po prostu mniej wody w organizmie: pij przez całe przedpołudnie i obserwuj pragnienie i kolor moczu." },
        morningInfoOnly: "Tylko informacyjnie: jeden pomiar mówi niewiele i nie zmienia Twojej gotowości.",
        settingsToggle: "Pomiary ciała",
        settingsFooter: "Odczytuje masę ciała, tkankę tłuszczową i masę beztłuszczową, które inteligentna waga zapisuje w aplikacji Zdrowie, do trendów i utraty płynów na treningu. Domyślnie wyłączone i nigdy nieudostępniane społeczności. „Usuń wszystkie dane” je wyłącza; aplikacja Zdrowie zachowuje swoje pomiary.",
        backupToggle: "Dołącz do kopii zapasowych",
        backupFooter: "Pomiary trafiają do plików kopii zapasowej tylko wtedy, gdy to jest włączone. Football Buddy nie trzyma własnej kopii, poza pomiarami przywróconymi z kopii, które usuwa „Usuń wszystkie dane”.",
        sourceTitle: "Waga",
        sourceAutomatic: "Automatycznie",
        sourceFooter: "Automatycznie używana jest waga, która mierzyła w najwięcej dni. Dwie wagi nigdy nie są mieszane w jednym dniu ani w jednej parze przed i po.",
        turnOff: "Wyłącz pomiary ciała",
        trendsNoReadings: "Brak pomiarów"
    )
}
