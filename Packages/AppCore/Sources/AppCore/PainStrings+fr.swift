import Foundation

extension PainStrings {
    static let fr = PainStrings(
        logTitle: "Journal des douleurs",
        anythingHurting: "Quelque chose te fait mal ?",
        anythingHurtingDetail: "Note où et à quel point. La suggestion du jour en tient compte.",
        logPain: "Noter une douleur",
        update: "Mettre à jour",
        gone: "C’est passé",
        cardNothing: "Rien de noté. Si quelque chose te fait mal, note-le ici.",
        cardRow: { "\($0) · \($1)/10" },
        cardStale: { "\($0) : noté il y a deux semaines ou plus. Et maintenant ?" },
        footer: "Ce n’est pas un avis médical. Consulte un professionnel si la douleur persiste ou s’aggrave.",
        historyTitle: "Entrées précédentes",

        whereQuestion: "Où as-tu mal ?",
        figureFront: "De face",
        figureBack: "De dos",
        levelQuestion: "Quelle intensité au pire sur les dernières 24 heures ?",
        level: { "\($0)/10" },
        levelNone: "0 aucune douleur",
        levelWorst: "10 la pire imaginable",
        onsetQuestion: "Comment ça a commencé ?",
        onsetSudden: "Soudainement",
        onsetGradual: "Progressivement",
        onsetHint: "Soudainement veut dire à un moment précis : un sprint, un duel, une réception ou une torsion.",
        sinceQuestion: "Depuis quand ?",
        noteTitle: "Note (facultative)",
        notePlaceholder: "Toi seul la vois. N’y mets pas d’informations sur d’autres personnes.",
        questionsTitle: "Questions de sécurité",
        questionsIntro: "Oui ou non. Ces questions ne disent pas ce qui ne va pas ; elles montrent quand un médecin ou un kiné devrait regarder.",
        yes: "Oui",
        no: "Non",
        answerAll: "Réponds à toutes les questions pour enregistrer.",
        question: { question, region in
            switch question {
            case .cannotWalk: "Depuis que ça a commencé, es-tu incapable de faire 4 pas ?"
            case .bonyTenderness:
                region == .knee
                    ? "As-tu mal quand tu appuies sur la bosse osseuse à l’extérieur, juste sous le genou, ou sur la rotule elle-même ?"
                    : "As-tu mal quand tu appuies sur la bosse osseuse à l’intérieur ou à l’extérieur de la cheville, sur l’os du bord externe du pied ou sur le dessus du milieu du pied ?"
            case .kneeBend: "Es-tu incapable de plier le genou à angle droit (90°) ?"
            case .popSwelling: "As-tu entendu ou senti un claquement, et est-ce que ça a gonflé en quelques heures ?"
            case .lockingGivingWay:
                region == .hip ? "La hanche se bloque-t-elle ou accroche-t-elle ?" : "Le genou se bloque-t-il, accroche-t-il ou se dérobe-t-il ?"
            case .numbness: "Engourdissement, fourmillements ou nouvelle faiblesse dans une jambe ou un pied ?"
            case .saddleNumbness: "Engourdissement autour des parties génitales ou des fesses, ou nouveaux problèmes pour contrôler ou sentir la vessie ou les intestins ?"
            case .systemic: "Fièvre ou sensation d’être malade, perte de poids inexpliquée, ou douleur qui te réveille la nuit et ne diminue pas quand tu changes de position ?"
            case .hardImpact: "Est-ce que ça a commencé par une grosse chute ou une collision ?"
            case .headKnock: "T’es-tu cogné la tête ?"
            case .chestPain: "Pendant l’effort, douleur dans la poitrine, évanouissement, cœur qui s’emballe ou essoufflement inhabituel ?"
            case .calfKick: "As-tu senti comme un coup de pied soudain dans le mollet ou le talon, ou le mollet est-il gonflé, chaud et rouge sans choc ?"
            }
        },
        flagLabel: { question in
            switch question {
            case .cannotWalk: "impossible de faire 4 pas"
            case .bonyTenderness: "l’os fait mal à la pression"
            case .kneeBend: "genou impossible à plier à 90°"
            case .popSwelling: "un claquement avec gonflement"
            case .lockingGivingWay: "blocage ou dérobement"
            case .numbness: "engourdissement, fourmillements ou faiblesse"
            case .saddleNumbness: "engourdissement autour des fesses ou problèmes de vessie ou d’intestins"
            case .systemic: "fièvre, perte de poids ou douleur nocturne"
            case .hardImpact: "une grosse chute ou une collision"
            case .headKnock: "un coup à la tête"
            case .chestPain: "douleur dans la poitrine ou évanouissement à l’effort"
            case .calfKick: "un coup soudain dans le mollet ou un mollet gonflé et chaud"
            }
        },
        flagSevere: "douleur à 7/10 ou plus",
        flagRising: "douleur qui augmente d’une entrée à l’autre",
        list: { joinedList($0, and: "et") },

        emergencyTitle: "Demande une aide médicale maintenant",
        emergencyBack: { "Une douleur au dos avec un engourdissement autour des fesses ou de nouveaux problèmes de vessie ou d’intestins demande une aide médicale urgente. Appelle le \($0) ou va aux urgences maintenant." },
        emergencyChest: { "Une douleur dans la poitrine, un évanouissement, un cœur qui s’emballe ou un essoufflement inhabituel pendant l’effort demande une aide médicale urgente. Arrête l’effort et appelle le \($0) ou va aux urgences maintenant." },
        referralTitle: "Fais-le voir",
        referralBody: { "Une de tes réponses (\($0)) est une raison de faire voir ça à un médecin ou à un kiné avant d’entraîner cette zone. Football Buddy ne prévoit pas d’entraînement pour elle d’ici là." },
        referralToday: "Fais-le voir aujourd’hui.",
        headKnockTitle: "Coup à la tête",
        headKnockBody: "Après un coup à la tête, un médecin ou un kiné devrait te voir avant que tu t’entraînes ou joues à nouveau, et te dire quand tu peux reprendre. Football Buddy ne propose aucun entraînement d’ici là.",
        headKnockTimeline: "Recommandations britanniques pour le sport amateur (Concussion Guidelines for Non-Elite (Grassroots) Sport, mise à jour 2024) : fais-toi examiner par un professionnel de santé dans les 24 heures ; au moins 24 heures sans sport ni entraînement. Un entraînement où la tête peut être touchée seulement après 14 jours sans symptômes, et un match au plus tôt le jour 21 (le jour du coup est le jour 0). Symptômes pendant plus de 28 jours : va voir un médecin. Un médecin ou un kiné décide ; Football Buddy ne le peut pas.",
        headKnockSigns: "Signes d’alerte qui demandent une aide médicale urgente, une ambulance si besoin (mêmes recommandations) : perte de connaissance, conscience qui se dégrade, perte de mémoire, confusion ou irritabilité croissantes, changement de comportement, nouveaux troubles de la parole, de la sensibilité, de l’équilibre, de la force ou vision double, convulsions, mal de tête sévère ou qui s’aggrave, vomissements répétés, forte douleur au cou, fracture du crâne suspectée, opération du cerveau antérieure, trouble de la coagulation, anticoagulants, être sous l’effet de l’alcool ou de drogues.",
        callNumber: { "Appeler le \($0)" },
        chestWarningTitle: "Douleur à la poitrine ou malaise",
        emergencyNumberLine: { "Numéro d’urgence : \($0)." },
        recordWarning: "Noter et arrêter les suggestions d’entraînement",
        clearButton: "Un médecin ou un kiné l’a vu et je peux m’entraîner",
        clearNote: "Seule ta déclaration est enregistrée, rien sur la consultation.",
        restTitle: "Récupération seulement aujourd’hui",
        restLevel: { "\($0) : \($1)/10. La suggestion du jour est la récupération seulement, et les extras qui sollicitent cette zone sont retirés." },
        restWorse: { "\($0) : nettement pire qu’à la dernière entrée. La suggestion du jour est la récupération seulement, et les extras qui sollicitent cette zone sont retirés." },
        restNotSettled: { "\($0) : ça ne s’était pas calmé le matin après l’entraînement. La suggestion du jour est la récupération seulement, et les extras qui sollicitent cette zone sont retirés." },
        restSudden: "Ça a commencé soudainement ces derniers jours : mets à jour cette entrée dans deux jours.",
        restCommon: "Récupération veut dire pas de football intense ni d’extras pour cette zone, pas rester au lit. Si ce n’est pas nettement mieux en une semaine, ou si ça s’aggrave, consulte un médecin ou un kiné.",
        mildTitle: "Une journée plus légère",
        mildBody: { "\($0) : \($1)/10. La suggestion du jour est d’un cran plus légère, et les extras qui sollicitent cette zone sont retirés." },
        mildKeptTitle: "Pas d’extras qui sollicitent cette zone",
        mildCoachTitle: "Parles-en à ton entraîneur",
        mildKeptBody: { "\($0) : \($1)/10. La suggestion du jour reste la même, et les extras qui sollicitent cette zone sont retirés." },
        guardLine: "Si tu t’entraînes, arrête tout ce qui la fait monter au-dessus de 3/10. Demain matin, le questionnaire te demandera si ça s’est calmé.",
        painFreeTitle: "Pas de douleur",
        painFreeBody: "Marquée comme passée. Le plan habituel s’applique de nouveau.",
        clearedLine: "Selon ta déclaration, un médecin ou un kiné l’a vu.",
        negativeScreen: "Rien de la liste de sécurité ne s’applique, donc l’app garde son plan avec les changements ci-dessus. Elle ne peut pas dire ce qui ne va pas.",
        persistentLine: { "\($0) : douloureux depuis deux semaines ou plus, ou à répétition. Un kiné peut regarder." },

        dayEmergency: "Journal des douleurs : d’abord une aide médicale. Pas d’entraînement aujourd’hui.",
        dayHeadKnock: "Journal des douleurs : coup à la tête. Pas d’entraînement tant qu’un médecin ou un kiné ne l’autorise pas.",
        dayReferral: { "Journal des douleurs, \($0) : fais-le voir par un médecin ou un kiné avant de l’entraîner. Récupération seulement d’ici là." },
        dayRest: { "Journal des douleurs, \($0) \($1)/10 : récupération seulement aujourd’hui. Consulte un professionnel si ça persiste." },
        dayMild: { "Journal des douleurs, \($0) \($1)/10 : un cran plus léger, pas d’extras qui la sollicitent. Arrête tout ce qui la fait monter au-dessus de 3/10." },
        dayMildKept: { "Journal des douleurs, \($0) \($1)/10 : pas d’extras qui la sollicitent. Arrête tout ce qui la fait monter au-dessus de 3/10." },
        dayMatch: "Match aujourd’hui : parles-en à ton entraîneur avant de jouer.",
        dayMatchTomorrow: "Match demain : parles-en à ton entraîneur avant de jouer.",

        statusEmergency: "Aide médicale maintenant",
        statusReferral: "À faire voir",
        statusHeadKnock: "Pas d’entraînement avant contrôle",
        statusRest: "Récupération seulement aujourd’hui",
        statusMild: "Journée plus légère, stop au-dessus de 3/10",
        statusMildKept: "Pas d’extras qui la sollicitent, stop au-dessus de 3/10",
        statusMildCoach: "Parles-en à ton entraîneur, stop au-dessus de 3/10",

        morningQuestion: { "\($0) après l’entraînement d’hier : revenu comme avant ?" },
        morningSettled: "Oui, comme avant",
        morningWorse: "Non, pire",
        routineGuard: "Tu as noté une douleur. Arrête dès qu’elle dépasse 3/10 ; demain matin, le questionnaire te demandera comment ça va.",
        routineStop: "Stop : douleur au-dessus de 3/10",

        consentIntro: "Avant ta première entrée : ce que le journal des douleurs garde et pourquoi. Ce sont des données de santé, il reste donc désactivé tant que tu n’as pas accepté.",
        consentRestoreIntro: "Cette sauvegarde contient un journal des douleurs. Ce sont des données de santé, il ne revient donc que si tu acceptes à nouveau. Sinon, le reste de la sauvegarde est restauré sans le journal des douleurs.",
        consentWhat: "Quoi : la zone, l’intensité, comment et quand ça a commencé, tes réponses oui/non et ta note.",
        consentWhy: "Pourquoi : pour te dire quand consulter un professionnel et pour alléger les suggestions de l’app. Rien d’autre.",
        consentWhere: "Où : uniquement sur cet iPhone et dans la sauvegarde de ton iPhone. Jamais partagé avec la communauté ou la ligue, jamais envoyé à des outils d’analyse.",
        consentBackup: "Sauvegardes : le fichier de sauvegarde que tu crées dans Réglages le contient. Le fichier n’a pas de mot de passe, garde-le dans un endroit privé.",
        consentDelete: "Supprime-le quand tu veux dans Réglages. Retirer ton accord supprime tout le journal.",
        consentNotMedical: "Football Buddy est une app de fitness, pas un dispositif médical. Elle ne peut pas dire ce qui ne va pas.",
        consentAgree: "J’accepte",
        consentDecline: "Pas maintenant",
        settingsOn: { "Activé depuis le \($0)" },
        settingsOff: "Désactivé",
        settingsStart: "Activer le journal des douleurs",
        settingsEntries: { $0 <= 1 ? "\($0) entrée" : "\($0) entrées" },
        settingsExport: "Exporter le journal des douleurs (CSV)",
        settingsDelete: "Supprimer le journal des douleurs",
        settingsWithdraw: "Retirer l’accord et supprimer",
        settingsFooter: "Reste sur cet iPhone, dans la sauvegarde de ton iPhone et dans les sauvegardes que tu crées. Jamais partagé avec la communauté, la ligue ou des outils d’analyse.",
        settingsDeleteConfirm: "Toutes les entrées de douleur sont supprimées de cet iPhone. Les sauvegardes enregistrées ne sont pas touchées."
    )
}
