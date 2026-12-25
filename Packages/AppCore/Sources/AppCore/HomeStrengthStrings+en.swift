import Foundation

extension HomeStrengthStrings {
    static let en = HomeStrengthStrings(
        title: "Home strength",
        intro: "Pick the areas you want to make stronger.",
        sameForEveryone: "General strength and balance, the same for everyone.",
        withWhat: "With a band, with things at home or with nothing.",
        ownWeight: "Own weight",
        equipment: { item in
            switch item {
            case .longBand: "Long band"
            case .miniBand: "Mini loop band"
            case .household: "Things at home (wall, step, chair, backpack, towel)"
            }
        },
        load: { load in
            switch load {
            case .ownWeight: "Own weight"
            case .band: "With a band"
            case .backpack: "With a backpack"
            case .heelsOnChair: "Heels on a chair"
            }
        },
        bandUnderFoot: "Long loop under your front foot and over your shoulders.",
        bandInHands: "Long loop under your standing foot, the other end in your hands.",
        bandOnKnees: "Mini loop just above your knees.",
        backpackOnBack: "Backpack on your back.",
        backpackOnHips: "Backpack on your hips, held with your hands.",
        heelsOnChair: "Heels on a sturdy chair or sofa that stands against a wall.",
        exercise: { exercise in
            switch exercise {
            case .ankleEversionPress: HomeExerciseText(
                "Sit and press the outer edge of your foot into a wall or your other foot without moving it.",
                "Only the foot works, the knee stays still.")
            case .ankleEversionBand: HomeExerciseText(
                "Sit with a loop around both forefeet and turn one foot outwards, then return slowly.",
                "Your heel stays on the floor.")
            case .adductorSqueeze: HomeExerciseText(
                "Lie on your back and squeeze a cushion or your fists between your knees.",
                "Build up over 2 seconds and keep breathing.")
            case .bandAdduction: HomeExerciseText(
                "Stand sideways to a low anchor with the loop on the near ankle and pull that leg across.",
                "Stand tall and return slowly.")
            case .sideLyingAbduction: HomeExerciseText(
                "Lie on your side and lift the top leg.",
                "Toes forward, leg slightly back.")
            case .bandSideWalk: HomeExerciseText(
                "With a loop above your knees, take small side steps in a half squat.",
                "Knees out, your feet never touch.")
            case .bridgeWalkout: HomeExerciseText(
                "From a bridge, walk your heels away in small steps and back.",
                "Your hips stay up.")
            case .slidingLegCurl: HomeExerciseText(
                "In a bridge with your heels on a towel on a smooth floor, slide your feet out and pull them back.",
                "Hips stay up, slow on the way out.")
            case .bandLegCurl: HomeExerciseText(
                "Lie face down with a loop around both ankles, keep one foot still and pull the other heel towards your buttocks.",
                "Your hips stay on the floor.")
            case .oneLegStance: HomeExerciseText(
                "Stand on one leg with the knee slightly bent.",
                "Weight over the whole foot, hips level.")
            case .oneLegStanceEyesClosed: HomeExerciseText(
                "Stand on one leg next to a wall and close your eyes.",
                "Touch the wall whenever you need to.")
            case .oneLegStanceCushion: HomeExerciseText(
                "Stand on one leg on a folded cushion next to a wall.",
                "Knee slightly bent, eyes on one spot.")
            case .calfRaise: HomeExerciseText(
                "Stand on both feet and rise onto your toes, then lower slowly.",
                "All the way up, weight over the big toes.")
            case .singleLegCalfRaise: HomeExerciseText(
                "Stand on one leg with a hand on the wall and rise onto your toes.",
                "Knee straight, the same height every time.")
            case .stepCalfRaise: HomeExerciseText(
                "Stand with your forefeet on a step, rise up and lower below the step.",
                "Hold the rail and move through the full range.")
            case .calfRaiseHold: HomeExerciseText(
                "Rise onto your toes and stay up.",
                "Heels high, body still.")
            case .seatedCalfRaise: HomeExerciseText(
                "Sit with a weight on your knees and lift your heels.",
                "Pause at the top, lower all the way.")
            case .slowLowering: HomeExerciseText(
                "Rise on both legs, move onto one and lower slowly.",
                "Count the whole way down, no dropping.")
            case .reboundCalfRaise: HomeExerciseText(
                "Do quick small calf raises without stopping at the bottom.",
                "Short, springy and quiet.")
            case .smallHops: HomeExerciseText(
                "Hop lightly on the spot from your ankles.",
                "Land quietly, knees soft.")
            case .singleLegDeadlift: HomeExerciseText(
                "Stand on one leg, tip your trunk forward and reach the other leg back, then stand up.",
                "Back straight, hips square to the floor.")
            case .splitSquatHold: HomeExerciseText(
                "In a long split stance, lower halfway and hold.",
                "Front heel on the floor, trunk upright.")
            case .wallSit: HomeExerciseText(
                "Lean your back on a wall and slide down until your knees are bent to about 60 degrees.",
                "Feet forward, knees in line with your toes.")
            case .splitSquat: HomeExerciseText(
                "In a long stance, lower your back knee towards the floor and come up.",
                "Front knee tracks over the toes.")
            case .splitSquatRearFoot: HomeExerciseText(
                "With your back foot on a chair against a wall, lower and come up.",
                "Stay balanced over the front foot.")
            case .reverseLunge: HomeExerciseText(
                "Step back into a lunge and push back up.",
                "Push through the whole front foot.")
            case .stepDown: HomeExerciseText(
                "Stand on a low step and slowly touch the floor with the other heel, then come up.",
                "The standing knee stays over the toes.")
            case .stepUp: HomeExerciseText(
                "Put one foot on a step and stand up onto it, then step down slowly.",
                "Push with the leg on the step, not the lower one.")
            case .gluteBridge: HomeExerciseText(
                "Lie on your back with knees bent and lift your hips.",
                "Squeeze your buttocks, do not arch your lower back.")
            case .singleLegBridge: HomeExerciseText(
                "Lie on your back, one foot on the floor, the other leg raised, and lift your hips.",
                "Hips stay level.")
            case .sideLyingAdduction: HomeExerciseText(
                "Lie on your side, cross the top leg over in front and lift the bottom leg.",
                "Bottom leg straight, lift slowly.")
            case .copenhagenShort: HomeExerciseText(
                "Side plank on your forearm with the top knee on a sturdy chair, lift your hips.",
                "Body in one straight line.")
            case .sidePlank: HomeExerciseText(
                "Lie on your side, rest on your forearm and lift your hips.",
                "Elbow under the shoulder, hips forward.")
            case .birdDog: HomeExerciseText(
                "On hands and knees, reach one arm and the opposite leg out.",
                "Hips do not rotate.")
            case .deadBug: HomeExerciseText(
                "On your back with knees up, lower one arm and the opposite leg.",
                "Lower back stays on the floor.")
            case .frontPlank: HomeExerciseText(
                "Hold yourself on your forearms and toes.",
                "Straight line, keep breathing.")
            case .pallofPress: HomeExerciseText(
                "Stand side on to the anchor and press the band straight out from your chest.",
                "Trunk does not turn.")
            default: nil
            }
        },
        noSwap: "No other choice for this one.",
        warmUpNote: "Start with 2 minutes of marching on the spot.",
        effortNote: "Easy still has to work: stop each set with 2–3 reps still in you.",
        secondsEach: { "about \($0) s each" },
        stopNote: "Stop on pain above 3 out of 10, a sudden sharp pain, dizziness, chest pain or unusual breathlessness, or when your form breaks down. Skip the session with swelling, a limp or an illness.",
        bandSafety: "Before every session check the band, also where it is anchored, for nicks, tears and holes; throw a damaged one away. Never stretch it past three times its length, never let it carry your body weight, never let go while it is stretched and keep it away from your face; makers also advise eye protection. Move slowly and store it cool, dry and out of the sun. Many bands contain latex: with a latex allergy use a latex-free one or none.",
        anchorSafety: "Anchor the band to a fixed, heavy object that cannot tip, slide or cut it, or use a proper door anchor on a closed, locked door. Never a door handle, a chair or a radiator. Test it with a slow pull and watch it during the set.",
        householdSafety: "Put a chair or sofa against a wall, use a dry step with a rail, slide on a towel only on a smooth floor and balance next to a wall. Close the backpack and start with 3–5 kg.",
        askFirst: "Ask a doctor or physiotherapist before you start if you have a heart condition, high blood pressure, chest pain, dizziness or fainting; another long-term illness or regular medicine for one; a bone, joint, muscle or tendon condition now or in the last 12 months that activity could make worse, or recent surgery; or if you are pregnant, were told to exercise only under supervision, or have not exercised for a long time.",
        blockAreaRecently: "You trained this area today or yesterday.",
        blockWeekDone: "The home strength sessions of this week are done.",
        blockNordic: "Nordic exercise today or yesterday, so this one waits.",
        blockGymLegs: "Too close to a leg session in the gym.",
        blockCopenhagen: "The Copenhagen exercise is already done today.",
        areasTitle: "Areas",
        equipmentTitle: "What do you have at home?",
        ownWeightEnough: "Your own weight is always there, and it is enough.",
        reminderToggle: "Reminder",
        reminderTime: "Time",
        reminderNote: "On days when a session fits, never in the hour before a kickoff.",
        reminderBody: "Today's home strength session is ready.",
        buildMine: "Build my home routine",
        changeSetup: "Change areas and equipment",
        pickArea: "Pick at least one area.",
        showToday: "Show today's session",
        warmUpName: "Marching on the spot",
        swap: "Swap",
        swapTitle: "Other ways to do it",
        doneToday: "Today's session is done.")
}
