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
    /// Under 18: the percent with its unit only.
    public let fluidLossShare: @Sendable (String) -> String
    public let fluidNoLoss: String
    /// The litres range with its unit.
    public let fluidDrink: @Sendable (String) -> String
    public let fluidAboveTwoPercent: String
    /// Shown when the mass went up by 0.3 kg or more between the weigh-ins (`SweatLoss.drankMoreThanSweated`).
    public let fluidOverDrank: String
    /// Its "Why?" line: the principle and its sources, and that the threshold is an estimate.
    public let fluidOverDrankWhy: String
    public let fluidSource: String
    public let morningTitle: String
    /// The percent with its unit.
    public let morningDrop: @Sendable (String) -> String
    public let morningInfoOnly: String
    public let settingsToggle: String
    public let settingsFooter: String
    public let compositionToggle: String
    public let compositionFooter: String
    /// Instead of the switch while the year of birth is unknown.
    public let compositionNeedsBirthYear: String
    public let backupToggle: String
    public let backupFooter: String
    public let sourceTitle: String
    public let sourceAutomatic: String
    public let sourceFooter: String
    public let turnOff: String
    public let trendsNoReadings: String
    public let minorNote: String
    /// Sweat litres with unit, drunk litres with unit.
    public let fluidSweat: @Sendable (String, String) -> String
    public let drankTitle: String
    public let drankNotEntered: String
    public let drankFooter: String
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
    public func value(_ metric: BodyMetric, _ amount: Double, language: AppLanguage = .current) -> String {
        let number = Format.number(amount, digits: 1, language: language)
        return metric == .fatPercentage ? percent(number) : kg(number)
    }

    /// The trend line under a card's value, or what is missing for one. Body fat and lean mass get
    /// no change figure, only the reminder that they are estimates.
    public func change(_ trend: BodyTrend, language: AppLanguage = .current) -> String {
        guard trend.metric == .mass else { return estimateNote }
        guard let delta = trend.change, let direction = trend.direction else { return needsMore(trend.weeks) }
        switch direction {
        case .up: return up(value(trend.metric, abs(delta), language: language), trend.weeks)
        case .down: return down(value(trend.metric, abs(delta), language: language), trend.weeks)
        case .aboutTheSame:
            return aboutTheSame(value(trend.metric, BodyTrends.steadyBand(trend.metric), language: language), trend.weeks)
        }
    }

    /// The Trends link's line: the 7-day average, or with fewer than three readings in the last 7 days the
    /// last reading and its day, as the trend card shows it. `day` formats the date for the screen.
    public func summary(_ trend: BodyTrend?, day: (Date) -> String, language: AppLanguage = .current) -> String {
        guard let trend else { return trendsNoReadings }
        if let average = trend.weekAverage {
            return weekAverage(value(trend.metric, average, language: language))
        }
        guard let reading = trend.latest else { return trendsNoReadings }
        return latest(value(trend.metric, reading.value, language: language), day(reading.date))
    }

    /// What happened in one session and what to drink, one line each; under 18 without kilograms.
    /// `afterDrink` follows the line on how much to drink (the after-training card's timing sentence).
    /// The sweat line shows whenever drinks were noted, even without a measurable loss.
    public func fluidLines(_ loss: SweatLoss, showsKilograms: Bool = true, afterDrink: String? = nil,
                           language: AppLanguage = .current) -> [String] {
        var lines: [String]
        if loss.drankMoreThanSweated {
            lines = [fluidOverDrank]
            if showsKilograms, let sweat = loss.sweatLitres, let drank = loss.drankLitres {
                lines.append(fluidSweat(litre(sweat, language: language), litre(drank, language: language)))
            }
            lines.append(fluidOverDrankWhy)
            return lines
        }
        if loss.isLoss {
            let share = percent(Format.number(loss.percentOfBodyMass, digits: 1, language: language))
            lines = [showsKilograms ? fluidLoss(kg(Format.number(loss.lossKg, digits: 1, language: language)), share)
                                    : fluidLossShare(share)]
        } else {
            lines = [fluidNoLoss]
        }
        if showsKilograms, let sweat = loss.sweatLitres, let drank = loss.drankLitres {
            lines.append(fluidSweat(litre(sweat, language: language), litre(drank, language: language)))
        }
        guard let litresRange = loss.fluidLitres else { return lines }
        lines.append(fluidDrink(litres(Format.number(litresRange.lowerBound, digits: 1, language: language),
                                       Format.number(litresRange.upperBound, digits: 1, language: language))))
        if let afterDrink { lines.append(afterDrink) }
        if loss.isAboveTwoPercent { lines.append(fluidAboveTwoPercent) }
        return lines
    }

    /// "0.6 L": the litres pattern with both ends the same, minus the range.
    public func litre(_ value: Double, language: AppLanguage = .current) -> String {
        let number = Format.number(value, digits: 1, language: language)
        return litres(number, number).replacingOccurrences(of: "\(number)–\(number)", with: number)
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
        percent: { "\($0) %" },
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
        accuracyNote: "The body mass your scale shows is accurate, but from one morning to the next it moves by about half a kilo with water and food, so the 7-day average says more than any single day. Body fat and lean mass are estimates from a small electrical current: one reading can be several percentage points off and moves with water, food, exercise and skin temperature. Compare trends over weeks, measured the same way.",
        tipsTitle: "How to weigh",
        tips: [
            "Weigh in the morning, after the toilet and before eating or drinking.",
            "Same scale, barefoot with dry feet, same light clothing; before training, not within an hour after a session, a hot shower or a sauna.",
            "Once a week is enough for a trend; the 7-day average evens out single days.",
        ],
        noReadings: "No body measurements in Apple Health yet. A smart scale saves them there once you allow Apple Health in the scale's app; you can also enter body mass in the Health app.",
        massOnly: "Your scale saves only body mass to Apple Health, so there is no body fat or lean mass here.",
        fluidTitle: "Fluid after sessions",
        fluidHowTo: "Weigh on the same scale up to 2 hours before and after a session, in the same dry clothes and before drinking afterwards, to see how much fluid you lost.",
        fluidLoss: { "\($0) lighter after the session (\($1) of body mass)" },
        fluidLossShare: { "\($0) lighter after the session" },
        fluidNoLoss: "Less than 0.2 kg between the two weigh-ins: no measurable loss.",
        fluidDrink: { "To recover fully before your next session, drink about \($0) over the next few hours, ideally with a meal or a salty snack." },
        fluidAboveTwoPercent: "That is more than 2 % of body mass. UEFA's nutrition statement advises avoiding a loss of more than 2–3 %. Above this, endurance often drops in lab studies; on hot days, try drinking a bit more during sessions.",
        fluidOverDrank: "You probably drank more during the session than you sweated. You do not need to drink that much.",
        fluidOverDrankWhy: "Why: the UEFA expert group statement on nutrition in elite football advises avoiding a fluid deficit and also a gain in body mass during exercise (Collins et al., 2021). Drinking more than you lose is named as the main cause of exercise-associated hyponatraemia (Hew-Butler et al., 2015). The 0.3 kg limit is our estimate, above the noise of a scale; it is not validated.",
        fluidSource: "Sports nutrition guidelines (ACSM, Academy of Nutrition and Dietetics, Dietitians of Canada, 2016): replace about 1.25–1.5 L for every kilogram lost; if your next session is more than a day away, your usual meals and drinks will do. Drinks during the session or before the second weigh-in make the loss look smaller.",
        morningTitle: "Morning body mass",
        morningDrop: { "This morning's body mass is about \($0) below your recent mornings. That can mean you're low on fluids, especially after a session or a hot day. If you're also thirsty or your urine is dark, drink a bit more today." },
        morningInfoOnly: "For information only: one reading says little, and it does not change your readiness.",
        settingsToggle: "Body measurements",
        settingsFooter: "Reads the body mass your scale saves to Apple Health, for a trend, a morning note and fluid lost in sessions. Off by default and never shared with the community. Delete all data turns it off; Apple Health keeps its measurements.",
        compositionToggle: "Body fat and lean mass",
        compositionFooter: "A separate switch: estimates from your scale, shown only as slow trends without a change figure.",
        compositionNeedsBirthYear: "Body fat and lean mass are for adults only: add your year of birth under Maximum heart rate.",
        backupToggle: "Include in backups",
        backupFooter: "Measurements go into your backup files only when this is on. Football Buddy keeps no copy of its own, except measurements restored from a backup, which Delete all data removes.",
        sourceTitle: "Scale",
        sourceAutomatic: "Automatic",
        sourceFooter: "Automatic uses the scale that measured on the most days. Trends and 7-day averages use that one scale only, and two scales are never mixed within a day or a before-and-after pair.",
        turnOff: "Turn off body measurements",
        trendsNoReadings: "No readings yet",
        minorNote: "Under 18, Football Buddy shows only fluid lost in sessions and the morning note, as percentages.",
        fluidSweat: { "Sweat in the session: about \($0) (drunk during it: \($1))." },
        drankTitle: "Drank during the session",
        drankNotEntered: "Not entered",
        drankFooter: "With weigh-ins before and after the session, this turns the body-mass loss into sweat. Every drink counts."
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
        accuracyNote: "Hmotnost ukazuje váha přesně, jenže z rána na ráno se mění zhruba o půl kila podle vody a jídla, takže průměr za 7 dní řekne víc než jeden den. Tělesný tuk a beztuková hmota jsou odhady ze slabého elektrického proudu: jedno měření se může o několik procentních bodů mýlit a mění se s vodou, jídlem, pohybem i teplotou kůže. Porovnávej trendy za týdny, měřené vždy stejně.",
        tipsTitle: "Jak se vážit",
        tips: [
            "Važ se ráno po záchodě, před jídlem a pitím.",
            "Stejná váha, naboso a se suchými chodidly, stejné lehké oblečení; před tréninkem, ne do hodiny po tréninku, horké sprše nebo sauně.",
            "Na trend stačí jednou týdně; průměr za 7 dní vyrovná jednotlivé dny.",
        ],
        noReadings: "V aplikaci Zdraví zatím nejsou žádná tělesná měření. Chytrá váha je tam uloží, když v její aplikaci povolíš Apple Zdraví; hmotnost můžeš zadat i ručně v aplikaci Zdraví.",
        massOnly: "Tvoje váha ukládá do aplikace Zdraví jen hmotnost, tělesný tuk ani beztuková hmota tu proto nejsou.",
        fluidTitle: "Tekutiny po tréninku",
        fluidHowTo: "Zvaž se na stejné váze do 2 hodin před tréninkem i po něm, ve stejném suchém oblečení a ještě před pitím, a uvidíš, kolik tekutin ti ubylo.",
        fluidLoss: { "Po tréninku o \($0) méně (\($1) hmotnosti)" },
        fluidLossShare: { "Po tréninku o \($0) méně" },
        fluidNoLoss: "Mezi oběma váženími méně než 0,2 kg: žádný měřitelný úbytek.",
        fluidDrink: { "Pro plné zotavení před dalším tréninkem vypij během několika příštích hodin zhruba \($0), ideálně k jídlu nebo se slanou svačinou." },
        fluidAboveTwoPercent: "To je přes 2 % hmotnosti. Stanovisko UEFA k výživě radí vyhnout se úbytku nad 2–3 %. Nad touto hranicí v laboratorních studiích často klesá vytrvalost; v horkých dnech zkus během tréninku pít trochu víc.",
        fluidOverDrank: "Podle vážení bylo během tréninku pití nejspíš víc než potu. Tolik pít nemusíš.",
        fluidOverDrankWhy: "Proč: stanovisko expertní skupiny UEFA o výživě v elitním fotbale radí vyhnout se deficitu tekutin a zároveň přírůstku hmotnosti při zátěži (Collins a kol., 2021). Pití nad ztráty je uváděno jako hlavní příčina hyponatremie z námahy (Hew-Butler a kol., 2015). Hranice 0,3 kg je náš odhad nad šumem váhy, není ověřená.",
        fluidSource: "Doporučení sportovní výživy (ACSM, Academy of Nutrition and Dietetics, Dietitians of Canada, 2016): za každý kilogram úbytku doplnit zhruba 1,25–1,5 l; když je další trénink za víc než den, stačí běžné jídlo a pití. Pití během tréninku nebo před druhým vážením úbytek zmenšuje.",
        morningTitle: "Ranní hmotnost",
        morningDrop: { "Dnešní ranní hmotnost je zhruba o \($0) nižší než v posledních dnech. Může to znamenat, že máš málo tekutin, hlavně po tréninku nebo horkém dni. Pokud máš i žízeň nebo tmavou moč, pij dnes o něco víc." },
        morningInfoOnly: "Jen pro informaci: jedno měření řekne málo a připravenost to nemění.",
        settingsToggle: "Tělesná měření",
        settingsFooter: "Čte hmotnost, kterou tvoje váha ukládá do aplikace Zdraví, pro trend, ranní poznámku a úbytek tekutin při tréninku. Ve výchozím stavu vypnuto a s komunitou se nikdy nesdílí. Smazat všechna data volbu vypne; aplikace Zdraví si svá měření ponechá.",
        compositionToggle: "Tělesný tuk a beztuková hmota",
        compositionFooter: "Samostatná volba: odhady z tvé váhy, zobrazené jen jako pomalé trendy bez čísla změny.",
        compositionNeedsBirthYear: "Tělesný tuk a beztuková hmota jsou jen pro dospělé: vyplň rok narození v části Maximální tep.",
        backupToggle: "Zahrnout do záloh",
        backupFooter: "Měření se do záložních souborů dostanou jen se zapnutou volbou. Football Buddy si vlastní kopii nedělá, kromě měření obnovených ze zálohy, která odstraní Smazat všechna data.",
        sourceTitle: "Váha",
        sourceAutomatic: "Automaticky",
        sourceFooter: "Automaticky se použije váha, která měřila nejvíc dní. Trendy a sedmidenní průměry počítají jen s ní a dvě váhy se nikdy nemíchají v jednom dni ani v jedné dvojici před a po.",
        turnOff: "Vypnout tělesná měření",
        trendsNoReadings: "Zatím žádná měření",
        minorNote: "Do 18 let Football Buddy zobrazuje jen úbytek tekutin při tréninku a ranní poznámku, v procentech.",
        fluidSweat: { "Pot během tréninku: asi \($0) (během něj vypito \($1))." },
        drankTitle: "Vypito během tréninku",
        drankNotEntered: "Nezadáno",
        drankFooter: "S vážením před tréninkem a po něm z toho vznikne odhad potu. Počítá se každé pití."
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
        accuracyNote: "Das Gewicht zeigt deine Waage genau an, doch von einem Morgen zum nächsten schwankt es mit Wasser und Essen um etwa ein halbes Kilo, daher sagt der 7-Tage-Schnitt mehr als ein einzelner Tag. Körperfett und fettfreie Masse sind Schätzungen über einen schwachen Strom: Eine Messung kann mehrere Prozentpunkte danebenliegen und ändert sich mit Wasser, Essen, Bewegung und Hauttemperatur. Vergleiche Trends über Wochen, immer gleich gemessen.",
        tipsTitle: "So wiegst du dich",
        tips: [
            "Morgens wiegen, nach der Toilette und vor dem Essen und Trinken.",
            "Gleiche Waage, barfuß mit trockenen Füßen, gleiche leichte Kleidung; vor dem Training, nicht innerhalb einer Stunde nach einer Einheit, einer heißen Dusche oder Sauna.",
            "Einmal pro Woche reicht für einen Trend; der 7-Tage-Schnitt gleicht einzelne Tage aus.",
        ],
        noReadings: "Noch keine Körpermessungen in Health. Eine smarte Waage speichert sie dort, sobald du in ihrer App Apple Health erlaubst; das Gewicht kannst du auch in der Health-App eintragen.",
        massOnly: "Deine Waage speichert nur das Gewicht in Health, daher gibt es hier kein Körperfett und keine fettfreie Masse.",
        fluidTitle: "Flüssigkeit nach dem Training",
        fluidHowTo: "Wiege dich bis zu 2 Stunden vor und nach einer Einheit auf derselben Waage, in denselben trockenen Sachen und vor dem Trinken danach, dann siehst du, wie viel Flüssigkeit du verloren hast.",
        fluidLoss: { "\($0) leichter nach der Einheit (\($1) des Körpergewichts)" },
        fluidLossShare: { "\($0) leichter nach der Einheit" },
        fluidNoLoss: "Weniger als 0,2 kg zwischen den beiden Messungen: kein messbarer Unterschied.",
        fluidDrink: { "Um bis zur nächsten Einheit wieder voll aufzufüllen, trink in den nächsten Stunden etwa \($0), am besten zu einer Mahlzeit oder mit einem salzigen Snack." },
        fluidAboveTwoPercent: "Das sind mehr als 2 % des Körpergewichts. Das UEFA-Ernährungsstatement rät, einen Verlust von mehr als 2–3 % zu vermeiden. Darüber sinkt in Laborstudien oft die Ausdauer; trink an heißen Tagen während der Einheit etwas mehr.",
        fluidOverDrank: "Während der Einheit hast du wahrscheinlich mehr getrunken, als du geschwitzt hast. So viel musst du nicht trinken.",
        fluidOverDrankWhy: "Warum: Die UEFA-Expertengruppe zur Ernährung im Spitzenfußball rät, sowohl ein Flüssigkeitsdefizit als auch eine Gewichtszunahme während der Belastung zu vermeiden (Collins et al., 2021). Mehr zu trinken, als man verliert, gilt als Hauptursache der belastungsassoziierten Hyponatriämie (Hew-Butler et al., 2015). Die Grenze von 0,3 kg ist unsere Schätzung oberhalb des Rauschens einer Waage; sie ist nicht validiert.",
        fluidSource: "Empfehlung der Sporternährung (ACSM, Academy of Nutrition and Dietetics, Dietitians of Canada, 2016): pro verlorenem Kilogramm etwa 1,25–1,5 l ersetzen; ist die nächste Einheit mehr als einen Tag entfernt, reichen normale Mahlzeiten und Getränke. Getränke während der Einheit oder vor der zweiten Messung lassen den Verlust kleiner aussehen.",
        morningTitle: "Morgengewicht",
        morningDrop: { "Dein Gewicht heute Morgen liegt etwa \($0) unter den letzten Morgen. Das kann bedeuten, dass dir Flüssigkeit fehlt, vor allem nach einer Einheit oder einem heißen Tag. Wenn du auch Durst hast oder dein Urin dunkel ist, trink heute etwas mehr." },
        morningInfoOnly: "Nur zur Information: Eine Messung sagt wenig und ändert deine Bereitschaft nicht.",
        settingsToggle: "Körpermessungen",
        settingsFooter: "Liest das Gewicht, das deine Waage in Health speichert, für einen Trend, einen Morgenhinweis und den Flüssigkeitsverlust im Training. Standardmäßig aus und nie mit der Community geteilt. „Alle Daten löschen“ schaltet es aus; Health behält seine Messungen.",
        compositionToggle: "Körperfett und fettfreie Masse",
        compositionFooter: "Ein eigener Schalter: Schätzungen deiner Waage, nur als langsamer Trend ohne Veränderungswert.",
        compositionNeedsBirthYear: "Körperfett und fettfreie Masse nur für Erwachsene: Trag dein Geburtsjahr unter „Maximale Herzfrequenz“ ein.",
        backupToggle: "In Backups aufnehmen",
        backupFooter: "Messungen kommen nur in deine Backup-Dateien, wenn das an ist. Football Buddy behält keine eigene Kopie, außer aus einem Backup wiederhergestellten Messungen, die „Alle Daten löschen“ entfernt.",
        sourceTitle: "Waage",
        sourceAutomatic: "Automatisch",
        sourceFooter: "Automatisch nimmt die Waage, die an den meisten Tagen gemessen hat. Trends und 7-Tage-Mittel nutzen nur diese eine Waage, und zwei Waagen werden nie innerhalb eines Tages oder eines Vorher-nachher-Paars gemischt.",
        turnOff: "Körpermessungen ausschalten",
        trendsNoReadings: "Noch keine Messungen",
        minorNote: "Unter 18 zeigt Football Buddy nur den Flüssigkeitsverlust im Training und den Morgenhinweis, in Prozent.",
        fluidSweat: { "Schweiß in der Einheit: etwa \($0) (währenddessen getrunken: \($1))." },
        drankTitle: "Während der Einheit getrunken",
        drankNotEntered: "Nicht eingetragen",
        drankFooter: "Mit Wiegen vor und nach der Einheit wird daraus eine Schätzung des Schweißes. Jedes Getränk zählt."
    )

    static let fr = BodyStrings(
        title: "Corps",
        intro: "Les mesures que ta balance enregistre dans Santé, en tendance sur plusieurs semaines. Toi seul les vois : elles ne sont jamais partagées avec la communauté.",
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
        needsMore: { "Pas encore assez de mesures pour une tendance sur \(weeksFR($0)) : pèse-toi au moins une fois par semaine." },
        legendReadings: "Mesures isolées",
        legendAverage: "Moyenne sur 7 jours",
        estimateNote: "Une estimation : regarde la tendance sur plusieurs semaines, pas les mesures isolées.",
        accuracyTitle: "Quelle précision ?",
        accuracyNote: "La masse affichée par ta balance est précise, mais d'un matin à l'autre elle varie d'environ un demi-kilo avec l'eau et les repas : la moyenne sur 7 jours en dit plus qu'une seule journée. La masse grasse et la masse maigre sont des estimations à partir d'un faible courant électrique : une mesure peut s'écarter de plusieurs points et varie avec l'eau, les repas, l'effort et la température de la peau. Compare les tendances sur plusieurs semaines, mesurées de la même façon.",
        tipsTitle: "Comment se peser",
        tips: [
            "Pèse-toi le matin, après être passé aux toilettes et avant de manger ou de boire.",
            "Même balance, pieds nus et secs, mêmes vêtements légers ; avant l'entraînement, pas dans l'heure qui suit une séance, une douche chaude ou un sauna.",
            "Une fois par semaine suffit pour une tendance ; la moyenne sur 7 jours lisse les jours isolés.",
        ],
        noReadings: "Aucune mesure corporelle dans Santé pour l'instant. Une balance connectée les y enregistre dès que tu autorises Apple Santé dans son app ; tu peux aussi saisir ta masse dans l'app Santé.",
        massOnly: "Ta balance n'enregistre que la masse dans Santé ; il n'y a donc ni masse grasse ni masse maigre ici.",
        fluidTitle: "Liquides après les séances",
        fluidHowTo: "Pèse-toi sur la même balance jusqu'à 2 heures avant et après une séance, dans les mêmes vêtements secs et avant de boire, pour voir combien de liquide tu as perdu.",
        fluidLoss: { "\($0) de moins après la séance (\($1) de la masse corporelle)" },
        fluidLossShare: { "\($0) de moins après la séance" },
        fluidNoLoss: "Moins de 0,2 kg entre les deux pesées : pas de différence mesurable.",
        fluidDrink: { "Pour bien récupérer avant ta prochaine séance, bois environ \($0) dans les heures qui viennent, idéalement avec un repas ou un en-cas salé." },
        fluidAboveTwoPercent: "C'est plus de 2 % de la masse corporelle. Le texte de l'UEFA sur la nutrition conseille d'éviter une perte de plus de 2–3 %. Au-delà, l'endurance baisse souvent dans les études en laboratoire ; par temps chaud, essaie de boire un peu plus pendant les séances.",
        fluidOverDrank: "Pendant la séance, tu as probablement bu plus que tu n'as transpiré. Tu n'as pas besoin de boire autant.",
        fluidOverDrankWhy: "Pourquoi : le groupe d'experts de l'UEFA sur la nutrition dans le football d'élite conseille d'éviter à la fois un déficit hydrique et une prise de poids pendant l'effort (Collins et al., 2021). Boire plus qu'on ne perd est cité comme la cause principale de l'hyponatrémie liée à l'effort (Hew-Butler et al., 2015). Le seuil de 0,3 kg est notre estimation, au-dessus du bruit d'une balance ; il n'est pas validé.",
        fluidSource: "Recommandations de nutrition sportive (ACSM, Academy of Nutrition and Dietetics, Dietitians of Canada, 2016) : remplacer environ 1,25–1,5 L par kilogramme perdu ; si la prochaine séance est dans plus d'un jour, les repas et boissons habituels suffisent. Ce que tu bois pendant la séance ou avant la deuxième pesée fait paraître la perte plus faible.",
        morningTitle: "Masse du matin",
        morningDrop: { "Ta masse de ce matin est environ \($0) en dessous de tes derniers matins. Cela peut signifier que tu manques de liquide, surtout après une séance ou une journée chaude. Si tu as aussi soif ou si tes urines sont foncées, bois un peu plus aujourd'hui." },
        morningInfoOnly: "À titre d'information : une seule mesure dit peu de chose et ne change pas ta forme du jour.",
        settingsToggle: "Mesures corporelles",
        settingsFooter: "Lit la masse que ta balance enregistre dans Santé, pour une tendance, une note du matin et les pertes de liquide en séance. Désactivé par défaut et jamais partagé avec la communauté. « Supprimer toutes les données » le désactive ; Santé conserve ses mesures.",
        compositionToggle: "Masse grasse et masse maigre",
        compositionFooter: "Un réglage à part : des estimations de ta balance, montrées seulement comme tendances lentes, sans chiffre d'évolution.",
        compositionNeedsBirthYear: "Masse grasse et maigre réservées aux adultes : ajoute ton année de naissance sous « Fréquence cardiaque maximale ».",
        backupToggle: "Inclure dans les sauvegardes",
        backupFooter: "Les mesures n'entrent dans tes fichiers de sauvegarde que si cette option est activée. Football Buddy n'en garde aucune copie, sauf les mesures restaurées depuis une sauvegarde, que « Supprimer toutes les données » retire.",
        sourceTitle: "Balance",
        sourceAutomatic: "Automatique",
        sourceFooter: "En automatique, la balance qui a mesuré le plus de jours est utilisée. Les tendances et les moyennes sur 7 jours n’utilisent qu’elle, et deux balances ne sont jamais mélangées dans une même journée ni dans une même paire avant/après.",
        turnOff: "Désactiver les mesures corporelles",
        trendsNoReadings: "Pas encore de mesures",
        minorNote: "Avant 18 ans, Football Buddy n'affiche que les pertes de liquide en séance et la note du matin, en pourcentage.",
        fluidSweat: { "Sueur pendant la séance : environ \($0) (bu pendant la séance : \($1))." },
        drankTitle: "Bu pendant la séance",
        drankNotEntered: "Non renseigné",
        drankFooter: "Avec une pesée avant et après la séance, cela donne une estimation de ta sueur. Toutes les boissons comptent."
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
        accuracyNote: "La masa que muestra tu báscula es precisa, pero de una mañana a otra varía alrededor de medio kilo con el agua y la comida, así que la media de 7 días dice más que un solo día. La grasa corporal y la masa magra son estimaciones a partir de una corriente eléctrica débil: una medición puede desviarse varios puntos y cambia con el agua, la comida, el ejercicio y la temperatura de la piel. Compara tendencias de varias semanas, medidas siempre igual.",
        tipsTitle: "Cómo pesarte",
        tips: [
            "Pésate por la mañana, después de ir al baño y antes de comer o beber.",
            "Misma báscula, sin calzado y con los pies secos, la misma ropa ligera; antes de entrenar, no en la hora siguiente a una sesión, una ducha caliente o una sauna.",
            "Una vez por semana basta para ver la tendencia; la media de 7 días suaviza los días sueltos.",
        ],
        noReadings: "Todavía no hay mediciones corporales en Salud. Una báscula inteligente las guarda ahí cuando permites Apple Salud en su app; también puedes introducir tu masa en la app Salud.",
        massOnly: "Tu báscula solo guarda la masa en Salud, así que aquí no hay grasa corporal ni masa magra.",
        fluidTitle: "Líquido tras las sesiones",
        fluidHowTo: "Pésate en la misma báscula hasta 2 horas antes y después de una sesión, con la misma ropa seca y antes de beber, para ver cuánto líquido perdiste.",
        fluidLoss: { "\($0) menos tras la sesión (\($1) de la masa corporal)" },
        fluidLossShare: { "\($0) menos tras la sesión" },
        fluidNoLoss: "Menos de 0,2 kg entre las dos pesadas: ninguna diferencia medible.",
        fluidDrink: { "Para recuperarte del todo antes de la próxima sesión, bebe unos \($0) en las próximas horas, a ser posible con una comida o un tentempié salado." },
        fluidAboveTwoPercent: "Es más del 2 % de la masa corporal. El documento de la UEFA sobre nutrición aconseja evitar una pérdida de más del 2–3 %. Por encima, la resistencia suele bajar en estudios de laboratorio; en días de calor, intenta beber algo más durante las sesiones.",
        fluidOverDrank: "Durante la sesión probablemente bebiste más de lo que sudaste. No necesitas beber tanto.",
        fluidOverDrankWhy: "Por qué: el grupo de expertos de la UEFA sobre nutrición en el fútbol de élite aconseja evitar tanto un déficit de líquidos como un aumento de peso durante el esfuerzo (Collins et al., 2021). Beber más de lo que se pierde se cita como la causa principal de la hiponatremia asociada al ejercicio (Hew-Butler et al., 2015). El umbral de 0,3 kg es nuestra estimación, por encima del ruido de una báscula; no está validado.",
        fluidSource: "Recomendaciones de nutrición deportiva (ACSM, Academy of Nutrition and Dietetics, Dietitians of Canada, 2016): reponer unos 1,25–1,5 l por cada kilo perdido; si la próxima sesión es dentro de más de un día, bastan las comidas y bebidas normales. Lo que bebas durante la sesión o antes de la segunda pesada hace que la pérdida parezca menor.",
        morningTitle: "Masa por la mañana",
        morningDrop: { "Tu masa de esta mañana está alrededor de un \($0) por debajo de tus últimas mañanas. Puede significar que te falta líquido, sobre todo después de una sesión o de un día caluroso. Si además tienes sed o la orina oscura, bebe algo más hoy." },
        morningInfoOnly: "Solo informativo: una medición dice poco y no cambia tu preparación.",
        settingsToggle: "Mediciones corporales",
        settingsFooter: "Lee la masa que tu báscula guarda en Salud, para una tendencia, una nota de la mañana y el líquido perdido en las sesiones. Desactivado por defecto y nunca se comparte con la comunidad. «Eliminar todos los datos» lo desactiva; Salud conserva sus mediciones.",
        compositionToggle: "Grasa corporal y masa magra",
        compositionFooter: "Un ajuste aparte: estimaciones de tu báscula, mostradas solo como tendencias lentas sin cifra de cambio.",
        compositionNeedsBirthYear: "Grasa y masa magra solo para adultos: añade tu año de nacimiento en «Frecuencia cardiaca máxima».",
        backupToggle: "Incluir en las copias",
        backupFooter: "Las mediciones solo entran en tus archivos de copia de seguridad si esto está activado. Football Buddy no guarda copia propia, salvo las mediciones restauradas de una copia, que «Eliminar todos los datos» quita.",
        sourceTitle: "Báscula",
        sourceAutomatic: "Automático",
        sourceFooter: "En automático se usa la báscula que midió más días. Las tendencias y las medias de 7 días usan solo esa báscula, y nunca se mezclan dos básculas en un mismo día ni en un mismo par antes/después.",
        turnOff: "Desactivar las mediciones corporales",
        trendsNoReadings: "Aún no hay mediciones",
        minorNote: "Con menos de 18 años, Football Buddy solo muestra el líquido perdido en las sesiones y la nota de la mañana, en porcentaje.",
        fluidSweat: { "Sudor en la sesión: unos \($0) (bebido durante la sesión: \($1))." },
        drankTitle: "Bebido durante la sesión",
        drankNotEntered: "Sin indicar",
        drankFooter: "Con pesadas antes y después de la sesión, esto da una estimación del sudor. Cuentan todas las bebidas."
    )

    static let pl = BodyStrings(
        title: "Ciało",
        intro: "Pomiary, które twoja waga zapisuje w aplikacji Zdrowie, jako trend z kilku tygodni. Widzisz je tylko ty: nigdy nie są udostępniane społeczności.",
        massTitle: "Masa ciała",
        fatTitle: "Tkanka tłuszczowa",
        leanTitle: "Masa beztłuszczowa",
        kg: { "\($0) kg" },
        percent: { "\($0) %" },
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
        accuracyNote: "Masę ciała waga pokazuje dokładnie, ale z ranka na ranek zmienia się ona o około pół kilograma zależnie od wody i jedzenia, więc średnia z 7 dni mówi więcej niż jeden dzień. Tkanka tłuszczowa i masa beztłuszczowa to szacunki ze słabego prądu: pojedynczy pomiar może się mylić o kilka punktów procentowych i zmienia się z wodą, jedzeniem, wysiłkiem i temperaturą skóry. Porównuj trendy z tygodni, mierzone zawsze tak samo.",
        tipsTitle: "Jak się ważyć",
        tips: [
            "Waż się rano, po toalecie, przed jedzeniem i piciem.",
            "Ta sama waga, boso i z suchymi stopami, to samo lekkie ubranie; przed treningiem, nie w ciągu godziny po treningu, gorącym prysznicu ani saunie.",
            "Na trend wystarczy raz w tygodniu; średnia z 7 dni wyrównuje pojedyncze dni.",
        ],
        noReadings: "W aplikacji Zdrowie nie ma jeszcze pomiarów ciała. Inteligentna waga zapisze je tam, gdy w jej aplikacji zezwolisz na Apple Zdrowie; masę ciała możesz też wpisać w aplikacji Zdrowie.",
        massOnly: "Twoja waga zapisuje w aplikacji Zdrowie tylko masę ciała, więc nie ma tu tkanki tłuszczowej ani masy beztłuszczowej.",
        fluidTitle: "Płyny po treningu",
        fluidHowTo: "Zważ się na tej samej wadze do 2 godzin przed treningiem i po nim, w tym samym suchym ubraniu i przed piciem, a zobaczysz, ile płynów ubyło.",
        fluidLoss: { "\($0) mniej po treningu (\($1) masy ciała)" },
        fluidLossShare: { "\($0) mniej po treningu" },
        fluidNoLoss: "Mniej niż 0,2 kg między dwoma ważeniami: brak mierzalnej różnicy.",
        fluidDrink: { "Aby w pełni się zregenerować przed kolejnym treningiem, wypij w ciągu kilku najbliższych godzin około \($0), najlepiej do posiłku albo ze słoną przekąską." },
        fluidAboveTwoPercent: "To ponad 2 % masy ciała. Stanowisko UEFA o żywieniu radzi unikać utraty powyżej 2–3 %. Powyżej tego progu wytrzymałość w badaniach laboratoryjnych często spada; w upalne dni spróbuj pić trochę więcej w trakcie treningu.",
        fluidOverDrank: "Podczas treningu wypito prawdopodobnie więcej, niż wypocono. Nie musisz tyle pić.",
        fluidOverDrankWhy: "Dlaczego: grupa ekspertów UEFA ds. żywienia w piłce elitarnej radzi unikać zarówno deficytu płynów, jak i przyrostu masy ciała podczas wysiłku (Collins i in., 2021). Picie więcej, niż się traci, jest wskazywane jako główna przyczyna hiponatremii związanej z wysiłkiem (Hew-Butler i in., 2015). Próg 0,3 kg to nasza ocena powyżej szumu wagi; nie jest zwalidowany.",
        fluidSource: "Zalecenia żywienia w sporcie (ACSM, Academy of Nutrition and Dietetics, Dietitians of Canada, 2016): uzupełnić około 1,25–1,5 l na każdy utracony kilogram; jeśli kolejny trening jest za więcej niż dobę, wystarczą zwykłe posiłki i napoje. Picie w trakcie treningu lub przed drugim ważeniem sprawia, że ubytek wygląda na mniejszy.",
        morningTitle: "Poranna masa ciała",
        morningDrop: { "Dzisiejsza poranna masa ciała jest o około \($0) niższa niż w ostatnich dniach. Może to oznaczać, że brakuje ci płynów, zwłaszcza po treningu lub upalnym dniu. Jeśli do tego chce ci się pić albo mocz jest ciemny, pij dziś trochę więcej." },
        morningInfoOnly: "Tylko informacyjnie: jeden pomiar mówi niewiele i nie zmienia twojej gotowości.",
        settingsToggle: "Pomiary ciała",
        settingsFooter: "Odczytuje masę ciała, którą twoja waga zapisuje w aplikacji Zdrowie, do trendu, porannej notatki i utraty płynów na treningu. Domyślnie wyłączone i nigdy nieudostępniane społeczności. „Usuń wszystkie dane” je wyłącza; aplikacja Zdrowie zachowuje swoje pomiary.",
        compositionToggle: "Tkanka tłuszczowa i masa beztłuszczowa",
        compositionFooter: "Osobny przełącznik: szacunki z twojej wagi, pokazywane tylko jako powolne trendy bez liczby zmiany.",
        compositionNeedsBirthYear: "Tkanka tłuszczowa i masa beztłuszczowa tylko dla dorosłych: podaj rok urodzenia w części „Tętno maksymalne”.",
        backupToggle: "Dołącz do kopii zapasowych",
        backupFooter: "Pomiary trafiają do plików kopii zapasowej tylko wtedy, gdy to jest włączone. Football Buddy nie trzyma własnej kopii, poza pomiarami przywróconymi z kopii, które usuwa „Usuń wszystkie dane”.",
        sourceTitle: "Waga",
        sourceAutomatic: "Automatycznie",
        sourceFooter: "Automatycznie używana jest waga, która mierzyła w najwięcej dni. Trendy i średnie z 7 dni korzystają tylko z niej, a dwie wagi nigdy nie są mieszane w jednym dniu ani w jednej parze przed i po.",
        turnOff: "Wyłącz pomiary ciała",
        trendsNoReadings: "Brak pomiarów",
        minorNote: "Poniżej 18 lat Football Buddy pokazuje tylko utratę płynów na treningu i poranną notatkę, w procentach.",
        fluidSweat: { "Pot w trakcie jednostki: około \($0) (wypite w trakcie: \($1))." },
        drankTitle: "Wypite w trakcie jednostki",
        drankNotEntered: "Nie podano",
        drankFooter: "Przy ważeniu przed jednostką i po niej daje to szacunek potu. Liczy się każdy napój."
    )
}
