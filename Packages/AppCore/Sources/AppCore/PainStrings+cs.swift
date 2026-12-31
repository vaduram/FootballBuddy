import Foundation

extension PainStrings {
    static let cs = PainStrings(
        logTitle: "Deník bolesti",
        anythingHurting: "Bolí tě něco?",
        anythingHurtingDetail: "Zapiš kde a jak moc. Dnešní doporučení s tím počítá.",
        logPain: "Zapsat bolest",
        update: "Aktualizovat",
        gone: "Už nebolí",
        cardNothing: "Nic zapsáno. Když tě něco bolí, zapiš to sem.",
        cardRow: { "\($0) · \($1)/10" },
        cardStale: { "\($0): zapsáno před dvěma týdny nebo dřív. Jak je to teď?" },
        footer: "Nejde o lékařskou radu. Když bolest trvá nebo se zhoršuje, zajdi za odborníkem.",
        historyTitle: "Starší záznamy",

        whereQuestion: "Kde tě to bolí?",
        figureFront: "Zepředu",
        figureBack: "Zezadu",
        levelQuestion: "Jak moc to za posledních 24 hodin bolelo nejvíc?",
        level: { "\($0)/10" },
        levelNone: "0 žádná bolest",
        levelWorst: "10 nejhorší představitelná",
        onsetQuestion: "Jak to začalo?",
        onsetSudden: "Náhle",
        onsetGradual: "Postupně",
        onsetHint: "Náhle znamená v jednu chvíli: při sprintu, souboji, dopadu nebo vytočení.",
        sinceQuestion: "Od kdy?",
        noteTitle: "Poznámka (nepovinná)",
        notePlaceholder: "Uvidíš ji jen ty. Nepiš do ní údaje o jiných lidech.",
        questionsTitle: "Bezpečnostní otázky",
        questionsIntro: "Ano, nebo ne. Tyhle otázky neříkají, co ti je; ukazují, kdy by se na to měl podívat lékař nebo fyzioterapeut.",
        yes: "Ano",
        no: "Ne",
        answerAll: "Pro uložení odpověz na všechny otázky.",
        question: { question, region in
            switch question {
            case .cannotWalk: "Od té doby, co to začalo, nejde ti ujít ani 4 kroky?"
            case .bonyTenderness:
                region == .knee
                    ? "Bolí, když zatlačíš na kostěný výběžek na vnější straně těsně pod kolenem nebo přímo na čéšku?"
                    : "Bolí, když zatlačíš na kostěný výběžek na vnitřní nebo vnější straně kotníku, na kost na vnějším okraji nohy nebo na horní stranu středu nohy?"
            case .kneeBend: "Nejde ti koleno ohnout do pravého úhlu (90°)?"
            case .popSwelling: "Bylo slyšet nebo cítit lupnutí a do pár hodin to oteklo?"
            case .lockingGivingWay: region == .hip ? "Kyčel se zasekává nebo zadrhává?" : "Koleno se zasekává, zadrhává nebo podklesává?"
            case .numbness: "Necitlivost, brnění nebo nová slabost v noze nebo chodidle?"
            case .saddleNumbness: "Necitlivost kolem genitálu nebo hýždí, nebo nové potíže s ovládáním či cítěním močového měchýře nebo střev?"
            case .systemic: "Horečka nebo ti celkově není dobře, nevysvětlitelné hubnutí, nebo bolest, která tě v noci budí a nepoleví, když změníš polohu?"
            case .hardImpact: "Začalo to tvrdým pádem nebo srážkou?"
            case .headKnock: "Byla při tom rána do hlavy?"
            case .chestPain: "Bolest na hrudi, mdloba, bušení srdce nebo nezvyklá dušnost při sportu?"
            case .calfKick: "Bylo to jako náhlé kopnutí do lýtka nebo paty, nebo je lýtko bez úderu oteklé, teplé a zarudlé?"
            }
        },
        flagLabel: { question in
            switch question {
            case .cannotWalk: "nejde ujít 4 kroky"
            case .bonyTenderness: "kost bolí na tlak"
            case .kneeBend: "koleno nejde ohnout do 90°"
            case .popSwelling: "lupnutí s otokem"
            case .lockingGivingWay: "zasekávání nebo podklesávání"
            case .numbness: "necitlivost, brnění nebo slabost"
            case .saddleNumbness: "necitlivost kolem hýždí nebo potíže s močením či stolicí"
            case .systemic: "horečka, hubnutí nebo noční bolest"
            case .hardImpact: "tvrdý pád nebo srážka"
            case .headKnock: "rána do hlavy"
            case .chestPain: "bolest na hrudi nebo mdloba při sportu"
            case .calfKick: "náhlé kopnutí do lýtka nebo oteklé, teplé lýtko"
            }
        },
        flagSevere: "bolest 7/10 nebo víc",
        flagRising: "bolest roste záznam od záznamu",
        list: { joinedList($0, and: "a") },

        emergencyTitle: "Hned vyhledej lékařskou pomoc",
        emergencyBack: { "Bolest zad spolu s necitlivostí kolem hýždí nebo novými potížemi s močovým měchýřem či střevy vyžaduje neodkladnou lékařskou pomoc. Hned volej \($0), nebo jeď na pohotovost." },
        emergencyChest: { "Bolest na hrudi, mdloba, bušení srdce nebo nezvyklá dušnost při sportu vyžadují neodkladnou lékařskou pomoc. Přestaň cvičit a hned volej \($0), nebo jeď na pohotovost." },
        referralTitle: "Nech to zkontrolovat",
        referralBody: { "Něco z tvých odpovědí (\($0)) je důvod, aby se na to podíval lékař nebo fyzioterapeut dřív, než budeš tuhle oblast trénovat. Football Buddy pro ni do té doby trénink neplánuje." },
        referralToday: "Nech to zkontrolovat ještě dnes.",
        headKnockTitle: "Rána do hlavy",
        headKnockBody: "Po ráně do hlavy by tě měl lékař nebo fyzioterapeut zkontrolovat dřív, než budeš znovu trénovat nebo hrát, a říct ti, kdy se smíš vrátit. Football Buddy do té doby žádný trénink nenavrhne.",
        headKnockTimeline: "Britská pravidla pro amatérský sport (Concussion Guidelines for Non-Elite (Grassroots) Sport, aktualizace 2024): nech se do 24 hodin prohlédnout zdravotníkem; aspoň 24 hodin bez sportu a tréninku. Trénink, při kterém může přijít úder do hlavy, až po 14 dnech bez příznaků a zápas nejdřív 21. den (den úderu je den 0). Příznaky déle než 28 dní: jdi k lékaři. Rozhoduje lékař nebo fyzioterapeut, Football Buddy to nepozná.",
        headKnockSigns: "Varovné příznaky, při kterých je potřeba hned lékařská pomoc, v případě potřeby sanitka (stejná pravidla): bezvědomí, zhoršující se vědomí, ztráta paměti, sílící zmatenost nebo podrážděnost, změna chování, nové potíže s řečí, citlivostí, rovnováhou, silou nebo dvojité vidění, křeče, silná nebo sílící bolest hlavy, opakované zvracení, silná bolest krku, podezření na zlomeninu lebky, dřívější operace mozku, porucha srážlivosti, léky na ředění krve, opilost nebo drogy.",
        callNumber: { "Volat \($0)" },
        chestWarningTitle: "Bolest na hrudi nebo mdloba",
        emergencyNumberLine: { "Tísňové číslo: \($0)." },
        recordWarning: "Zapsat a zastavit návrhy tréninku",
        clearButton: "Lékař nebo fyzioterapeut to zkontroloval a smím trénovat",
        clearNote: "Uloží se jen tvoje slovo, nic o návštěvě.",
        restTitle: "Dnes jen regenerace",
        restLevel: { "\($0): \($1)/10. Dnešní doporučení je jen regenerace a doplňky, které tuhle oblast zatěžují, vynecháváme." },
        restWorse: { "\($0): zřetelně hůř než při minulém záznamu. Dnešní doporučení je jen regenerace a doplňky, které tuhle oblast zatěžují, vynecháváme." },
        restNotSettled: { "\($0): ráno po tréninku se to neuklidnilo. Dnešní doporučení je jen regenerace a doplňky, které tuhle oblast zatěžují, vynecháváme." },
        restSudden: "Začalo to náhle v posledních dnech: za dva dny záznam aktualizuj.",
        restCommon: "Regenerace znamená žádný náročný fotbal a žádné doplňky pro tuhle oblast, ne ležení v posteli. Když to do týdne nebude zřetelně lepší nebo se to zhorší, zajdi za lékařem nebo fyzioterapeutem.",
        mildTitle: "Lehčí den",
        mildBody: { "\($0): \($1)/10. Dnešní doporučení je o stupeň lehčí a doplňky, které tuhle oblast zatěžují, vynecháváme." },
        mildKeptTitle: "Bez doplňků, které tuhle oblast zatěžují",
        mildCoachTitle: "Prober to s trenérem",
        mildKeptBody: { "\($0): \($1)/10. Dnešní doporučení zůstává stejné a doplňky, které tuhle oblast zatěžují, vynecháváme." },
        guardLine: "Když budeš trénovat, přestaň se vším, co bolest zvedne nad 3/10. Zítra ráno se dotazník zeptá, jestli se to uklidnilo.",
        painFreeTitle: "Bez bolesti",
        painFreeBody: "Označeno jako pryč. Zase platí obvyklý plán.",
        clearedLine: "Podle tvého záznamu to lékař nebo fyzioterapeut zkontroloval.",
        negativeScreen: "Nic z bezpečnostního seznamu neplatí, takže aplikace drží plán se změnami výše. Neumí říct, co ti je.",
        persistentLine: { "\($0): bolí dva týdny nebo déle, nebo se to vrací. Fyzioterapeut se na to může podívat." },

        dayEmergency: "Deník bolesti: nejdřív lékařská pomoc. Dnes žádný trénink.",
        dayHeadKnock: "Deník bolesti: rána do hlavy. Žádný trénink, dokud lékař nebo fyzioterapeut neřekne, že smíš.",
        dayReferral: { "Deník bolesti, \($0): než to budeš trénovat, nech to zkontrolovat lékařem nebo fyzioterapeutem. Do té doby jen regenerace." },
        dayRest: { "Deník bolesti, \($0) \($1)/10: dnes jen regenerace. Když to přetrvá, zajdi za odborníkem." },
        dayMild: { "Deník bolesti, \($0) \($1)/10: o stupeň lehčeji, žádné doplňky, které to zatěžují. Přestaň se vším, co to zvedne nad 3/10." },
        dayMildKept: { "Deník bolesti, \($0) \($1)/10: žádné doplňky, které to zatěžují. Přestaň se vším, co to zvedne nad 3/10." },
        dayMatch: "Dnes zápas: před hrou to prober s trenérem.",
        dayMatchTomorrow: "Zítra zápas: před hrou to prober s trenérem.",

        statusEmergency: "Hned vyhledej lékařskou pomoc",
        statusReferral: "Nech to zkontrolovat",
        statusHeadKnock: "Bez tréninku do kontroly",
        statusRest: "Dnes jen regenerace",
        statusMild: "Lehčí den, stop nad 3/10",
        statusMildKept: "Bez zatěžujících doplňků, stop nad 3/10",
        statusMildCoach: "Prober to s trenérem, stop nad 3/10",

        morningQuestion: { "\($0) po včerejším tréninku: je to zpátky jako dřív?" },
        morningSettled: "Ano, jako dřív",
        morningWorse: "Ne, hůř",
        routineGuard: "Máš zapsanou bolest. Přestaň, jakmile přesáhne 3/10; zítra ráno se dotazník zeptá, jak to vypadá.",
        routineStop: "Stop: bolest nad 3/10",

        consentIntro: "Než zapíšeš první záznam: co deník bolesti uchovává a proč. Jde o údaje o zdraví, proto je vypnutý, dokud nesouhlasíš.",
        consentRestoreIntro: "Tahle záloha obsahuje deník bolesti. Jde o údaje o zdraví, proto se vrátí, jen když znovu souhlasíš. Bez souhlasu se obnoví zbytek zálohy bez deníku bolesti.",
        consentWhat: "Co: oblast, jak moc to bolí, jak a kdy to začalo, tvoje odpovědi ano/ne a tvoje poznámka.",
        consentWhy: "Proč: abychom ti řekli, kdy zajít za odborníkem, a aby byla doporučení aplikace lehčí. Nic dalšího.",
        consentWhere: "Kde: jen v tomhle iPhonu a v záloze tvého iPhonu. Nikdy se nesdílí s komunitou ani ligou a nikdy nejde do analytiky.",
        consentBackup: "Zálohy: soubor zálohy, který vytvoříš v Nastavení, ho obsahuje. Soubor nemá heslo, tak ho ukládej na soukromé místo.",
        consentDelete: "Kdykoli ho smažeš v Nastavení. Odvoláním souhlasu se smaže celý deník.",
        consentNotMedical: "Football Buddy je fitness aplikace, ne zdravotnický prostředek. Neumí říct, co ti je.",
        consentAgree: "Souhlasím",
        consentDecline: "Teď ne",
        settingsOn: { "Zapnuto od \($0)" },
        settingsOff: "Vypnuto",
        settingsStart: "Zapnout deník bolesti",
        settingsEntries: { czechPlural($0, one: "1 záznam", few: "\($0) záznamy", many: "\($0) záznamů") },
        settingsExport: "Exportovat deník bolesti (CSV)",
        settingsDelete: "Smazat deník bolesti",
        settingsWithdraw: "Odvolat souhlas a smazat",
        settingsFooter: "Zůstává v tomhle iPhonu, v záloze tvého iPhonu a v zálohách, které si vytvoříš. Nikdy se nesdílí s komunitou, ligou ani analytikou.",
        settingsDeleteConfirm: "Z tohoto iPhonu se smažou všechny záznamy bolesti. Uložených záloh se to nedotkne."
    )
}
