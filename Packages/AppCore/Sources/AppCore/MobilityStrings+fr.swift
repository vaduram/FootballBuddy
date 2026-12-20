import Foundation

extension MobilityStrings {
    static let fr = MobilityStrings(
        sectionTitle: "Mobilité et yoga",
        sectionFooter: "Des séries que tu choisis toi-même, chacune avec sa durée exacte. Avant l’entraînement et la veille d’un match, seulement des exercices en mouvement.",
        byArea: "Par zone du corps",
        byAreaDetail: "Une série courte et une longue pour chacune des 9 zones",
        wholeSets: "Séries complètes",
        wholeSetsDetail: "Avant l’entraînement, après un match, soir, matin, yoga, respiration",
        areasFooter: "Courte : un tour pour te mettre en mouvement. Longue : deux tours ou contracter–relâcher. L’amplitude augmente si tu fais la version longue au moins 5 jours par semaine pendant 2 à 4 semaines ; ensuite, 2 à 3 fois par semaine suffisent pour la garder.",
        wholeSetsFooter: "La durée compte chaque maintien, chaque changement de côté (5 s) et chaque passage à l’exercice suivant (15 s), exactement comme la montre le déroule.",
        shortFitsToday: "Aujourd’hui : la version courte",
        length: { length in
            switch length {
            case .short: "Courte"
            case .long: "Longue"
            case .extended: "La plus longue"
            }
        },

        exercisesTitle: "Exercices",
        dynamicOnly: "Toujours en mouvement, sans maintien statique : ça va aussi avant l’entraînement.",
        breakdownWork: { "\($0) s d’exercice" },
        breakdownSwitches: { "\($0) × \($1) s pour changer de côté" },
        breakdownMoves: { "\($0) × \($1) s vers l’exercice suivant" },
        breakdownCountdown: { "\($0) s de décompte" },
        omitted: { "Sans les exercices des zones du journal des douleurs : \($0)." },

        howTitle: "Comment faire",
        mistakeTitle: "Erreur fréquente",
        takeCareTitle: "Attention",

        alternating: "en alternant",
        pnfDose: { "\($0) \(frenchPlural($0, "tour", "tours")) : presser \($1) s, relâcher \($2) s, étirer \($3) s" },
        breaths: { "\($0) \($0 <= 1 ? "respiration" : "respirations")" },
        breathPattern: { "inspire \($0) s, expire \($1) s" },
        boxPattern: { "inspire \($0) s, retiens, expire, retiens" },

        area: frenchArea,
        setTitle: { id in
            switch id {
            case .preTraining: "Avant l’entraînement (dynamique)"
            case .recovery: "Après un match ou un entraînement"
            case .morning: "Matin"
            case .evening: "Retour au calme du soir"
            case .yoga: "Yoga"
            case .breathing: "Respiration"
            case .roller: "Rouleau de massage"
            default: id.area.map(frenchArea) ?? ""
            }
        },
        setPurpose: { id in
            switch id {
            case .hips: "Fléchisseurs de hanche, fessiers et rotation de la hanche."
            case .groin: "L’intérieur des cuisses, peu à peu vers une position plus large."
            case .hamstrings: "L’arrière des cuisses, du mouvement au maintien."
            case .calvesAnkles: "Flexion de la cheville et les deux muscles du mollet."
            case .quads: "L’avant des cuisses et les fléchisseurs de hanche."
            case .lowerBack: "Bouger le bas du dos et se reposer dans des positions calmes."
            case .thoracic: "Tourner et ouvrir le haut du dos."
            case .shoulders: "Cercles des épaules, bras au-dessus de la tête, poitrine."
            case .neck: "Mouvements doux du cou et cercles des épaules."
            case .preTraining: "Un échauffement en mouvement pour ton propre entraînement, la salle ou avant de partir à l’entraînement."
            case .recovery: "Des maintiens calmes après un match ou un entraînement, pour les sensations et le mouvement."
            case .morning: "Un court flow pour te mettre en mouvement le matin."
            case .evening: "Des positions au sol et une respiration lente avant de dormir."
            case .yoga: "Du yoga pour un jour de repos : flow, postures debout, postures au sol et relaxation."
            case .breathing: "Respiration lente, environ 6 respirations par minute."
            case .roller: "Rouler les mollets, les cuisses et le haut du dos, pour le confort."
            }
        },
        setWhy: { id in
            switch id {
            case .preTraining:
                "Les étirements en mouvement juste avant l’effort ne baissent pas la performance et peuvent aider un peu. Un maintien statique de 60 s ou plus par muscle baisse la force et l’explosivité de quelques pour cent, alors cette série n’en a pas. Avant l’entraînement d’équipe, FIFA 11+ reste l’échauffement."
            case .recovery:
                "Pour les sensations et le mouvement. Dans les études, s’étirer après l’effort n’a pas fait revenir la force plus vite et n’a pas réduit les courbatures des 3 jours suivants."
            case .morning:
                "Bouger dans toute ton amplitude la conserve. Les recommandations jugent l’étirement quotidien le meilleur, et des maintiens de 10 à 30 s comptent. De courtes séries quotidiennes s’additionnent sur la semaine."
            case .evening:
                "Des positions calmes au sol et une longue expiration aident à se poser. Dans une petite étude, 15 min de respiration lente avant le coucher pendant 30 jours ont amélioré la façon dont les gens jugeaient leur sommeil. Ça aide à décompresser, certains aussi à s’endormir, mais ça ne garantit pas le sommeil."
            case .yoga:
                "Dans une petite étude chez des sportifs universitaires, 10 semaines de yoga 2 fois par semaine ont amélioré la souplesse et l’équilibre. Chez des footballeurs professionnels, 12 semaines de yoga en plus n’ont pas ralenti les sprints ni les changements de direction (résumé de congrès). Dans les essais, le yoga était aussi sûr que l’exercice habituel."
            case .breathing:
                "Respirer environ 6 fois par minute augmente la variabilité de la fréquence cardiaque pendant et juste après. Dans une étude, 15 min avant le coucher pendant 30 jours ont amélioré le sommeil ressenti. Après des intervalles durs, ça n’a pas accéléré la récupération, alors l’app le propose pour te calmer, pas pour récupérer."
            case .roller:
                "Un rouleau de massage a augmenté l'amplitude de mouvement à peu près autant que l'étirement et n'a pas réduit la force avant l'effort. Cette série est seulement pour la sensation : les études ne montrent ni prévention ni récupération plus rapide."
            default:
                "Tout étirement donne plus d’amplitude juste après. Sur des semaines, elle augmente si tu t’étires régulièrement pendant au moins 2 semaines ; le maintien statique et contracter–relâcher plus que les balancements. Dans les études, environ 5 min par semaine et par muscle, sur au moins 5 jours, ont marché. Les études ne montrent rien de plus, alors l’app ne promet rien de plus."
            }
        },
        kind: { kind in
            switch kind {
            case .dynamic: "Dynamique"
            case .staticHold: "Maintien statique"
            case .pnf: "Contracter–relâcher"
            case .yoga: "Yoga"
            case .breathing: "Respiration"
            case .roller: "Rouleau de massage"
            }
        },
        equipment: { equipment in
            switch equipment {
            case .mat: "Tapis"
            case .band: "Élastique ou serviette"
            case .roller: "Rouleau de massage"
            case .wall: "Mur"
            case .wallOrChair: "Mur ou chaise"
            case .support: "Un appui pour te tenir"
            case .sofaOrWall: "Canapé ou mur"
            case .doorway: "Cadre de porte"
            }
        },
        caution: { caution in
            switch caution {
            case .kneePad: "Mets un coussin sous les genoux. Si l’appui sur le genou te gêne, saute l’exercice."
            case .deepKnee: "Genou très plié : si le genou est comprimé de façon désagréable, prends la version plus facile."
            case .headDown: "Tête en bas : relève-toi lentement, la tête peut tourner."
            case .neckGently: "Le cou seulement en douceur. Ne tire pas avec la main, ne fais pas tourner la tête vers l’arrière."
            case .breath: "Ne bloque pas ta respiration de force. Si la tête tourne, respire normalement."
            case .roller: "Pas de rouleau sur les os, les articulations ni le creux du genou. Seulement une pression supportable."
            }
        },
        cautionStop: "Seulement jusqu’à une légère tension. Douleur vive, fourmillements, engourdissement ou vertige : arrête.",
        cautionProfessional: "Si un médecin ou un kiné t’a dit d’éviter une position, c’est son avis qui compte.",
        exercise: frenchMobilityExercise,

        blockNothingToday: "Journal des douleurs : aucune suggestion d’entraînement aujourd’hui.",
        blockMatchDay: "Jour de match : seulement la respiration ou le court retour au calme du soir.",
        blockDynamicOnly: "Match demain : aujourd’hui seulement des séries en mouvement et la respiration, pas de maintien statique.",
        blockDayLimit: { "Match demain : \($0) min de mobilité au maximum aujourd’hui." },
        blockTooSoon: "Trop tôt après le match pour cette version : la courte convient.",
        blockGentleOnly: "Récupération seulement aujourd’hui : seulement des séries douces (après un match, le soir, respiration, séries courtes par zone).",
        noteAfterTeam: "Jour d’entraînement d’équipe : fais-la après la séance. Avant l’entraînement, l’app s’en tient aux exercices en mouvement.",
        noteTeamWarmUp: "Avant l’entraînement d’équipe, FIFA 11+ reste ton échauffement. Cette série est pour ton propre entraînement ou avant de partir de chez toi.",
        noteNotTraining: "Un retour au calme, pas un entraînement : ça va le jour du match.",
        noteDayLimit: { "Match demain : \($0) min de mobilité au total au maximum aujourd’hui." },

        sideLeft: "Côté gauche",
        sideRight: "Côté droit",
        otherSide: "Autre côté",
        breatheIn: "Inspire",
        holdBreath: "Retiens",
        breatheOut: "Expire",
        pnfPress: "Presse doucement",
        pnfLetGo: "Relâche",
        pnfStretch: "Étire un peu plus"
    )
}

private func frenchArea(_ area: MobilityArea) -> String {
    switch area {
    case .hips: "Hanches"
    case .groin: "Aine"
    case .hamstrings: "Arrière des cuisses"
    case .calvesAnkles: "Mollets et chevilles"
    case .quads: "Avant des cuisses"
    case .lowerBack: "Bas du dos"
    case .thoracic: "Haut du dos"
    case .shoulders: "Épaules"
    case .neck: "Cou"
    }
}

// swiftlint:disable:next cyclomatic_complexity function_body_length
private func frenchMobilityExercise(_ id: MobilityExerciseID) -> MobilityExerciseText {
    typealias T = MobilityExerciseText
    switch id {
    case .legSwings:
        return T("Balancés de jambes avant-arrière",
                 "Mets-toi de profil contre un mur, une main dessus. Balance la jambe tendue vers l’avant et l’arrière, un peu plus loin à chaque fois.",
                 "Le buste bascule, le bas du dos se creuse au balancement arrière.")
    case .hipOpener:
        return T("Ouvrir la porte",
                 "Monte le genou à hauteur de hanche, ouvre-le sur le côté et repose le pied. Reste droit.",
                 "Pencher vers la jambe d’appui.")
    case .hipSwitch9090:
        return T("Bascule 90/90",
                 "Assis, les deux genoux pliés à angle droit, l’un devant, l’autre sur le côté. Bascule les deux genoux de l’autre côté. Dos droit ; tes mains peuvent s’appuyer derrière toi.",
                 "Dos rond, genoux qui tombent trop vite.")
    case .kneelingHipFlexor:
        return T("Fléchisseurs de hanche à genou",
                 "Un genou au sol, l’autre pied devant. Rentre le bassin et serre le fessier de la jambe arrière. Tu le sens à l’avant de la hanche.",
                 "Creuser le bas du dos et pencher en avant au lieu de rentrer le bassin.")
    case .figureFour:
        return T("Le 4, allongé",
                 "Allonge-toi sur le dos. Pose une cheville sur l’autre genou et tire la cuisse du dessous vers ta poitrine. Si le genou du dessus est comprimé, garde la jambe du dessous plus loin.",
                 "Lever la tête et les épaules, appuyer sur le genou avec la main.")
    case .pigeon:
        return T("Pigeon",
                 "À quatre pattes, amène un genou vers la main du même côté, le tibia en biais. Jambe arrière allongée. Appuie-toi sur les mains ou les avant-bras. Version plus facile : le 4, allongé.",
                 "Le bassin tombe du côté de la jambe avant, pression dans le genou.")
    case .worldsGreatestStretch:
        return T("Fente avec rotation",
                 "Grande fente. Pose la main du côté de la jambe avant au sol et approche le coude du pied. Puis tourne ce bras vers le plafond et suis-le du regard. Retour, et recommence.",
                 "Genou arrière qui s’affaisse, dos rond.")
    case .gluteBridge:
        return T("Pont fessier",
                 "Allongé sur le dos, genoux pliés. Monte le bassin, serre les fessiers, tiens un instant, redescends lentement.",
                 "Creuser le bas du dos au lieu de monter avec les fessiers.")
    case .sideLungeShift:
        return T("Transfert de poids latéral",
                 "Pieds écartés. Transfère ton poids sur une jambe et plie-la, l’autre reste tendue. Les deux pieds à plat. Descends plus bas peu à peu.",
                 "Le talon de la jambe pliée se lève, le genou rentre vers l’intérieur.")
    case .rockingAdductor:
        return T("Balancement des adducteurs",
                 "À quatre pattes, tends une jambe sur le côté, pied à plat. Recule lentement le bassin vers le talon puis reviens.",
                 "Dos rond, aller plus loin que ce qui reste agréable.")
    case .butterfly:
        return T("Papillon",
                 "Assis, plantes des pieds l’une contre l’autre, genoux sur les côtés. Dos droit, penche-toi un peu en avant depuis les hanches.",
                 "Pousser les genoux vers le sol avec les mains, poitrine enroulée.")
    case .butterflyContractRelax:
        return T("Papillon, contracter–relâcher",
                 "Position du papillon, mains à l’intérieur des genoux. Pousse 6 s les genoux doucement contre les mains, avec environ un quart de ta force. Relâche 3 s. Puis étire un peu plus loin pendant 20 s. Trois tours.",
                 "Pousser de toute ta force, bloquer la respiration en poussant.")
    case .seatedStraddle:
        return T("Écart assis",
                 "Assis, jambes bien écartées, pointes vers le haut. Penche-toi en avant depuis les hanches, dos droit, mains devant. Les genoux peuvent être un peu pliés.",
                 "Arrondir le dos au lieu de pencher depuis les hanches.")
    case .frog:
        return T("Grenouille",
                 "Sur les avant-bras et les genoux, genoux très écartés, tibias parallèles. Recule lentement le bassin. Position intense : jamais le premier exercice d’une série.",
                 "Le bassin s’affaisse et le dos se creuse.")
    case .inchworm:
        return T("Chenille",
                 "Debout, penche-toi et pose les mains au sol (les genoux peuvent plier). Avance les mains jusqu’en position de pompe. Puis ramène les pieds vers les mains à petits pas.",
                 "Bas du dos creusé en position de pompe.")
    case .straightLegKicks:
        return T("Lancers de jambe tendue",
                 "En marchant, monte la jambe tendue devant toi et va la chercher avec la main opposée. Monte un peu plus haut à chaque pas.",
                 "Dos rond, lancer de toute ta force jusqu’en butée.")
    case .lyingHamstring:
        return T("Arrière de cuisse allongé",
                 "Allongé sur le dos, l’élastique autour d’un pied. Monte la jambe tendue jusqu’à une légère tension ; l’autre jambe reste au sol. Fourmillements dans le mollet ou le pied : relâche et arrête.",
                 "Le bassin se soulève ; genou très plié (un peu, c’est bien).")
    case .hamstringContractRelax:
        return T("Arrière de cuisse, contracter–relâcher",
                 "Même position qu’allongé avec l’élastique. Pousse 6 s le talon vers le bas contre l’élastique, avec environ un quart de ta force. Relâche 3 s. Monte la jambe un peu plus haut pendant 20 s. Trois tours par jambe.",
                 "Pousser de toute ta force.")
    case .downwardDog:
        return T("Chien tête en bas",
                 "À quatre pattes, monte le bassin vers le haut et l’arrière. Dos long, talons vers le sol seulement aussi loin que possible ; les genoux peuvent plier.",
                 "Dos rond parce que les genoux sont verrouillés, épaules aux oreilles.")
    case .forwardFold:
        return T("Flexion avant debout",
                 "Debout, genoux souples. Penche-toi en avant depuis les hanches, tête et bras relâchés.",
                 "Rebondir pour aller plus loin.")
    case .ankleCircles:
        return T("Cercles de cheville",
                 "Debout sur une jambe ; tu peux te tenir. Dessine de grands cercles avec la pointe de l’autre pied, dans les deux sens.",
                 "Petits cercles rapides.")
    case .kneeToWall:
        return T("Genou au mur",
                 "Fente face à un mur, pied avant un peu éloigné du mur. Pousse le genou au-dessus des orteils vers le mur ; le talon reste au sol.",
                 "Le talon se lève, le genou part vers l’intérieur.")
    case .wallCalfStraight:
        return T("Mollet au mur, genou tendu",
                 "Mains au mur, jambe arrière tendue, talon au sol, pointe droite. Avance le bassin vers le mur.",
                 "Pointe tournée vers l’extérieur, talon levé.")
    case .wallCalfBent:
        return T("Mollet au mur, genou plié",
                 "Comme genou tendu, mais plie le genou arrière et descends plus bas. Tu le sens plus bas dans le mollet.",
                 "Le talon se lève.")
    case .downDogPedal:
        return T("Chien tête en bas, pédalage",
                 "En chien tête en bas, plie un genou et pousse l’autre talon vers le sol, puis change.",
                 "Rebondir.")
    case .calfRoll:
        return T("Rouleau, mollets",
                 "Assis, un mollet sur le rouleau, soulève le bassin. Roule lentement du talon jusque sous le genou.",
                 "Rouler vite, passer sur le creux du genou.")
    case .walkingQuadPull:
        return T("Talon-fesse en marchant",
                 "En marchant, attrape le dessus du pied et tire le talon vers la fesse. Genoux serrés, monte sur la pointe de la jambe d’appui.",
                 "Pencher en avant, creuser le bas du dos.")
    case .standingQuad:
        return T("Avant de cuisse debout",
                 "Debout sur une jambe, attrape le dessus de l’autre pied et tire le talon vers la fesse. Rentre le bassin, genoux serrés.",
                 "Le genou part en avant ou sur le côté, dos creusé.")
    case .couchStretch:
        return T("Étirement au canapé",
                 "À genou, le dessus du pied arrière contre un canapé ou un mur, jambe avant en fente. Rentre le bassin et redresse le buste peu à peu. Version plus facile : avant de cuisse debout.",
                 "Creuser le bas du dos.")
    case .lowLunge:
        return T("Fente basse",
                 "Fente, genou arrière au sol. Avance le bassin vers l’avant et le bas. Mains sur le genou avant ou vers le haut.",
                 "Dos creusé, genou avant qui part sur le côté.")
    case .quadRoll:
        return T("Rouleau, avant des cuisses",
                 "Sur les avant-bras, une cuisse sur le rouleau. Roule lentement de la hanche jusqu’au-dessus du genou.",
                 "Bas du dos creusé, rouler sur le genou.")
    case .catCow:
        return T("Chat–vache",
                 "À quatre pattes. En expirant, arrondis le dos et baisse la tête. En inspirant, creuse lentement le dos et relève la tête. Le mouvement part du bassin.",
                 "Bouger seulement la tête, aller trop vite.")
    case .pelvicTilt:
        return T("Bascule du bassin allongé",
                 "Allongé sur le dos, genoux pliés. Plaque doucement le bas du dos au sol, puis laisse-le se creuser un peu.",
                 "Décoller le bassin du sol.")
    case .kneesToChest:
        return T("Genoux à la poitrine",
                 "Allongé sur le dos, serre tes genoux dans tes bras et tire-les vers la poitrine. Tu peux te bercer doucement.",
                 "Lever la tête.")
    case .lyingTwist:
        return T("Torsion allongée",
                 "Allongé sur le dos, pose les genoux pliés d’un côté, bras écartés, tête tournée de l’autre côté. Les épaules restent au sol.",
                 "Forcer les genoux vers le sol.")
    case .childsPose:
        return T("Posture de l’enfant",
                 "À genoux, assieds-toi sur les talons, pose le buste sur les cuisses, bras devant ou le long du corps. Respire dans le dos. Version plus facile : genoux écartés, un coussin entre fesses et talons.",
                 "Bloquer la respiration, épaules crispées.")
    case .sphinx:
        return T("Sphinx",
                 "Allongé sur le ventre, appuie-toi sur les avant-bras, coudes sous les épaules. Poitrine en avant, épaules loin des oreilles, fessiers relâchés. Si la cambrure gêne le bas du dos, saute l’exercice.",
                 "Serrer les fessiers.")
    case .openBook:
        return T("Livre ouvert",
                 "Allongé sur le côté, genoux pliés devant toi. Fais passer le bras du dessus en arc de l’autre côté ; tes yeux suivent la main. Les genoux restent ensemble.",
                 "Les genoux s’écartent et le bassin tourne avec le bras.")
    case .threadTheNeedle:
        return T("Enfiler l’aiguille",
                 "À quatre pattes. Glisse un bras sous l’autre jusqu’à poser l’épaule au sol. Puis tourne-le vers le plafond.",
                 "Le bassin part sur le côté.")
    case .quadrupedRotation:
        return T("Rotation à quatre pattes",
                 "À quatre pattes ou assis sur les talons, une main derrière la tête. Amène le coude vers l’autre main, puis tourne-le vers le plafond.",
                 "Tourner avec le bas du dos au lieu de la poitrine.")
    case .thoracicRoll:
        return T("Rouleau, haut du dos",
                 "Allongé sur le dos, le rouleau en travers sous les omoplates, mains derrière la tête. Penche-toi doucement en arrière sur le rouleau. Puis déplace-le un peu plus haut ou plus bas.",
                 "Rouleau sous le bas du dos, tête renversée en arrière.")
    case .armCircles:
        return T("Cercles de bras",
                 "Debout, fais de grands cercles bras tendus, épaules basses : 10 vers l’avant, 10 vers l’arrière.",
                 "Monter les épaules vers les oreilles.")
    case .wallSlides:
        return T("Glissés au mur",
                 "Dos au mur, avant-bras contre le mur en forme de W. Fais-les glisser lentement vers le haut en Y puis redescends, omoplates basses.",
                 "Le bas du dos se décolle du mur.")
    case .bandPassThrough:
        return T("Passage d’élastique au-dessus de la tête",
                 "Tiens l’élastique avec une prise large. Passe les bras tendus au-dessus de la tête jusque derrière toi, puis reviens. Resserre la prise seulement tant que ça reste agréable.",
                 "Plier les coudes, creuser le bas du dos.")
    case .crossBodyShoulder:
        return T("Bras croisé devant la poitrine",
                 "Avec l’autre main, tire le bras tendu à travers la poitrine. Épaule basse.",
                 "Le buste tourne avec le bras.")
    case .doorwayChest:
        return T("Pectoraux dans l’encadrement de porte",
                 "Avant-bras contre le cadre de porte, coude à hauteur d’épaule. Fais un petit pas en avant et tourne la poitrine à l’opposé du bras. Fourmillements dans la main : arrête.",
                 "L’épaule part en avant vers l’oreille.")
    case .puppyPose:
        return T("Posture du chiot",
                 "À quatre pattes. Avance les mains ; le bassin reste au-dessus des genoux, la poitrine vers le sol.",
                 "Bas du dos creusé, tête qui pend.")
    case .chinTuck:
        return T("Rentrer le menton",
                 "Assis ou debout, bien droit. Recule le menton tout droit (double menton), tiens 2 s, relâche.",
                 "Baisser la tête au lieu de la reculer.")
    case .headTurns:
        return T("Rotations lentes de la tête",
                 "Tourne lentement la tête à droite, reviens au centre, puis à gauche. Seulement aussi loin que c’est confortable.",
                 "Tourner vite, faire rouler la tête vers l’arrière.")
    case .neckSideBend:
        return T("Inclinaison de la tête",
                 "Oreille vers l’épaule, l’autre épaule tirée vers le bas. Pose juste la main sur la tête, ne tire pas. Fourmillements dans le bras : arrête.",
                 "Tirer avec la main, épaule levée.")
    case .shoulderRolls:
        return T("Cercles d’épaules",
                 "Épaules vers le haut, l’arrière et le bas en un cercle fluide.",
                 "Petits cercles rapides.")
    case .sunSalutation:
        return T("Salutation au soleil",
                 "Debout. Inspire, bras en haut. Expire, penche-toi en avant. Inspire, demi-flexion dos plat. Expire, recule en position de pompe et descends genoux et poitrine au sol. Inspire, cobra. Expire, chien tête en bas pendant 5 respirations. Avance, flexion avant, inspire en remontant, expire en baissant les bras. Les genoux peuvent rester au sol.",
                 "Se précipiter, bas du dos creusé en position de pompe.")
    case .warriorTwo:
        return T("Guerrier II",
                 "Pieds très écartés, pointe avant vers l’avant, pointe arrière un peu vers l’intérieur. Plie le genou avant au-dessus de la cheville, bras sur les côtés, regard au-dessus de la main avant.",
                 "Le genou rentre vers l’intérieur, le buste penche en avant.")
    case .triangle:
        return T("Triangle",
                 "Pieds écartés comme pour le guerrier, les deux jambes tendues. Décale le buste au-dessus de la jambe avant et incline-toi sur le côté. Main du bas sur le tibia, main du haut vers le plafond.",
                 "Pencher en avant au lieu de s’incliner sur le côté.")
    case .lizard:
        return T("Lézard",
                 "Fente profonde, les deux mains à l’intérieur du pied avant, genou arrière au sol. Bassin bas, avant-bras au sol si tu peux.",
                 "Dos rond.")
    case .tree:
        return T("Arbre",
                 "Debout sur une jambe, la plante de l’autre pied sur le mollet ou la cuisse, pas sur le genou. Mains à la poitrine ou en haut, regard sur un point.",
                 "Pied qui appuie sur le genou, hanche qui sort sur le côté.")
    case .happyBaby:
        return T("Bébé heureux",
                 "Allongé sur le dos, attrape tes pieds ou tes tibias, genoux vers les aisselles. Le bas du dos reste au sol ; berce-toi doucement.",
                 "Lever la tête et le bassin.")
    case .legsUpTheWall:
        return T("Jambes au mur",
                 "Allonge-toi de profil contre un mur et monte les jambes contre le mur. Fesses contre le mur ou un peu plus loin, bras relâchés.",
                 "Se relever trop vite.")
    case .finalRelaxation:
        return T("Relaxation finale",
                 "Allongé sur le dos, bras le long du corps, paumes vers le haut. Respire librement. Relâche l’un après l’autre le visage, les épaules, les bras, le ventre et les jambes.",
                 "Garder la mâchoire et les épaules crispées.")
    case .slowBreathing:
        return T("Respiration lente",
                 "Assis ou allongé. Inspire par le nez 4 s dans le ventre, expire 6 s. Pas en conduisant ni dans l’eau.",
                 "Forcer de grandes inspirations, monter les épaules.")
    case .longExhale:
        return T("Longue expiration",
                 "Comme la respiration lente, avec une expiration plus longue : inspire 4 s, expire 8 s. Si 8 s, c’est trop, expire 6 s.",
                 "Forcer de grandes inspirations, monter les épaules.")
    case .boxBreathing:
        return T("Respiration carrée",
                 "Inspire 4 s, retiens 4 s, expire 4 s, retiens 4 s. Ne retiens jamais plus de 4 s.",
                 "Retenir la respiration de force.")
    case .bodyScan:
        return T("Scan du corps",
                 "Allonge-toi. Porte ton attention tour à tour sur les pieds, les mollets, les cuisses, le bassin, le ventre, les mains, les épaules et le visage, et relâche chaque zone.",
                 "Passer sur le corps trop vite.")
    }
}
