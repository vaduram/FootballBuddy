import Foundation

extension HomeStrengthStrings {
    static let fr = HomeStrengthStrings(
        title: "Force à la maison",
        intro: "Choisis les zones que tu veux renforcer.",
        sameForEveryone: "Force et équilibre en général, pareil pour tout le monde.",
        withWhat: "Avec un élastique, avec des objets de la maison ou sans rien.",
        ownWeight: "Poids du corps",
        equipment: { item in
            switch item {
            case .longBand: "Élastique long"
            case .miniBand: "Mini-élastique en boucle"
            case .household: "Objets de la maison (mur, marche, chaise, sac à dos, serviette)"
            }
        },
        load: { load in
            switch load {
            case .ownWeight: "Poids du corps"
            case .band: "Avec élastique"
            case .backpack: "Avec sac à dos"
            case .heelsOnChair: "Talons sur une chaise"
            }
        },
        bandUnderFoot: "Grande boucle sous le pied avant et sur les épaules.",
        bandInHands: "Grande boucle sous le pied d’appui, l’autre bout dans les mains.",
        bandOnKnees: "Mini-élastique juste au-dessus des genoux.",
        backpackOnBack: "Sac à dos sur le dos.",
        backpackOnHips: "Sac à dos sur les hanches, tenu avec les mains.",
        heelsOnChair: "Talons sur une chaise stable ou un canapé contre un mur.",
        exercise: { exercise in
            switch exercise {
            case .ankleEversionPress: HomeExerciseText(
                "Assis, pousse le bord extérieur du pied contre un mur ou l’autre pied sans le bouger.",
                "Seul le pied travaille, le genou reste immobile.")
            case .ankleEversionBand: HomeExerciseText(
                "Assis, une boucle autour des deux avant-pieds, tourne un pied vers l’extérieur puis reviens lentement.",
                "Le talon reste au sol.")
            case .adductorSqueeze: HomeExerciseText(
                "Allongé sur le dos, serre un coussin ou tes poings entre les genoux.",
                "Monte la force en 2 secondes et continue de respirer.")
            case .bandAdduction: HomeExerciseText(
                "Debout de côté près d’un point d’ancrage bas, la boucle à la cheville la plus proche, ramène cette jambe devant l’autre.",
                "Reste droit et reviens lentement.")
            case .sideLyingAbduction: HomeExerciseText(
                "Allongé sur le côté, lève la jambe du dessus.",
                "Pointe vers l’avant, jambe légèrement en arrière.")
            case .bandSideWalk: HomeExerciseText(
                "Une boucle au-dessus des genoux, fais de petits pas de côté en demi-squat.",
                "Genoux vers l’extérieur, les pieds ne se touchent jamais.")
            case .bridgeWalkout: HomeExerciseText(
                "Depuis le pont, éloigne les talons à petits pas puis reviens.",
                "Le bassin reste en haut.")
            case .slidingLegCurl: HomeExerciseText(
                "En pont, talons sur une serviette sur un sol lisse, fais glisser les pieds puis ramène-les.",
                "Bassin en haut, lentement à l’aller.")
            case .bandLegCurl: HomeExerciseText(
                "Allongé sur le ventre, une boucle autour des deux chevilles, garde un pied immobile et ramène l’autre talon vers les fesses.",
                "Le bassin reste au sol.")
            case .oneLegStance: HomeExerciseText(
                "Tiens-toi sur une jambe, genou légèrement fléchi.",
                "Poids sur tout le pied, bassin à l’horizontale.")
            case .oneLegStanceEyesClosed: HomeExerciseText(
                "Tiens-toi sur une jambe près d’un mur et ferme les yeux.",
                "Touche le mur dès que tu en as besoin.")
            case .oneLegStanceCushion: HomeExerciseText(
                "Tiens-toi sur une jambe sur un coussin plié, près d’un mur.",
                "Genou souple, regard sur un point fixe.")
            case .calfRaise: HomeExerciseText(
                "Monte sur la pointe des deux pieds, puis redescends lentement.",
                "Monte tout en haut, poids sur les gros orteils.")
            case .singleLegCalfRaise: HomeExerciseText(
                "Sur une jambe, une main au mur, monte sur la pointe du pied.",
                "Genou tendu, la même hauteur à chaque fois.")
            case .stepCalfRaise: HomeExerciseText(
                "L’avant des pieds sur une marche, monte puis descends sous la marche.",
                "Tiens la rampe et utilise toute l’amplitude.")
            case .calfRaiseHold: HomeExerciseText(
                "Monte sur la pointe des pieds et reste en haut.",
                "Talons hauts, corps immobile.")
            case .seatedCalfRaise: HomeExerciseText(
                "Assis avec un poids sur les genoux, soulève les talons.",
                "Marque un temps en haut, redescends complètement.")
            case .slowLowering: HomeExerciseText(
                "Monte sur les deux jambes, passe sur une seule et descends lentement.",
                "Compte toute la descente, sans te laisser tomber.")
            case .reboundCalfRaise: HomeExerciseText(
                "Enchaîne de petits mouvements rapides sur la pointe des pieds, sans arrêt en bas.",
                "Court, élastique et silencieux.")
            case .smallHops: HomeExerciseText(
                "Fais de petits sauts sur place à partir des chevilles.",
                "Réception silencieuse, genoux souples.")
            case .singleLegDeadlift: HomeExerciseText(
                "Sur une jambe, penche le buste en tendant l’autre jambe en arrière, puis redresse-toi.",
                "Dos droit, bassin parallèle au sol.")
            case .splitSquatHold: HomeExerciseText(
                "En fente longue, descends à mi-hauteur et tiens.",
                "Talon avant au sol, buste droit.")
            case .wallSit: HomeExerciseText(
                "Le dos contre un mur, glisse jusqu’à fléchir les genoux à environ 60 degrés.",
                "Pieds en avant, genoux dans l’axe des orteils.")
            case .splitSquat: HomeExerciseText(
                "En fente longue, descends le genou arrière vers le sol et remonte.",
                "Le genou avant suit la pointe du pied.")
            case .splitSquatRearFoot: HomeExerciseText(
                "Pied arrière sur une chaise contre un mur, descends puis remonte.",
                "Garde l’équilibre sur le pied avant.")
            case .reverseLunge: HomeExerciseText(
                "Fais un grand pas en arrière en fente, puis repousse pour revenir.",
                "Pousse avec tout le pied avant.")
            case .stepDown: HomeExerciseText(
                "Sur une marche basse, touche lentement le sol avec l’autre talon, puis remonte.",
                "Le genou d’appui reste au-dessus des orteils.")
            case .stepUp: HomeExerciseText(
                "Pose un pied sur une marche, monte dessus puis redescends lentement.",
                "Pousse avec la jambe sur la marche, pas avec l’autre.")
            case .gluteBridge: HomeExerciseText(
                "Allongé sur le dos, genoux fléchis, soulève le bassin.",
                "Serre les fessiers sans cambrer.")
            case .singleLegBridge: HomeExerciseText(
                "Sur le dos, un pied au sol, l’autre jambe en l’air, soulève le bassin.",
                "Le bassin reste à l’horizontale.")
            case .sideLyingAdduction: HomeExerciseText(
                "Sur le côté, croise la jambe du dessus devant et soulève celle du dessous.",
                "Jambe du dessous tendue, lève lentement.")
            case .copenhagenShort: HomeExerciseText(
                "Planche latérale sur l’avant-bras, genou du dessus sur une chaise stable, soulève le bassin.",
                "Le corps forme une ligne droite.")
            case .sidePlank: HomeExerciseText(
                "Sur le côté, en appui sur l’avant-bras, soulève le bassin.",
                "Coude sous l’épaule, bassin vers l’avant.")
            case .birdDog: HomeExerciseText(
                "À quatre pattes, tends un bras et la jambe opposée.",
                "Le bassin ne tourne pas.")
            case .deadBug: HomeExerciseText(
                "Sur le dos, genoux levés, abaisse un bras et la jambe opposée.",
                "Le bas du dos reste au sol.")
            case .frontPlank: HomeExerciseText(
                "Tiens sur les avant-bras et les orteils.",
                "Ligne droite, continue à respirer.")
            case .pallofPress: HomeExerciseText(
                "De profil par rapport à l’ancrage, pousse la bande droit devant la poitrine.",
                "Le buste ne tourne pas.")
            default: nil
            }
        },
        noSwap: "Pas d’autre choix pour celui-ci.",
        warmUpNote: "Commence par 2 minutes de marche sur place.",
        effortNote: "Même facile, ça doit travailler : arrête chaque série avec 2–3 répétitions en réserve.",
        secondsEach: { "environ \($0) s chacune" },
        stopNote: "Arrête en cas de douleur au-dessus de 3 sur 10, de douleur vive soudaine, de vertige, de douleur à la poitrine ou d’essoufflement inhabituel, ou quand la technique se dégrade. Saute la séance en cas de gonflement, de boiterie ou de maladie.",
        bandSafety: "Avant chaque séance, vérifie l’élastique, aussi au point d’ancrage : entailles, déchirures, trous ; jette-le s’il est abîmé. Ne l’étire jamais au-delà de trois fois sa longueur, ne le charge jamais avec le poids du corps, ne le lâche jamais sous tension et garde-le loin du visage ; les fabricants conseillent aussi une protection des yeux. Bouge lentement et range-le au frais, au sec et à l’abri du soleil. Beaucoup d’élastiques contiennent du latex : en cas d’allergie, prends-en un sans latex ou aucun.",
        anchorSafety: "Accroche l’élastique à un objet fixe et lourd qui ne peut ni basculer, ni glisser, ni le couper, ou utilise une ancre de porte sur une porte fermée à clé. Jamais à une poignée, une chaise ou un radiateur. Teste en tirant lentement et surveille l’ancrage pendant la série.",
        householdSafety: "Cale la chaise ou le canapé contre un mur, prends une marche sèche avec une rampe, ne glisse sur une serviette que sur un sol lisse et travaille l’équilibre près d’un mur. Ferme le sac à dos et commence avec 3–5 kg.",
        askFirst: "Demande à un médecin ou à un kinésithérapeute avant de commencer si tu as une maladie du cœur, de l’hypertension, des douleurs à la poitrine, des vertiges ou des évanouissements ; une autre maladie de longue durée ou un traitement régulier ; une affection des os, articulations, muscles ou tendons, actuelle ou depuis moins de 12 mois, que l’activité pourrait aggraver, ou une opération récente ; ou si tu es enceinte, si on t’a dit de ne faire du sport que sous surveillance ou si tu n’en fais plus depuis longtemps.",
        blockAreaRecently: "Tu as travaillé cette zone aujourd’hui ou hier.",
        blockWeekDone: "Les séances de force à la maison de cette semaine sont faites.",
        blockNordic: "Nordic aujourd’hui ou hier, donc celle-ci attend.",
        blockGymLegs: "Trop près d’une séance de jambes en salle.",
        blockCopenhagen: "L’exercice de Copenhague est déjà fait aujourd’hui.",
        areasTitle: "Zones",
        equipmentTitle: "Qu’as-tu à la maison ?",
        ownWeightEnough: "Le poids du corps est toujours là, et il suffit.",
        reminderToggle: "Rappel",
        reminderTime: "Heure",
        reminderNote: "Les jours où une séance convient, jamais dans l’heure avant un coup d’envoi.",
        reminderBody: "La séance de renforcement du jour est prête.",
        buildMine: "Composer ma séance à la maison",
        changeSetup: "Modifier les zones et le matériel",
        pickArea: "Choisis au moins une zone.",
        showToday: "Voir la séance du jour",
        warmUpName: "Marche sur place",
        swap: "Changer",
        swapTitle: "Autres façons de faire",
        doneToday: "La séance du jour est faite.")
}
