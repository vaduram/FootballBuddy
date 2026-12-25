import Foundation

extension HomeStrengthStrings {
    static let cs = HomeStrengthStrings(
        title: "Síla doma",
        intro: "Vyber partie, které chceš posílit.",
        sameForEveryone: "Obecná síla a rovnováha, pro všechny stejně.",
        withWhat: "S gumou, s věcmi z domova, nebo úplně bez ničeho.",
        ownWeight: "Vlastní váha",
        equipment: { item in
            switch item {
            case .longBand: "Dlouhá guma"
            case .miniBand: "Krátká smyčka (mini guma)"
            case .household: "Věci z domova (zeď, schod, židle, batoh, ručník)"
            }
        },
        load: { load in
            switch load {
            case .ownWeight: "Vlastní váha"
            case .band: "S gumou"
            case .backpack: "S batohem"
            case .heelsOnChair: "Paty na židli"
            }
        },
        bandUnderFoot: "Dlouhá smyčka pod přední nohou a přes ramena.",
        bandInHands: "Dlouhá smyčka pod stojnou nohou, druhý konec v rukou.",
        bandOnKnees: "Krátká smyčka těsně nad koleny.",
        backpackOnBack: "Batoh na zádech.",
        backpackOnHips: "Batoh na bocích, přidržuj ho rukama.",
        heelsOnChair: "Paty na pevné židli nebo gauči opřeném o zeď.",
        exercise: { exercise in
            switch exercise {
            case .ankleEversionPress: HomeExerciseText(
                "Sedni si a tlač vnější hranou chodidla do zdi nebo do druhého chodidla, aniž bys jím hýbal.",
                "Pracuje jen chodidlo, koleno zůstává v klidu.")
            case .ankleEversionBand: HomeExerciseText(
                "Sedni si se smyčkou kolem obou přednoží, vytoč jedno chodidlo ven a pomalu ho vrať.",
                "Pata zůstává na zemi.")
            case .adductorSqueeze: HomeExerciseText(
                "Lehni si na záda a mezi koleny stiskni polštář nebo své pěsti.",
                "Sílu přidávej 2 sekundy a dýchej dál.")
            case .bandAdduction: HomeExerciseText(
                "Stoupni si bokem k nízkému ukotvení se smyčkou na bližším kotníku a přitáhni tu nohu před druhou.",
                "Stůj vzpřímeně a vracej nohu pomalu.")
            case .sideLyingAbduction: HomeExerciseText(
                "Lehni si na bok a zvedni horní nohu.",
                "Špička míří dopředu, noha je mírně vzadu.")
            case .bandSideWalk: HomeExerciseText(
                "Se smyčkou nad koleny dělej v podřepu malé úkroky do strany.",
                "Kolena tlač ven, chodidla se nikdy nedotknou.")
            case .bridgeWalkout: HomeExerciseText(
                "V mostu odkračuj patami malými kroky dál od těla a zase zpátky.",
                "Pánev zůstává nahoře.")
            case .slidingLegCurl: HomeExerciseText(
                "V mostu s patami na ručníku na hladké podlaze vysuň nohy dál od těla a přitáhni je zpátky.",
                "Pánev zůstává nahoře, ven jeď pomalu.")
            case .bandLegCurl: HomeExerciseText(
                "Lehni si na břicho se smyčkou kolem obou kotníků, jedno chodidlo nech v klidu a druhou patu přitáhni k hýždím.",
                "Boky zůstávají na zemi.")
            case .oneLegStance: HomeExerciseText(
                "Stoj na jedné noze s lehce pokrčeným kolenem.",
                "Váha na celém chodidle, boky v rovině.")
            case .oneLegStanceEyesClosed: HomeExerciseText(
                "Stoupni si na jednu nohu vedle zdi a zavři oči.",
                "Kdykoli potřebuješ, dotkni se zdi.")
            case .oneLegStanceCushion: HomeExerciseText(
                "Stoj na jedné noze na přeloženém polštáři vedle zdi.",
                "Koleno lehce pokrčené, dívej se do jednoho bodu.")
            case .calfRaise: HomeExerciseText(
                "Stoj na obou nohou, vystoupej na špičky a pomalu se vrať.",
                "Až úplně nahoru, váha na palcích.")
            case .singleLegCalfRaise: HomeExerciseText(
                "Stoj na jedné noze s rukou o zeď a vystoupej na špičku.",
                "Koleno natažené, pokaždé stejně vysoko.")
            case .stepCalfRaise: HomeExerciseText(
                "Postav se přední částí chodidel na schod, vystoupej nahoru a klesni pod úroveň schodu.",
                "Drž se zábradlí a využij celý rozsah.")
            case .calfRaiseHold: HomeExerciseText(
                "Vystoupej na špičky a zůstaň nahoře.",
                "Paty vysoko, tělo v klidu.")
            case .seatedCalfRaise: HomeExerciseText(
                "Sedni si se zátěží na kolenou a zvedej paty.",
                "Nahoře krátce zastav, dolů až úplně.")
            case .slowLowering: HomeExerciseText(
                "Vystoupej na obou nohou, přenes váhu na jednu a pomalu klesej.",
                "Počítej celou cestu dolů, nepadej.")
            case .reboundCalfRaise: HomeExerciseText(
                "Dělej rychlé malé výpony bez zastavení dole.",
                "Krátce, pružně a tiše.")
            case .smallHops: HomeExerciseText(
                "Lehce poskakuj na místě z kotníků.",
                "Dopadej tiše, kolena měkká.")
            case .singleLegDeadlift: HomeExerciseText(
                "Na jedné noze se předkloň, druhou nohu natáhni dozadu a zase se narovnej.",
                "Rovná záda, boky rovnoběžně se zemí.")
            case .splitSquatHold: HomeExerciseText(
                "V dlouhém výpadu klesni do poloviny a drž.",
                "Přední pata na zemi, trup vzpřímený.")
            case .wallSit: HomeExerciseText(
                "Opři se zády o zeď a sjeď, až budou kolena pokrčená asi v 60°.",
                "Chodidla vpředu, kolena ve směru špiček.")
            case .splitSquat: HomeExerciseText(
                "V dlouhém postoji spusť zadní koleno k zemi a vrať se nahoru.",
                "Přední koleno jde ve směru špičky.")
            case .splitSquatRearFoot: HomeExerciseText(
                "Se zadní nohou na židli opřené o zeď klesni a vrať se.",
                "Rovnováha nad přední nohou.")
            case .reverseLunge: HomeExerciseText(
                "Udělej krok vzad do výpadu a odraz se zpátky.",
                "Tlač přes celé přední chodidlo.")
            case .stepDown: HomeExerciseText(
                "Stoj na nízkém schodu, pomalu se druhou patou dotkni země a vrať se.",
                "Koleno stojné nohy zůstává nad špičkou.")
            case .stepUp: HomeExerciseText(
                "Polož jednu nohu na schod, vystup na něj a pomalu sestup.",
                "Zvedej se nohou na schodu, neodrážej se spodní.")
            case .gluteBridge: HomeExerciseText(
                "Lehni si na záda s pokrčenými koleny a zvedni pánev.",
                "Stáhni hýždě, neprohýbej bedra.")
            case .singleLegBridge: HomeExerciseText(
                "Lehni si na záda, jedno chodidlo na zemi, druhá noha ve vzduchu, a zvedni pánev.",
                "Boky zůstávají v rovině.")
            case .sideLyingAdduction: HomeExerciseText(
                "Lehni si na bok, horní nohu překřiž vpředu a zvedej spodní nohu.",
                "Spodní noha natažená, zvedej pomalu.")
            case .copenhagenShort: HomeExerciseText(
                "Boční plank na předloktí s horním kolenem na pevné židli, zvedni pánev.",
                "Tělo v jedné přímce.")
            case .sidePlank: HomeExerciseText(
                "Lehni si na bok, opři se o předloktí a zvedni pánev.",
                "Loket pod ramenem, boky vpředu.")
            case .birdDog: HomeExerciseText(
                "V kleku na čtyřech natáhni jednu ruku a opačnou nohu.",
                "Pánev se neotáčí.")
            case .deadBug: HomeExerciseText(
                "Na zádech s koleny nahoře spouštěj jednu ruku a opačnou nohu.",
                "Bedra zůstávají na zemi.")
            case .frontPlank: HomeExerciseText(
                "Drž se na předloktích a špičkách.",
                "Rovná linie, dýchej dál.")
            case .pallofPress: HomeExerciseText(
                "Stoj bokem k ukotvení a tlač gumu od hrudníku rovně před sebe.",
                "Trup se neotáčí.")
            default: nil
            }
        },
        noSwap: "Tady jiná možnost není.",
        warmUpNote: "Začni 2 minutami pochodu na místě.",
        effortNote: "I lehké cvičení musí něco dělat: skonči sérii tak, abys zvládl ještě 2–3 opakování.",
        secondsEach: { "každé asi \($0) s" },
        stopNote: "Skonči při bolesti nad 3 z 10, náhlé ostré bolesti, závrati, bolesti na hrudi nebo neobvyklé dušnosti a když se ti rozpadá technika. S otokem, při kulhání nebo nemoci trénink vynech.",
        bandSafety: "Před každým cvičením zkontroluj gumu i v místě ukotvení, jestli nemá zářezy, trhliny nebo díry; poškozenou vyhoď. Nenatahuj ji na víc než trojnásobek délky, nevěs na ni váhu těla, napnutou nepouštěj a drž ji mimo obličej; výrobci radí i ochranu očí. Cvič pomalu a skladuj ji v chladu, suchu a mimo slunce. Hodně gum obsahuje latex: při alergii na latex použij bezlatexovou, nebo žádnou.",
        anchorSafety: "Gumu ukotvi k pevnému těžkému předmětu, který se nepřevrátí, neposune a gumu nepřeřízne, nebo použij dveřní kotvu na zavřených zamčených dveřích. Nikdy ne za kliku, židli nebo radiátor. Vyzkoušej ji pomalým tahem a během série ji sleduj.",
        householdSafety: "Židli nebo gauč opři o zeď, použij suchý schod se zábradlím, po ručníku klouzej jen na hladké podlaze a rovnováhu cvič vedle zdi. Batoh zavři a začni se 3–5 kg.",
        askFirst: "Než začneš, zeptej se lékaře nebo fyzioterapeuta, pokud máš onemocnění srdce, vysoký krevní tlak, bolesti na hrudi, závratě nebo mdloby; jiné dlouhodobé onemocnění nebo na něj bereš léky; potíže s kostmi, klouby, svaly nebo šlachami teď či v posledních 12 měsících, které by pohyb mohl zhoršit, nebo jsi nedávno po operaci; nebo pokud jsi těhotná, máš cvičit jen pod dohledem nebo jsi dlouho necvičil.",
        blockAreaRecently: "Tuhle partii jsi cvičil dnes nebo včera.",
        blockWeekDone: "Domácí posilování na tento týden máš hotové.",
        blockNordic: "Nordic byl dnes nebo včera, tohle počká.",
        blockGymLegs: "Moc blízko tréninku nohou v posilovně.",
        blockCopenhagen: "Kodaňský cvik už dnes máš.",
        areasTitle: "Partie",
        equipmentTitle: "Co máš doma?",
        ownWeightEnough: "Vlastní váhu máš vždycky a ta stačí.",
        reminderToggle: "Připomenutí",
        reminderTime: "Čas",
        reminderNote: "Ve dnech, kdy se cvičení hodí, nikdy v hodině před výkopem.",
        reminderBody: "Dnešní posilování doma je připravené.",
        buildMine: "Sestavit domácí cvičení",
        changeSetup: "Upravit partie a vybavení",
        pickArea: "Vyber aspoň jednu partii.",
        showToday: "Ukázat dnešní cvičení",
        warmUpName: "Pochod na místě",
        swap: "Vyměnit",
        swapTitle: "Jiné možnosti",
        doneToday: "Dnešní cvičení je hotové.")
}
