import Foundation

extension SleepProfileStrings {
    static let cs = SleepProfileStrings(
        sleepSettingsTitle: "Spánek",
        needQuestion: "Kolik hodin spánku potřebuješ pro dobré odpočinutí?",
        needQuestionNote: "Odpověď je výchozí odhad plánu spánku, dokud aplikace nemá dost tvých nocí. Pak se ukáže vedle hodnoty z tvých nocí, když se liší o hodinu a víc. Plán nejde pod 7 ani nad 10 hodin. Zůstává v tomto iPhonu a ve tvé vlastní záloze.",
        needNotSure: "Nevím",
        needAnswered: "Potřeba spánku je tvoje vlastní odpověď, dokud hodinky nezaznamenají týden tvých nocí.",
        needCheck: { answer, computed in "Tvoje odpověď je asi \(answer), z tvých nocí vychází asi \(computed). Plán se řídí tvými nocemi." },
        worksShifts: "Pracuji na směny",
        worksShiftsNote: "Pravidelnost se pak ukazuje jen jako informace, nikdy jako cíl. Noci po noční směně označ v přehledu spánku: do obvyklého rozsahu se nepočítají.",
        markNightTitle: "Označit noc",
        markNightNote: "Označená noc se nepočítá do obvyklého rozsahu, potřeby spánku, obvyklého vstávání ani pravidelnosti. Dospávání je v pořádku a nikdy se nepočítá proti tobě.",
        labelNightShift: "Noční směna",
        labelUnusual: "Neobvyklá noc",
        labelNone: "Bez štítku",
        markedNight: { "Poslední noc \($0): označená, takže se nesrovnává s tvým obvyklým a nepočítá se." },
        regularityTitle: "Pravidelnost",
        regularityLearning: "Průměrné časy se ukážou po týdnu zaznamenaných nocí.",
        regularityAverages: { fall, wake in "Za poslední čtyři týdny: usnutí obvykle kolem \(fall), probuzení kolem \(wake)." },
        regularityVariation: { "Za posledních dvanáct týdnů se čas usnutí z noci na noc lišil asi o \($0) min (směrodatná odchylka)." },
        regularityVariationLater: "O kolik se čas usnutí mění z noci na noc, se ukáže asi po šesti týdnech nocí.",
        regularityLeftOut: "Označené noci se nepočítají.",
        regularityNote: "Je to informace o tvých vlastních nocích, žádný cíl.",
        regularityShiftNote: "Tvoje časy se řídí směnami, a proto se z noci na noc mohou hodně lišit. Je to informace, žádný cíl.",
        departureLabel: "Čas odjezdu",
        departureNone: "Nezadáno",
        departureNote: "U venkovního zápasu plán spánku drží 3 hodiny mezi vstáváním a odjezdem, je-li to dřív než podle výkopu. Je to odhad, ne ověřené pravidlo. Žádné připomenutí se nepřidává.",
        planDeparture: { "Odjezd v \($0) si asi žádá dřívější vstávání: plán drží 3 hodiny mezi vstáváním a odjezdem, stejně jako před výkopem. Je to odhad, ne ověřené pravidlo." },
        stagesNewAlgorithm: { major, date in "Od \(date) mají hodinky watchOS \(major), jehož algoritmus spánku se asi liší od předchozího, proto obvyklý rozsah fází začíná znovu." },
        stagesShow: "Ukázat fáze spánku",
        stagesHide: "Skrýt fáze spánku",
        matchDayOff: { list, line in capitalisedSentence("\(list) mimo tvoje běžné hodnoty, proto pod \(line).") }
    )
}
