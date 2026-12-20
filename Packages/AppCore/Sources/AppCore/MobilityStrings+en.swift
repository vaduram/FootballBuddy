import Foundation

extension MobilityStrings {
    static let en = MobilityStrings(
        sectionTitle: "Mobility and yoga",
        sectionFooter: "Sets you pick yourself, each with its exact length. Before training and the day before a match, only moving exercises.",
        byArea: "By body area",
        byAreaDetail: "A short and a long set for each of 9 areas",
        wholeSets: "Whole sets",
        wholeSetsDetail: "Before training, after a match, evening, morning, yoga, breathing",
        areasFooter: "Short: one round to get moving. Long: two rounds or contract–relax. Range of motion grows when you do the long version on at least 5 days a week for 2–4 weeks; after that, 2–3 times a week keeps it.",
        wholeSetsFooter: "The length counts every hold, side switch (5 s) and move to the next exercise (15 s), exactly as the watch runs it.",
        shortFitsToday: "Today: the short version",
        length: { length in
            switch length {
            case .short: "Short"
            case .long: "Long"
            case .extended: "Longest"
            }
        },

        exercisesTitle: "Exercises",
        dynamicOnly: "Moving all the time, no static holds: fine before training too.",
        breakdownWork: { "\($0) s of exercise" },
        breakdownSwitches: { "\($0) × \($1) s to switch sides" },
        breakdownMoves: { "\($0) × \($1) s to the next exercise" },
        breakdownCountdown: { "\($0) s countdown" },
        omitted: { "Leaves out exercises for areas in the pain log: \($0)." },

        howTitle: "How",
        mistakeTitle: "Common mistake",
        takeCareTitle: "Take care",

        alternating: "alternating",
        pnfDose: { "\($0) \(simplePlural($0, "round", "rounds")): press \($1) s, let go \($2) s, stretch \($3) s" },
        breaths: { "\($0) \(simplePlural($0, "breath", "breaths"))" },
        breathPattern: { "\($0) s in, \($1) s out" },
        boxPattern: { "\($0) s in, hold, out, hold" },

        area: englishArea,
        setTitle: { id in
            switch id {
            case .preTraining: "Before training (dynamic)"
            case .recovery: "After a match or training"
            case .morning: "Morning"
            case .evening: "Evening wind-down"
            case .yoga: "Yoga"
            case .breathing: "Breathing"
            case .roller: "Foam roller"
            default: id.area.map(englishArea) ?? ""
            }
        },
        setPurpose: { id in
            switch id {
            case .hips: "Hip flexors, glutes and hip rotation."
            case .groin: "Inner thighs, step by step into a wider stance."
            case .hamstrings: "The back of the thighs, from moving to holding."
            case .calvesAnkles: "Ankle bend and both calf muscles."
            case .quads: "Front of the thighs and the hip flexors."
            case .lowerBack: "Moving the lower back and resting in easy positions."
            case .thoracic: "Turning and opening the upper back."
            case .shoulders: "Shoulder circles, reaching overhead, the chest."
            case .neck: "Gentle neck movement and shoulder rolls."
            case .preTraining: "A moving warm-up for your own training, the gym or before you leave for training."
            case .recovery: "Calm holds after a match or training, for feel and movement."
            case .morning: "A short flow to get moving in the morning."
            case .evening: "Floor positions and slow breathing before bed."
            case .yoga: "Yoga for a day off: flow, standing poses, floor poses and rest."
            case .breathing: "Slow breathing, about 6 breaths a minute."
            case .roller: "Rolling calves, thighs and upper back, for feel."
            }
        },
        setWhy: { id in
            switch id {
            case .preTraining:
                "Moving stretches just before activity don't lower performance and can help a little. Static holds of 60 s or more per muscle lower strength and power by a few percent, so this set has none. Before team training, FIFA 11+ stays the warm-up."
            case .recovery:
                "For feel and movement. In studies, stretching after exercise didn't bring strength back faster and didn't reduce muscle soreness over the next 3 days."
            case .morning:
                "Moving through your full range keeps it. Guidelines call daily stretching the best, and holds of 10–30 s count. Short daily sets add up over the week."
            case .evening:
                "Calm floor positions and a long breath out help you settle. In a small study, 15 min of slow breathing before bed for 30 days improved how people rated their sleep. It helps you wind down, for some also fall asleep, but it can't promise sleep."
            case .yoga:
                "In a small study of college athletes, 10 weeks of yoga twice a week improved flexibility and balance. In professional footballers, 12 weeks of extra yoga didn't make sprints or changes of direction slower (conference abstract). In trials, yoga was as safe as usual exercise."
            case .breathing:
                "Breathing about 6 times a minute raises heart rate variability during and shortly after. In one study, 15 min before bed for 30 days improved rated sleep. After hard intervals it didn't speed up recovery, so the app offers it for calming down, not for recovery."
            case .roller:
                "A foam roller raised range of motion about as much as stretching and didn't lower strength before exercise. This set is for feel only: the studies show no prevention and no faster recovery."
            default:
                "Any stretching gives more range of motion right after it. Range grows over weeks when you stretch regularly for at least 2 weeks; static holds and contract–relax grow it more than swings. About 5 min a week per muscle, on at least 5 days, worked in studies. Studies show nothing more, so the app promises nothing more."
            }
        },
        kind: { kind in
            switch kind {
            case .dynamic: "Dynamic"
            case .staticHold: "Static hold"
            case .pnf: "Contract–relax"
            case .yoga: "Yoga"
            case .breathing: "Breathing"
            case .roller: "Foam roller"
            }
        },
        equipment: { equipment in
            switch equipment {
            case .mat: "Mat"
            case .band: "Band or towel"
            case .roller: "Foam roller"
            case .wall: "Wall"
            case .wallOrChair: "Wall or chair"
            case .support: "Something to hold on to"
            case .sofaOrWall: "Sofa or wall"
            case .doorway: "Door frame"
            }
        },
        caution: { caution in
            switch caution {
            case .kneePad: "Put a pad under your knees. If kneeling bothers the knee, skip the exercise."
            case .deepKnee: "Deep knee bend: if the knee feels pressed, use the easier version."
            case .headDown: "Head down: come up slowly, you may feel dizzy."
            case .neckGently: "Neck only gently. Don't pull with your hand and don't circle your head backwards."
            case .breath: "Don't hold your breath with force. If you feel dizzy, breathe normally."
            case .roller: "No rolling over bones, joints or the back of the knee. Only pressure you can bear."
            }
        },
        cautionStop: "Only to a mild pull. Sharp pain, tingling, numbness or dizziness: stop.",
        cautionProfessional: "If a doctor or physio told you to avoid a position, their word counts.",
        exercise: englishMobilityExercise,

        blockNothingToday: "Pain log: no training suggestions today.",
        blockMatchDay: "Match day: only breathing or the short evening wind-down.",
        blockDynamicOnly: "Match tomorrow: only moving sets and breathing today, no static holds.",
        blockDayLimit: { "Match tomorrow: at most \($0) min of mobility today." },
        blockTooSoon: "Too soon after the match for this version: the short one fits.",
        blockGentleOnly: "Recovery only today: gentle sets only (after a match, evening, breathing, short area sets).",
        noteAfterTeam: "Team-training day: do it after the session. Before training the app keeps to moving exercises.",
        noteTeamWarmUp: "Before team training, FIFA 11+ stays your warm-up. This set is for your own training or before you leave home.",
        noteNotTraining: "A calm-down, not training: fine on match day.",
        noteDayLimit: { "Match tomorrow: at most \($0) min of mobility in total today." },

        sideLeft: "Left side",
        sideRight: "Right side",
        otherSide: "Other side",
        breatheIn: "Breathe in",
        holdBreath: "Hold",
        breatheOut: "Breathe out",
        pnfPress: "Press lightly",
        pnfLetGo: "Let go",
        pnfStretch: "Stretch a bit further"
    )
}

private func englishArea(_ area: MobilityArea) -> String {
    switch area {
    case .hips: "Hips"
    case .groin: "Groin"
    case .hamstrings: "Back of the thighs"
    case .calvesAnkles: "Calves and ankles"
    case .quads: "Front of the thighs"
    case .lowerBack: "Lower back"
    case .thoracic: "Upper back"
    case .shoulders: "Shoulders"
    case .neck: "Neck"
    }
}

// swiftlint:disable:next cyclomatic_complexity function_body_length
private func englishMobilityExercise(_ id: MobilityExerciseID) -> MobilityExerciseText {
    typealias T = MobilityExerciseText
    switch id {
    case .legSwings:
        return T("Leg swings, front and back",
                 "Stand side-on to a wall, one hand on it. Swing the straight leg forwards and back, a little bigger each time.",
                 "Rocking the upper body, arching the lower back on the back swing.")
    case .hipOpener:
        return T("Open the gate",
                 "Lift the knee to hip height, turn it out to the side and put the foot down. Stand tall.",
                 "Leaning towards the standing leg.")
    case .hipSwitch9090:
        return T("90/90 hip switch",
                 "Sit with both knees bent at a right angle, one in front, one to the side. Tip both knees over to the other side. Back straight; your hands may rest behind you.",
                 "Rounded back, dropping the knees over fast.")
    case .kneelingHipFlexor:
        return T("Kneeling hip flexor stretch",
                 "Kneel on one knee, the other foot in front. Tuck the pelvis under and squeeze the glute of the back leg. You feel it at the front of the hip.",
                 "Arching the lower back and leaning forward instead of tucking the pelvis.")
    case .figureFour:
        return T("Figure-4, lying",
                 "Lie on your back. Put one ankle on the other knee and pull the lower thigh towards your chest. If the top knee feels pressed, keep the lower leg further away.",
                 "Lifting the head and shoulders, pushing the knee down with your hand.")
    case .pigeon:
        return T("Pigeon",
                 "From hands and knees, bring one knee towards the same hand, shin at an angle. Back leg long. Rest on your hands or forearms. Easier version: figure-4, lying.",
                 "Hips dropping to the front-leg side, pressure into the knee.")
    case .worldsGreatestStretch:
        return T("Lunge with rotation",
                 "Big lunge. Put the hand on the front-leg side on the floor and bring the elbow towards the foot. Then turn that arm up to the ceiling and look after it. Back, and again.",
                 "Back knee sagging to the floor, rounded back.")
    case .gluteBridge:
        return T("Glute bridge",
                 "Lie on your back, knees bent. Lift the hips, squeeze the glutes, hold a moment, lower slowly.",
                 "Arching the lower back instead of lifting with the glutes.")
    case .sideLungeShift:
        return T("Side lunge shift",
                 "Wide stance. Shift your weight to one leg and bend it; the other stays straight. Both feet flat. Go deeper step by step.",
                 "Heel of the bent leg lifting, knee falling inwards.")
    case .rockingAdductor:
        return T("Adductor rock-back",
                 "On hands and knees, stretch one leg out to the side, foot flat. Slowly move the hips back towards the heel and forward again.",
                 "Rounded back, rocking further than feels comfortable.")
    case .butterfly:
        return T("Butterfly",
                 "Sit with the soles together, knees out to the sides. Straight back, lean slightly forward from the hips.",
                 "Pushing the knees down with your hands, rounded chest.")
    case .butterflyContractRelax:
        return T("Butterfly, contract–relax",
                 "Butterfly position, hands on the inside of the knees. Press the knees lightly against your hands for 6 s, about a quarter of your strength. Let go for 3 s. Then stretch a bit further for 20 s. Three rounds.",
                 "Pressing with full strength, holding your breath while pressing.")
    case .seatedStraddle:
        return T("Seated straddle",
                 "Sit with your legs wide apart, toes up. Lean forward from the hips with a straight back, hands in front. The knees may be slightly bent.",
                 "Rounding the back instead of leaning from the hips.")
    case .frog:
        return T("Frog",
                 "On forearms and knees, knees wide apart, shins parallel. Slowly move the hips back. A strong position: never the first exercise of a set.",
                 "Hips sagging into an arched back.")
    case .inchworm:
        return T("Inchworm",
                 "From standing, bend forward and put your hands on the floor (the knees may bend). Walk your hands out to a push-up position. Then walk your feet in small steps back to your hands.",
                 "Sagging lower back in the push-up position.")
    case .straightLegKicks:
        return T("Straight-leg kicks",
                 "While walking, lift the straight leg in front of you and reach for it with the opposite hand. Go higher step by step.",
                 "Rounded back, swinging hard to the end of the range.")
    case .lyingHamstring:
        return T("Lying hamstring stretch",
                 "Lie on your back, band over one foot. Raise the straight leg until you feel a mild pull; the other leg stays down. Tingling into the calf or foot: ease off and stop.",
                 "Hips lifting; the knee bent a lot (a little is fine).")
    case .hamstringContractRelax:
        return T("Hamstring, contract–relax",
                 "Position of the lying hamstring stretch. Press the heel down against the band for 6 s, about a quarter of your strength. Let go for 3 s. Pull the leg a little higher for 20 s. Three rounds on each leg.",
                 "Pressing with full strength.")
    case .downwardDog:
        return T("Downward dog",
                 "From hands and knees, lift the hips up and back. Long back, heels towards the floor only as far as they go; the knees may bend.",
                 "Rounded back because the knees are locked, shoulders up by the ears.")
    case .forwardFold:
        return T("Standing forward fold",
                 "Stand with soft knees. Fold forward from the hips, head and arms hanging loose.",
                 "Bouncing to reach further.")
    case .ankleCircles:
        return T("Ankle circles",
                 "Stand on one leg; holding on is fine. Draw big circles with the toes of the other foot, both directions.",
                 "Small, quick circles.")
    case .kneeToWall:
        return T("Knee to wall",
                 "Lunge facing a wall, front foot a little away from it. Push the knee over the toes towards the wall; the heel stays down.",
                 "Heel lifting, knee drifting inwards.")
    case .wallCalfStraight:
        return T("Calf stretch, straight knee",
                 "Hands on the wall, back leg straight, heel down, toes pointing forward. Move the hips towards the wall.",
                 "Toes turned out, heel lifted.")
    case .wallCalfBent:
        return T("Calf stretch, bent knee",
                 "As with the straight knee, but bend the back knee and sink lower. You feel it lower in the calf.",
                 "Heel lifting.")
    case .downDogPedal:
        return T("Downward dog, pedalling",
                 "In downward dog, bend one knee and press the other heel towards the floor, then switch.",
                 "Bouncing.")
    case .calfRoll:
        return T("Foam roller, calves",
                 "Sit with one calf on the roller and lift the hips. Roll slowly from the heel to just below the knee.",
                 "Rolling fast, rolling over the back of the knee.")
    case .walkingQuadPull:
        return T("Walking heel pull",
                 "While walking, hold the top of the foot and pull the heel towards your glutes. Knees together, up on the toes of the standing leg.",
                 "Leaning forward, arching the lower back.")
    case .standingQuad:
        return T("Standing quad stretch",
                 "Stand on one leg, hold the top of the other foot and pull the heel towards your glutes. Tuck the pelvis, knees together.",
                 "Knee drifting forward or out, arching the lower back.")
    case .couchStretch:
        return T("Couch stretch",
                 "Kneel with the top of the back foot against a sofa or wall, front leg in a lunge. Tuck the pelvis and straighten up step by step. Easier version: standing quad stretch.",
                 "Arching the lower back.")
    case .lowLunge:
        return T("Low lunge",
                 "Lunge with the back knee down. Move the hips forward and down. Hands on the front knee or up.",
                 "Arching the lower back, front knee drifting out.")
    case .quadRoll:
        return T("Foam roller, thighs",
                 "On your forearms, one thigh on the roller. Roll slowly from the hip to just above the knee.",
                 "Sagging lower back, rolling over the knee.")
    case .catCow:
        return T("Cat–cow",
                 "On hands and knees. Breathing out, round the back and drop the head. Breathing in, slowly arch the back and lift the head. The movement starts at the pelvis.",
                 "Moving only the head, going too fast.")
    case .pelvicTilt:
        return T("Pelvic tilt",
                 "Lie on your back, knees bent. Press the lower back lightly to the floor, then let it arch slightly.",
                 "Lifting the hips off the floor.")
    case .kneesToChest:
        return T("Knees to chest",
                 "Lie on your back, hug your knees and pull them to your chest. Rocking gently is fine.",
                 "Lifting the head.")
    case .lyingTwist:
        return T("Lying twist",
                 "Lie on your back, lay the bent knees to one side, arms out, head turned the other way. Shoulders stay down.",
                 "Forcing the knees to the floor.")
    case .childsPose:
        return T("Child's pose",
                 "Kneel, sit back on your heels, rest your chest on your thighs, arms forward or by your sides. Breathe into your back. Easier version: knees apart, a cushion between glutes and heels.",
                 "Holding your breath, tense shoulders.")
    case .sphinx:
        return T("Sphinx",
                 "Lie on your front on your forearms, elbows under the shoulders. Chest forward, shoulders away from the ears, glutes loose. If the arch bothers the lower back, skip it.",
                 "Squeezing the glutes.")
    case .openBook:
        return T("Open book",
                 "Lie on your side, knees bent in front of you. Sweep the top arm in an arc over to the other side; your eyes follow the hand. Knees stay together.",
                 "Knees sliding apart and the pelvis turning with the arm.")
    case .threadTheNeedle:
        return T("Thread the needle",
                 "On hands and knees. Slide one arm under the other until the shoulder rests on the floor. Then turn it up to the ceiling.",
                 "Hips shifting to the side.")
    case .quadrupedRotation:
        return T("Four-point rotation",
                 "On hands and knees, or sitting back on your heels, one hand behind your head. Turn the elbow down towards the other hand, then up to the ceiling.",
                 "Turning in the lower back instead of the chest.")
    case .thoracicRoll:
        return T("Foam roller, upper back",
                 "Lie on your back, roller across under the shoulder blades, hands behind your head. Lean back gently over the roller. Then move it a little higher or lower.",
                 "Roller under the lower back, head tipped back.")
    case .armCircles:
        return T("Arm circles",
                 "Stand and make big circles with straight arms, shoulders down: 10 forwards, 10 backwards.",
                 "Shrugging the shoulders to the ears.")
    case .wallSlides:
        return T("Wall slides",
                 "Back against the wall, forearms on the wall in a W shape. Slide them slowly up into a Y and back, shoulder blades down.",
                 "Lower back coming off the wall.")
    case .bandPassThrough:
        return T("Band pass-through",
                 "Hold the band with a wide grip. Take the straight arms over your head behind you and back again. Make the grip narrower only while it stays comfortable.",
                 "Bending the elbows, arching the lower back.")
    case .crossBodyShoulder:
        return T("Cross-body shoulder stretch",
                 "Pull the straight arm across your chest with the other hand. Shoulder down.",
                 "Turning the upper body with the arm.")
    case .doorwayChest:
        return T("Doorway chest stretch",
                 "Forearm on the door frame, elbow at shoulder height. Take a small step forward and turn your chest away from the arm. Tingling into the hand: stop.",
                 "Shoulder rolling forward towards the ear.")
    case .puppyPose:
        return T("Puppy pose",
                 "On hands and knees. Walk your hands forward; the hips stay over the knees, chest towards the floor.",
                 "Arched lower back, head hanging.")
    case .chinTuck:
        return T("Chin tuck",
                 "Sit or stand tall. Slide your chin straight back (a double chin), hold 2 s, let go.",
                 "Tilting the head down instead of sliding it back.")
    case .headTurns:
        return T("Slow head turns",
                 "Slowly turn your head to the right, back to the middle, to the left. Only as far as is comfortable.",
                 "Turning fast, circling the head backwards.")
    case .neckSideBend:
        return T("Neck side bend",
                 "Ear towards the shoulder, the other shoulder drawn down. Only rest your hand on your head, don't pull. Tingling into the arm: stop.",
                 "Pulling with the hand, shoulder lifted.")
    case .shoulderRolls:
        return T("Shoulder rolls",
                 "Shoulders up, back and down in one smooth circle.",
                 "Small, quick circles.")
    case .sunSalutation:
        return T("Sun salutation",
                 "Stand. Breathe in, arms up. Breathe out, fold forward. Breathe in, half fold with a flat back. Breathe out, step back to a push-up position and lower knees and chest to the floor. Breathe in, cobra. Breathe out, downward dog for 5 breaths. Step forward, fold, breathe in on the way up, breathe out with the arms down. The knees may stay on the floor.",
                 "Rushing, sagging lower back in the push-up position.")
    case .warriorTwo:
        return T("Warrior II",
                 "Wide stance, front toes forward, back toes slightly in. Bend the front knee over the ankle, arms out to the sides, look over the front hand.",
                 "Knee falling inwards, upper body leaning forward.")
    case .triangle:
        return T("Triangle",
                 "Wide stance as in warrior II, both legs straight. Shift the upper body over the front leg and bend sideways. Lower hand on the shin, top hand to the ceiling.",
                 "Bending forward instead of sideways.")
    case .lizard:
        return T("Lizard",
                 "Deep lunge, both hands inside the front foot, back knee down. Hips low, forearms to the floor if you can.",
                 "Rounded back.")
    case .tree:
        return T("Tree",
                 "Stand on one leg, the other sole on the calf or thigh, not on the knee. Hands at the chest or up, eyes on one point.",
                 "Foot pressing on the knee, hip pushed out.")
    case .happyBaby:
        return T("Happy baby",
                 "Lie on your back, hold your feet or shins, knees towards the armpits. Lower back stays down; rock gently.",
                 "Lifting the head and hips.")
    case .legsUpTheWall:
        return T("Legs up the wall",
                 "Lie side-on to a wall and swing your legs up onto it. Glutes at the wall or a little away, arms loose.",
                 "Getting up quickly.")
    case .finalRelaxation:
        return T("Final relaxation",
                 "Lie on your back, arms by your sides, palms up. Breathe freely. Let go of your face, shoulders, arms, belly and legs one after another.",
                 "Keeping the jaw and shoulders tense.")
    case .slowBreathing:
        return T("Slow breathing",
                 "Sit or lie down. Breathe in through the nose for 4 s into the belly, out for 6 s. Not while driving or in water.",
                 "Forcing big breaths, lifting the shoulders.")
    case .longExhale:
        return T("Long breath out",
                 "Like slow breathing with a longer breath out: 4 s in, 8 s out. If 8 s is too much, breathe out for 6 s.",
                 "Forcing big breaths, lifting the shoulders.")
    case .boxBreathing:
        return T("Box breathing",
                 "Breathe in 4 s, hold 4 s, out 4 s, hold 4 s. Never hold longer than 4 s.",
                 "Holding the breath with force.")
    case .bodyScan:
        return T("Body scan",
                 "Lie down. Notice your feet, calves, thighs, pelvis, belly, hands, shoulders and face one by one, and let each one go loose.",
                 "Rushing through the body.")
    }
}
