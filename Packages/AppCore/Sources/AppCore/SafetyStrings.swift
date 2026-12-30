// Generated text tables for the health and safety cards (C14, C17, C19, P27).
// General information, not a medical opinion. Every claim carries its source in a why line.

import Foundation

public struct SafetyStrings: Sendable {
    public let footer: String
    public let whyTitle: String
    public let libraryTitle: String
    public let libraryIntro: String
    public let levelQuestion: String
    public let levelCold: String
    public let levelColdDetail: String
    public let levelWholeBody: String
    public let levelWholeBodyDetail: String
    public let wholeBodyAdvice: String
    public let stoppedToday: String
    public let testSessionReason: String
    public let illnessWhy: String
    public let offerTitle: String
    public let offerBody: String
    public let offerBodyWholeBody: String
    public let offerStart: String
    public let offerDecline: String
    public let shortCheckTitle: String
    public let shortCheckBody: String
    public let checkClear: String
    public let checkSymptoms: String
    public let symptomsAnswer: String
    public let dayCheckTitle: String
    public let dayCheckBody: String
    public let dayWaiting: String
    public let aedHeading: String
    public let aedQuestion: String
    public let aedKnown: String
    public let aedNotKnown: String
    public let aedNotePlaceholder: String
    public let aedReminder: String
    public let aedOnDevice: String
    public let aedLinkTitle: String
    public let aedUnanswered: String
    public let collapseTitle: String
    public let collapseSummary: String
    public let collapseStepsHeading: String
    /// The first step; the argument is `EmergencyNumbers.phrase`.
    public let collapseCall: @Sendable (String) -> String
    public let collapseSteps: [String]
    public let callButton: @Sendable (String) -> String
    public let collapseAEDHeading: String
    public let collapseWhy: [String]
    public let heartTitle: String
    public let heartSummary: String
    public let heartWarningHeading: String
    public let heartWarning: String
    public let heartAgeHeading: String
    public let heartAge: String
    public let heartWatchHeading: String
    public let heartWatch: String
    public let heartWhy: [String]
    public let recoveryTitle: String
    public let recoverySummary: String
    public let recoveryFirstHeading: String
    public let recoveryFirst: String
    public let recoveryNothingHeading: String
    public let recoveryNothing: String
    public let recoveryFeelHeading: String
    public let recoveryFeel: String
    public let recoveryIceHeading: String
    public let recoveryIce: String
    public let recoveryRollerHeading: String
    public let recoveryRoller: String
    public let recoveryWhy: [String]
    public let gymIceNote: String
    public let ankleTitle: String
    public let ankleSummary: String
    public let ankleFoundHeading: String
    public let ankleFound: [String]
    public let ankleRoutine: String
    public let ankleExamHeading: String
    public let ankleExam: String
    public let ankleWhy: [String]

    static let en = SafetyStrings(
        footer: "This is general information, not a medical opinion. If you are unsure, ask a doctor.",
        whyTitle: "Why?",
        libraryTitle: "Health and safety",
        libraryIntro: "General information from public sources, for you to read. It does not diagnose or treat anything and it never says you can play or train.",
        levelQuestion: "What are your symptoms?",
        levelCold: "Only a cold",
        levelColdDetail: "Blocked or runny nose, sneezing, sore throat.",
        levelWholeBody: "Whole-body symptoms",
        levelWholeBodyDetail: "Fever, chills, muscle aches, shortness of breath, pressure on the chest, a pounding heart at rest or a strong cough.",
        wholeBodyAdvice: "Whole-body symptoms: no training. With fever, chest symptoms or a pounding heart, see a doctor.",
        stoppedToday: "A check named symptoms: stop for today. The consensus advises seeing a doctor when that happens.",
        testSessionReason: "After an illness the plan stays light: no match load and no hard session is suggested until you answer the card about your first session.",
        illnessWhy: "Why: the IOC consensus statement on acute respiratory illness in athletes (Schwellnus et al., 2022, Br J Sports Med 56:1066–1088, doi:10.1136/bjsports-2022-105759) separates a light infection of the upper airways from an illness with whole-body symptoms. For a light infection it describes a self-test once no symptoms remain at rest: a first session at 60–70 % of the usual intensity, a check after 10–20 minutes and again after 24 hours with the symptoms listed above, and a visit to a doctor if any of them appears. For an illness with whole-body symptoms it says the return should be under the care of a doctor. It is expert consensus: its authors write that little research supports such decisions, and the procedure has not been validated. The 14 days after which an unanswered offer lapses are our own choice.",
        offerTitle: "First session after your illness",
        offerBody: "For a light infection of the nose and throat the consensus describes a self-test once no symptoms remain at rest: a first session at 60–70 % of your usual intensity, with a check on how you feel after 10–20 minutes and again after 24 hours. With a long-term illness that is not well controlled it asks for a doctor's clearance first. Until you answer, the plan stays light. You can skip the test.",
        offerBodyWholeBody: "After an illness with fever or other whole-body symptoms the consensus says the return to training should be under the care of a doctor or another health professional. The self-test at 60–70 % of your usual intensity, with a check after 10–20 minutes and again after 24 hours, is described for light infections of the nose and throat. Until you answer, the plan stays light. You can skip the test.",
        offerStart: "I have done the test session",
        offerDecline: "Skip the test session",
        shortCheckTitle: "Check after 10–20 minutes",
        shortCheckBody: "Did you notice strong tiredness, shortness of breath, chest pain or pressure, dizziness, a pounding heart, muscle or joint pain, a harder effort than usual for the same work, or just not feeling well?",
        checkClear: "None of these",
        checkSymptoms: "Something from the list",
        symptomsAnswer: "Stop for today. The consensus advises seeing a doctor when any of these symptoms appears.",
        dayCheckTitle: "Check after 24 hours",
        dayCheckBody: "Look at the same list again, and at very dark urine.",
        dayWaiting: "The next check comes 24 hours after the test session.",
        aedHeading: "AED at this pitch",
        aedQuestion: "Do you know where the nearest AED is at this pitch?",
        aedKnown: "Yes",
        aedNotKnown: "Not yet",
        aedNotePlaceholder: "in the clubhouse, the groundsman has the key",
        aedReminder: "Check that the AED is reachable in the evening and at the weekend.",
        aedOnDevice: "Your note stays on this iPhone and in your own backups.",
        aedLinkTitle: "AED map in the Záchranka app (Czechia)",
        aedUnanswered: "AED: not answered yet",
        collapseTitle: "Collapse on the pitch",
        collapseSummary: "What to do when someone collapses and does not respond.",
        collapseStepsHeading: "What to do",
        collapseCall: { "Call the emergency number: \($0)." },
        collapseSteps: ["If the person is not breathing normally, start chest compressions. If in doubt, start.", "Ask someone to bring an AED and use it as soon as it arrives.", "Gasping or slow, laboured breaths, open eyes or a short seizure-like spell do not rule out a cardiac arrest."],
        callButton: { "Call " + $0 + "" },
        collapseAEDHeading: "Before it happens",
        collapseWhy: ["FIFA Sudden Death Registry, 617 cases of sudden death or cardiac arrest in football (2014–2018, 95 % amateurs): with immediate CPR survival was 35 % when lay people did it, 50 % with trained staff and 85 % with trained staff and an AED; when CPR was delayed, one player survived (Egger et al., 2022, Br J Sports Med 56(2):80, doi:10.1136/bjsports-2020-102368).", "A meta-analysis of 28 non-randomised studies of cardiac arrest during sport linked a bystander being present, CPR by a bystander and an AED used by a bystander with better odds of survival (odds ratios 2.55, 3.84 and 5.25; Michelland et al., 2023, Eur Heart J 44:180–192, doi:10.1093/eurheartj/ehac586).", "A video analysis of 48 cardiac arrests during sport found open eyes, with a fixed gaze or rolled back, in all 8 videos where the face could be seen, and breathing movements or gasping in all 31 where the chest could be seen (Ungaro et al., 2026, Br J Sports Med 60:20–27, doi:10.1136/bjsports-2025-110275).", "The steps follow the 2025 adult basic life support guidelines of the Resuscitation Council UK, which cite the European Resuscitation Council Guidelines 2025: call for anyone who does not respond, start CPR when breathing is not normal or when in doubt, count gasping and slow, laboured breathing as signs of cardiac arrest, know that a short seizure-like spell can come at its start, and use an AED as soon as it is there (resus.org.uk). They are a short summary, not a first-aid course."],
        heartTitle: "Heart and sport after 35",
        heartSummary: "Warning signs, what the guidelines say about starting hard exercise, and what a watch cannot do.",
        heartWarningHeading: "Warning signs",
        heartWarning: "Chest pain or pressure, fainting, a pounding heart or unusual shortness of breath when you exercise are reasons to stop and see a doctor.",
        heartAgeHeading: "After 35",
        heartAge: "The 2020 ESC guidelines on sports cardiology say that people over 35 who are regularly active and at low or moderate risk need no restriction. People who are inactive or at higher risk and want to start high-intensity exercise should be examined first.",
        heartWatchHeading: "Your watch",
        heartWatch: "A watch is not a detector of heart events. Apple writes: \"Apple Watch cannot detect heart attacks\". Its irregular-rhythm notification usually checks while you are still, is not meant for people under 22 and does not catch every case.",
        heartWhy: ["FIFA Sudden Death Registry (617 cases, 2014–2018): in players over 35 the main cause was coronary artery disease (76 %) (Egger et al., 2022, doi:10.1136/bjsports-2020-102368).", "Among 63 cardiac arrests during sport in people aged 35 to 65, about a third had typical symptoms in the week before (Marijon et al., 2015, Circulation 131:1384–1391, doi:10.1161/CIRCULATIONAHA.114.011988).", "ESC guidelines on sports cardiology (Pelliccia et al., 2021, Eur Heart J 42(1):17–96, doi:10.1093/eurheartj/ehaa605): over 35, regularly active people at low or moderate risk need no restriction; symptoms that appear with exercise should lead to a new assessment.", "Apple Support: \"Apple Watch cannot detect heart attacks\" (support.apple.com/en-us/120276). Irregular-rhythm notification, 419,297 people, positive predictive value 0.84, not athletes and not during exercise (Perez et al., 2019, N Engl J Med, doi:10.1056/NEJMoa1901183).", "The advice to stop at a warning sign is the app's own precaution; the guideline names the new assessment."],
        recoveryTitle: "Recovery: what really works",
        recoverySummary: "What the research says about getting ready for the next session.",
        recoveryFirstHeading: "Sleep, food and time first",
        recoveryFirst: "Sleep, food, drink and the time between sessions come first. They cost nothing.",
        recoveryNothingHeading: "Nothing reliably speeds up performance",
        recoveryNothing: "Performance comes back with time (48–72 hours), sleep, food and drink. No method has been shown to bring it back faster reliably.",
        recoveryFeelHeading: "For soreness and the feeling of fatigue",
        recoveryFeel: "Massage, compression and water immersion helped. Stretching did not. This is about how you feel, not about faster recovery.",
        recoveryIceHeading: "Ice water and strength",
        recoveryIce: "Cold-water immersion used regularly right after strength training slowed strength gains. If you want strength, skip ice water right after the gym.",
        recoveryRollerHeading: "Foam roller",
        recoveryRoller: "A foam roller widened the range of movement about as much as stretching and did not reduce strength before exercise; after exercise muscle soreness was slightly lower. It is about the feeling, not about prevention or faster recovery.",
        recoveryWhy: ["A meta-analysis of 77 football studies: hamstring strength, physical performance and muscle soreness were still affected 72 hours after a match (Silva et al., 2018, doi:10.1007/s40279-017-0798-8). In 16 semi-professional players, strength took up to 72 hours and jump height 48 hours to come back, and the feeling of fatigue lasted 72 hours (Brownstein et al., 2017, doi:10.3389/fphys.2017.00831).", "A review of 39 studies in professional football and other team sports, up to 72 hours after matches: no recovery method was recommended for physical measures; ice water and massage were recommended for the feeling only (Querido et al., 2022, Int J Sports Physiol Perform, doi:10.1123/ijspp.2022-0038).", "A network meta-analysis in endurance athletes found no method better than passive rest; a sham bath was as good as the active methods (Jin et al., 2026, doi:10.3389/fspor.2026.1876924).", "Dupuy et al., 2018, 99 studies (Front Physiol 9:403, doi:10.3389/fphys.2018.00403): for muscle soreness massage (g −2.26), compression (−0.92) and water immersion (−0.47) helped, stretching did not (+0.15). The studies could not be blinded, looked at a single session and did not assess performance.", "Malta et al., 2021, 8 studies (Sports Med 51(1):161–174, doi:10.1007/s40279-020-01362-0): regular cold-water immersion with strength training reduced strength gains (SMD −0.60).", "Foam rolling: Konrad et al., 2022 (doi:10.1007/s00421-022-04927-1) found no difference in range of movement between stretching and rolling; Wiewelhove et al., 2019 (doi:10.3389/fphys.2019.00376) found about 4 % more flexibility before exercise without loss of strength and less soreness after exercise (g 0.47).", "Players trust the methods with the weakest evidence: they rated stretching the most effective recovery method, 4.4 out of 5 (Crowther et al., 2017, doi:10.1186/s13102-017-0071-3)."],
        gymIceNote: "If you want strength, skip ice water right after the gym.",
        ankleTitle: "After an ankle sprain",
        ankleSummary: "General information from two trials. It is not a plan for you.",
        ankleFoundHeading: "What the studies found",
        ankleFound: ["In 522 sportspeople aged 12–70 who had sprained an ankle, an 8-week balance programme done at home without supervision was followed by fewer new sprains: 22 % against 33 %.", "In another trial of 384 people after a sprain, new sprains happened in 15 % of those who wore a brace during sport for 12 months and in 27 % of those who did a training programme."],
        ankleRoutine: "Open the Ankle balance routine",
        ankleExamHeading: "A fresh sprain",
        ankleExam: "Have a fresh sprain examined by a doctor. This card gives no schedule for returning to play.",
        ankleWhy: ["Hupperets et al., 2009, randomised trial, 522 people after a sprain, results self-reported (doi:10.1136/bmj.b2684).", "Janssen et al., 2014, randomised trial, 384 people after a sprain, brace 15 % against training 27 % new sprains, relative risk 0.53 (0.29–0.97), results self-reported (doi:10.1136/bjsports-2013-092947).", "The advice to have a fresh sprain examined is the app's own precaution, not a finding of these trials."]
    )

    static let cs = SafetyStrings(
        footer: "Toto jsou obecné informace, ne lékařský názor. Při pochybnostech se zeptej lékaře.",
        whyTitle: "Proč?",
        libraryTitle: "Zdraví a bezpečnost",
        libraryIntro: "Obecné informace z veřejných zdrojů, ke čtení. Nic nediagnostikují ani neléčí a nikdy neříkají, že smíš hrát nebo trénovat.",
        levelQuestion: "Jaké máš příznaky?",
        levelCold: "Jen rýma",
        levelColdDetail: "Ucpaný nebo tekoucí nos, kýchání, bolest v krku.",
        levelWholeBody: "Příznaky v celém těle",
        levelWholeBodyDetail: "Horečka, zimnice, bolesti svalů, dušnost, tlak na hrudi, bušení srdce v klidu nebo silný kašel.",
        wholeBodyAdvice: "Příznaky v celém těle: netrénovat. S horečkou, příznaky na hrudi nebo bušením srdce jdi k lékaři.",
        stoppedToday: "Kontrola ukázala příznaky: dnes přestaň. Konsenzus v tom případě radí jít k lékaři.",
        testSessionReason: "Po nemoci zůstává plán lehký: aplikace nenabízí zápasovou zátěž ani těžkou jednotku, dokud neodpovíš na kartu o první jednotce.",
        illnessWhy: "Proč: konsenzus IOC o akutních respiračních nemocech u sportovců (Schwellnus a kol., 2022, Br J Sports Med 56:1066–1088, doi:10.1136/bjsports-2022-105759) odlišuje lehkou infekci horních cest od nemoci s příznaky v celém těle. Pro lehkou infekci popisuje vlastní test, až v klidu nezbývají příznaky: první jednotku na 60–70 % obvyklé intenzity, kontrolu po 10–20 minutách a znovu po 24 hodinách podle výše uvedených příznaků a návštěvu lékaře, když se některý objeví. U nemoci s příznaky v celém těle má návrat vést lékař. Je to konsenzus expertů: autoři sami píšou, že pro taková rozhodnutí je málo výzkumu, a postup nebyl ověřen. Že nabídka po 14 dnech bez odpovědi vyprší, je naše vlastní volba.",
        offerTitle: "První jednotka po nemoci",
        offerBody: "Pro lehkou infekci nosu a krku popisuje konsenzus vlastní test, až v klidu nezbývají žádné příznaky: první jednotku na 60–70 % obvyklé intenzity a kontrolu, jak se cítíš, po 10–20 minutách a znovu po 24 hodinách. S dlouhodobou nemocí, která není dobře zvládnutá, chce napřed souhlas lékaře. Dokud neodpovíš, zůstává plán lehký. Test můžeš vynechat.",
        offerBodyWholeBody: "Po nemoci s horečkou nebo jinými příznaky v celém těle má podle konsenzu návrat k tréninku vést lékař nebo jiný zdravotník. Vlastní test na 60–70 % obvyklé intenzity s kontrolou po 10–20 minutách a znovu po 24 hodinách je popsaný pro lehké infekce nosu a krku. Dokud neodpovíš, zůstává plán lehký. Test můžeš vynechat.",
        offerStart: "Testovací jednotka je za mnou",
        offerDecline: "Testovací jednotku vynechat",
        shortCheckTitle: "Kontrola po 10–20 minutách",
        shortCheckBody: "Objevila se velká únava, dušnost, bolest nebo tlak na hrudi, závrať, bušení srdce, bolest svalů nebo kloubů, větší námaha než obvykle při stejné práci, nebo se prostě necítíš dobře?",
        checkClear: "Nic z toho",
        checkSymptoms: "Něco ze seznamu",
        symptomsAnswer: "Dnes přestaň. Konsenzus radí jít k lékaři, když se některý z těchto příznaků objeví.",
        dayCheckTitle: "Kontrola po 24 hodinách",
        dayCheckBody: "Projdi znovu stejný seznam a všimni si i velmi tmavé moči.",
        dayWaiting: "Další kontrola přijde 24 hodin po testovací jednotce.",
        aedHeading: "AED u tohoto hřiště",
        aedQuestion: "Víš, kde je u tohoto hřiště nejbližší AED?",
        aedKnown: "Ano",
        aedNotKnown: "Zatím ne",
        aedNotePlaceholder: "v klubovně, klíče má správce",
        aedReminder: "Ověř si, že je AED dostupný i večer a o víkendu.",
        aedOnDevice: "Poznámka zůstává v tomto iPhonu a ve tvých zálohách.",
        aedLinkTitle: "Mapa AED v aplikaci Záchranka",
        aedUnanswered: "AED: zatím nezodpovězeno",
        collapseTitle: "Kolaps na hřišti",
        collapseSummary: "Co dělat, když se někdo zhroutí a nereaguje.",
        collapseStepsHeading: "Co dělat",
        collapseCall: { "Volej tísňovou linku: \($0)." },
        collapseSteps: ["Když nedýchá normálně, začni stlačovat hrudník. Při pochybnosti začni taky.", "Ať někdo přinese AED; použijte ho hned, jak dorazí.", "Lapavé nebo pomalé, namáhavé dechy, otevřené oči ani krátké křeče zástavu srdce nevylučují."],
        callButton: { "Volat " + $0 + "" },
        collapseAEDHeading: "Než se to stane",
        collapseWhy: ["Registr FIFA Sudden Death Registry, 617 případů náhlé smrti nebo zástavy srdce ve fotbale (2014–2018, 95 % amatéři): při okamžité KPR přežilo 35 %, když ji dělali laici, 50 % u vyškoleného personálu a 85 % u vyškoleného personálu s AED; při opožděné KPR přežil jediný hráč (Egger a kol., 2022, Br J Sports Med 56(2):80, doi:10.1136/bjsports-2020-102368).", "Metaanalýza 28 nerandomizovaných studií zástavy srdce při sportu spojila přítomnost svědka, laickou KPR a AED použitý svědkem s vyšší šancí na přežití (poměry šancí 2,55, 3,84 a 5,25; Michelland a kol., 2023, Eur Heart J 44:180–192, doi:10.1093/eurheartj/ehac586).", "Videoanalýza 48 zástav srdce při sportu našla otevřené oči, s pevným pohledem nebo obrácené v sloup, ve všech 8 videích, kde byl vidět obličej, a dýchací pohyby nebo lapavé dechy ve všech 31, kde byl vidět hrudník (Ungaro a kol., 2026, Br J Sports Med 60:20–27, doi:10.1136/bjsports-2025-110275).", "Kroky se drží doporučení pro základní resuscitaci dospělých britské Resuscitation Council UK z roku 2025, která vycházejí z doporučení Evropské resuscitační rady 2025: volat u každého, kdo nereaguje, začít resuscitaci, když nedýchá normálně nebo při pochybnosti, lapavé a pomalé, namáhavé dechy brát jako známku zástavy srdce, počítat s tím, že na začátku mohou být krátké křeče, a AED použít hned, jak je na místě (resus.org.uk). Je to krátké shrnutí, ne kurz první pomoci."],
        heartTitle: "Srdce a sport po 35",
        heartSummary: "Varovné příznaky, co říkají doporučení o začátku náročného cvičení a co hodinky neumějí.",
        heartWarningHeading: "Varovné příznaky",
        heartWarning: "Bolest nebo tlak na hrudi, mdloba, bušení srdce nebo nezvyklá dušnost při pohybu jsou důvod přestat a jít k lékaři.",
        heartAgeHeading: "Po 35",
        heartAge: "Doporučení ESC z roku 2020 o sportovní kardiologii říkají, že lidé nad 35 let, kteří se pravidelně hýbou a mají nízké nebo střední riziko, nepotřebují žádné omezení. Lidé, kteří se nehýbou nebo mají vyšší riziko a chtějí začít s intenzivním cvičením, mají jít nejdřív na vyšetření.",
        heartWatchHeading: "Tvoje hodinky",
        heartWatch: "Hodinky nejsou detektor srdečních příhod. Apple píše: „Apple Watch cannot detect heart attacks“. Upozornění na nepravidelný rytmus měří obvykle v klidu, není určené lidem do 22 let a nezachytí všechny případy.",
        heartWhy: ["Registr FIFA Sudden Death Registry (617 případů, 2014–2018): u hráčů nad 35 let byla hlavní příčinou ischemická choroba srdeční (76 %) (Egger a kol., 2022, doi:10.1136/bjsports-2020-102368).", "Z 63 zástav srdce při sportu u lidí ve věku 35 až 65 let měla asi třetina typické příznaky v týdnu před ní (Marijon a kol., 2015, Circulation 131:1384–1391, doi:10.1161/CIRCULATIONAHA.114.011988).", "Doporučení ESC o sportovní kardiologii (Pelliccia a kol., 2021, Eur Heart J 42(1):17–96, doi:10.1093/eurheartj/ehaa605): nad 35 let nepotřebují pravidelně aktivní lidé s nízkým nebo středním rizikem žádné omezení; příznaky, které se objeví při zátěži, mají vést k novému vyšetření.", "Apple Support: „Apple Watch cannot detect heart attacks“ (support.apple.com/en-us/120276). Upozornění na nepravidelný rytmus, 419 297 lidí, pozitivní prediktivní hodnota 0,84, ne sportovci a ne při zátěži (Perez a kol., 2019, N Engl J Med, doi:10.1056/NEJMoa1901183).", "Rada přestat při varovném příznaku je vlastní opatrnost aplikace; doporučení uvádí nové vyšetření."],
        recoveryTitle: "Regenerace: co opravdu funguje",
        recoverySummary: "Co říká výzkum o přípravě na další jednotku.",
        recoveryFirstHeading: "Nejdřív spánek, jídlo a čas",
        recoveryFirst: "Na prvním místě je spánek, jídlo, pití a čas mezi jednotkami. Nestojí nic.",
        recoveryNothingHeading: "Nic spolehlivě výkon neurychlí",
        recoveryNothing: "Výkon se vrací s časem (48–72 hodin), spánkem, jídlem a pitím. U žádné metody se neprokázalo, že ho spolehlivě vrátí rychleji.",
        recoveryFeelHeading: "Na bolest svalů a pocit únavy",
        recoveryFeel: "Pomohla masáž, komprese a ponoření do vody. Strečink ne. Jde o to, jak se cítíš, ne o rychlejší zotavení.",
        recoveryIceHeading: "Ledová voda a síla",
        recoveryIce: "Ledová voda používaná pravidelně hned po silovém tréninku zpomalila nárůst síly. Když chceš sílu, ledovou vodu hned po posilovně vynech.",
        recoveryRollerHeading: "Pěnový válec",
        recoveryRoller: "Pěnový válec zvětšil rozsah pohybu zhruba jako strečink a před výkonem neubral sílu; po výkonu byla bolest svalů o něco nižší. Jde o pocit, ne o prevenci ani rychlejší zotavení.",
        recoveryWhy: ["Metaanalýza 77 fotbalových studií: síla hamstringů, fyzický výkon a bolest svalů byly ovlivněné ještě 72 hodin po zápase (Silva a kol., 2018, doi:10.1007/s40279-017-0798-8). U 16 poloprofesionálních hráčů se síla vracela až 72 hodin a výška výskoku 48 hodin, pocit únavy trval 72 hodin (Brownstein a kol., 2017, doi:10.3389/fphys.2017.00831).", "Přehled 39 studií z profesionálního fotbalu a dalších týmových sportů do 72 hodin po zápase: žádná regenerační metoda nedostala doporučení pro fyzické ukazatele; ledová voda a masáž jen pro pocit (Querido a kol., 2022, Int J Sports Physiol Perform, doi:10.1123/ijspp.2022-0038).", "Síťová metaanalýza u vytrvalců nenašla žádnou metodu lepší než pasivní odpočinek; fiktivní (sham) lázeň byla stejně dobrá jako aktivní metody (Jin a kol., 2026, doi:10.3389/fspor.2026.1876924).", "Dupuy a kol., 2018, 99 studií (Front Physiol 9:403, doi:10.3389/fphys.2018.00403): na bolest svalů pomohla masáž (g −2,26), komprese (−0,92) a ponoření do vody (−0,47), strečink ne (+0,15). Studie nešlo zaslepit, sledovaly jedno sezení a nehodnotily výkon.", "Malta a kol., 2021, 8 studií (Sports Med 51(1):161–174, doi:10.1007/s40279-020-01362-0): pravidelná ledová voda spolu se silovým tréninkem snížila nárůst síly (SMD −0,60).", "Pěnový válec: Konrad a kol., 2022 (doi:10.1007/s00421-022-04927-1) nenašli rozdíl v rozsahu pohybu mezi strečinkem a válcem; Wiewelhove a kol., 2019 (doi:10.3389/fphys.2019.00376) našli o asi 4 % větší ohebnost před výkonem bez ztráty síly a menší bolest svalů po výkonu (g 0,47).", "Hráči věří metodám s nejslabšími důkazy: strečink ohodnotili jako nejúčinnější regeneraci, 4,4 z 5 (Crowther a kol., 2017, doi:10.1186/s13102-017-0071-3)."],
        gymIceNote: "Když chceš sílu, ledovou vodu hned po posilovně vynech.",
        ankleTitle: "Po podvrtnutí kotníku",
        ankleSummary: "Obecné informace ze dvou studií. Není to plán pro tebe.",
        ankleFoundHeading: "Co studie zjistily",
        ankleFound: ["U 522 sportovců ve věku 12–70 let po podvrtnutí kotníku následovalo po 8 týdnech balančního programu doma bez dohledu méně nových podvrtnutí: 22 % proti 33 %.", "V jiné studii s 384 lidmi po podvrtnutí došlo k novému podvrtnutí u 15 % těch, kdo 12 měsíců nosili při sportu ortézu, a u 27 % těch, kdo dělali tréninkový program."],
        ankleRoutine: "Otevřít rutinu Rovnováha kotníku",
        ankleExamHeading: "Čerstvé podvrtnutí",
        ankleExam: "Nech si čerstvé podvrtnutí prohlédnout lékařem. Tato karta nedává žádný plán návratu ke hře.",
        ankleWhy: ["Hupperets a kol., 2009, randomizovaná studie, 522 lidí po podvrtnutí, výsledky z vlastního hlášení (doi:10.1136/bmj.b2684).", "Janssen a kol., 2014, randomizovaná studie, 384 lidí po podvrtnutí, ortéza 15 % proti tréninku 27 % nových podvrtnutí, relativní riziko 0,53 (0,29–0,97), výsledky z vlastního hlášení (doi:10.1136/bjsports-2013-092947).", "Rada nechat si čerstvé podvrtnutí prohlédnout je vlastní opatrnost aplikace, ne zjištění těchto studií."]
    )

    static let de = SafetyStrings(
        footer: "Das sind allgemeine Informationen, keine ärztliche Meinung. Wenn du unsicher bist, frag eine Ärztin oder einen Arzt.",
        whyTitle: "Warum?",
        libraryTitle: "Gesundheit und Sicherheit",
        libraryIntro: "Allgemeine Informationen aus öffentlichen Quellen zum Lesen. Sie diagnostizieren und behandeln nichts und sagen nie, dass du spielen oder trainieren darfst.",
        levelQuestion: "Welche Symptome hast du?",
        levelCold: "Nur eine Erkältung",
        levelColdDetail: "Verstopfte oder laufende Nase, Niesen, Halsschmerzen.",
        levelWholeBody: "Symptome im ganzen Körper",
        levelWholeBodyDetail: "Fieber, Schüttelfrost, Muskelschmerzen, Atemnot, Druck auf der Brust, Herzklopfen in Ruhe oder starker Husten.",
        wholeBodyAdvice: "Symptome im ganzen Körper: kein Training. Bei Fieber, Brustbeschwerden oder Herzklopfen geh zum Arzt.",
        stoppedToday: "Ein Check hat Symptome ergeben: für heute Schluss. Der Konsens rät in diesem Fall, zum Arzt zu gehen.",
        testSessionReason: "Nach einer Krankheit bleibt der Plan leicht: Die App schlägt keine Spielbelastung und keine harte Einheit vor, bis du die Karte zur ersten Einheit beantwortet hast.",
        illnessWhy: "Warum: Das IOC-Konsensus-Statement zu akuten Atemwegserkrankungen bei Sportlern (Schwellnus et al., 2022, Br J Sports Med 56:1066–1088, doi:10.1136/bjsports-2022-105759) unterscheidet einen leichten Infekt der oberen Atemwege von einer Krankheit mit Symptomen im ganzen Körper. Für einen leichten Infekt beschreibt es einen Selbsttest, sobald in Ruhe keine Symptome mehr da sind: eine erste Einheit mit 60–70 % der üblichen Intensität, einen Check nach 10–20 Minuten und nochmals nach 24 Stunden anhand der obigen Symptome und den Gang zum Arzt, wenn eines davon auftritt. Bei einer Krankheit mit Symptomen im ganzen Körper soll die Rückkehr ärztlich begleitet werden. Es ist ein Expertenkonsens: Die Autoren schreiben selbst, dass es für solche Entscheidungen wenig Forschung gibt, und das Vorgehen ist nicht validiert. Dass ein unbeantwortetes Angebot nach 14 Tagen verfällt, ist unsere eigene Wahl.",
        offerTitle: "Erste Einheit nach der Krankheit",
        offerBody: "Für einen leichten Infekt von Nase und Hals beschreibt der Konsens einen Selbsttest, sobald in Ruhe keine Symptome mehr da sind: eine erste Einheit mit 60–70 % deiner üblichen Intensität, mit einem Check, wie du dich fühlst, nach 10–20 Minuten und nochmals nach 24 Stunden. Bei einer chronischen Krankheit, die nicht gut eingestellt ist, verlangt er vorher eine ärztliche Freigabe. Bis du antwortest, bleibt der Plan leicht. Du kannst den Test überspringen.",
        offerBodyWholeBody: "Nach einer Krankheit mit Fieber oder anderen Symptomen im ganzen Körper soll die Rückkehr ins Training laut Konsens ärztlich oder von einer anderen medizinischen Fachperson begleitet werden. Der Selbsttest mit 60–70 % deiner üblichen Intensität, mit einem Check nach 10–20 Minuten und nochmals nach 24 Stunden, ist für leichte Infekte von Nase und Hals beschrieben. Bis du antwortest, bleibt der Plan leicht. Du kannst den Test überspringen.",
        offerStart: "Ich habe die Testeinheit gemacht",
        offerDecline: "Testeinheit überspringen",
        shortCheckTitle: "Check nach 10–20 Minuten",
        shortCheckBody: "Hast du starke Müdigkeit, Atemnot, Brustschmerzen oder Druck auf der Brust, Schwindel, Herzklopfen, Muskel- oder Gelenkschmerzen, eine größere Anstrengung als sonst bei gleicher Arbeit oder einfach ein schlechtes Gefühl bemerkt?",
        checkClear: "Nichts davon",
        checkSymptoms: "Etwas aus der Liste",
        symptomsAnswer: "Für heute Schluss. Der Konsens rät, zum Arzt zu gehen, wenn eines dieser Symptome auftritt.",
        dayCheckTitle: "Check nach 24 Stunden",
        dayCheckBody: "Geh dieselbe Liste noch einmal durch und achte auch auf sehr dunklen Urin.",
        dayWaiting: "Der nächste Check kommt 24 Stunden nach der Testeinheit.",
        aedHeading: "AED an diesem Platz",
        aedQuestion: "Weißt du, wo der nächste AED an diesem Platz ist?",
        aedKnown: "Ja",
        aedNotKnown: "Noch nicht",
        aedNotePlaceholder: "im Vereinsheim, der Platzwart hat den Schlüssel",
        aedReminder: "Prüfe, ob der AED abends und am Wochenende erreichbar ist.",
        aedOnDevice: "Deine Notiz bleibt auf diesem iPhone und in deinen eigenen Backups.",
        aedLinkTitle: "AED-Karte in der Záchranka-App (Tschechien)",
        aedUnanswered: "AED: noch nicht beantwortet",
        collapseTitle: "Kollaps auf dem Platz",
        collapseSummary: "Was zu tun ist, wenn jemand zusammenbricht und nicht reagiert.",
        collapseStepsHeading: "Was tun",
        collapseCall: { "Ruf den Notruf: \($0)." },
        collapseSteps: ["Atmet die Person nicht normal, beginne mit der Herzdruckmassage. Im Zweifel beginne.", "Lass jemanden einen AED holen und setzt ihn ein, sobald er da ist.", "Schnappatmung oder langsame, mühsame Atemzüge, offene Augen oder ein kurzer Krampf schließen einen Herzstillstand nicht aus."],
        callButton: { "" + $0 + " anrufen" },
        collapseAEDHeading: "Bevor es passiert",
        collapseWhy: ["FIFA Sudden Death Registry, 617 Fälle von plötzlichem Tod oder Herzstillstand im Fußball (2014–2018, 95 % Amateure): Mit sofortiger Wiederbelebung überlebten 35 %, wenn Laien sie durchführten, 50 % mit geschultem Personal und 85 % mit geschultem Personal und AED; bei verzögerter Wiederbelebung überlebte ein Spieler (Egger et al., 2022, Br J Sports Med 56(2):80, doi:10.1136/bjsports-2020-102368).", "Eine Metaanalyse von 28 nicht randomisierten Studien zum Herzstillstand beim Sport verband einen anwesenden Zeugen, Wiederbelebung durch Umstehende und einen von Umstehenden eingesetzten AED mit besseren Überlebenschancen (Odds Ratios 2,55, 3,84 und 5,25; Michelland et al., 2023, Eur Heart J 44:180–192, doi:10.1093/eurheartj/ehac586).", "Eine Videoanalyse von 48 Herzstillständen beim Sport fand in allen 8 Videos mit sichtbarem Gesicht offene Augen mit starrem oder verdrehtem Blick und in allen 31 mit sichtbarem Brustkorb Atembewegungen oder Schnappatmung (Ungaro et al., 2026, Br J Sports Med 60:20–27, doi:10.1136/bjsports-2025-110275).", "Die Schritte folgen den Leitlinien 2025 des Resuscitation Council UK zur Basisreanimation Erwachsener, die sich auf die Leitlinien 2025 des European Resuscitation Council stützen: bei jeder Person anrufen, die nicht reagiert, mit der Wiederbelebung beginnen, wenn sie nicht normal atmet oder im Zweifel, Schnappatmung und langsame, mühsame Atmung als Zeichen eines Herzstillstands werten, damit rechnen, dass am Anfang ein kurzer Krampf auftreten kann, und einen AED einsetzen, sobald er da ist (resus.org.uk). Sie sind eine kurze Zusammenfassung, kein Erste-Hilfe-Kurs."],
        heartTitle: "Herz und Sport nach 35",
        heartSummary: "Warnzeichen, was die Leitlinien zum Beginn von hartem Training sagen und was eine Uhr nicht kann.",
        heartWarningHeading: "Warnzeichen",
        heartWarning: "Brustschmerzen oder Druck auf der Brust, Ohnmacht, Herzklopfen oder ungewohnte Atemnot beim Sport sind ein Grund, aufzuhören und zum Arzt zu gehen.",
        heartAgeHeading: "Nach 35",
        heartAge: "Die ESC-Leitlinien 2020 zur Sportkardiologie sagen, dass Menschen über 35, die regelmäßig aktiv sind und ein niedriges oder mittleres Risiko haben, keine Einschränkung brauchen. Wer inaktiv ist oder ein höheres Risiko hat und mit intensivem Training beginnen will, sollte zuerst untersucht werden.",
        heartWatchHeading: "Deine Uhr",
        heartWatch: "Eine Uhr ist kein Detektor für Herzereignisse. Apple schreibt: „Apple Watch cannot detect heart attacks“. Die Benachrichtigung über einen unregelmäßigen Rhythmus prüft meist in Ruhe, ist nicht für Menschen unter 22 Jahren gedacht und erfasst nicht jeden Fall.",
        heartWhy: ["FIFA Sudden Death Registry (617 Fälle, 2014–2018): Bei Spielern über 35 war die Hauptursache die koronare Herzkrankheit (76 %) (Egger et al., 2022, doi:10.1136/bjsports-2020-102368).", "Von 63 Herzstillständen beim Sport bei 35- bis 65-Jährigen hatte etwa ein Drittel in der Woche davor typische Symptome (Marijon et al., 2015, Circulation 131:1384–1391, doi:10.1161/CIRCULATIONAHA.114.011988).", "ESC-Leitlinien zur Sportkardiologie (Pelliccia et al., 2021, Eur Heart J 42(1):17–96, doi:10.1093/eurheartj/ehaa605): Über 35 brauchen regelmäßig aktive Menschen mit niedrigem oder mittlerem Risiko keine Einschränkung; Symptome, die bei Belastung auftreten, sollen zu einer neuen Abklärung führen.", "Apple Support: „Apple Watch cannot detect heart attacks“ (support.apple.com/en-us/120276). Benachrichtigung über unregelmäßigen Rhythmus, 419.297 Personen, positiver Vorhersagewert 0,84, keine Sportler und nicht während Belastung (Perez et al., 2019, N Engl J Med, doi:10.1056/NEJMoa1901183).", "Der Rat, bei einem Warnzeichen aufzuhören, ist die eigene Vorsichtsmaßnahme der App; die Leitlinie nennt die neue Abklärung."],
        recoveryTitle: "Erholung: was wirklich hilft",
        recoverySummary: "Was die Forschung zur Vorbereitung auf die nächste Einheit sagt.",
        recoveryFirstHeading: "Zuerst Schlaf, Essen und Zeit",
        recoveryFirst: "Schlaf, Essen, Trinken und die Zeit zwischen den Einheiten kommen zuerst. Sie kosten nichts.",
        recoveryNothingHeading: "Nichts beschleunigt die Leistung zuverlässig",
        recoveryNothing: "Die Leistung kommt mit Zeit (48–72 Stunden), Schlaf, Essen und Trinken zurück. Für keine Methode wurde gezeigt, dass sie sie zuverlässig schneller zurückbringt.",
        recoveryFeelHeading: "Bei Muskelkater und Müdigkeitsgefühl",
        recoveryFeel: "Massage, Kompression und Wasserimmersion halfen. Dehnen nicht. Es geht darum, wie du dich fühlst, nicht um schnellere Erholung.",
        recoveryIceHeading: "Eiswasser und Kraft",
        recoveryIce: "Regelmäßig angewendetes Eiswasser direkt nach dem Krafttraining bremste den Kraftzuwachs. Wenn du Kraft willst, lass das Eiswasser direkt nach dem Krafttraining weg.",
        recoveryRollerHeading: "Faszienrolle",
        recoveryRoller: "Eine Faszienrolle vergrößerte die Beweglichkeit etwa so wie Dehnen und verringerte vor der Belastung die Kraft nicht; nach der Belastung war der Muskelkater etwas geringer. Es geht um das Gefühl, nicht um Vorbeugung oder schnellere Erholung.",
        recoveryWhy: ["Eine Metaanalyse von 77 Fußballstudien: Kraft der Oberschenkelbeuger, körperliche Leistung und Muskelkater waren 72 Stunden nach einem Spiel noch beeinträchtigt (Silva et al., 2018, doi:10.1007/s40279-017-0798-8). Bei 16 halbprofessionellen Spielern brauchte die Kraft bis zu 72 Stunden und die Sprunghöhe 48 Stunden, das Müdigkeitsgefühl hielt 72 Stunden an (Brownstein et al., 2017, doi:10.3389/fphys.2017.00831).", "Übersicht über 39 Studien aus dem Profifußball und anderen Mannschaftssportarten bis 72 Stunden nach Spielen: Keine Erholungsmethode wurde für körperliche Messwerte empfohlen; Eiswasser und Massage nur für das Gefühl (Querido et al., 2022, Int J Sports Physiol Perform, doi:10.1123/ijspp.2022-0038).", "Eine Netzwerk-Metaanalyse bei Ausdauersportlern fand keine Methode, die besser war als passive Ruhe; ein Scheinbad war so gut wie die aktiven Methoden (Jin et al., 2026, doi:10.3389/fspor.2026.1876924).", "Dupuy et al., 2018, 99 Studien (Front Physiol 9:403, doi:10.3389/fphys.2018.00403): Bei Muskelkater halfen Massage (g −2,26), Kompression (−0,92) und Wasserimmersion (−0,47), Dehnen nicht (+0,15). Die Studien konnten nicht verblindet werden, betrachteten eine einzelne Einheit und bewerteten die Leistung nicht.", "Malta et al., 2021, 8 Studien (Sports Med 51(1):161–174, doi:10.1007/s40279-020-01362-0): Regelmäßiges Eiswasser zusammen mit Krafttraining verringerte den Kraftzuwachs (SMD −0,60).", "Faszienrolle: Konrad et al., 2022 (doi:10.1007/s00421-022-04927-1) fanden keinen Unterschied in der Beweglichkeit zwischen Dehnen und Rollen; Wiewelhove et al., 2019 (doi:10.3389/fphys.2019.00376) fanden etwa 4 % mehr Beweglichkeit vor der Belastung ohne Kraftverlust und weniger Muskelkater danach (g 0,47).", "Spieler vertrauen den Methoden mit der schwächsten Evidenz: Sie bewerteten Dehnen als wirksamste Erholungsmethode, 4,4 von 5 (Crowther et al., 2017, doi:10.1186/s13102-017-0071-3)."],
        gymIceNote: "Wenn du Kraft willst, lass das Eiswasser direkt nach dem Krafttraining weg.",
        ankleTitle: "Nach einem Umknicken des Sprunggelenks",
        ankleSummary: "Allgemeine Informationen aus zwei Studien. Es ist kein Plan für dich.",
        ankleFoundHeading: "Was die Studien fanden",
        ankleFound: ["Bei 522 Sportlern im Alter von 12–70 Jahren nach einem Umknicken folgten auf ein 8-wöchiges Gleichgewichtsprogramm zu Hause ohne Aufsicht weniger neue Verletzungen: 22 % gegenüber 33 %.", "In einer anderen Studie mit 384 Personen nach einem Umknicken kam es bei 15 % derjenigen, die 12 Monate beim Sport eine Orthese trugen, und bei 27 % derjenigen, die ein Trainingsprogramm machten, zu einem erneuten Umknicken."],
        ankleRoutine: "Routine „Sprunggelenk-Balance“ öffnen",
        ankleExamHeading: "Ein frisches Umknicken",
        ankleExam: "Lass ein frisches Umknicken von einer Ärztin oder einem Arzt untersuchen. Diese Karte gibt keinen Zeitplan für die Rückkehr zum Spiel.",
        ankleWhy: ["Hupperets et al., 2009, randomisierte Studie, 522 Personen nach einem Umknicken, Ergebnisse selbst berichtet (doi:10.1136/bmj.b2684).", "Janssen et al., 2014, randomisierte Studie, 384 Personen nach einem Umknicken, Orthese 15 % gegenüber Training 27 % neue Verletzungen, relatives Risiko 0,53 (0,29–0,97), Ergebnisse selbst berichtet (doi:10.1136/bjsports-2013-092947).", "Der Rat, ein frisches Umknicken untersuchen zu lassen, ist die eigene Vorsichtsmaßnahme der App, kein Befund dieser Studien."]
    )

    static let fr = SafetyStrings(
        footer: "Ce sont des informations générales, pas un avis médical. Si tu as un doute, demande à un médecin.",
        whyTitle: "Pourquoi ?",
        libraryTitle: "Santé et sécurité",
        libraryIntro: "Informations générales issues de sources publiques, à lire. Elles ne diagnostiquent ni ne soignent rien et ne disent jamais que tu peux jouer ou t'entraîner.",
        levelQuestion: "Quels sont tes symptômes ?",
        levelCold: "Seulement un rhume",
        levelColdDetail: "Nez bouché ou qui coule, éternuements, mal de gorge.",
        levelWholeBody: "Symptômes dans tout le corps",
        levelWholeBodyDetail: "Fièvre, frissons, douleurs musculaires, essoufflement, pression sur la poitrine, cœur qui bat fort au repos ou forte toux.",
        wholeBodyAdvice: "Symptômes dans tout le corps : pas d'entraînement. En cas de fièvre, de symptômes à la poitrine ou de cœur qui bat fort, consulte un médecin.",
        stoppedToday: "Un contrôle a relevé des symptômes : arrête pour aujourd'hui. Le consensus conseille dans ce cas de consulter un médecin.",
        testSessionReason: "Après une maladie, le plan reste léger : l'appli ne propose ni charge de match ni séance dure tant que tu n'as pas répondu à la carte sur la première séance.",
        illnessWhy: "Pourquoi : le consensus du CIO sur les maladies respiratoires aiguës chez les sportifs (Schwellnus et al., 2022, Br J Sports Med 56:1066–1088, doi:10.1136/bjsports-2022-105759) distingue une infection légère des voies respiratoires hautes d'une maladie avec des symptômes dans tout le corps. Pour une infection légère, il décrit un auto-test une fois qu'il ne reste aucun symptôme au repos : une première séance à 60–70 % de l'intensité habituelle, un contrôle après 10–20 minutes puis après 24 heures d'après les symptômes ci-dessus, et une consultation médicale si l'un d'eux apparaît. Pour une maladie avec des symptômes dans tout le corps, la reprise doit être suivie par un médecin. C'est un consensus d'experts : ses auteurs écrivent eux-mêmes que peu de recherches étayent ces décisions, et la procédure n'a pas été validée. Que l'offre sans réponse expire après 14 jours est notre propre choix.",
        offerTitle: "Première séance après ta maladie",
        offerBody: "Pour une infection légère du nez et de la gorge, le consensus décrit un auto-test une fois qu'il ne reste aucun symptôme au repos : une première séance à 60–70 % de ton intensité habituelle, avec un contrôle de ton état après 10–20 minutes puis après 24 heures. Avec une maladie chronique mal contrôlée, il demande d'abord l'accord d'un médecin. Tant que tu n'as pas répondu, le plan reste léger. Tu peux ignorer le test.",
        offerBodyWholeBody: "Après une maladie avec fièvre ou d'autres symptômes dans tout le corps, le consensus dit que la reprise de l'entraînement doit être suivie par un médecin ou un autre professionnel de santé. L'auto-test à 60–70 % de ton intensité habituelle, avec un contrôle après 10–20 minutes puis après 24 heures, est décrit pour les infections légères du nez et de la gorge. Tant que tu n'as pas répondu, le plan reste léger. Tu peux ignorer le test.",
        offerStart: "J'ai fait la séance test",
        offerDecline: "Ignorer la séance test",
        shortCheckTitle: "Contrôle après 10–20 minutes",
        shortCheckBody: "As-tu remarqué une forte fatigue, un essoufflement, une douleur ou une pression à la poitrine, un vertige, un cœur qui bat fort, des douleurs musculaires ou articulaires, un effort plus dur que d'habitude pour le même travail, ou simplement que tu ne te sens pas bien ?",
        checkClear: "Rien de tout cela",
        checkSymptoms: "Quelque chose de la liste",
        symptomsAnswer: "Arrête pour aujourd'hui. Le consensus conseille de consulter un médecin dès qu'un de ces symptômes apparaît.",
        dayCheckTitle: "Contrôle après 24 heures",
        dayCheckBody: "Repasse la même liste, et regarde aussi si l'urine est très foncée.",
        dayWaiting: "Le prochain contrôle vient 24 heures après la séance test.",
        aedHeading: "DAE à ce terrain",
        aedQuestion: "Sais-tu où se trouve le défibrillateur (DAE) le plus proche de ce terrain ?",
        aedKnown: "Oui",
        aedNotKnown: "Pas encore",
        aedNotePlaceholder: "au club-house, le gardien a la clé",
        aedReminder: "Vérifie que le défibrillateur est accessible le soir et le week-end.",
        aedOnDevice: "Ta note reste sur cet iPhone et dans tes propres sauvegardes.",
        aedLinkTitle: "Carte des DAE dans l'appli Záchranka (Tchéquie)",
        aedUnanswered: "DAE : pas encore répondu",
        collapseTitle: "Malaise sur le terrain",
        collapseSummary: "Que faire quand quelqu'un s'effondre et ne réagit pas.",
        collapseStepsHeading: "Que faire",
        collapseCall: { "Appelle le numéro d'urgence : \($0)." },
        collapseSteps: ["Si la personne ne respire pas normalement, commence les compressions thoraciques. Dans le doute, commence.", "Demande à quelqu'un d'apporter un DAE et utilisez-le dès qu'il arrive.", "Des respirations agoniques ou lentes et difficiles, des yeux ouverts ou de brèves convulsions n'excluent pas un arrêt cardiaque."],
        callButton: { "Appeler le " + $0 + "" },
        collapseAEDHeading: "Avant que cela arrive",
        collapseWhy: ["FIFA Sudden Death Registry, 617 cas de mort subite ou d'arrêt cardiaque dans le football (2014–2018, 95 % d'amateurs) : avec une réanimation immédiate, la survie était de 35 % quand des non-professionnels la faisaient, 50 % avec du personnel formé et 85 % avec du personnel formé et un DAE ; quand la réanimation était retardée, un seul joueur a survécu (Egger et al., 2022, Br J Sports Med 56(2):80, doi:10.1136/bjsports-2020-102368).", "Une méta-analyse de 28 études non randomisées sur l'arrêt cardiaque pendant le sport a associé la présence d'un témoin, la réanimation par un témoin et un DAE utilisé par un témoin à de meilleures chances de survie (rapports de cotes 2,55, 3,84 et 5,25 ; Michelland et al., 2023, Eur Heart J 44:180–192, doi:10.1093/eurheartj/ehac586).", "Une analyse vidéo de 48 arrêts cardiaques pendant le sport a trouvé des yeux ouverts, au regard fixe ou révulsés, dans les 8 vidéos où le visage était visible, et des mouvements respiratoires ou des respirations agoniques dans les 31 où le thorax était visible (Ungaro et al., 2026, Br J Sports Med 60:20–27, doi:10.1136/bjsports-2025-110275).", "Les étapes suivent les recommandations 2025 du Resuscitation Council UK sur la réanimation de base de l'adulte, qui s'appuient sur celles du Conseil européen de réanimation 2025 : appeler pour toute personne qui ne répond pas, commencer la réanimation si elle ne respire pas normalement ou dans le doute, considérer les respirations agoniques ou lentes et difficiles comme des signes d'arrêt cardiaque, savoir que de brèves convulsions peuvent survenir au début, et utiliser un DAE dès qu'il est là (resus.org.uk). C'est un bref résumé, pas une formation aux premiers secours."],
        heartTitle: "Cœur et sport après 35 ans",
        heartSummary: "Signes d'alerte, ce que disent les recommandations avant de commencer un effort intense, et ce qu'une montre ne sait pas faire.",
        heartWarningHeading: "Signes d'alerte",
        heartWarning: "Une douleur ou une pression à la poitrine, un malaise, un cœur qui bat fort ou un essoufflement inhabituel à l'effort sont des raisons de t'arrêter et de consulter un médecin.",
        heartAgeHeading: "Après 35 ans",
        heartAge: "Les recommandations 2020 de l'ESC sur la cardiologie du sport indiquent que les personnes de plus de 35 ans régulièrement actives et à risque faible ou modéré n'ont besoin d'aucune restriction. Les personnes inactives ou à risque plus élevé qui veulent commencer un effort intense doivent d'abord être examinées.",
        heartWatchHeading: "Ta montre",
        heartWatch: "Une montre n'est pas un détecteur d'événements cardiaques. Apple écrit : « Apple Watch cannot detect heart attacks ». Sa notification de rythme irrégulier vérifie le plus souvent quand tu es immobile, n'est pas destinée aux moins de 22 ans et ne détecte pas tous les cas.",
        heartWhy: ["FIFA Sudden Death Registry (617 cas, 2014–2018) : chez les joueurs de plus de 35 ans, la cause principale était la maladie coronarienne (76 %) (Egger et al., 2022, doi:10.1136/bjsports-2020-102368).", "Sur 63 arrêts cardiaques pendant le sport chez des personnes de 35 à 65 ans, environ un tiers avaient eu des symptômes typiques la semaine précédente (Marijon et al., 2015, Circulation 131:1384–1391, doi:10.1161/CIRCULATIONAHA.114.011988).", "Recommandations de l'ESC sur la cardiologie du sport (Pelliccia et al., 2021, Eur Heart J 42(1):17–96, doi:10.1093/eurheartj/ehaa605) : après 35 ans, les personnes régulièrement actives à risque faible ou modéré n'ont besoin d'aucune restriction ; des symptômes qui apparaissent à l'effort doivent conduire à une nouvelle évaluation.", "Apple Support : « Apple Watch cannot detect heart attacks » (support.apple.com/en-us/120276). Notification de rythme irrégulier, 419 297 personnes, valeur prédictive positive 0,84, pas des sportifs et pas pendant l'effort (Perez et al., 2019, N Engl J Med, doi:10.1056/NEJMoa1901183).", "Le conseil de t'arrêter devant un signe d'alerte est la précaution propre de l'appli ; la recommandation parle d'une nouvelle évaluation."],
        recoveryTitle: "Récupération : ce qui marche vraiment",
        recoverySummary: "Ce que dit la recherche pour se préparer à la séance suivante.",
        recoveryFirstHeading: "D'abord le sommeil, l'alimentation et le temps",
        recoveryFirst: "Le sommeil, l'alimentation, l'hydratation et le temps entre les séances passent en premier. Ils ne coûtent rien.",
        recoveryNothingHeading: "Rien n'accélère de façon fiable la performance",
        recoveryNothing: "La performance revient avec le temps (48–72 heures), le sommeil, l'alimentation et l'hydratation. Aucune méthode n'a montré qu'elle la ramenait plus vite de façon fiable.",
        recoveryFeelHeading: "Pour les courbatures et la sensation de fatigue",
        recoveryFeel: "Le massage, la compression et l'immersion dans l'eau ont aidé. L'étirement non. Cela concerne ce que tu ressens, pas une récupération plus rapide.",
        recoveryIceHeading: "Eau glacée et force",
        recoveryIce: "L'eau glacée utilisée régulièrement juste après la musculation a ralenti les gains de force. Si tu veux de la force, évite l'eau glacée juste après la salle.",
        recoveryRollerHeading: "Rouleau de massage",
        recoveryRoller: "Un rouleau de massage a augmenté l'amplitude de mouvement à peu près autant que l'étirement et n'a pas réduit la force avant l'effort ; après l'effort, les courbatures étaient un peu plus faibles. Cela concerne la sensation, pas la prévention ni une récupération plus rapide.",
        recoveryWhy: ["Une méta-analyse de 77 études de football : la force des ischio-jambiers, la performance physique et les courbatures étaient encore affectées 72 heures après un match (Silva et al., 2018, doi:10.1007/s40279-017-0798-8). Chez 16 joueurs semi-professionnels, la force a mis jusqu'à 72 heures et la hauteur de saut 48 heures à revenir, et la sensation de fatigue a duré 72 heures (Brownstein et al., 2017, doi:10.3389/fphys.2017.00831).", "Une revue de 39 études dans le football professionnel et d'autres sports collectifs, jusqu'à 72 heures après les matchs : aucune méthode de récupération n'a été recommandée pour les mesures physiques ; l'eau glacée et le massage seulement pour la sensation (Querido et al., 2022, Int J Sports Physiol Perform, doi:10.1123/ijspp.2022-0038).", "Une méta-analyse en réseau chez des sportifs d'endurance n'a trouvé aucune méthode meilleure que le repos passif ; un bain factice était aussi bon que les méthodes actives (Jin et al., 2026, doi:10.3389/fspor.2026.1876924).", "Dupuy et al., 2018, 99 études (Front Physiol 9:403, doi:10.3389/fphys.2018.00403) : contre les courbatures, le massage (g −2,26), la compression (−0,92) et l'immersion dans l'eau (−0,47) ont aidé, l'étirement non (+0,15). Les études ne pouvaient pas être en aveugle, portaient sur une seule séance et n'évaluaient pas la performance.", "Malta et al., 2021, 8 études (Sports Med 51(1):161–174, doi:10.1007/s40279-020-01362-0) : l'eau glacée utilisée régulièrement avec la musculation a réduit les gains de force (SMD −0,60).", "Rouleau de massage : Konrad et al., 2022 (doi:10.1007/s00421-022-04927-1) n'ont trouvé aucune différence d'amplitude entre l'étirement et le rouleau ; Wiewelhove et al., 2019 (doi:10.3389/fphys.2019.00376) ont trouvé environ 4 % de souplesse en plus avant l'effort sans perte de force et moins de courbatures après l'effort (g 0,47).", "Les joueurs font confiance aux méthodes aux preuves les plus faibles : ils ont noté l'étirement comme la méthode de récupération la plus efficace, 4,4 sur 5 (Crowther et al., 2017, doi:10.1186/s13102-017-0071-3)."],
        gymIceNote: "Si tu veux de la force, évite l'eau glacée juste après la salle.",
        ankleTitle: "Après une entorse de la cheville",
        ankleSummary: "Informations générales issues de deux essais. Ce n'est pas un plan pour toi.",
        ankleFoundHeading: "Ce qu'ont trouvé les études",
        ankleFound: ["Chez 522 sportifs de 12 à 70 ans après une entorse de la cheville, un programme d'équilibre de 8 semaines fait à la maison sans supervision a été suivi de moins de nouvelles entorses : 22 % contre 33 %.", "Dans un autre essai de 384 personnes après une entorse, une nouvelle entorse est survenue chez 15 % de celles qui ont porté une orthèse pendant le sport durant 12 mois et chez 27 % de celles qui ont suivi un programme d'entraînement."],
        ankleRoutine: "Ouvrir la routine « Équilibre de la cheville »",
        ankleExamHeading: "Une entorse récente",
        ankleExam: "Fais examiner une entorse récente par un médecin. Cette fiche ne donne aucun calendrier de reprise du jeu.",
        ankleWhy: ["Hupperets et al., 2009, essai randomisé, 522 personnes après une entorse, résultats déclarés par les participants (doi:10.1136/bmj.b2684).", "Janssen et al., 2014, essai randomisé, 384 personnes après une entorse, orthèse 15 % contre entraînement 27 % de nouvelles entorses, risque relatif 0,53 (0,29–0,97), résultats déclarés par les participants (doi:10.1136/bjsports-2013-092947).", "Le conseil de faire examiner une entorse récente est la précaution propre de l'appli, pas un résultat de ces essais."]
    )

    static let es = SafetyStrings(
        footer: "Esto es información general, no una opinión médica. Si tienes dudas, pregunta a un médico.",
        whyTitle: "¿Por qué?",
        libraryTitle: "Salud y seguridad",
        libraryIntro: "Información general de fuentes públicas, para leer. No diagnostica ni trata nada y nunca dice que puedes jugar o entrenar.",
        levelQuestion: "¿Qué síntomas tienes?",
        levelCold: "Solo un resfriado",
        levelColdDetail: "Nariz tapada o con mocos, estornudos, dolor de garganta.",
        levelWholeBody: "Síntomas en todo el cuerpo",
        levelWholeBodyDetail: "Fiebre, escalofríos, dolores musculares, falta de aire, presión en el pecho, el corazón acelerado en reposo o tos fuerte.",
        wholeBodyAdvice: "Síntomas en todo el cuerpo: no entrenes. Con fiebre, síntomas en el pecho o el corazón acelerado, ve al médico.",
        stoppedToday: "Un control mostró síntomas: para hoy. El consenso aconseja en ese caso ir al médico.",
        testSessionReason: "Tras una enfermedad el plan se queda ligero: la app no propone carga de partido ni sesión dura hasta que respondas a la tarjeta sobre la primera sesión.",
        illnessWhy: "Por qué: el consenso del COI sobre enfermedades respiratorias agudas en deportistas (Schwellnus et al., 2022, Br J Sports Med 56:1066–1088, doi:10.1136/bjsports-2022-105759) distingue una infección leve de las vías respiratorias altas de una enfermedad con síntomas en todo el cuerpo. Para una infección leve describe una autoprueba cuando ya no quedan síntomas en reposo: una primera sesión al 60–70 % de la intensidad habitual, un control a los 10–20 minutos y otra vez a las 24 horas con los síntomas anteriores, y una visita al médico si aparece alguno. En una enfermedad con síntomas en todo el cuerpo, la vuelta debe estar a cargo de un médico. Es un consenso de expertos: sus autores escriben que hay poca investigación que respalde estas decisiones, y el procedimiento no está validado. Que una oferta sin respuesta caduque a los 14 días es una decisión nuestra.",
        offerTitle: "Primera sesión tras tu enfermedad",
        offerBody: "Para una infección leve de nariz y garganta, el consenso describe una autoprueba cuando ya no quedan síntomas en reposo: una primera sesión al 60–70 % de tu intensidad habitual, con un control de cómo te sientes a los 10–20 minutos y otra vez a las 24 horas. Con una enfermedad crónica que no está bien controlada pide antes el visto bueno de un médico. Hasta que respondas, el plan se queda ligero. Puedes omitir la prueba.",
        offerBodyWholeBody: "Tras una enfermedad con fiebre u otros síntomas en todo el cuerpo, el consenso dice que la vuelta al entrenamiento debe estar a cargo de un médico u otro profesional sanitario. La autoprueba al 60–70 % de tu intensidad habitual, con un control a los 10–20 minutos y otra vez a las 24 horas, está descrita para infecciones leves de nariz y garganta. Hasta que respondas, el plan se queda ligero. Puedes omitir la prueba.",
        offerStart: "He hecho la sesión de prueba",
        offerDecline: "Omitir la sesión de prueba",
        shortCheckTitle: "Control a los 10–20 minutos",
        shortCheckBody: "¿Notaste mucho cansancio, falta de aire, dolor o presión en el pecho, mareo, el corazón acelerado, dolor de músculos o articulaciones, un esfuerzo mayor de lo habitual para el mismo trabajo, o simplemente que no te encuentras bien?",
        checkClear: "Nada de esto",
        checkSymptoms: "Algo de la lista",
        symptomsAnswer: "Para hoy. El consenso aconseja ir al médico cuando aparece alguno de estos síntomas.",
        dayCheckTitle: "Control a las 24 horas",
        dayCheckBody: "Repasa otra vez la misma lista y fíjate también en la orina muy oscura.",
        dayWaiting: "El siguiente control llega 24 horas después de la sesión de prueba.",
        aedHeading: "DEA en este campo",
        aedQuestion: "¿Sabes dónde está el desfibrilador (DEA) más cercano a este campo?",
        aedKnown: "Sí",
        aedNotKnown: "Todavía no",
        aedNotePlaceholder: "en el club, el encargado tiene la llave",
        aedReminder: "Comprueba que el desfibrilador se puede alcanzar por la tarde-noche y en fin de semana.",
        aedOnDevice: "Tu nota se queda en este iPhone y en tus propias copias de seguridad.",
        aedLinkTitle: "Mapa de DEA en la app Záchranka (Chequia)",
        aedUnanswered: "DEA: aún sin responder",
        collapseTitle: "Colapso en el campo",
        collapseSummary: "Qué hacer cuando alguien se desploma y no responde.",
        collapseStepsHeading: "Qué hacer",
        collapseCall: { "Llama al número de emergencias: \($0)." },
        collapseSteps: ["Si la persona no respira con normalidad, empieza las compresiones torácicas. En caso de duda, empieza.", "Pide que alguien traiga un DEA y usadlo en cuanto llegue.", "Las bocanadas o una respiración lenta y trabajosa, los ojos abiertos o unas convulsiones breves no descartan una parada cardiaca."],
        callButton: { "Llamar al " + $0 + "" },
        collapseAEDHeading: "Antes de que ocurra",
        collapseWhy: ["FIFA Sudden Death Registry, 617 casos de muerte súbita o parada cardiaca en el fútbol (2014–2018, 95 % aficionados): con reanimación inmediata la supervivencia fue del 35 % cuando la hicieron personas sin formación, del 50 % con personal formado y del 85 % con personal formado y un DEA; cuando la reanimación se retrasó, sobrevivió un solo jugador (Egger et al., 2022, Br J Sports Med 56(2):80, doi:10.1136/bjsports-2020-102368).", "Un metaanálisis de 28 estudios no aleatorizados sobre la parada cardiaca durante el deporte asoció la presencia de un testigo, la reanimación por un testigo y un DEA usado por un testigo con más probabilidades de sobrevivir (odds ratios 2,55, 3,84 y 5,25; Michelland et al., 2023, Eur Heart J 44:180–192, doi:10.1093/eurheartj/ehac586).", "Un análisis de vídeo de 48 paradas cardiacas durante el deporte encontró ojos abiertos, con la mirada fija o en blanco, en los 8 vídeos en que se veía la cara, y movimientos respiratorios o bocanadas en los 31 en que se veía el pecho (Ungaro et al., 2026, Br J Sports Med 60:20–27, doi:10.1136/bjsports-2025-110275).", "Los pasos siguen las guías 2025 del Resuscitation Council UK sobre soporte vital básico en adultos, que se basan en las guías 2025 del Consejo Europeo de Resucitación: llamar ante cualquier persona que no responde, empezar la reanimación si no respira con normalidad o en caso de duda, tomar las bocanadas y la respiración lenta y trabajosa como signos de parada cardiaca, saber que al principio puede haber unas convulsiones breves y usar un DEA en cuanto esté disponible (resus.org.uk). Son un breve resumen, no un curso de primeros auxilios."],
        heartTitle: "Corazón y deporte después de los 35",
        heartSummary: "Señales de alerta, qué dicen las guías sobre empezar a hacer ejercicio intenso y lo que un reloj no puede hacer.",
        heartWarningHeading: "Señales de alerta",
        heartWarning: "Dolor o presión en el pecho, desmayo, el corazón acelerado o una falta de aire inusual al hacer ejercicio son motivos para parar y ver a un médico.",
        heartAgeHeading: "Después de los 35",
        heartAge: "Las guías ESC de 2020 sobre cardiología del deporte dicen que las personas de más de 35 años que son activas con regularidad y tienen riesgo bajo o moderado no necesitan ninguna restricción. Las personas inactivas o con mayor riesgo que quieren empezar ejercicio de alta intensidad deben ser examinadas antes.",
        heartWatchHeading: "Tu reloj",
        heartWatch: "Un reloj no es un detector de eventos cardiacos. Apple escribe: «Apple Watch cannot detect heart attacks». Su aviso de ritmo irregular suele comprobar cuando estás quieto, no está pensado para menores de 22 años y no detecta todos los casos.",
        heartWhy: ["FIFA Sudden Death Registry (617 casos, 2014–2018): en jugadores de más de 35 años la causa principal fue la enfermedad coronaria (76 %) (Egger et al., 2022, doi:10.1136/bjsports-2020-102368).", "De 63 paradas cardiacas durante el deporte en personas de 35 a 65 años, alrededor de un tercio tuvo síntomas típicos la semana anterior (Marijon et al., 2015, Circulation 131:1384–1391, doi:10.1161/CIRCULATIONAHA.114.011988).", "Guías ESC sobre cardiología del deporte (Pelliccia et al., 2021, Eur Heart J 42(1):17–96, doi:10.1093/eurheartj/ehaa605): a partir de los 35, las personas activas con regularidad y riesgo bajo o moderado no necesitan restricción; los síntomas que aparecen con el ejercicio deben llevar a una nueva evaluación.", "Apple Support: «Apple Watch cannot detect heart attacks» (support.apple.com/en-us/120276). Aviso de ritmo irregular, 419 297 personas, valor predictivo positivo 0,84, no deportistas y no durante el ejercicio (Perez et al., 2019, N Engl J Med, doi:10.1056/NEJMoa1901183).", "El consejo de parar ante una señal de alerta es la precaución propia de la app; la guía habla de una nueva evaluación."],
        recoveryTitle: "Recuperación: lo que de verdad funciona",
        recoverySummary: "Qué dice la investigación sobre prepararse para la siguiente sesión.",
        recoveryFirstHeading: "Primero sueño, comida y tiempo",
        recoveryFirst: "Primero van el sueño, la comida, la bebida y el tiempo entre sesiones. No cuestan nada.",
        recoveryNothingHeading: "Nada acelera el rendimiento de forma fiable",
        recoveryNothing: "El rendimiento vuelve con el tiempo (48–72 horas), el sueño, la comida y la bebida. No se ha demostrado que ningún método lo devuelva más rápido de forma fiable.",
        recoveryFeelHeading: "Para las agujetas y la sensación de fatiga",
        recoveryFeel: "Ayudaron el masaje, la compresión y la inmersión en agua. El estiramiento no. Se trata de cómo te sientes, no de una recuperación más rápida.",
        recoveryIceHeading: "Agua helada y fuerza",
        recoveryIce: "El agua helada usada con regularidad justo después del entrenamiento de fuerza frenó las ganancias de fuerza. Si quieres fuerza, evita el agua helada justo después del gimnasio.",
        recoveryRollerHeading: "Rodillo de espuma",
        recoveryRoller: "Un rodillo de espuma amplió el rango de movimiento más o menos como el estiramiento y no redujo la fuerza antes del ejercicio; después del ejercicio las agujetas fueron algo menores. Se trata de la sensación, no de prevención ni de recuperar más rápido.",
        recoveryWhy: ["Un metaanálisis de 77 estudios de fútbol: la fuerza de los isquiotibiales, el rendimiento físico y el dolor muscular seguían afectados 72 horas después de un partido (Silva et al., 2018, doi:10.1007/s40279-017-0798-8). En 16 jugadores semiprofesionales, la fuerza tardó hasta 72 horas y la altura de salto 48 horas en volver, y la sensación de fatiga duró 72 horas (Brownstein et al., 2017, doi:10.3389/fphys.2017.00831).", "Una revisión de 39 estudios en fútbol profesional y otros deportes de equipo, hasta 72 horas después de los partidos: ningún método de recuperación fue recomendado para medidas físicas; el agua helada y el masaje solo para la sensación (Querido et al., 2022, Int J Sports Physiol Perform, doi:10.1123/ijspp.2022-0038).", "Un metaanálisis en red en deportistas de resistencia no encontró ningún método mejor que el descanso pasivo; un baño simulado fue tan bueno como los métodos activos (Jin et al., 2026, doi:10.3389/fspor.2026.1876924).", "Dupuy et al., 2018, 99 estudios (Front Physiol 9:403, doi:10.3389/fphys.2018.00403): para las agujetas ayudaron el masaje (g −2,26), la compresión (−0,92) y la inmersión en agua (−0,47), el estiramiento no (+0,15). Los estudios no pudieron ser ciegos, analizaron una sola sesión y no evaluaron el rendimiento.", "Malta et al., 2021, 8 estudios (Sports Med 51(1):161–174, doi:10.1007/s40279-020-01362-0): el agua helada usada con regularidad junto con el entrenamiento de fuerza redujo las ganancias de fuerza (SMD −0,60).", "Rodillo de espuma: Konrad et al., 2022 (doi:10.1007/s00421-022-04927-1) no encontraron diferencia de rango de movimiento entre estirar y rodar; Wiewelhove et al., 2019 (doi:10.3389/fphys.2019.00376) encontraron aproximadamente un 4 % más de flexibilidad antes del ejercicio sin pérdida de fuerza y menos agujetas después (g 0,47).", "Los jugadores confían en los métodos con la evidencia más débil: valoraron el estiramiento como el método de recuperación más eficaz, 4,4 de 5 (Crowther et al., 2017, doi:10.1186/s13102-017-0071-3)."],
        gymIceNote: "Si quieres fuerza, evita el agua helada justo después del gimnasio.",
        ankleTitle: "Después de un esguince de tobillo",
        ankleSummary: "Información general de dos ensayos. No es un plan para ti.",
        ankleFoundHeading: "Qué encontraron los estudios",
        ankleFound: ["En 522 deportistas de 12 a 70 años tras un esguince de tobillo, un programa de equilibrio de 8 semanas hecho en casa sin supervisión fue seguido de menos esguinces nuevos: 22 % frente a 33 %.", "En otro ensayo con 384 personas tras un esguince, hubo un nuevo esguince en el 15 % de quienes llevaron una ortesis al hacer deporte durante 12 meses y en el 27 % de quienes hicieron un programa de entrenamiento."],
        ankleRoutine: "Abrir la rutina «Equilibrio del tobillo»",
        ankleExamHeading: "Un esguince reciente",
        ankleExam: "Haz que un médico examine un esguince reciente. Esta ficha no da ningún calendario para volver a jugar.",
        ankleWhy: ["Hupperets et al., 2009, ensayo aleatorizado, 522 personas tras un esguince, resultados autodeclarados (doi:10.1136/bmj.b2684).", "Janssen et al., 2014, ensayo aleatorizado, 384 personas tras un esguince, ortesis 15 % frente a entrenamiento 27 % de esguinces nuevos, riesgo relativo 0,53 (0,29–0,97), resultados autodeclarados (doi:10.1136/bjsports-2013-092947).", "El consejo de que un médico examine un esguince reciente es la precaución propia de la app, no un hallazgo de estos ensayos."]
    )

    static let pl = SafetyStrings(
        footer: "To są ogólne informacje, nie opinia lekarska. Jeśli masz wątpliwości, zapytaj lekarza.",
        whyTitle: "Dlaczego?",
        libraryTitle: "Zdrowie i bezpieczeństwo",
        libraryIntro: "Ogólne informacje z publicznych źródeł, do przeczytania. Niczego nie diagnozują ani nie leczą i nigdy nie mówią, że możesz grać lub trenować.",
        levelQuestion: "Jakie masz objawy?",
        levelCold: "Tylko przeziębienie",
        levelColdDetail: "Zatkany lub cieknący nos, kichanie, ból gardła.",
        levelWholeBody: "Objawy w całym ciele",
        levelWholeBodyDetail: "Gorączka, dreszcze, bóle mięśni, duszność, ucisk w klatce piersiowej, mocne bicie serca w spoczynku lub silny kaszel.",
        wholeBodyAdvice: "Objawy w całym ciele: nie trenuj. Przy gorączce, objawach w klatce piersiowej lub mocnym biciu serca idź do lekarza.",
        stoppedToday: "Kontrola wykazała objawy: na dziś koniec. Konsensus radzi w takim przypadku iść do lekarza.",
        testSessionReason: "Po chorobie plan pozostaje lekki: aplikacja nie proponuje obciążenia meczowego ani ciężkiego treningu, dopóki nie odpowiesz na kartę o pierwszym treningu.",
        illnessWhy: "Dlaczego: konsensus MKOl dotyczący ostrych chorób układu oddechowego u sportowców (Schwellnus i in., 2022, Br J Sports Med 56:1066–1088, doi:10.1136/bjsports-2022-105759) odróżnia lekką infekcję górnych dróg oddechowych od choroby z objawami w całym ciele. Dla lekkiej infekcji opisuje samodzielny test, gdy w spoczynku nie ma już objawów: pierwszy trening na 60–70 % zwykłej intensywności, kontrolę po 10–20 minutach i ponownie po 24 godzinach według powyższych objawów oraz wizytę u lekarza, gdy któryś się pojawi. Przy chorobie z objawami w całym ciele powrót powinien prowadzić lekarz. To konsensus ekspertów: jego autorzy sami piszą, że takie decyzje ma za sobą niewiele badań, a sam sposób postępowania nie został zwalidowany. To, że oferta bez odpowiedzi wygasa po 14 dniach, jest naszym własnym wyborem.",
        offerTitle: "Pierwszy trening po chorobie",
        offerBody: "Dla lekkiej infekcji nosa i gardła konsensus opisuje samodzielny test, gdy w spoczynku nie ma już żadnych objawów: pierwszy trening na 60–70 % zwykłej intensywności, z kontrolą samopoczucia po 10–20 minutach i ponownie po 24 godzinach. Przy chorobie przewlekłej, która nie jest dobrze kontrolowana, wymaga najpierw zgody lekarza. Dopóki nie odpowiesz, plan pozostaje lekki. Możesz pominąć test.",
        offerBodyWholeBody: "Po chorobie z gorączką lub innymi objawami w całym ciele powrót do treningu powinien według konsensusu prowadzić lekarz lub inny pracownik ochrony zdrowia. Samodzielny test na 60–70 % zwykłej intensywności, z kontrolą po 10–20 minutach i ponownie po 24 godzinach, jest opisany dla lekkich infekcji nosa i gardła. Dopóki nie odpowiesz, plan pozostaje lekki. Możesz pominąć test.",
        offerStart: "Trening próbny za mną",
        offerDecline: "Pomiń trening próbny",
        shortCheckTitle: "Kontrola po 10–20 minutach",
        shortCheckBody: "Czy pojawiło się silne zmęczenie, duszność, ból lub ucisk w klatce piersiowej, zawroty głowy, mocne bicie serca, ból mięśni lub stawów, większy wysiłek niż zwykle przy tej samej pracy albo po prostu złe samopoczucie?",
        checkClear: "Nic z tego",
        checkSymptoms: "Coś z listy",
        symptomsAnswer: "Na dziś koniec. Konsensus radzi iść do lekarza, gdy pojawi się którykolwiek z tych objawów.",
        dayCheckTitle: "Kontrola po 24 godzinach",
        dayCheckBody: "Przejrzyj jeszcze raz tę samą listę i zwróć uwagę także na bardzo ciemny mocz.",
        dayWaiting: "Następna kontrola przyjdzie 24 godziny po treningu próbnym.",
        aedHeading: "AED przy tym boisku",
        aedQuestion: "Czy wiesz, gdzie jest najbliższy AED przy tym boisku?",
        aedKnown: "Tak",
        aedNotKnown: "Jeszcze nie",
        aedNotePlaceholder: "w klubie, klucz ma gospodarz obiektu",
        aedReminder: "Sprawdź, czy AED jest dostępny wieczorem i w weekend.",
        aedOnDevice: "Twoja notatka zostaje na tym iPhonie i w twoich kopiach zapasowych.",
        aedLinkTitle: "Mapa AED w aplikacji Záchranka (Czechy)",
        aedUnanswered: "AED: bez odpowiedzi",
        collapseTitle: "Zasłabnięcie na boisku",
        collapseSummary: "Co robić, gdy ktoś upadnie i nie reaguje.",
        collapseStepsHeading: "Co robić",
        collapseCall: { "Zadzwoń pod numer alarmowy: \($0)." },
        collapseSteps: ["Jeśli osoba nie oddycha prawidłowo, zacznij uciskać klatkę piersiową. W razie wątpliwości zacznij.", "Poproś kogoś o przyniesienie AED i użyjcie go, gdy tylko dotrze.", "Oddechy agonalne albo wolne i utrudnione, otwarte oczy lub krótkie drgawki nie wykluczają zatrzymania krążenia."],
        callButton: { "Zadzwoń pod " + $0 + "" },
        collapseAEDHeading: "Zanim to się stanie",
        collapseWhy: ["FIFA Sudden Death Registry, 617 przypadków nagłej śmierci lub zatrzymania krążenia w piłce nożnej (2014–2018, 95 % amatorzy): przy natychmiastowej resuscytacji przeżywalność wynosiła 35 %, gdy robiły to osoby bez przeszkolenia, 50 % z przeszkolonym personelem i 85 % z przeszkolonym personelem i AED; przy opóźnionej resuscytacji przeżył jeden zawodnik (Egger i in., 2022, Br J Sports Med 56(2):80, doi:10.1136/bjsports-2020-102368).", "Metaanaliza 28 nierandomizowanych badań zatrzymania krążenia podczas sportu powiązała obecność świadka, resuscytację przez świadka i AED użyty przez świadka z większą szansą przeżycia (ilorazy szans 2,55, 3,84 i 5,25; Michelland i in., 2023, Eur Heart J 44:180–192, doi:10.1093/eurheartj/ehac586).", "Analiza wideo 48 zatrzymań krążenia podczas sportu wykazała otwarte oczy, ze wzrokiem utkwionym lub wywrócone, we wszystkich 8 nagraniach, na których było widać twarz, oraz ruchy oddechowe lub oddechy agonalne we wszystkich 31, na których było widać klatkę piersiową (Ungaro i in., 2026, Br J Sports Med 60:20–27, doi:10.1136/bjsports-2025-110275).", "Kroki są zgodne z wytycznymi Resuscitation Council UK z 2025 roku dotyczącymi podstawowych zabiegów resuscytacyjnych u dorosłych, opartymi na wytycznych Europejskiej Rady Resuscytacji 2025: dzwonić przy każdej osobie, która nie reaguje, zacząć resuscytację, gdy nie oddycha prawidłowo lub w razie wątpliwości, uznawać oddechy agonalne oraz wolne i utrudnione za oznakę zatrzymania krążenia, pamiętać, że na początku mogą wystąpić krótkie drgawki, i użyć AED, gdy tylko będzie na miejscu (resus.org.uk). To krótkie streszczenie, a nie kurs pierwszej pomocy."],
        heartTitle: "Serce i sport po 35. roku życia",
        heartSummary: "Objawy ostrzegawcze, co mówią wytyczne o rozpoczynaniu intensywnego wysiłku i czego nie potrafi zegarek.",
        heartWarningHeading: "Objawy ostrzegawcze",
        heartWarning: "Ból lub ucisk w klatce piersiowej, omdlenie, mocne bicie serca lub nietypowa duszność podczas wysiłku to powody, by przerwać i pójść do lekarza.",
        heartAgeHeading: "Po 35. roku życia",
        heartAge: "Wytyczne ESC z 2020 roku dotyczące kardiologii sportowej mówią, że osoby powyżej 35. roku życia, które są regularnie aktywne i mają niskie lub umiarkowane ryzyko, nie potrzebują żadnych ograniczeń. Osoby nieaktywne lub z wyższym ryzykiem, które chcą zacząć intensywny wysiłek, powinny najpierw zostać zbadane.",
        heartWatchHeading: "Twój zegarek",
        heartWatch: "Zegarek nie jest wykrywaczem zdarzeń sercowych. Apple pisze: „Apple Watch cannot detect heart attacks”. Powiadomienie o nieregularnym rytmie sprawdza zwykle w bezruchu, nie jest przeznaczone dla osób poniżej 22 lat i nie wykrywa wszystkich przypadków.",
        heartWhy: ["FIFA Sudden Death Registry (617 przypadków, 2014–2018): u zawodników powyżej 35 lat główną przyczyną była choroba wieńcowa (76 %) (Egger i in., 2022, doi:10.1136/bjsports-2020-102368).", "Spośród 63 zatrzymań krążenia podczas sportu u osób w wieku 35–65 lat około jedna trzecia miała typowe objawy w tygodniu poprzedzającym (Marijon i in., 2015, Circulation 131:1384–1391, doi:10.1161/CIRCULATIONAHA.114.011988).", "Wytyczne ESC dotyczące kardiologii sportowej (Pelliccia i in., 2021, Eur Heart J 42(1):17–96, doi:10.1093/eurheartj/ehaa605): po 35. roku życia regularnie aktywne osoby z niskim lub umiarkowanym ryzykiem nie potrzebują ograniczeń; objawy, które pojawiają się przy wysiłku, powinny prowadzić do ponownej oceny.", "Apple Support: „Apple Watch cannot detect heart attacks” (support.apple.com/en-us/120276). Powiadomienie o nieregularnym rytmie, 419 297 osób, dodatnia wartość predykcyjna 0,84, nie sportowcy i nie podczas wysiłku (Perez i in., 2019, N Engl J Med, doi:10.1056/NEJMoa1901183).", "Rada, by przerwać przy objawie ostrzegawczym, to własny środek ostrożności aplikacji; wytyczne mówią o ponownej ocenie."],
        recoveryTitle: "Regeneracja: co naprawdę działa",
        recoverySummary: "Co mówią badania o przygotowaniu do następnego treningu.",
        recoveryFirstHeading: "Najpierw sen, jedzenie i czas",
        recoveryFirst: "Na pierwszym miejscu są sen, jedzenie, picie i czas między treningami. Nic nie kosztują.",
        recoveryNothingHeading: "Nic nie przyspiesza formy w wiarygodny sposób",
        recoveryNothing: "Forma wraca z czasem (48–72 godziny), snem, jedzeniem i piciem. Dla żadnej metody nie wykazano, że wiarygodnie przywraca ją szybciej.",
        recoveryFeelHeading: "Na ból mięśni i uczucie zmęczenia",
        recoveryFeel: "Pomogły masaż, kompresja i zanurzenie w wodzie. Rozciąganie nie. Chodzi o to, jak się czujesz, a nie o szybszą regenerację.",
        recoveryIceHeading: "Lodowata woda i siła",
        recoveryIce: "Lodowata woda stosowana regularnie zaraz po treningu siłowym spowalniała przyrost siły. Jeśli chcesz siły, pomiń lodowatą wodę zaraz po siłowni.",
        recoveryRollerHeading: "Wałek do masażu",
        recoveryRoller: "Wałek zwiększył zakres ruchu mniej więcej tak jak rozciąganie i nie zmniejszył siły przed wysiłkiem; po wysiłku ból mięśni był nieco mniejszy. Chodzi o odczucie, a nie o zapobieganie ani szybszą regenerację.",
        recoveryWhy: ["Metaanaliza 77 badań piłkarskich: siła mięśni kulszowo-goleniowych, wydolność fizyczna i bolesność mięśni nadal nie wróciły do normy 72 godziny po meczu (Silva i in., 2018, doi:10.1007/s40279-017-0798-8). U 16 półzawodowych piłkarzy siła wracała do 72 godzin, a wysokość skoku 48 godzin, a uczucie zmęczenia trwało 72 godziny (Brownstein i in., 2017, doi:10.3389/fphys.2017.00831).", "Przegląd 39 badań z zawodowej piłki nożnej i innych sportów zespołowych do 72 godzin po meczach: żadna metoda regeneracji nie została zalecona dla wskaźników fizycznych; lodowata woda i masaż tylko dla odczucia (Querido i in., 2022, Int J Sports Physiol Perform, doi:10.1123/ijspp.2022-0038).", "Metaanaliza sieciowa u sportowców wytrzymałościowych nie znalazła metody lepszej niż bierny odpoczynek; pozorowana kąpiel była tak samo dobra jak metody aktywne (Jin i in., 2026, doi:10.3389/fspor.2026.1876924).", "Dupuy i in., 2018, 99 badań (Front Physiol 9:403, doi:10.3389/fphys.2018.00403): na ból mięśni pomogły masaż (g −2,26), kompresja (−0,92) i zanurzenie w wodzie (−0,47), rozciąganie nie (+0,15). Badań nie dało się zaślepić, dotyczyły jednej sesji i nie oceniały wydolności.", "Malta i in., 2021, 8 badań (Sports Med 51(1):161–174, doi:10.1007/s40279-020-01362-0): regularne zanurzanie w zimnej wodzie razem z treningiem siłowym zmniejszyło przyrost siły (SMD −0,60).", "Wałek do masażu: Konrad i in., 2022 (doi:10.1007/s00421-022-04927-1) nie znaleźli różnicy w zakresie ruchu między rozciąganiem a wałkiem; Wiewelhove i in., 2019 (doi:10.3389/fphys.2019.00376) znaleźli około 4 % większą gibkość przed wysiłkiem bez utraty siły i mniejszy ból mięśni po wysiłku (g 0,47).", "Zawodnicy ufają metodom o najsłabszych dowodach: rozciąganie ocenili jako najskuteczniejszą metodę regeneracji, 4,4 na 5 (Crowther i in., 2017, doi:10.1186/s13102-017-0071-3)."],
        gymIceNote: "Jeśli chcesz siły, pomiń lodowatą wodę zaraz po siłowni.",
        ankleTitle: "Po skręceniu kostki",
        ankleSummary: "Ogólne informacje z dwóch badań. To nie jest plan dla ciebie.",
        ankleFoundHeading: "Co wykazały badania",
        ankleFound: ["U 522 sportowców w wieku 12–70 lat po skręceniu kostki po 8-tygodniowym programie równowagi wykonywanym w domu bez nadzoru było mniej nowych skręceń: 22 % wobec 33 %.", "W innym badaniu z udziałem 384 osób po skręceniu nowe skręcenie wystąpiło u 15 % osób, które przez 12 miesięcy nosiły ortezę podczas sportu, i u 27 % osób, które realizowały program treningowy."],
        ankleRoutine: "Otwórz rutynę „Równowaga stawu skokowego”",
        ankleExamHeading: "Świeże skręcenie",
        ankleExam: "Daj świeże skręcenie zbadać lekarzowi. Ta karta nie podaje żadnego harmonogramu powrotu do gry.",
        ankleWhy: ["Hupperets i in., 2009, badanie randomizowane, 522 osoby po skręceniu, wyniki zgłaszane przez uczestników (doi:10.1136/bmj.b2684).", "Janssen i in., 2014, badanie randomizowane, 384 osoby po skręceniu, orteza 15 % wobec treningu 27 % nowych skręceń, ryzyko względne 0,53 (0,29–0,97), wyniki zgłaszane przez uczestników (doi:10.1136/bjsports-2013-092947).", "Rada, by dać świeże skręcenie zbadać lekarzowi, to własny środek ostrożności aplikacji, a nie ustalenie tych badań."]
    )

}

extension L10n {
    public static var safety: SafetyStrings { safety(.current) }

    public static func safety(_ language: AppLanguage) -> SafetyStrings {
        switch language {
        case .en: return .en
        case .cs: return .cs
        case .de: return .de
        case .fr: return .fr
        case .es: return .es
        case .pl: return .pl
        }
    }
}
