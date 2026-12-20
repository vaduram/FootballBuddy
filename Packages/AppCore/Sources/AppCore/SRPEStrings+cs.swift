import Foundation

extension SRPEStrings {
    static let cs = SRPEStrings(
        lateMark: "Doplněno později",
        lateWhy: "Proč? Hodnocení zadané déle než 48 hodin po jednotce je označené, protože paměť na námahu slábne. U 38 adolescentů bylo hodnocení za 24 hodin skoro stejné jako hned po jednotce (r = 0,98); za 72 hodin už ne (r = 0,73). Jedna studie, jen abstrakt: Scantlebury 2018. Hranice 48 hodin je naše volba. Hodnocení se počítá celé.",
        lateCount: { "Hodnocení doplněná později: \($0)" },
        unrecordedTitle: "Trénoval jsi bez hodinek?",
        unrecordedBody: "Jednotka bez záznamu chybí v týdenní zátěži. Přidej ji s délkou a s tím, jak byla těžká.",
        unrecordedPlanned: { "Bez záznamu u plánovaného tréninku: \($0)." },
        addSession: "Přidat jednotku",
        addSessionTitle: "Jednotka bez hodinek",
        sessionStart: "Začátek",
        sessionLength: "Délka",
        sessionEffort: "Jak těžké to bylo?",
        minutesValue: { "\($0) min" },
        byHand: "Přidáno ručně, bez záznamu",
        returnShare: { "Posledních 7 dní je \($0) % tvého obvyklého týdne před pauzou." },
        hardDayOutside: "Těžký den mimo fotbal",
        hardDayOutsideNote: "Jen poznámka pro tebe. Nemění žádné číslo ani radu."
    )
}
