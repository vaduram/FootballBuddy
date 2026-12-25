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
        blockCopenhagen: "The Copenhagen exercise is already done today.")
}
