import Foundation

extension GuidedStrings {
    static let fr = GuidedStrings(
        startOnWatch: "Lancer sur la montre",
        sentToWatch: "Envoyé à ta montre. Ouvre Football Buddy dessus et touche Commencer.",
        watchAppMissing: "Football Buddy n'est pas sur ton Apple Watch.",
        doneAfterWatch: "La montre enregistre la séance quand tu la termines dessus. Touche « Terminé » seulement si tu l'as faite sans la montre.",

        title: "Séances guidées",
        newFromPhone: "Nouveau depuis l'iPhone",
        emptyList: "Choisis une séance sur l'iPhone et touche « Lancer sur la montre ». Les cinq dernières restent ici, même sans le téléphone.",
        aboutMinutes: { "environ \($0) min" },
        start: "Commencer",
        getReady: "Prépare-toi",

        setOf: { "Série \($0) sur \($1)" },
        repOf: { "Répétition \($0) sur \($1)" },
        roundOf: { "Tour \($0) sur \($1)" },
        sideOf: { "Côté \($0) sur \($1)" },
        rest: "Récupération",
        next: { "Ensuite : \($0)" },
        lastBlock: "Dernier bloc",
        run: "Course",
        shuttleRun: "Navette",
        sprint: "Sprint",
        repsLabel: "répétitions",
        tapDone: "Touche Terminé quand tu as fini.",
        goWhenReady: "Pars quand tu veux.",
        done: "Terminé",
        skip: "Passer",
        pause: "Pause",
        resume: "Reprendre",
        end: "Arrêter",
        endQuestion: "Arrêter la séance ?",
        endAndSave: "Arrêter et enregistrer",
        discard: "Supprimer",
        paused: "En pause",
        heartBelow: "Sous la cible",
        heartInRange: "Dans la cible",
        heartAbove: "Au-dessus de la cible",
        heartRising: "La FC monte encore",
        target: { "Cible \($0)" },
        lastRep: { "Dernière répétition : \($0) m" },

        saved: "Séance enregistrée",
        batterySaved: "Batterie faible : séance enregistrée",
        effortValue: { "Effort \($0)/10" },
        blocksDone: { "Fait : \($0) sur \($1)" },
        countsInLoad: "Sur l'iPhone, elle compte dans la charge et la fatigue comme toute séance en plus.",
        waitsForPhone: "Elle part vers l'iPhone dès qu'il est à proximité."
    )
}
