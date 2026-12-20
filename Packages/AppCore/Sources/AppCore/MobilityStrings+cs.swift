import Foundation

extension MobilityStrings {
    static let cs = MobilityStrings(
        sectionTitle: "Mobilita a jóga",
        sectionFooter: "Sestavy si vybíráš sám, u každé je přesná délka. Před tréninkem a den před zápasem jen cviky v pohybu.",
        byArea: "Podle partie",
        byAreaDetail: "Krátká a dlouhá sestava pro každou z 9 partií",
        wholeSets: "Celé sestavy",
        wholeSetsDetail: "Před tréninkem, po zápase, večer, ráno, jóga, dýchání",
        areasFooter: "Krátká verze: jedno kolo, aby ses rozhýbal. Dlouhá: dvě kola nebo stah–povolení. Rozsah pohybu roste, když dlouhou verzi děláš aspoň 5 dní v týdnu 2–4 týdny; potom ho udrží 2–3× týdně.",
        wholeSetsFooter: "Délka počítá každou výdrž, výměnu strany (5 s) i přechod na další cvik (15 s), přesně jak to běží na hodinkách.",
        shortFitsToday: "Dnes krátká verze",
        length: { length in
            switch length {
            case .short: "Krátká"
            case .long: "Dlouhá"
            case .extended: "Nejdelší"
            }
        },

        exercisesTitle: "Cviky",
        dynamicOnly: "Pořád v pohybu, žádná statická výdrž: hodí se i před tréninkem.",
        breakdownWork: { "\($0) s cvičení" },
        breakdownSwitches: { "\($0) × \($1) s výměna strany" },
        breakdownMoves: { "\($0) × \($1) s přechod na další cvik" },
        breakdownCountdown: { "\($0) s odpočet" },
        omitted: { "Bez cviků na oblasti z deníku bolesti: \($0)." },

        howTitle: "Jak",
        mistakeTitle: "Častá chyba",
        takeCareTitle: "Pozor",

        alternating: "střídavě",
        pnfDose: { "\($0) \(czechPlural($0, one: "kolo", few: "kola", many: "kol")): tlač \($1) s, povol \($2) s, protahuj \($3) s" },
        breaths: { "\($0) \(czechPlural($0, one: "dech", few: "dechy", many: "dechů"))" },
        breathPattern: { "\($0) s nádech, \($1) s výdech" },
        boxPattern: { "\($0) s nádech, zádrž, výdech, zádrž" },

        area: czechArea,
        setTitle: { id in
            switch id {
            case .preTraining: "Před tréninkem (dynamický)"
            case .recovery: "Po zápase nebo tréninku"
            case .morning: "Ráno"
            case .evening: "Večerní zklidnění"
            case .yoga: "Jóga"
            case .breathing: "Dýchání"
            case .roller: "Válec"
            default: id.area.map(czechArea) ?? ""
            }
        },
        setPurpose: { id in
            switch id {
            case .hips: "Flexory kyčle, hýždě a rotace v kyčli."
            case .groin: "Vnitřní strana stehen, postupně do širšího postoje."
            case .hamstrings: "Zadní strana stehen, od pohybu k výdrži."
            case .calvesAnkles: "Ohnutí v kotníku a oba lýtkové svaly."
            case .quads: "Přední strana stehen a flexory kyčle."
            case .lowerBack: "Pohyb v bedrech a klidné polohy."
            case .thoracic: "Rotace a otevření hrudní páteře."
            case .shoulders: "Kroužení, paže nad hlavu, prsní svaly."
            case .neck: "Jemný pohyb krku a kroužení rameny."
            case .preTraining: "Rozcvička v pohybu na vlastní trénink, do posilovny nebo před cestou na trénink."
            case .recovery: "Klidné výdrže po zápase nebo tréninku, pro pocit a pohyb."
            case .morning: "Krátký flow, aby ses ráno rozhýbal."
            case .evening: "Polohy na zemi a pomalé dýchání před spaním."
            case .yoga: "Jóga na volný den: flow, pozice ve stoje, na zemi a uvolnění."
            case .breathing: "Pomalé dýchání, asi 6 dechů za minutu."
            case .roller: "Válení lýtek, stehen a horních zad, pro dobrý pocit."
            }
        },
        setWhy: { id in
            switch id {
            case .preTraining:
                "Protažení v pohybu těsně před aktivitou výkon nesnižuje a může trochu pomoct. Statická výdrž 60 s a víc na sval sníží sílu a výbušnost o několik procent, proto tu žádná není. Před týmovým tréninkem zůstává rozcvičkou FIFA 11+."
            case .recovery:
                "Pro pocit a pohyb. Ve studiích strečink po zátěži nevrátil sílu rychleji a nezmenšil bolest svalů v dalších 3 dnech."
            case .morning:
                "Pohyb v celém rozsahu rozsah udržuje. Doporučení označují denní protahování za nejlepší a počítají se i výdrže 10–30 s. Krátké denní sestavy se za týden sečtou."
            case .evening:
                "Klidné polohy na zemi a dlouhý výdech pomáhají se zklidnit. V malé studii 15 min pomalého dýchání před spaním po 30 dní zlepšilo, jak lidé hodnotili spánek. Pomáhá se zklidnit, u někoho i usnout, spánek ale nezaručí."
            case .yoga:
                "V malé studii vysokoškolských sportovců zlepšilo 10 týdnů jógy 2× týdně ohebnost a rovnováhu. U profesionálních fotbalistů 12 týdnů jógy navíc nezpomalilo sprint ani změny směru (konferenční abstrakt). Ve studiích byla jóga stejně bezpečná jako běžné cvičení."
            case .breathing:
                "Dýchání asi 6× za minutu zvedá variabilitu srdečního tepu během cvičení a krátce po něm. V jedné studii 15 min před spaním po 30 dní zlepšilo hodnocení spánku. Po náročných intervalech regeneraci neurychlilo, proto je tu na zklidnění, ne na regeneraci."
            case .roller:
                "Válec zvětšil rozsah pohybu zhruba stejně jako protahování a před cvičením nesnížil sílu. Sada je jen pro pocit: studie neukazují prevenci ani rychlejší zotavení."
            default:
                "Jakékoli protažení zvětší rozsah pohybu hned po cvičení. Dlouhodobě rozsah roste, když se protahuješ pravidelně aspoň 2 týdny; statické výdrže a stah–povolení víc než švihy. Ve studiích fungovalo asi 5 min týdně na sval, aspoň 5 dní v týdnu. Víc studie neukázaly, proto aplikace víc neslibuje."
            }
        },
        kind: { kind in
            switch kind {
            case .dynamic: "Dynamický"
            case .staticHold: "Statická výdrž"
            case .pnf: "Stah–povolení"
            case .yoga: "Jóga"
            case .breathing: "Dýchání"
            case .roller: "Válec"
            }
        },
        equipment: { equipment in
            switch equipment {
            case .mat: "Podložka"
            case .band: "Guma nebo ručník"
            case .roller: "Válec"
            case .wall: "Zeď"
            case .wallOrChair: "Zeď nebo židle"
            case .support: "Něco na opření"
            case .sofaOrWall: "Gauč nebo zeď"
            case .doorway: "Rám dveří"
            }
        },
        caution: { caution in
            switch caution {
            case .kneePad: "Pod kolena dej podložku. Když tlak na koleno vadí, cvik vynech."
            case .deepKnee: "Hluboké pokrčení kolena: když koleno nepříjemně tlačí, použij lehčí verzi."
            case .headDown: "Hlava je dole: vstávej pomalu, může se zatočit hlava."
            case .neckGently: "Krk jen jemně. Netahej rukou, nekruž hlavou dozadu."
            case .breath: "Dech nezadržuj silou. Když se točí hlava, dýchej normálně."
            case .roller: "Válec ne přes kosti, klouby a zákolenní jamku. Tlak jen snesitelný."
            }
        },
        cautionStop: "Jen do mírného tahu. Ostrá bolest, brnění, necitlivost nebo závrať: přestaň.",
        cautionProfessional: "Když ti lékař nebo fyzioterapeut řekl, ať se nějaké poloze vyhneš, platí jeho slovo.",
        exercise: czechMobilityExercise,

        blockNothingToday: "Deník bolesti: dnes žádné návrhy tréninku.",
        blockMatchDay: "Den zápasu: jen dýchání nebo krátké večerní zklidnění.",
        blockDynamicOnly: "Zítra zápas: dnes jen sestavy v pohybu a dýchání, žádné statické výdrže.",
        blockDayLimit: { "Zítra zápas: dnes nejvýš \($0) min mobility." },
        blockTooSoon: "Na tuhle verzi je po zápase brzy: krátká se hodí.",
        blockGentleOnly: "Dnes jen zotavení: jen jemné sestavy (po zápase, večer, dýchání, krátké partie).",
        noteAfterTeam: "Den s týmovým tréninkem: zacvič si až po něm. Před tréninkem drží aplikace jen cviky v pohybu.",
        noteTeamWarmUp: "Před týmovým tréninkem zůstává rozcvičkou FIFA 11+. Tahle sestava je na vlastní trénink nebo doma před cestou.",
        noteNotTraining: "Zklidnění, ne trénink: v den zápasu v pořádku.",
        noteDayLimit: { "Zítra zápas: dnes celkem nejvýš \($0) min mobility." },

        sideLeft: "Levá strana",
        sideRight: "Pravá strana",
        otherSide: "Druhá strana",
        breatheIn: "Nádech",
        holdBreath: "Zadrž",
        breatheOut: "Výdech",
        pnfPress: "Lehce tlač",
        pnfLetGo: "Povol",
        pnfStretch: "Protáhni o kousek dál"
    )
}

private func czechArea(_ area: MobilityArea) -> String {
    switch area {
    case .hips: "Kyčle"
    case .groin: "Třísla"
    case .hamstrings: "Zadní strana stehen"
    case .calvesAnkles: "Lýtka a kotníky"
    case .quads: "Přední strana stehen"
    case .lowerBack: "Bedra"
    case .thoracic: "Hrudní páteř"
    case .shoulders: "Ramena"
    case .neck: "Krk"
    }
}

// swiftlint:disable:next cyclomatic_complexity function_body_length
private func czechMobilityExercise(_ id: MobilityExerciseID) -> MobilityExerciseText {
    typealias T = MobilityExerciseText
    switch id {
    case .legSwings:
        return T("Švihy nohou vpřed a vzad",
                 "Stůj bokem ke zdi, ruka na zdi. Švihej nataženou nohou vpřed a vzad. Rozsah zvětšuj postupně.",
                 "Kolébání trupem, prohnutí beder při švihu vzad.")
    case .hipOpener:
        return T("Otevírání brány",
                 "Zvedni koleno do výšky pasu, vytoč ho do strany a polož nohu. Stůj zpříma.",
                 "Náklon trupu na stojnou stranu.")
    case .hipSwitch9090:
        return T("Přepínání 90/90",
                 "Sed, obě kolena ohnutá do pravého úhlu, jedno vpředu, druhé do strany. Překlop kolena na druhou stranu. Záda rovně, ruce můžou být za tělem.",
                 "Kulatá záda, prudké překlápění.")
    case .kneelingHipFlexor:
        return T("Flexory kyčle v kleku",
                 "Klek na jedno koleno, druhá noha vpředu. Podsaď pánev a zatni hýždi zadní nohy. Tah ucítíš vpředu na kyčli.",
                 "Prohnutá bedra a předklon místo podsazení.")
    case .figureFour:
        return T("Čtyřka vleže",
                 "Leh na zádech. Kotník jedné nohy polož na koleno druhé. Přitáhni spodní stehno k hrudníku. Když horní koleno tlačí, nech spodní nohu níž.",
                 "Zvedání hlavy a ramen, tlačení na koleno rukou.")
    case .pigeon:
        return T("Holub",
                 "Z polohy na čtyřech přesuň jedno koleno k ruce, holeň šikmo. Zadní noha natažená. Opři se o ruce nebo předloktí. Lehčí verze: čtyřka vleže.",
                 "Pánev padá na stranu přední nohy, tlak do kolena.")
    case .worldsGreatestStretch:
        return T("Výpad s rotací",
                 "Velký výpad. Ruku na straně přední nohy polož na zem a loket přibliž k chodidlu. Pak ruku vytoč ke stropu a podívej se za ní. Zpět a znovu.",
                 "Spadlé zadní koleno, kulatá záda.")
    case .gluteBridge:
        return T("Most",
                 "Leh na zádech, kolena pokrčená. Zvedni pánev, zatni hýždě, chvíli drž, pomalu dolů.",
                 "Prohnutí beder místo zvedání hýžděmi.")
    case .sideLungeShift:
        return T("Přenášení váhy do stran",
                 "Široký stoj. Přenes váhu na jednu nohu a pokrč ji, druhá zůstane natažená. Obě chodidla na zemi. Hloubku přidávej postupně.",
                 "Pata pokrčené nohy se zvedá, koleno padá dovnitř.")
    case .rockingAdductor:
        return T("Houpání v kleku s nohou do strany",
                 "Na čtyřech, jednu nohu natáhni do strany, chodidlo na zemi. Pomalu posouvej pánev dozadu k patě a zpět.",
                 "Kulatá záda, houpání dál, než je příjemné.")
    case .butterfly:
        return T("Motýlek",
                 "Sed, chodidla k sobě, kolena do stran. Rovná záda, mírný předklon z kyčlí.",
                 "Tlačení kolen k zemi rukama, kulatý hrudník.")
    case .butterflyContractRelax:
        return T("Motýlek se stahem–povolením",
                 "Poloha motýlka, ruce na vnitřní straně kolen. 6 s tlač koleny proti rukám lehce, asi čtvrtinou síly. 3 s povol. Pak 20 s protahuj o kousek dál. Tři kola.",
                 "Tlak plnou silou, zadržený dech při tlaku.")
    case .seatedStraddle:
        return T("Roznožka vsedě",
                 "Sed, nohy roznožené, špičky nahoru. Předklon z kyčlí s rovnými zády, ruce před sebe. Kolena můžou být lehce pokrčená.",
                 "Kulatá záda místo předklonu z kyčlí.")
    case .frog:
        return T("Žába",
                 "Na předloktích a kolenou, kolena daleko od sebe, holeně souběžně. Pomalu posouvej pánev dozadu. Náročná poloha, nikdy jako první cvik sestavy.",
                 "Pánev padá do prohnutí.")
    case .inchworm:
        return T("Píďalka",
                 "Ze stoje předklon, ruce na zem (kolena můžou být pokrčená). Přejdi rukama do vzporu. Pak nohama malými kroky zpět k rukám.",
                 "Prohnutá bedra ve vzporu.")
    case .straightLegKicks:
        return T("Kopy s nataženou nohou",
                 "Za chůze zvedni nataženou nohu před sebe a jdi jí naproti opačnou rukou. Výšku zvyšuj postupně.",
                 "Kulatá záda, švih silou až na doraz.")
    case .lyingHamstring:
        return T("Zadní stehno vleže s gumou",
                 "Leh na zádech, guma přes chodidlo. Nataženou nohu zvedej, dokud neucítíš mírný tah. Druhá noha leží. Brnění do lýtka nebo chodidla: povol a přestaň.",
                 "Zvedá se pánev; koleno hodně pokrčené (mírně je v pořádku).")
    case .hamstringContractRelax:
        return T("Zadní stehno se stahem–povolením",
                 "Poloha jako u zadního stehna vleže. 6 s tlač patou proti gumě dolů lehce, asi čtvrtinou síly. 3 s povol. 20 s přitáhni nohu o kousek výš. Tři kola na každou nohu.",
                 "Tlak plnou silou.")
    case .downwardDog:
        return T("Pes hlavou dolů",
                 "Z polohy na čtyřech zvedni pánev nahoru a dozadu. Záda dlouhá, paty k zemi jen kam to jde, kolena můžou být pokrčená.",
                 "Kulatá záda kvůli propnutým kolenům, ramena u uší.")
    case .forwardFold:
        return T("Předklon ve stoje",
                 "Stoj, kolena povolená. Předklon z kyčlí, hlava i ruce volně visí.",
                 "Dotahování švihem.")
    case .ankleCircles:
        return T("Kroužení kotníkem",
                 "Stoj na jedné noze, opřít se smíš. Špičkou druhé nohy kresli velké kruhy oběma směry.",
                 "Malé rychlé kroužky.")
    case .kneeToWall:
        return T("Koleno ke zdi",
                 "Výpad čelem ke zdi, přední chodidlo kousek od zdi. Tlač koleno přes špičku ke zdi, pata zůstává na zemi.",
                 "Pata se zvedá, koleno uhýbá dovnitř.")
    case .wallCalfStraight:
        return T("Lýtko u zdi, propnuté koleno",
                 "Ruce na zdi, zadní noha natažená, pata na zemi, špička rovně. Posuň pánev ke zdi.",
                 "Špička vytočená ven, zvednutá pata.")
    case .wallCalfBent:
        return T("Lýtko u zdi, pokrčené koleno",
                 "Jako s propnutým kolenem, ale zadní koleno pokrč a sedni níž. Tah ucítíš níž v lýtku.",
                 "Pata se zvedá.")
    case .downDogPedal:
        return T("Pes hlavou dolů, šlapání",
                 "V psu hlavou dolů střídavě pokrč jedno koleno a patu druhé nohy tlač k zemi.",
                 "Poskakování.")
    case .calfRoll:
        return T("Válec, lýtka",
                 "Sed, lýtko na válci, zvedni pánev. Pomalu jezdi od paty pod koleno.",
                 "Rychlé jezdění, přejíždění zákolenní jamky.")
    case .walkingQuadPull:
        return T("Přitažení paty v chůzi",
                 "Za chůze chyť nárt a přitáhni patu k hýždi. Kolena u sebe, stojná noha na špičku.",
                 "Předklon, prohnutá bedra.")
    case .standingQuad:
        return T("Přední stehno ve stoje",
                 "Stoj na jedné noze, chyť nárt druhé a přitáhni patu k hýždi. Podsaď pánev, kolena u sebe.",
                 "Koleno uhýbá dopředu nebo do strany, prohnutá bedra.")
    case .couchStretch:
        return T("Přední stehno v kleku u gauče",
                 "Klek, zadní noha nártem opřená o gauč nebo zeď, přední noha ve výpadu. Podsaď pánev a postupně narovnávej trup. Lehčí verze: přední stehno ve stoje.",
                 "Prohnutá bedra.")
    case .lowLunge:
        return T("Nízký výpad",
                 "Výpad, zadní koleno na zemi. Posuň pánev dopředu a dolů. Ruce na přední koleno nebo nahoru.",
                 "Prohnutí v bedrech, přední koleno uhýbá do strany.")
    case .quadRoll:
        return T("Válec, přední stehno",
                 "Vzpor na předloktích, stehno na válci. Pomalu jezdi od kyčle nad koleno.",
                 "Prohnutá bedra, jezdění přes koleno.")
    case .catCow:
        return T("Kočka–kráva",
                 "Na čtyřech. S výdechem vyhrb záda a sklop hlavu. S nádechem záda pomalu prohni a hlavu zvedni. Pohyb začíná od pánve.",
                 "Pohyb jen hlavou, rychlé tempo.")
    case .pelvicTilt:
        return T("Podsazování pánve vleže",
                 "Leh na zádech, kolena pokrčená. Bedra lehce přitlač k zemi a pak pusť do mírného prohnutí.",
                 "Zvedání pánve od země.")
    case .kneesToChest:
        return T("Kolena k hrudníku",
                 "Leh na zádech, obejmi kolena a přitáhni je k hrudníku. Smíš se jemně kolébat.",
                 "Zvedání hlavy.")
    case .lyingTwist:
        return T("Přetočení vleže",
                 "Leh na zádech, pokrčená kolena polož na jednu stranu, ruce do upažení, hlavu otoč na druhou stranu. Ramena zůstávají na zemi.",
                 "Tlačení kolen k zemi silou.")
    case .childsPose:
        return T("Pozice dítěte",
                 "Klek, sedni si na paty, trup polož na stehna, ruce před sebe nebo podél těla. Dýchej do zad. Lehčí verze: kolena od sebe, polštář mezi hýždě a paty.",
                 "Zadržený dech, stažená ramena.")
    case .sphinx:
        return T("Sfinga",
                 "Leh na břiše, opři se o předloktí, lokty pod rameny. Hrudník dopředu, ramena od uší, hýždě volné. Když prohnutí v bedrech vadí, cvik vynech.",
                 "Zatínání hýždí.")
    case .openBook:
        return T("Otevřená kniha",
                 "Leh na boku, kolena pokrčená před sebou. Horní ruku přetoč obloukem na druhou stranu, oči sledují ruku. Kolena zůstávají u sebe.",
                 "Kolena se rozjedou a pánev se otáčí s rukou.")
    case .threadTheNeedle:
        return T("Navlékání nitě",
                 "Na čtyřech. Jednu ruku protáhni pod druhou, až rameno leží na zemi. Pak ji vytoč nahoru ke stropu.",
                 "Pánev uhýbá do strany.")
    case .quadrupedRotation:
        return T("Rotace na čtyřech",
                 "Na čtyřech nebo s hýžděmi na patách, jednu ruku za hlavu. Loket stoč pod sebe k druhé ruce, pak ho otoč nahoru ke stropu.",
                 "Otáčení v bedrech místo hrudníku.")
    case .thoracicRoll:
        return T("Válec, hrudní páteř",
                 "Leh na zádech, válec napříč pod lopatkami, ruce za hlavou. Lehce se zakloň přes válec. Pak válec posuň o kousek výš nebo níž.",
                 "Válec pod bedry, záklon hlavy.")
    case .armCircles:
        return T("Kroužení pažemi",
                 "Stoj, velké kruhy nataženými pažemi, ramena dole: 10 vpřed, 10 vzad.",
                 "Krčení ramen k uším.")
    case .wallSlides:
        return T("Klouzání po zdi",
                 "Záda u zdi, předloktí na zdi ve tvaru W. Pomalu je suň nahoru do Y a zpět, lopatky dolů.",
                 "Bedra se odlepují od zdi.")
    case .bandPassThrough:
        return T("Přetahování gumy přes hlavu",
                 "Gumu drž široko. Natažené paže přenes přes hlavu za záda a zpět. Úchop zuž jen tak, aby to bylo pořád příjemné.",
                 "Ohýbání loktů, prohýbání beder.")
    case .crossBodyShoulder:
        return T("Paže přes hrudník",
                 "Nataženou paži přitáhni druhou rukou přes hrudník. Rameno dolů.",
                 "Trup se otáčí za paží.")
    case .doorwayChest:
        return T("Prsní sval ve dveřích",
                 "Předloktí na rám dveří, loket ve výšce ramene. Malý krok vpřed, hrudník otáčej od ruky. Brnění do ruky: přestaň.",
                 "Rameno jde dopředu k uchu.")
    case .puppyPose:
        return T("Štěně",
                 "Na čtyřech. Ruce suň dopředu, pánev zůstává nad koleny, hrudník k zemi.",
                 "Prohnutá bedra, hlava visí.")
    case .chinTuck:
        return T("Zasunutí brady",
                 "Sed nebo stoj zpříma. Zasuň bradu rovně dozadu (dvojitá brada), 2 s drž, povol.",
                 "Hlava se sklápí dolů místo zasunutí.")
    case .headTurns:
        return T("Pomalé otáčení hlavy",
                 "Hlavu pomalu otoč doprava, zpět, doleva. Jen do pohodlného rozsahu.",
                 "Rychlé otáčení, kroužení hlavou dozadu.")
    case .neckSideBend:
        return T("Úklon hlavy",
                 "Ucho k rameni, druhé rameno táhni dolů. Ruku na hlavu jen polož, netahej. Brnění do paže: přestaň.",
                 "Tahání rukou, zvednuté rameno.")
    case .shoulderRolls:
        return T("Kroužení rameny dozadu",
                 "Ramena nahoru, dozadu a dolů v plynulém kruhu.",
                 "Malé rychlé kroužky.")
    case .sunSalutation:
        return T("Pozdrav slunci",
                 "Stoj. Nádech, ruce nahoru. Výdech, předklon. Nádech, půl předklonu s rovnými zády. Výdech, krok vzad do vzporu a spuštění na kolena a hrudník. Nádech, kobra. Výdech, pes hlavou dolů na 5 dechů. Krok vpřed, předklon, nádech nahoru, výdech ruce dolů. Kolena smí zůstat na zemi.",
                 "Spěch, prohnutá bedra ve vzporu.")
    case .warriorTwo:
        return T("Válečník II",
                 "Široký stoj, přední špička vpřed, zadní mírně dovnitř. Přední koleno pokrč nad kotník, paže do upažení, pohled přes přední ruku.",
                 "Koleno padá dovnitř, trup se naklání dopředu.")
    case .triangle:
        return T("Trojúhelník",
                 "Široký stoj jako u válečníka, obě nohy natažené. Posuň trup nad přední nohu a ukloň se. Spodní ruka na holeň, horní ke stropu.",
                 "Předklon místo úklonu.")
    case .lizard:
        return T("Ještěrka",
                 "Hluboký výpad, obě ruce uvnitř přední nohy, zadní koleno na zemi. Pánev dolů, případně předloktí na zem.",
                 "Kulatá záda.")
    case .tree:
        return T("Strom",
                 "Stoj na jedné noze, chodidlo druhé na lýtko nebo stehno, ne na koleno. Ruce k hrudníku nebo nahoru, pohled na jeden bod.",
                 "Chodidlo tlačí na koleno, vybočená pánev.")
    case .happyBaby:
        return T("Šťastné miminko",
                 "Leh na zádech, chyť chodidla nebo holeně, kolena k podpaží. Bedra na zemi, jemně se kolébej.",
                 "Zvedání hlavy a pánve.")
    case .legsUpTheWall:
        return T("Nohy na zdi",
                 "Lehni si bokem ke zdi a přetoč nohy nahoru na zeď. Hýždě u zdi nebo kousek od ní, ruce volně.",
                 "Rychlé vstávání.")
    case .finalRelaxation:
        return T("Závěrečné uvolnění",
                 "Leh na zádech, ruce podél těla dlaněmi nahoru. Dýchej volně. Postupně povol obličej, ramena, ruce, břicho, nohy.",
                 "Stažená čelist a ramena.")
    case .slowBreathing:
        return T("Pomalé dýchání",
                 "Sed nebo leh. Nádech nosem 4 s do břicha, výdech 6 s. Ne při řízení ani ve vodě.",
                 "Velké nádechy silou, zvedání ramen.")
    case .longExhale:
        return T("Dlouhý výdech",
                 "Jako pomalé dýchání, jen výdech delší: 4 s nádech, 8 s výdech. Když je 8 s moc, vydechuj 6 s.",
                 "Velké nádechy silou, zvedání ramen.")
    case .boxBreathing:
        return T("Dýchání do čtverce",
                 "Nádech 4 s, zadrž 4 s, výdech 4 s, zadrž 4 s. Zadržet nejvýš 4 s.",
                 "Zadržování dechu silou.")
    case .bodyScan:
        return T("Skenování těla",
                 "Leh. Postupně si všimni chodidel, lýtek, stehen, pánve, břicha, rukou, ramen a obličeje a každou partii povol.",
                 "Spěch.")
    }
}
