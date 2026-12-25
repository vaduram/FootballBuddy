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
        blockCopenhagen: "L’exercice de Copenhague est déjà fait aujourd’hui.")
}
