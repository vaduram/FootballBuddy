import Foundation

private typealias N = ScoreNumbers

extension ScoreStrings {
    static let cs = ScoreStrings(
        name: "Připravenost na fotbal",
        outOf100: { "\($0)/100" },
        usualDay: { "Běžný den: \($0)" },
        withLevel: { "\($0) · \($1)" },
        accessibility: { "Připravenost na fotbal \($0) ze 100, \($1), podle \($2) ze \($3) ukazatelů." },

        todayAbove: { "Dnes \($0), nad tvým běžným dnem (\($1))." },
        todayNear: { "Dnes \($0), blízko tvého běžného dne (\($1))." },
        todayBelow: { "Dnes \($0), pod tvým běžným dnem (\($1))." },
        off: { "Dnes \($1): \($0) mimo tvůj normál, proto pod \($2)." },
        expectedAfterMatch: { "Po zápase u tebe obvyklé: \($0) \($1)." },
        adding: { "Přidává: \($0)." },
        taking: { "Ubírá: \($0)." },
        allNearUsual: "Všechny ukazatele jsou blízko tvých obvyklých hodnot.",
        restNearUsual: "Ostatní ukazatele jsou blízko tvých obvyklých hodnot.",
        provisional: "Předběžné: chybí dnešní dotazník a ten může číslo ještě výrazně změnit.",
        learning: { needed, have, total in
            "Číslo se ukáže, až bude mít výsledek aspoň \(czechPlural(needed, one: "1 ukazatel", few: "\(needed) ukazatele", many: "\(needed) ukazatelů")) (teď \(have) ze \(total))."
        },
        affectedInside: { "Dnes označeno jako ovlivněné, takže číslem hýbe jen v rámci jeho barvy: \($0)." },
        ill: "Není ti dobře: dnes bez čísla. Odpočívej.",
        changeUp: { "O \($0) víc než včera. Hlavní změna: \($1)." },
        changeDown: { "O \($0) míň než včera. Hlavní změna: \($1)." },

        barsTitle: { "Body proti tvému běžnému dni (\($0))" },
        notCounted: "nepočítá se",
        offTag: "mimo normál",
        afterMatchTag: "po zápase obvyklé",
        illName: "nemoc",

        trendNote: "Stejné ukazatele jako grafy níže, v jednom čísle.",
        trendCaption: { "Dny s číslem: \($0). Zelené \($1), oranžové \($2), červené \($3)." },
        trendEmpty: "Zatím žádný den s číslem. Ukáže se, až bude mít výsledek dost ukazatelů.",
        trendLines: { "Čárkované čáry na \($0) a \($1): tam se mění barva." },
        legendNumber: "Číslo",
        legendProvisional: "Bez dotazníku",

        metrics: { [czech] }
    )

    static var czech: MetricExplanation {
        MetricExplanation(
            id: "readinessScore",
            title: "Připravenost na fotbal (0–100)",
            summary: "Čtyři ukazatele semaforu v jednom čísle: \(N.usual) je tvůj běžný den.",
            what: "Jedno číslo od 0 do 100 z ranního dotazníku, spánku z poslední noci, klidového tepu a s hrudním pásem i ranního HRV. Každý ukazatel přidá nebo ubere body podle toho, kde je vůči tvým obvyklým hodnotám, a karta je vypíše: \(N.usual) plus tyto body je číslo. Nejsou to procenta zotavení a není to Apple Readiness (0–10).",
            why: "Jedno číslo se přečte rychle, ale může schovat, který ukazatel je mimo. Proto jsou body každého ukazatele vždy vidět a číslo drží přesně barvy semaforu.",
            howItWorks: "Každý ukazatel se umístí do pásma, které vidíš v grafech Regenerace: 0 je tvoje obvyklá hodnota, −1 hranice, pod kterou je ukazatel mimo, +1 horní okraj pásma. Nad okrajem už nic nepřidává. Dotazník váží 1/3, spánek 1/3 a srdce 1/3 (klidový tep a HRV po 1/6; bez pásu má klidový tep celou třetinu). Ukazatel bez výsledku se vynechá a jeho váhu si rozdělí ostatní. Číslo je \(N.usual) + \(N.spread) × vážený průměr − \(N.penalty) za každý ukazatel mimo normál (nejvýš za dva). Zelený den je tak vždy \(N.low(.green))–\(N.high(.green)), oranžový \(N.low(.orange))–\(N.high(.orange)) a červený \(N.low(.red))–\(N.high(.red)): číslo nikdy neřekne nic jiného než barva. Den po zápase se dotazník měří proti běžnému dni, takže číslo ukáže, že jsi méně svěží, i když barva zůstane zelená. Číslo se ukáže, až bude mít výsledek aspoň \(czechPlural(N.minimum, one: "1 ukazatel", few: "\(N.minimum) ukazatele", many: "\(N.minimum) ukazatelů")); bez dnešního dotazníku je předběžné; v den, kdy zaškrtneš „Není mi dobře“, číslo není. Doporučení na dnešek i tvoje plány se řídí barvou, ne číslem.",
            whatToDo: "Čti nejdřív barvu, pak body: ukážou, který ukazatel se pohnul. Změny pod zhruba \(N.change) bodů ze dne na den jsou většinou šum, proto aplikace komentuje jen větší. \(N.usual) je tvůj běžný den a 100 výjimečný, ne cíl.",
            limits: "Popisuje tvou regeneraci vůči tvému vlastnímu normálu. Není validované, nepředpovídá výkon, zranění ani nemoc a nedá se srovnávat s jinými hráči ani se skóre připravenosti od Oura, WHOOP, Garminu nebo Applu. Zůstává ve tvých zařízeních a nikam se nesdílí.",
            evidence: "Žádné složené skóre připravenosti nebylo validováno a výrobci své vzorce nezveřejňují. Části vycházejí z výzkumu: dotazník je nejcitlivější ukazatel a pokusy s HRV při ukazateli mimo normál ubraly tvrdý trénink, místo aby ho zprůměrovaly. Čísla \(N.usual), \(N.spread) a \(N.penalty), váhy i minimum jsou vlastní volba aplikace."
        )
    }
}
