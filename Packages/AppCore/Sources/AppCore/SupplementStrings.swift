import Foundation

/// The texts of the supplements screen, its card on Today and its reminders, in the six app languages. Every number has its
/// source in docs/research/SUPPLEMENTS.md. No brands, no shops, no promise of performance, nothing that treats pain or an
/// illness. French addresses the player with "tu".
public struct SupplementStrings: Sendable {
    public let title: String
    public let offer: String
    public let offerOpen: String
    public let offerDismiss: String
    public let intro: String
    public let atHome: String
    public let verdict: @Sendable (Supplement.Verdict) -> String
    public let name: @Sendable (Supplement) -> String
    public let advice: @Sendable (Supplement) -> String
    public let when: @Sendable (Supplement.Timing) -> String
    /// How to take it, in a few words; `nil` where we have nothing to support one.
    public let hint: @Sendable (Supplement) -> String?
    /// Why the hint, behind the info button.
    public let reason: @Sendable (Supplement) -> String?
    /// Stays in sight whenever iron is planned.
    public let ironDoctor: String
    public let ironTooEarly: String
    /// Followed by the names.
    public let tooCloseToIron: String
    /// Behind the info button when something is kept apart from iron.
    public let apartNote: String
    public let remind: String
    public let timesTitle: String
    public let morning: String
    public let evening: String
    public let notifications: String
    public let notificationsNote: String
    public let todayTitle: String
    public let taken: String
    public let change: String
    public let lateCaffeine: String
    public let safetyTitle: String
    public let safety: [String]
    public let safetyConfirm: String
    public let needsBirthYear: String
    public let adultsOnly: String
    public let sourcesTitle: String

    /// The same in every language: names and years.
    public static let sources = "Maughan 2018 (IOC), Collins 2021 (UEFA), Ashtary-Larky 2026, Ribeiro 2021, Ferreira 2021, Gardiner 2023, EFSA 2015, EFSA 2025, Jäger 2017 (ISSN), DGE 2025, Gu 2026, Szymocha 2026, Garrison 2020 (Cochrane), Schwellnus 2009, Wolfe 2017, von Siebenthal 2023, Dawson-Hughes 2015, GSSI, MedlinePlus, EFSA 2014, Jäger 2025 (ISSN), Gonzalez 2026 (ISSN), Bischof 2024, Duiven 2021, NIH ODS, Antidopingový výbor ČR."

    public static var current: SupplementStrings { strings(.current) }

    public static func strings(_ language: AppLanguage) -> SupplementStrings {
        switch language {
        case .en: en
        case .cs: cs
        case .de: de
        case .fr: fr
        case .es: es
        case .pl: pl
        }
    }

    /// "Creatine, vitamin B12": the body of a reminder.
    public func list(_ supplements: [Supplement]) -> String {
        supplements.map { supplement in
            guard supplement == .iron, let hint = hint(supplement) else { return name(supplement) }
            return "\(name(supplement)) (\(hint))"
        }
        .joined(separator: ", ")
    }

    static let en = SupplementStrings(
        title: "Supplements",
        offer: "Do you have any supplements at home? Tick them, and Football Buddy tells you which make sense and when to take them.",
        offerOpen: "Choose", offerDismiss: "No, thanks",
        intro: "Tick what you have at home. You do not need to buy anything: a good player can do without all of it.",
        atHome: "At home",
        verdict: {
            switch $0 {
            case .worthIt: "Can make sense"
            case .sometimes: "Only in some situations"
            case .skip: "You can do without"
            }
        },
        name: {
            switch $0 {
            case .creatine: "Creatine"
            case .caffeine: "Caffeine (coffee, gel, tablet)"
            case .protein: "Protein powder"
            case .carbs: "Energy gel or sports drink"
            case .vitaminD: "Vitamin D"
            case .electrolytes: "Electrolytes"
            case .beetroot: "Beetroot shot"
            case .omega3: "Omega-3"
            case .vitaminB12: "Vitamin B12"
            case .iron: "Iron"
            case .calcium: "Calcium"
            case .zinc: "Zinc"
            case .magnesium: "Magnesium"
            case .multivitamin: "Multivitamin"
            case .vitaminC: "Vitamin C"
            case .bcaa: "BCAA"
            case .collagen: "Collagen"
            case .preWorkout: "Pre-workout booster or fat burner"
            }
        },
        advice: {
            switch $0 {
            case .creatine: "3–5 g of monohydrate every day; the time of day matters little. The best supported supplement for strength and short sprints, though the evidence in football itself is weak. Your weight can go up by 1–2 kg, mostly water."
            case .caffeine: "At most 200 mg about an hour before kickoff (a cup of coffee has about 100 mg) and 400 mg a day from everything together. Try it before training first. Late in the day it costs sleep, so the app does not remind you then."
            case .protein: "Handy, not magic: 20–30 g after football when no proper meal is coming soon. Ordinary food does the same."
            case .carbs: "Before the match and at half-time, when you play most of it. Try it in training first."
            case .vitaminD: "Can make sense from October to March, when there is too little sun in Central Europe. Follow the label and stay under 100 µg (4,000 IU) a day from everything together. It does not make you faster or stronger."
            case .electrolytes: "For hot days and long sessions with a lot of sweat. Otherwise water and normal food are enough. It is not proven that they prevent cramp."
            case .beetroot: "2–3 hours before kickoff. In team sports a single dose showed no effect, several days in a row a small one at best. It can colour your urine."
            case .omega3: "May ease sore muscles a little; it does not make you stronger or fitter. Oily fish once or twice a week is the simpler choice."
            case .vitaminB12: "Vegans need it. If you eat meat, fish, eggs and dairy, you most likely do not."
            case .iron: "Only when a blood test showed that you lack it and your doctor recommended it; then follow the doctor. Take it on an empty stomach before breakfast, without coffee; if it upsets your stomach, ask your doctor."
            case .calcium: "Only worth it if you eat little dairy or calcium-fortified food. Food first: an adult needs about 950–1,000 mg a day; stay under 2,500 mg from everything together."
            case .zinc: "Only when a doctor recommended it. At most 25 mg a day from everything together."
            case .magnesium: "\"Magnesium for cramp\" is not proven: in trials, mostly with older people, it did not help. At most 250 mg a day from supplements."
            case .multivitamin: "Not needed with a varied diet. If you take one, count its vitamin D, iron and vitamin B6 together with your other supplements."
            case .vitaminC: "Fruit and vegetables are enough. High doses of vitamins C and E can dampen what training does for you."
            case .bcaa: "Food and protein powder already contain them. There is no good evidence that they build muscle on their own."
            case .collagen: "Small studies suggest an effect on tendons together with strength training. Too little to recommend it."
            case .preWorkout: "Better leave it. In a Dutch test of 66 high-risk products, 38 % contained undeclared doping substances. The app never reminds you of it."
            }
        },
        when: {
            switch $0 {
            case .breakfast: "with breakfast"
            case .dinner: "with dinner"
            case .beforeBreakfast: "before breakfast"
            case .apartFromIron: "apart from iron"
            case .beforeKickoff: "about an hour before kickoff"
            case .hoursBeforeKickoff: "2–3 hours before kickoff"
            case .matchBag: "into the bag for the match"
            case .afterFootball: "after football"
            case .never: "not planned"
            }
        },
        hint: {
            switch $0 {
            case .iron: "empty stomach, no coffee"
            case .vitaminD: "with a meal containing fat"
            case .calcium: "with food"
            case .beetroot: "no antibacterial mouthwash today"
            default: nil
            }
        },
        reason: {
            switch $0 {
            case .iron: "In a study of iron-deficient women, coffee cut iron absorption by about half."
            case .vitaminD: "Taken with a meal containing fat, more vitamin D got into the blood than without fat."
            case .calcium: "Calcium carbonate is absorbed better with a meal."
            case .beetroot: "Mouth bacteria turn the nitrate in beetroot into its active form; antibacterial mouthwash gets in the way."
            default: nil
            }
        },
        ironDoctor: "Iron: your doctor's instructions, or an upset stomach, come before this plan.",
        ironTooEarly: "Breakfast is so early that iron cannot come an hour before it.",
        tooCloseToIron: "Too close to iron today, take at another time:",
        apartNote: "Calcium, zinc, magnesium and multivitamins are planned at least 2 hours from iron.",
        remind: "Put it in my day",
        timesTitle: "Times", morning: "Breakfast", evening: "Dinner",
        notifications: "Notifications",
        notificationsNote: "One notification for everything due at the same time, never in the hour before a kickoff. They reach a week ahead; opening the app extends them.",
        todayTitle: "Supplements today", taken: "Taken", change: "Change",
        lateCaffeine: "No caffeine before today's match: it would be too close to your bedtime.",
        safetyTitle: "Before you take anything",
        safety: [
            "Food, sleep and training come first. No supplement replaces them.",
            "Do you take medicine, have a long-term illness, or are you pregnant or breastfeeding? Ask a doctor or pharmacist first. Iron, calcium and magnesium, for example, interfere with thyroid medicine and some antibiotics.",
            "Follow the label, and never double a dose because you missed one.",
            "A supplement can contain things the label does not name. Choose products with tested batches (Kölner Liste, Informed Sport) and keep the packaging.",
            "This is general information for healthy adults, not medical advice.",
        ],
        safetyConfirm: "I have read it",
        needsBirthYear: "Advice on supplements is for adults only. Add your birth year in Profile and zones.",
        adultsOnly: "Advice on supplements is for adults only. Until 18, normal food is enough; anything else is for a doctor to decide.",
        sourcesTitle: "Sources")

    static let cs = SupplementStrings(
        title: "Doplňky stravy",
        offer: "Máš doma nějaké doplňky stravy? Zaškrtni je a Football Buddy ti řekne, které mají smysl a kdy je brát.",
        offerOpen: "Vybrat", offerDismiss: "Ne, díky",
        intro: "Zaškrtni, co máš doma. Nic kupovat nemusíš: dobrý fotbalista se obejde bez všeho, co tu je.",
        atHome: "Mám doma",
        verdict: {
            switch $0 {
            case .worthIt: "Může mít smysl"
            case .sometimes: "Jen v některých situacích"
            case .skip: "Obejdeš se bez toho"
            }
        },
        name: {
            switch $0 {
            case .creatine: "Kreatin"
            case .caffeine: "Kofein (káva, gel, tableta)"
            case .protein: "Protein v prášku"
            case .carbs: "Energetický gel nebo sportovní nápoj"
            case .vitaminD: "Vitamin D"
            case .electrolytes: "Elektrolyty"
            case .beetroot: "Shot z červené řepy"
            case .omega3: "Omega-3"
            case .vitaminB12: "Vitamin B12"
            case .iron: "Železo"
            case .calcium: "Vápník"
            case .zinc: "Zinek"
            case .magnesium: "Hořčík"
            case .multivitamin: "Multivitamin"
            case .vitaminC: "Vitamin C"
            case .bcaa: "BCAA"
            case .collagen: "Kolagen"
            case .preWorkout: "Předtréninkovka nebo spalovač"
            }
        },
        advice: {
            switch $0 {
            case .creatine: "3–5 g monohydrátu každý den, na denní době skoro nezáleží. Nejlépe podložený doplněk pro sílu a krátké sprinty, přímo ve fotbale jsou ale důkazy slabé. Váha může stoupnout o 1–2 kg, hlavně vodou."
            case .caffeine: "Nejvýš 200 mg asi hodinu před výkopem (šálek kávy má asi 100 mg) a 400 mg za den ze všeho dohromady. Nejdřív ho vyzkoušej před tréninkem. Později během dne bere spánek, proto ti ho aplikace tehdy nepřipomene."
            case .protein: "Praktický, ne zázračný: 20–30 g po fotbale, když tě brzy nečeká pořádné jídlo. Obyčejné jídlo udělá totéž."
            case .carbs: "Před zápasem a o poločase, když hraješ většinu zápasu. Nejdřív vyzkoušej na tréninku."
            case .vitaminD: "Může mít smysl od října do března, kdy je ve střední Evropě málo slunce. Drž se etikety a zůstaň pod 100 µg (4 000 IU) denně ze všeho dohromady. Rychlejší ani silnější tě neudělá."
            case .electrolytes: "Na horké dny a dlouhé tréninky, kdy se hodně potíš. Jinak stačí voda a běžné jídlo. Že brání křečím, prokázané není."
            case .beetroot: "2–3 hodiny před výkopem. V týmových sportech jedna dávka nepomohla, několik dní po sobě nanejvýš málo. Může obarvit moč."
            case .omega3: "Může trochu zmírnit bolavé svaly po zátěži, silnější ani vytrvalejší tě neudělá. Tučná ryba jednou až dvakrát týdně je jednodušší volba."
            case .vitaminB12: "Potřebují ho vegani. Když jíš maso, ryby, vejce a mléčné výrobky, nejspíš ho nepotřebuješ."
            case .iron: "Jen když krevní test ukázal, že ti chybí, a doporučil ho lékař; pak se řiď lékařem. Ber ho nalačno před snídaní a bez kávy; když ti po něm není dobře, zeptej se lékaře."
            case .calcium: "Má smysl, jen když jíš málo mléčných výrobků nebo potravin obohacených vápníkem. Nejdřív jídlo: dospělý potřebuje asi 950–1 000 mg denně; ze všeho dohromady zůstaň pod 2 500 mg."
            case .zinc: "Jen když ho doporučil lékař. Ze všeho dohromady nejvýš 25 mg denně."
            case .magnesium: "„Hořčík na křeče“ není prokázaný: ve studiích, hlavně se staršími lidmi, nepomohl. Z doplňků nejvýš 250 mg denně."
            case .multivitamin: "Při pestré stravě není potřeba. Když ho bereš, počítej jeho vitamin D, železo a vitamin B6 dohromady s ostatními doplňky."
            case .vitaminC: "Stačí ovoce a zelenina. Vysoké dávky vitaminů C a E můžou tlumit to, co ti dává trénink."
            case .bcaa: "V jídle i v proteinu už jsou. Pro to, že samy o sobě budují svaly, nejsou dobré důkazy."
            case .collagen: "Malé studie naznačují vliv na šlachy spolu s posilováním. Na doporučení je to málo."
            case .preWorkout: "Radši nech být. V nizozemském testu 66 rizikových produktů jich 38 % obsahovalo nepřiznané dopingové látky. Aplikace ti ho nikdy nepřipomene."
            }
        },
        when: {
            switch $0 {
            case .breakfast: "ke snídani"
            case .dinner: "k večeři"
            case .beforeBreakfast: "před snídaní"
            case .apartFromIron: "mimo železo"
            case .beforeKickoff: "asi hodinu před výkopem"
            case .hoursBeforeKickoff: "2–3 hodiny před výkopem"
            case .matchBag: "do tašky na zápas"
            case .afterFootball: "po fotbale"
            case .never: "neplánuje se"
            }
        },
        hint: {
            switch $0 {
            case .iron: "nalačno, bez kávy"
            case .vitaminD: "s jídlem obsahujícím tuk"
            case .calcium: "s jídlem"
            case .beetroot: "dnes bez antibakteriální ústní vody"
            default: nil
            }
        },
        reason: {
            switch $0 {
            case .iron: "Ve studii žen s nedostatkem železa snížila káva jeho vstřebávání zhruba na polovinu."
            case .vitaminD: "S jídlem obsahujícím tuk se do krve dostalo víc vitaminu D než bez tuku."
            case .calcium: "Uhličitan vápenatý se s jídlem vstřebává lépe."
            case .beetroot: "Bakterie v ústech mění nitrát z řepy na účinnou formu a antibakteriální ústní voda jim v tom brání."
            default: nil
            }
        },
        ironDoctor: "Železo: pokyny lékaře nebo potíže se žaludkem mají před tímto plánem přednost.",
        ironTooEarly: "Snídaně je tak brzy, že železo nejde zařadit hodinu před ni.",
        tooCloseToIron: "Dnes moc blízko železu, vezmi jindy:",
        apartNote: "Vápník, zinek, hořčík a multivitamin se plánují aspoň 2 hodiny od železa.",
        remind: "Zařadit do mého dne",
        timesTitle: "Časy", morning: "Snídaně", evening: "Večeře",
        notifications: "Notifikace",
        notificationsNote: "Jedna notifikace na všechno, co je ve stejný čas, a nikdy v hodině před výkopem. Jsou naplánované na týden dopředu, otevřením aplikace se prodlouží.",
        todayTitle: "Doplňky na dnešek", taken: "Hotovo", change: "Změnit",
        lateCaffeine: "Před dnešním zápasem bez kofeinu: bylo by to moc blízko spánku.",
        safetyTitle: "Než si něco vezmeš",
        safety: [
            "Nejdřív jídlo, spánek a trénink. Žádný doplněk je nenahradí.",
            "Bereš léky, máš dlouhodobou nemoc, čekáš dítě nebo kojíš? Nejdřív se zeptej lékaře nebo lékárníka. Třeba železo, vápník a hořčík ovlivňují léky na štítnou žlázu a některá antibiotika.",
            "Drž se etikety a nikdy neber dvojitou dávku za tu vynechanou.",
            "V doplňku může být i to, co na etiketě není. Vybírej produkty s testovanými šaržemi (Kölner Liste, Informed Sport) a schovej si obal.",
            "Jsou to obecné informace pro zdravé dospělé, ne lékařská rada.",
        ],
        safetyConfirm: "Přečteno",
        needsBirthYear: "Rady k doplňkům jsou jen pro dospělé. Doplň rok narození v části Profil a zóny.",
        adultsOnly: "Rady k doplňkům jsou jen pro dospělé. Do 18 let stačí normální jídlo, o čemkoli dalším rozhoduje lékař.",
        sourcesTitle: "Zdroje")

    static let de = SupplementStrings(
        title: "Nahrungsergänzung",
        offer: "Hast du Nahrungsergänzungsmittel zu Hause? Hake sie ab, und Football Buddy sagt dir, welche sinnvoll sind und wann du sie nimmst.",
        offerOpen: "Auswählen", offerDismiss: "Nein, danke",
        intro: "Hake ab, was du zu Hause hast. Kaufen musst du nichts: Gut Fußball spielen geht auch ohne all das.",
        atHome: "Zu Hause",
        verdict: {
            switch $0 {
            case .worthIt: "Kann sinnvoll sein"
            case .sometimes: "Nur in manchen Situationen"
            case .skip: "Geht auch ohne"
            }
        },
        name: {
            switch $0 {
            case .creatine: "Kreatin"
            case .caffeine: "Koffein (Kaffee, Gel, Tablette)"
            case .protein: "Proteinpulver"
            case .carbs: "Energiegel oder Sportgetränk"
            case .vitaminD: "Vitamin D"
            case .electrolytes: "Elektrolyte"
            case .beetroot: "Rote-Bete-Shot"
            case .omega3: "Omega-3"
            case .vitaminB12: "Vitamin B12"
            case .iron: "Eisen"
            case .calcium: "Kalzium"
            case .zinc: "Zink"
            case .magnesium: "Magnesium"
            case .multivitamin: "Multivitamin"
            case .vitaminC: "Vitamin C"
            case .bcaa: "BCAA"
            case .collagen: "Kollagen"
            case .preWorkout: "Pre-Workout-Booster oder Fatburner"
            }
        },
        advice: {
            switch $0 {
            case .creatine: "3–5 g Monohydrat jeden Tag; die Tageszeit ist fast egal. Am besten belegt für Kraft und kurze Sprints, im Fußball selbst sind die Belege aber schwach. Dein Gewicht kann um 1–2 kg steigen, vor allem durch Wasser."
            case .caffeine: "Höchstens 200 mg etwa eine Stunde vor dem Anpfiff (eine Tasse Kaffee hat rund 100 mg) und 400 mg am Tag aus allem zusammen. Probiere es erst vor einem Training aus. Später am Tag kostet es Schlaf, deshalb erinnert dich die App dann nicht."
            case .protein: "Praktisch, kein Wundermittel: 20–30 g nach dem Fußball, wenn nicht bald eine richtige Mahlzeit kommt. Normales Essen leistet dasselbe."
            case .carbs: "Vor dem Spiel und in der Halbzeit, wenn du den Großteil spielst. Probiere es erst im Training aus."
            case .vitaminD: "Kann von Oktober bis März sinnvoll sein, wenn in Mitteleuropa die Sonne nicht reicht. Halte dich an das Etikett und bleib unter 100 µg (4.000 IE) am Tag aus allem zusammen. Schneller oder stärker macht es dich nicht."
            case .electrolytes: "Für heiße Tage und lange Einheiten, bei denen du viel schwitzt. Sonst reichen Wasser und normales Essen. Dass sie Krämpfe verhindern, ist nicht belegt."
            case .beetroot: "2–3 Stunden vor dem Anpfiff. Im Mannschaftssport half eine einzelne Dosis nicht, mehrere Tage hintereinander höchstens wenig. Es kann den Urin färben."
            case .omega3: "Kann Muskelkater etwas lindern; stärker oder ausdauernder macht es dich nicht. Fetter Fisch ein- bis zweimal pro Woche ist die einfachere Wahl."
            case .vitaminB12: "Wer vegan isst, braucht es. Wenn du Fleisch, Fisch, Eier und Milchprodukte isst, brauchst du es höchstwahrscheinlich nicht."
            case .iron: "Nur wenn ein Bluttest einen Mangel gezeigt hat und es dir ärztlich empfohlen wurde; dann gilt der ärztliche Rat. Nimm es nüchtern vor dem Frühstück und ohne Kaffee; verträgt dein Magen es nicht, frag ärztlich nach."
            case .calcium: "Nur sinnvoll, wenn du wenig Milchprodukte oder mit Kalzium angereicherte Lebensmittel isst. Zuerst das Essen: Erwachsene brauchen etwa 950–1.000 mg am Tag; bleib aus allem zusammen unter 2.500 mg."
            case .zinc: "Nur wenn es dir ärztlich empfohlen wurde. Höchstens 25 mg am Tag aus allem zusammen."
            case .magnesium: "„Magnesium gegen Krämpfe“ ist nicht belegt: In Studien, meist mit älteren Menschen, half es nicht. Höchstens 250 mg am Tag aus Ergänzungsmitteln."
            case .multivitamin: "Bei abwechslungsreichem Essen nicht nötig. Wenn du eins nimmst, zähle Vitamin D, Eisen und Vitamin B6 mit deinen anderen Mitteln zusammen."
            case .vitaminC: "Obst und Gemüse reichen. Hohe Dosen der Vitamine C und E können dämpfen, was dir das Training bringt."
            case .bcaa: "Sie stecken schon im Essen und im Proteinpulver. Dass sie allein Muskeln aufbauen, ist nicht gut belegt."
            case .collagen: "Kleine Studien deuten zusammen mit Krafttraining auf eine Wirkung an den Sehnen hin. Für eine Empfehlung ist das zu wenig."
            case .preWorkout: "Lass es lieber. In einem niederländischen Test von 66 riskanten Produkten enthielten 38 % nicht angegebene Dopingstoffe. Die App erinnert dich nie daran."
            }
        },
        when: {
            switch $0 {
            case .breakfast: "zum Frühstück"
            case .dinner: "zum Abendessen"
            case .beforeBreakfast: "vor dem Frühstück"
            case .apartFromIron: "mit Abstand zum Eisen"
            case .beforeKickoff: "etwa eine Stunde vor dem Anpfiff"
            case .hoursBeforeKickoff: "2–3 Stunden vor dem Anpfiff"
            case .matchBag: "in die Tasche fürs Spiel"
            case .afterFootball: "nach dem Fußball"
            case .never: "nicht geplant"
            }
        },
        hint: {
            switch $0 {
            case .iron: "nüchtern, ohne Kaffee"
            case .vitaminD: "zu einer fetthaltigen Mahlzeit"
            case .calcium: "zum Essen"
            case .beetroot: "heute kein antibakterielles Mundwasser"
            default: nil
            }
        },
        reason: {
            switch $0 {
            case .iron: "In einer Studie mit Frauen mit Eisenmangel halbierte Kaffee etwa die Eisenaufnahme."
            case .vitaminD: "Zu einer fetthaltigen Mahlzeit gelangte mehr Vitamin D ins Blut als ohne Fett."
            case .calcium: "Kalziumkarbonat wird zum Essen besser aufgenommen."
            case .beetroot: "Bakterien im Mund wandeln das Nitrat der Roten Bete in die wirksame Form um; antibakterielles Mundwasser stört dabei."
            default: nil
            }
        },
        ironDoctor: "Eisen: Ärztlicher Rat oder Magenbeschwerden gehen diesem Plan vor.",
        ironTooEarly: "Das Frühstück ist so früh, dass Eisen nicht eine Stunde davor liegen kann.",
        tooCloseToIron: "Heute zu nah am Eisen, nimm es zu anderer Zeit:",
        apartNote: "Kalzium, Zink, Magnesium und Multivitamin werden mindestens 2 Stunden vom Eisen entfernt eingeplant.",
        remind: "In meinen Tag aufnehmen",
        timesTitle: "Zeiten", morning: "Frühstück", evening: "Abendessen",
        notifications: "Mitteilungen",
        notificationsNote: "Eine Mitteilung für alles zur selben Zeit, nie in der Stunde vor einem Anpfiff. Sie reichen eine Woche voraus; öffnest du die App, werden sie verlängert.",
        todayTitle: "Ergänzung heute", taken: "Genommen", change: "Ändern",
        lateCaffeine: "Kein Koffein vor dem heutigen Spiel: Es wäre zu nah an deiner Schlafenszeit.",
        safetyTitle: "Bevor du etwas nimmst",
        safety: [
            "Zuerst kommen Essen, Schlaf und Training. Kein Mittel ersetzt sie.",
            "Nimmst du Medikamente, hast du eine längere Krankheit, bist du schwanger oder stillst du? Frag zuerst in der Arztpraxis oder Apotheke. Eisen, Kalzium und Magnesium zum Beispiel stören Schilddrüsenmittel und manche Antibiotika.",
            "Halte dich an das Etikett und nimm nie die doppelte Dosis, weil du eine vergessen hast.",
            "In einem Mittel kann mehr stecken, als auf dem Etikett steht. Wähle Produkte mit getesteten Chargen (Kölner Liste, Informed Sport) und behalte die Packung.",
            "Das sind allgemeine Informationen für gesunde Erwachsene, kein ärztlicher Rat.",
        ],
        safetyConfirm: "Gelesen",
        needsBirthYear: "Rat zu Nahrungsergänzung gibt es nur für Erwachsene. Trage dein Geburtsjahr unter Profil und Zonen ein.",
        adultsOnly: "Rat zu Nahrungsergänzung gibt es nur für Erwachsene. Bis 18 reicht normales Essen; alles andere wird ärztlich entschieden.",
        sourcesTitle: "Quellen")

    static let fr = SupplementStrings(
        title: "Compléments",
        offer: "Tu as des compléments alimentaires chez toi ? Coche-les, et Football Buddy te dit lesquels ont un intérêt et quand les prendre.",
        offerOpen: "Choisir", offerDismiss: "Non, merci",
        intro: "Coche ce que tu as chez toi. Tu n'as rien à acheter : on peut très bien jouer sans tout cela.",
        atHome: "Chez moi",
        verdict: {
            switch $0 {
            case .worthIt: "Peut avoir un intérêt"
            case .sometimes: "Seulement dans certains cas"
            case .skip: "Tu peux t'en passer"
            }
        },
        name: {
            switch $0 {
            case .creatine: "Créatine"
            case .caffeine: "Caféine (café, gel, comprimé)"
            case .protein: "Protéines en poudre"
            case .carbs: "Gel énergétique ou boisson de sport"
            case .vitaminD: "Vitamine D"
            case .electrolytes: "Électrolytes"
            case .beetroot: "Shot de betterave"
            case .omega3: "Oméga-3"
            case .vitaminB12: "Vitamine B12"
            case .iron: "Fer"
            case .calcium: "Calcium"
            case .zinc: "Zinc"
            case .magnesium: "Magnésium"
            case .multivitamin: "Multivitamines"
            case .vitaminC: "Vitamine C"
            case .bcaa: "BCAA"
            case .collagen: "Collagène"
            case .preWorkout: "Booster ou brûleur de graisse"
            }
        },
        advice: {
            switch $0 {
            case .creatine: "3–5 g de monohydrate chaque jour ; l'heure compte peu. Le complément le mieux étayé pour la force et les sprints courts, mais les preuves dans le football même sont faibles. Ton poids peut monter de 1–2 kg, surtout de l'eau."
            case .caffeine: "Au plus 200 mg environ une heure avant le coup d'envoi (une tasse de café en contient environ 100 mg) et 400 mg par jour en tout. Essaie d'abord avant un entraînement. Plus tard dans la journée, elle coûte du sommeil : l'app ne te la rappelle alors pas."
            case .protein: "Pratique, pas magique : 20–30 g après le football si aucun vrai repas n'est prévu bientôt. La nourriture ordinaire fait pareil."
            case .carbs: "Avant le match et à la mi-temps, si tu joues la plus grande partie. Essaie d'abord à l'entraînement."
            case .vitaminD: "Peut avoir un intérêt d'octobre à mars, quand le soleil manque en Europe centrale. Suis l'étiquette et reste sous 100 µg (4 000 UI) par jour en tout. Elle ne te rend ni plus rapide ni plus fort."
            case .electrolytes: "Pour les jours chauds et les longues séances où tu transpires beaucoup. Sinon, l'eau et une alimentation normale suffisent. Rien ne prouve qu'ils évitent les crampes."
            case .beetroot: "2–3 heures avant le coup d'envoi. Dans les sports d'équipe, une seule dose n'a rien changé, plusieurs jours de suite un peu au mieux. Il peut colorer l'urine."
            case .omega3: "Peuvent atténuer un peu les courbatures ; ils ne te rendent ni plus fort ni plus endurant. Du poisson gras une ou deux fois par semaine est le choix le plus simple."
            case .vitaminB12: "Nécessaire si tu manges végan. Si tu manges de la viande, du poisson, des œufs et des produits laitiers, tu n'en as très probablement pas besoin."
            case .iron: "Seulement si une prise de sang a montré un manque et qu'un médecin l'a recommandé ; suis alors son avis. Prends-le à jeun avant le petit-déjeuner, sans café ; si ton estomac le supporte mal, demande à ton médecin."
            case .calcium: "Utile seulement si tu manges peu de produits laitiers ou d'aliments enrichis en calcium. L'alimentation d'abord : un adulte a besoin d'environ 950–1 000 mg par jour ; reste sous 2 500 mg en tout."
            case .zinc: "Seulement si un médecin l'a recommandé. Au plus 25 mg par jour en tout."
            case .magnesium: "« Du magnésium contre les crampes » n'est pas prouvé : dans les essais, surtout chez des personnes âgées, il n'a pas aidé. Au plus 250 mg par jour en compléments."
            case .multivitamin: "Inutile avec une alimentation variée. Si tu en prends, compte sa vitamine D, son fer et sa vitamine B6 avec tes autres compléments."
            case .vitaminC: "Les fruits et légumes suffisent. De fortes doses de vitamines C et E peuvent freiner ce que l'entraînement t'apporte."
            case .bcaa: "La nourriture et les protéines en poudre en contiennent déjà. Rien de solide ne montre qu'ils construisent du muscle à eux seuls."
            case .collagen: "De petites études suggèrent un effet sur les tendons avec la musculation. Trop peu pour le recommander."
            case .preWorkout: "Mieux vaut éviter. Dans un test néerlandais de 66 produits à risque, 38 % contenaient des substances dopantes non déclarées. L'app ne te le rappelle jamais."
            }
        },
        when: {
            switch $0 {
            case .breakfast: "au petit-déjeuner"
            case .dinner: "au dîner"
            case .beforeBreakfast: "avant le petit-déjeuner"
            case .apartFromIron: "à distance du fer"
            case .beforeKickoff: "environ une heure avant le coup d'envoi"
            case .hoursBeforeKickoff: "2–3 heures avant le coup d'envoi"
            case .matchBag: "dans le sac pour le match"
            case .afterFootball: "après le football"
            case .never: "non prévu"
            }
        },
        hint: {
            switch $0 {
            case .iron: "à jeun, sans café"
            case .vitaminD: "avec un repas gras"
            case .calcium: "au cours d'un repas"
            case .beetroot: "sans bain de bouche antibactérien"
            default: nil
            }
        },
        reason: {
            switch $0 {
            case .iron: "Dans une étude chez des femmes carencées en fer, le café a réduit l'absorption d'environ moitié."
            case .vitaminD: "Avec un repas contenant des graisses, plus de vitamine D est passée dans le sang que sans graisses."
            case .calcium: "Le carbonate de calcium est mieux absorbé avec un repas."
            case .beetroot: "Les bactéries de la bouche transforment le nitrate de la betterave en sa forme active ; un bain de bouche antibactérien les en empêche."
            default: nil
            }
        },
        ironDoctor: "Fer : l'avis de ton médecin ou des maux d'estomac passent avant ce plan.",
        ironTooEarly: "Le petit-déjeuner est si tôt que le fer ne peut pas le précéder d'une heure.",
        tooCloseToIron: "Trop près du fer aujourd'hui, prends à un autre moment :",
        apartNote: "Calcium, zinc, magnésium et multivitamines sont prévus à au moins 2 heures du fer.",
        remind: "Mettre dans ma journée",
        timesTitle: "Heures", morning: "Petit-déjeuner", evening: "Dîner",
        notifications: "Notifications",
        notificationsNote: "Une seule notification pour tout ce qui tombe à la même heure, jamais dans l'heure avant un coup d'envoi. Elles vont une semaine à l'avance ; ouvrir l'app les prolonge.",
        todayTitle: "Compléments du jour", taken: "Pris", change: "Modifier",
        lateCaffeine: "Pas de caféine avant le match d'aujourd'hui : ce serait trop près de ton coucher.",
        safetyTitle: "Avant de prendre quoi que ce soit",
        safety: [
            "D'abord l'alimentation, le sommeil et l'entraînement. Aucun complément ne les remplace.",
            "Tu prends des médicaments, tu as une maladie de longue durée, tu es enceinte ou tu allaites ? Demande d'abord à un médecin ou à un pharmacien. Le fer, le calcium et le magnésium, par exemple, gênent les médicaments pour la thyroïde et certains antibiotiques.",
            "Suis l'étiquette et ne double jamais une dose parce que tu en as oublié une.",
            "Un complément peut contenir ce que l'étiquette ne dit pas. Choisis des produits aux lots testés (Kölner Liste, Informed Sport) et garde l'emballage.",
            "Ce sont des informations générales pour adultes en bonne santé, pas un avis médical.",
        ],
        safetyConfirm: "J'ai lu",
        needsBirthYear: "Les conseils sur les compléments sont réservés aux adultes. Ajoute ton année de naissance dans Profil et zones.",
        adultsOnly: "Les conseils sur les compléments sont réservés aux adultes. Jusqu'à 18 ans, une alimentation normale suffit ; pour le reste, c'est à un médecin de décider.",
        sourcesTitle: "Sources")

    static let es = SupplementStrings(
        title: "Suplementos",
        offer: "¿Tienes suplementos en casa? Márcalos y Football Buddy te dice cuáles tienen sentido y cuándo tomarlos.",
        offerOpen: "Elegir", offerDismiss: "No, gracias",
        intro: "Marca lo que tienes en casa. No hace falta comprar nada: se puede jugar muy bien sin todo esto.",
        atHome: "En casa",
        verdict: {
            switch $0 {
            case .worthIt: "Puede tener sentido"
            case .sometimes: "Solo en algunas situaciones"
            case .skip: "Puedes prescindir de ello"
            }
        },
        name: {
            switch $0 {
            case .creatine: "Creatina"
            case .caffeine: "Cafeína (café, gel, pastilla)"
            case .protein: "Proteína en polvo"
            case .carbs: "Gel energético o bebida deportiva"
            case .vitaminD: "Vitamina D"
            case .electrolytes: "Electrolitos"
            case .beetroot: "Shot de remolacha"
            case .omega3: "Omega-3"
            case .vitaminB12: "Vitamina B12"
            case .iron: "Hierro"
            case .calcium: "Calcio"
            case .zinc: "Zinc"
            case .magnesium: "Magnesio"
            case .multivitamin: "Multivitamínico"
            case .vitaminC: "Vitamina C"
            case .bcaa: "BCAA"
            case .collagen: "Colágeno"
            case .preWorkout: "Preentreno o quemagrasas"
            }
        },
        advice: {
            switch $0 {
            case .creatine: "3–5 g de monohidrato cada día; la hora importa poco. Es el suplemento con mejor respaldo para la fuerza y los esprints cortos, aunque en el propio fútbol las pruebas son débiles. Tu peso puede subir 1–2 kg, sobre todo agua."
            case .caffeine: "Como mucho 200 mg alrededor de una hora antes del inicio (una taza de café tiene unos 100 mg) y 400 mg al día entre todo. Pruébala antes en un entrenamiento. Más tarde quita sueño, por eso la app no te la recuerda entonces."
            case .protein: "Práctica, no mágica: 20–30 g después del fútbol si no vas a comer bien pronto. La comida normal hace lo mismo."
            case .carbs: "Antes del partido y en el descanso, si juegas la mayor parte. Pruébalo antes en un entrenamiento."
            case .vitaminD: "Puede tener sentido de octubre a marzo, cuando en Europa Central falta sol. Sigue la etiqueta y no pases de 100 µg (4000 UI) al día entre todo. No te hace más rápido ni más fuerte."
            case .electrolytes: "Para días de calor y sesiones largas en las que sudas mucho. Si no, bastan el agua y la comida normal. No está demostrado que eviten los calambres."
            case .beetroot: "2–3 horas antes del inicio. En deportes de equipo una sola dosis no ayudó, y varios días seguidos poco como mucho. Puede teñir la orina."
            case .omega3: "Puede aliviar un poco las agujetas; no te da más fuerza ni más resistencia. El pescado azul una o dos veces por semana es la opción más sencilla."
            case .vitaminB12: "Hace falta si comes vegano. Si comes carne, pescado, huevos y lácteos, lo más probable es que no la necesites."
            case .iron: "Solo si un análisis de sangre mostró que te falta y te lo recomendó un médico; entonces sigue su indicación. Tómalo en ayunas antes del desayuno y sin café; si te sienta mal al estómago, consulta a tu médico."
            case .calcium: "Solo merece la pena si comes pocos lácteos o alimentos enriquecidos con calcio. Primero la comida: un adulto necesita unos 950–1000 mg al día; no pases de 2500 mg entre todo."
            case .zinc: "Solo si te lo recomendó un médico. Como mucho 25 mg al día entre todo."
            case .magnesium: "«Magnesio para los calambres» no está demostrado: en los estudios, sobre todo con personas mayores, no ayudó. Como mucho 250 mg al día en suplementos."
            case .multivitamin: "No hace falta con una dieta variada. Si tomas uno, suma su vitamina D, hierro y vitamina B6 a los de tus otros suplementos."
            case .vitaminC: "Basta con fruta y verdura. Las dosis altas de vitaminas C y E pueden frenar lo que te da el entrenamiento."
            case .bcaa: "La comida y la proteína en polvo ya los llevan. No hay buenas pruebas de que por sí solos creen músculo."
            case .collagen: "Estudios pequeños apuntan a un efecto en los tendones junto con el trabajo de fuerza. Es poco para recomendarlo."
            case .preWorkout: "Mejor déjalo. En una prueba neerlandesa de 66 productos de riesgo, el 38 % contenía sustancias dopantes sin declarar. La app nunca te lo recuerda."
            }
        },
        when: {
            switch $0 {
            case .breakfast: "con el desayuno"
            case .dinner: "con la cena"
            case .beforeBreakfast: "antes del desayuno"
            case .apartFromIron: "separado del hierro"
            case .beforeKickoff: "alrededor de una hora antes del inicio"
            case .hoursBeforeKickoff: "2–3 horas antes del inicio"
            case .matchBag: "en la bolsa para el partido"
            case .afterFootball: "después del fútbol"
            case .never: "sin planificar"
            }
        },
        hint: {
            switch $0 {
            case .iron: "en ayunas, sin café"
            case .vitaminD: "con una comida con grasa"
            case .calcium: "con comida"
            case .beetroot: "hoy sin enjuague bucal antibacteriano"
            default: nil
            }
        },
        reason: {
            switch $0 {
            case .iron: "En un estudio con mujeres con falta de hierro, el café redujo su absorción a cerca de la mitad."
            case .vitaminD: "Con una comida con grasa llegó más vitamina D a la sangre que sin grasa."
            case .calcium: "El carbonato de calcio se absorbe mejor con la comida."
            case .beetroot: "Las bacterias de la boca convierten el nitrato de la remolacha en su forma activa; el enjuague antibacteriano lo impide."
            default: nil
            }
        },
        ironDoctor: "Hierro: lo que diga tu médico, o el malestar de estómago, va antes que este plan.",
        ironTooEarly: "El desayuno es tan temprano que el hierro no puede ir una hora antes.",
        tooCloseToIron: "Hoy queda muy cerca del hierro, tómalo en otro momento:",
        apartNote: "El calcio, el zinc, el magnesio y el multivitamínico se planifican al menos a 2 horas del hierro.",
        remind: "Poner en mi día",
        timesTitle: "Horas", morning: "Desayuno", evening: "Cena",
        notifications: "Notificaciones",
        notificationsNote: "Una sola notificación para todo lo que toca a la misma hora, nunca en la hora anterior al inicio de un partido. Llegan hasta una semana; al abrir la app se amplían.",
        todayTitle: "Suplementos de hoy", taken: "Tomado", change: "Cambiar",
        lateCaffeine: "Sin cafeína antes del partido de hoy: quedaría demasiado cerca de tu hora de dormir.",
        safetyTitle: "Antes de tomar nada",
        safety: [
            "Primero la comida, el sueño y el entrenamiento. Ningún suplemento los sustituye.",
            "¿Tomas medicamentos, tienes una enfermedad de larga duración, estás embarazada o das el pecho? Pregunta antes a un médico o farmacéutico. El hierro, el calcio y el magnesio, por ejemplo, interfieren con los medicamentos para el tiroides y algunos antibióticos.",
            "Sigue la etiqueta y nunca dobles una dosis porque se te olvidó otra.",
            "Un suplemento puede llevar cosas que la etiqueta no dice. Elige productos con lotes analizados (Kölner Liste, Informed Sport) y guarda el envase.",
            "Es información general para adultos sanos, no consejo médico.",
        ],
        safetyConfirm: "Leído",
        needsBirthYear: "Los consejos sobre suplementos son solo para adultos. Añade tu año de nacimiento en Perfil y zonas.",
        adultsOnly: "Los consejos sobre suplementos son solo para adultos. Hasta los 18 basta con la comida normal; lo demás lo decide un médico.",
        sourcesTitle: "Fuentes")

    static let pl = SupplementStrings(
        title: "Suplementy",
        offer: "Masz w domu jakieś suplementy? Zaznacz je, a Football Buddy powie ci, które mają sens i kiedy je brać.",
        offerOpen: "Wybierz", offerDismiss: "Nie, dzięki",
        intro: "Zaznacz, co masz w domu. Nic nie musisz kupować: dobrze grać można bez tego wszystkiego.",
        atHome: "Mam w domu",
        verdict: {
            switch $0 {
            case .worthIt: "Może mieć sens"
            case .sometimes: "Tylko w niektórych sytuacjach"
            case .skip: "Obejdziesz się bez tego"
            }
        },
        name: {
            switch $0 {
            case .creatine: "Kreatyna"
            case .caffeine: "Kofeina (kawa, żel, tabletka)"
            case .protein: "Białko w proszku"
            case .carbs: "Żel energetyczny lub napój sportowy"
            case .vitaminD: "Witamina D"
            case .electrolytes: "Elektrolity"
            case .beetroot: "Shot z buraka"
            case .omega3: "Omega-3"
            case .vitaminB12: "Witamina B12"
            case .iron: "Żelazo"
            case .calcium: "Wapń"
            case .zinc: "Cynk"
            case .magnesium: "Magnez"
            case .multivitamin: "Multiwitamina"
            case .vitaminC: "Witamina C"
            case .bcaa: "BCAA"
            case .collagen: "Kolagen"
            case .preWorkout: "Przedtreningówka lub spalacz"
            }
        },
        advice: {
            switch $0 {
            case .creatine: "3–5 g monohydratu codziennie; pora dnia ma małe znaczenie. Najlepiej potwierdzony suplement na siłę i krótkie sprinty, ale w samej piłce dowody są słabe. Waga może wzrosnąć o 1–2 kg, głównie przez wodę."
            case .caffeine: "Najwyżej 200 mg około godziny przed pierwszym gwizdkiem (filiżanka kawy ma około 100 mg) i 400 mg dziennie ze wszystkiego razem. Najpierw wypróbuj ją przed treningiem. Później w ciągu dnia zabiera sen, dlatego aplikacja wtedy o niej nie przypomina."
            case .protein: "Wygodne, nie cudowne: 20–30 g po piłce, gdy porządny posiłek nie będzie szybko. Zwykłe jedzenie działa tak samo."
            case .carbs: "Przed meczem i w przerwie, gdy grasz większość meczu. Najpierw wypróbuj na treningu."
            case .vitaminD: "Może mieć sens od października do marca, gdy w Europie Środkowej brakuje słońca. Trzymaj się etykiety i nie przekraczaj 100 µg (4000 IU) dziennie ze wszystkiego razem. Nie doda ci szybkości ani siły."
            case .electrolytes: "Na upalne dni i długie treningi, gdy mocno się pocisz. Poza tym wystarczą woda i zwykłe jedzenie. Nie udowodniono, że zapobiegają skurczom."
            case .beetroot: "2–3 godziny przed pierwszym gwizdkiem. W sportach zespołowych jedna dawka nie pomogła, kilka dni z rzędu co najwyżej trochę. Może zabarwić mocz."
            case .omega3: "Może trochę złagodzić zakwasy; nie doda siły ani wytrzymałości. Tłusta ryba raz lub dwa razy w tygodniu to prostszy wybór."
            case .vitaminB12: "Potrzebują jej weganie. Jeśli jesz mięso, ryby, jajka i nabiał, najpewniej jej nie potrzebujesz."
            case .iron: "Tylko gdy badanie krwi wykazało niedobór i zalecił je lekarz; wtedy słuchaj lekarza. Bierz je na czczo przed śniadaniem i bez kawy; gdy źle działa na żołądek, zapytaj lekarza."
            case .calcium: "Ma sens tylko, gdy jesz mało nabiału lub żywności wzbogaconej w wapń. Najpierw jedzenie: dorosły potrzebuje około 950–1000 mg dziennie; ze wszystkiego razem nie przekraczaj 2500 mg."
            case .zinc: "Tylko gdy zalecił go lekarz. Najwyżej 25 mg dziennie ze wszystkiego razem."
            case .magnesium: "„Magnez na skurcze” nie jest potwierdzony: w badaniach, głównie ze starszymi osobami, nie pomógł. Z suplementów najwyżej 250 mg dziennie."
            case .multivitamin: "Przy urozmaiconej diecie niepotrzebna. Jeśli ją bierzesz, licz jej witaminę D, żelazo i witaminę B6 razem z innymi suplementami."
            case .vitaminC: "Wystarczą owoce i warzywa. Duże dawki witamin C i E mogą tłumić to, co daje ci trening."
            case .bcaa: "Są już w jedzeniu i w białku w proszku. Nie ma dobrych dowodów, że same budują mięśnie."
            case .collagen: "Małe badania sugerują wpływ na ścięgna razem z treningiem siłowym. To za mało, żeby go polecać."
            case .preWorkout: "Lepiej odpuść. W holenderskim teście 66 ryzykownych produktów 38 % zawierało nieujawnione substancje dopingujące. Aplikacja nigdy o tym nie przypomina."
            }
        },
        when: {
            switch $0 {
            case .breakfast: "do śniadania"
            case .dinner: "do kolacji"
            case .beforeBreakfast: "przed śniadaniem"
            case .apartFromIron: "z dala od żelaza"
            case .beforeKickoff: "około godziny przed pierwszym gwizdkiem"
            case .hoursBeforeKickoff: "2–3 godziny przed pierwszym gwizdkiem"
            case .matchBag: "do torby na mecz"
            case .afterFootball: "po piłce"
            case .never: "bez planu"
            }
        },
        hint: {
            switch $0 {
            case .iron: "na czczo, bez kawy"
            case .vitaminD: "z posiłkiem zawierającym tłuszcz"
            case .calcium: "z jedzeniem"
            case .beetroot: "dziś bez antybakteryjnego płynu"
            default: nil
            }
        },
        reason: {
            switch $0 {
            case .iron: "W badaniu kobiet z niedoborem żelaza kawa zmniejszyła jego wchłanianie mniej więcej o połowę."
            case .vitaminD: "Z posiłkiem zawierającym tłuszcz do krwi trafiło więcej witaminy D niż bez tłuszczu."
            case .calcium: "Węglan wapnia lepiej się wchłania z posiłkiem."
            case .beetroot: "Bakterie w ustach zmieniają azotan z buraka w aktywną postać, a antybakteryjny płyn do płukania ust im w tym przeszkadza."
            default: nil
            }
        },
        ironDoctor: "Żelazo: zalecenia lekarza lub kłopoty z żołądkiem są ważniejsze niż ten plan.",
        ironTooEarly: "Śniadanie jest tak wcześnie, że żelaza nie da się zaplanować godzinę przed nim.",
        tooCloseToIron: "Dziś za blisko żelaza, weź o innej porze:",
        apartNote: "Wapń, cynk, magnez i multiwitamina są planowane co najmniej 2 godziny od żelaza.",
        remind: "Dodaj do mojego dnia",
        timesTitle: "Godziny", morning: "Śniadanie", evening: "Kolacja",
        notifications: "Powiadomienia",
        notificationsNote: "Jedno powiadomienie na wszystko o tej samej porze, nigdy w godzinie przed pierwszym gwizdkiem. Sięgają tydzień naprzód; otwarcie aplikacji je przedłuża.",
        todayTitle: "Suplementy na dziś", taken: "Gotowe", change: "Zmień",
        lateCaffeine: "Bez kofeiny przed dzisiejszym meczem: byłoby to za blisko pory snu.",
        safetyTitle: "Zanim coś weźmiesz",
        safety: [
            "Najpierw jedzenie, sen i trening. Żaden suplement ich nie zastąpi.",
            "Bierzesz leki, masz przewlekłą chorobę, jesteś w ciąży lub karmisz piersią? Najpierw zapytaj lekarza lub farmaceutę. Na przykład żelazo, wapń i magnez zaburzają działanie leków na tarczycę i niektórych antybiotyków.",
            "Trzymaj się etykiety i nigdy nie bierz podwójnej dawki za pominiętą.",
            "Suplement może zawierać coś, czego nie ma na etykiecie. Wybieraj produkty z badanymi partiami (Kölner Liste, Informed Sport) i zachowaj opakowanie.",
            "To ogólne informacje dla zdrowych dorosłych, a nie porada lekarska.",
        ],
        safetyConfirm: "Przeczytane",
        needsBirthYear: "Porady o suplementach są tylko dla dorosłych. Dodaj rok urodzenia w części Profil i strefy.",
        adultsOnly: "Porady o suplementach są tylko dla dorosłych. Do 18 lat wystarczy zwykłe jedzenie, o reszcie decyduje lekarz.",
        sourcesTitle: "Źródła")
}
