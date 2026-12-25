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
        blockCopenhagen: "Kodaňský cvik už dnes máš.")
}
