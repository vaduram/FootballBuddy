import Foundation

extension SleepProfileStrings {
    static let fr = SleepProfileStrings(
        sleepSettingsTitle: "Sommeil",
        needQuestion: "De combien d’heures de sommeil as-tu besoin pour être en forme au réveil ?",
        needQuestionNote: "Ta réponse sert de point de départ au plan de sommeil, tant que l’app n’a pas assez de tes nuits. Ensuite elle s’affiche à côté de la valeur tirée de tes nuits quand les deux diffèrent d’une heure ou plus. Le plan ne descend jamais sous 7 h ni ne dépasse 10 h. Elle reste sur cet iPhone et dans ta propre sauvegarde.",
        needNotSure: "Je ne sais pas",
        needAnswered: "Ton besoin de sommeil est ta propre réponse, jusqu’à ce que la montre ait enregistré une semaine de tes nuits.",
        needCheck: { answer, computed in "Ta réponse : environ \(answer). Tes nuits donnent environ \(computed). Le plan suit tes nuits." },
        worksShifts: "Je travaille en horaires décalés",
        worksShiftsNote: "La régularité n’est alors montrée qu’à titre d’information, jamais comme un objectif. Marque les nuits après un service de nuit dans l’aperçu du sommeil : elles sont exclues de ta plage habituelle.",
        markNightTitle: "Marquer une nuit",
        markNightNote: "Une nuit marquée est exclue de ta plage habituelle, de ton besoin de sommeil, de ton heure de réveil habituelle et de la régularité. Dormir plus pour récupérer est normal et ne se retourne jamais contre toi. Une nuit marquée de 6 heures ou moins reste affichée comme une nuit courte.",
        labelNightShift: "Service de nuit",
        labelUnusual: "Nuit inhabituelle",
        labelNone: "Sans marque",
        markedNight: "Tu as marqué cette nuit : elle n’est pas comparée à tes nuits habituelles et ne compte pas dans ta plage habituelle.",
        regularityTitle: "Régularité",
        regularityLearning: "Les heures moyennes s’affichent après une semaine de nuits enregistrées.",
        regularityAverages: { fall, wake in "Ces quatre dernières semaines, tu t’endormais en général vers \(fall) et te réveillais vers \(wake)." },
        regularityVariation: { "Ces douze dernières semaines, ton heure d’endormissement a varié d’environ \($0) min d’une nuit à l’autre (écart type)." },
        regularityVariationLater: "La variation de ton heure d’endormissement d’une nuit à l’autre s’affiche après environ six semaines de nuits.",
        regularityLeftOut: "Les nuits que tu as marquées sont exclues.",
        regularityNote: "C’est une information sur tes propres nuits, pas un objectif.",
        regularityShiftNote: "Tes horaires suivent tes services et peuvent beaucoup varier d’une nuit à l’autre. C’est une information, pas un objectif.",
        departureLabel: "Heure de départ",
        departureNone: "Non renseignée",
        departureNote: "Pour un match à l’extérieur, le plan de sommeil te réveille au plus tard une heure avant le départ, si c’est plus tôt que 3 heures avant le coup d’envoi. Cette heure est une estimation de l’app, pas une règle éprouvée. Aucun rappel n’est ajouté.",
        planDeparture: { "Départ à \($0) : le plan prévoit le réveil une heure avant. L’heure pour te préparer est une estimation ; prévois plus s’il te faut plus de temps." },
        stagesNewAlgorithm: { major, date in "Depuis le \(date), ta montre est sous watchOS \(major), dont l’algorithme de sommeil diffère probablement du précédent ; la plage habituelle des phases repart donc de zéro." },
        stagesShow: "Afficher les phases du sommeil",
        stagesHide: "Masquer les phases du sommeil",
        matchDayOff: { list, line in capitalisedSentence("\(list) hors de ton habituel, donc sous \(line).") }
    )
}
