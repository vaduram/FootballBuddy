import Foundation

private func nights(_ n: Int) -> String { "\(n) \(frenchPlural(n, "nuit", "nuits"))" }

extension SleepStageStrings {
    static let fr = SleepStageStrings(
        awake: "Éveil",
        rem: "Paradoxal",
        core: "Léger",
        deep: "Profond",
        awakeInSentence: "temps d’éveil",
        remInSentence: "sommeil paradoxal",
        coreInSentence: "sommeil léger",
        deepInSentence: "sommeil profond",

        minutes: { "\($0) min" },
        share: { "\($0) % du sommeil" },
        usual: { "d’habitude \($0)–\($1)" },
        firstHalf: { "dont \($0) % dans la première moitié de la nuit" },
        weekAbove: { "7 dernières nuits : plus que d’habitude (médiane \($0))" },
        weekBelow: { "7 dernières nuits : moins que d’habitude (médiane \($0))" },
        shorterNights: { "Ces nuits ont aussi été plus courtes (médiane \($0), d’habitude \($1)). Une nuit plus courte coûte surtout du sommeil paradoxal et léger (Brunner 1990, expérience)." },
        intro: "La nuit dernière, telle que ton appareil l’a estimée. Touche une phase pour voir à quoi elle sert et ce qui l’aide.",
        accuracyNote: "Les phases sont estimées à partir des mouvements, bien moins précisément que la durée totale du sommeil ; le sommeil profond paraît souvent plus court qu’en laboratoire du sommeil. Une nuit en dit peu : l’app ne compare donc que tes propres nuits enregistrées par le même appareil.",
        estimateNote: "Les phases sont une estimation grossière d’après les mouvements.",
        gaugeNote: "Bande : d’habitude. Point : la nuit dernière.",

        learning: { "Ta plage habituelle par phase apparaîtra après encore \(nights($0)) avec phases." },
        noStages: "La nuit dernière n’a pas de phases de sommeil dans Apple Santé, seulement la durée totale. Les phases viennent de l’Apple Watch sous watchOS 9 ou plus récent et de certains autres appareils. Tout le reste de cette page fonctionne sans elles.",
        noStagesSource: { "Tes nuits enregistrées par \($0) n’ont pas de phases de sommeil dans Apple Santé, seulement la durée totale. Les phases viennent de l’Apple Watch sous watchOS 9 ou plus récent et de certains autres appareils. Tout le reste de cette page fonctionne sans elles." },
        noStagesLastNight: "Aucune phase de sommeil enregistrée la nuit dernière, seulement la durée totale. L’Apple Watch n’enregistre les phases que si tu dors plus de 3 heures.",

        shorter: { "plus court de \($0) min" },
        longer: { "plus long de \($0) min" },
        patternHeavyDrinks: { "Après 3 verres ou plus, ton \($0) a été \($1) qu’après les soirées sans alcool (\($2) contre \(nights($3)))." },
        patternDrinks: { "Après les soirées avec alcool, ton \($0) a été \($1) qu’après les soirées sans (\($2) contre \(nights($3)))." },
        patternEveningMatch: { "Après les matchs en soirée, ton \($0) a été \($1) que les autres nuits (\($2) contre \(nights($3)))." },
        patternMatch: { "Après les jours de match, ton \($0) a été \($1) que les autres nuits (\($2) contre \(nights($3)))." },
        patternCaffeine: { "Après de la caféine tardive, ton \($0) a été \($1) que sans (\($2) contre \(nights($3)))." },

        awakeSummary: "De brefs réveils après l’endormissement.",
        awakeWhat: "Se réveiller brièvement la nuit est normal, et on ne s’en souvient souvent pas. En laboratoire du sommeil, des adultes en bonne santé de 20 à 50 ans étaient éveillés environ une demi-heure après le premier endormissement, un peu plus à chaque décennie. Ta montre ne compte que le temps entre l’endormissement et le réveil définitif, et en manque une partie.",
        awakeHelps: [
            "Une chambre ni chaude ni humide (Okamoto-Mizuno 2012, revue).",
            "La caféine seulement plus tôt dans la journée (Gardiner 2023, méta-analyse).",
        ],
        awakeDisrupts: [
            "La caféine l’après-midi ou le soir : en moyenne 12 min d’éveil en plus après l’endormissement (Gardiner 2023, méta-analyse).",
            "La chaleur dans la chambre (Okamoto-Mizuno 2012, revue).",
            "L’alcool : la seconde moitié de la nuit devient plus agitée (Ebrahim 2013, revue).",
        ],
        awakeEvidence: "Forte : les brefs réveils sont normaux et la caféine ajoute de l’éveil ; moyenne pour la chaleur. Sources : Apple 2025, Robbins 2024 et Boulos 2019 (données de laboratoire), Gardiner 2023, Okamoto-Mizuno 2012.",
        remSummary: "La phase des rêves, surtout dans la seconde moitié de la nuit.",
        remWhat: "Pendant le sommeil paradoxal, tes muscles sont relâchés, tes yeux bougent vite et ton cerveau est presque aussi actif qu’à l’éveil. Les périodes les plus longues arrivent vers le matin : une nuit écourtée par un réveil matinal perd donc surtout du sommeil paradoxal ; après une nuit courte, il revient sur une ou deux nuits. Les chercheurs pensent qu’il aide la mémoire et la gestion des émotions, mais cela reste une hypothèse.",
        remHelps: [
            "Une nuit complète avec ton heure de lever habituelle : l’essentiel du sommeil paradoxal arrive dans les dernières heures (Brunner 1990, expérience).",
            "Peu ou pas d’alcool le soir (Gardiner 2025, méta-analyse).",
            "Quand c’est possible, finir un entraînement intense au moins 2 heures avant le coucher : dans les études, le sommeil n’était alors pas perturbé (Frimpong 2021, méta-analyse).",
        ],
        remDisrupts: [
            "L’alcool : le sommeil paradoxal arrive plus tard et il y en a moins, dès environ 2 verres et davantage à chaque verre (Gardiner 2025, méta-analyse).",
            "Une nuit écourtée (Brunner 1990, expérience).",
            "Un entraînement intense qui finit peu avant le coucher : en moyenne un peu moins de sommeil paradoxal (Frimpong 2021, méta-analyse).",
            "Lire des heures sur une tablette lumineuse avant de dormir : moins de sommeil paradoxal, et plus tard (Chang 2015, petite expérience).",
        ],
        remEvidence: "Forte : l’alcool et les nuits courtes réduisent le sommeil paradoxal ; moyenne pour l’entraînement intense tardif ; faible pour son rôle exact dans la mémoire et les émotions. Sources : Gardiner 2025, Brunner 1990, Frimpong 2021, Chang 2015, Walker et van der Helm 2009.",
        coreSummary: "Le sommeil léger, la plus grande partie de la nuit.",
        coreWhat: "« Core » est le nom qu’Apple donne au sommeil léger (stades N1 et N2). Il représente souvent plus de la moitié de la nuit et c’est un sommeil normal, pas un sommeil de moindre qualité. De courtes bouffées d’activité cérébrale, les fuseaux du sommeil, vont de pair avec l’apprentissage des gestes dans des études en laboratoire, mais une revue de 34 études n’a pas trouvé de preuve que le sommeil lui-même améliore l’apprentissage moteur. Les montres y rangent des minutes mal reconnues des autres phases, si bien que le sommeil léger paraît plus long qu’il ne l’est.",
        coreHelps: [
            "Une nuit complète : une nuit courte réduit le sommeil léger comme le sommeil paradoxal (Brunner 1990, expérience).",
        ],
        coreDisrupts: [
            "Une nuit écourtée (Brunner 1990, expérience).",
            "La caféine tardive : plus de sommeil très léger et plus de réveils (Gardiner 2023, méta-analyse).",
        ],
        coreEvidence: "Forte : le sommeil léger est la phase la plus longue et les nuits courtes le réduisent ; faible pour l’idée qu’en avoir plus améliore l’apprentissage technique. Sources : Apple 2025, Brunner 1990, Walker 2002, Pan et Rickard 2015 (méta-analyse).",
        deepSummary: "La phase la plus profonde, surtout dans la première moitié de la nuit.",
        deepWhat: "Le sommeil profond (sommeil lent profond, stade N3) est la phase dont on se réveille le plus difficilement ; il arrive surtout dans les premières heures de la nuit. La plus forte sécrétion nocturne d’hormone de croissance l’accompagne. Que le sommeil profond accélère la récupération musculaire est une hypothèse qui n’a pas été démontrée chez les sportifs. Après une nuit courte, le corps préserve d’abord le sommeil profond et le rattrape la nuit suivante.",
        deepHelps: [
            "Assez de temps pour dormir : le sommeil profond est préservé et rattrapé après une nuit courte (Brunner 1990, expérience).",
            "L’exercice, même le soir : en moyenne un peu plus de sommeil profond (Stutz 2019, méta-analyse).",
            "Une chambre ni chaude ni humide (Okamoto-Mizuno 2012, revue).",
        ],
        deepDisrupts: [
            "La caféine tard dans la journée : en moyenne 11 min de sommeil profond et 45 min de sommeil total en moins. Une estimation par modèle donne environ 9 heures avant le coucher pour un café (environ 107 mg) et environ 13 heures pour une boisson pré-entraînement (environ 220 mg) ; une forte dose peut perturber le sommeil même 12 heures avant (Gardiner 2023, méta-analyse ; Gardiner 2025, essai).",
            "La chaleur humide dans la chambre (Okamoto-Mizuno 2012, revue).",
            "L’alcool ajoute du sommeil profond en début de nuit mais perturbe la seconde moitié (Ebrahim 2013, revue).",
        ],
        deepEvidence: "Forte : le sommeil profond arrive tôt, se rattrape après un manque de sommeil et va de pair avec l’hormone de croissance ; faible pour l’idée qu’il répare les muscles. Sources : Brunner 1990, Van Cauter 2000, Gardiner 2023, Stutz 2019, Halson 2014.",
        accuracy: "L’Apple Watch estime les phases à partir des mouvements de ton poignet et de ta respiration, pas des ondes cérébrales. En laboratoire, elle a montré un sommeil profond plus court de 25 à 43 min et un sommeil léger plus long de 45 à 59 min qu’un laboratoire du sommeil ; pour une seule nuit, l’erreur peut atteindre une heure ou plus. D’autres appareils se trompent dans d’autres sens. Compare des semaines de nuits du même appareil, pas des nuits isolées (Apple 2025, Robbins 2024, Schyvens 2025)."
    )
}
