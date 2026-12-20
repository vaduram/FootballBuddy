import Foundation

extension SRPEStrings {
    static let fr = SRPEStrings(
        lateMark: "Ajouté après coup",
        lateWhy: "Pourquoi ? Une note donnée plus de 48 heures après la séance est signalée, car le souvenir de l’effort s’estompe. Chez 38 adolescents, la note donnée après 24 heures était presque la même que celle donnée tout de suite (r = 0,98) ; après 72 heures, plus du tout (r = 0,73). Une seule étude, résumé seulement : Scantlebury 2018. La limite de 48 heures est notre choix. La note compte toujours en entier.",
        lateCount: { "Notes ajoutées après coup : \($0)" },
        unrecordedTitle: "Tu as fait une séance sans la montre ?",
        unrecordedBody: "Une séance sans enregistrement manque dans ta charge de la semaine. Ajoute-la avec sa durée et sa difficulté.",
        unrecordedPlanned: { "Pas d’enregistrement pour l’entraînement prévu : \($0)." },
        addSession: "Ajouter une séance",
        addSessionTitle: "Séance sans la montre",
        sessionStart: "Début",
        sessionLength: "Durée",
        sessionEffort: "C’était dur comment ?",
        minutesValue: { "\($0) min" },
        byHand: "Ajoutée à la main, sans enregistrement",
        returnShare: { "Les 7 derniers jours font \($0) % de ta semaine habituelle avant la pause." },
        hardDayOutside: "Journée dure hors du football",
        hardDayOutsideNote: "Une simple note pour toi. Elle ne change aucun chiffre ni aucun conseil."
    )
}
