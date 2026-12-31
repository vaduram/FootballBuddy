import Foundation

extension PainStrings {
    static let en = PainStrings(
        logTitle: "Pain log",
        anythingHurting: "Anything hurting?",
        anythingHurtingDetail: "Log where and how much. Today's suggestion takes it into account.",
        logPain: "Log pain",
        update: "Update",
        gone: "It's gone",
        cardNothing: "Nothing logged. If something hurts, log it here.",
        cardRow: { "\($0) · \($1)/10" },
        cardStale: { "\($0): logged two weeks ago or more. How is it now?" },
        footer: "Not medical advice. See a professional if pain persists or gets worse.",
        historyTitle: "Earlier entries",

        whereQuestion: "Where does it hurt?",
        figureFront: "From the front",
        figureBack: "From behind",
        levelQuestion: "How bad is it at its worst in the last 24 hours?",
        level: { "\($0)/10" },
        levelNone: "0 no pain",
        levelWorst: "10 worst imaginable",
        onsetQuestion: "How did it start?",
        onsetSudden: "Suddenly",
        onsetGradual: "Gradually",
        onsetHint: "Suddenly means at one moment: a sprint, a tackle, a landing or a twist.",
        sinceQuestion: "Since when?",
        noteTitle: "Note (optional)",
        notePlaceholder: "Only you see it. Leave out other people's details.",
        questionsTitle: "Safety questions",
        questionsIntro: "Yes or no. These questions don't tell what is wrong; they show when a doctor or physio should look at it.",
        yes: "Yes",
        no: "No",
        answerAll: "Answer every question to save.",
        question: { question, region in
            switch question {
            case .cannotWalk: "Since it started, have you been unable to walk 4 steps?"
            case .bonyTenderness:
                region == .knee
                    ? "Does it hurt when you press the bony bump on the outer side just below the knee, or the kneecap itself?"
                    : "Does it hurt when you press the bony bump on the inside or outside of the ankle, the bone on the outer edge of the foot, or the top of the middle of the foot?"
            case .kneeBend: "Are you unable to bend the knee to a right angle (90°)?"
            case .popSwelling: "Did you hear or feel a pop, and did it swell within a few hours?"
            case .lockingGivingWay: region == .hip ? "Does the hip lock or catch?" : "Does the knee lock, catch or give way?"
            case .numbness: "Any numbness, tingling or new weakness in a leg or foot?"
            case .saddleNumbness: "Any numbness around the genitals or buttocks, or new problems controlling or feeling your bladder or bowel?"
            case .systemic: "Fever or feeling unwell, weight loss you can't explain, or pain that wakes you at night and doesn't ease when you change position?"
            case .hardImpact: "Did it start with a hard fall or a collision?"
            case .headKnock: "Did you knock your head?"
            case .chestPain: "During exercise, any chest pain, fainting, racing heartbeat or unusual breathlessness?"
            case .calfKick: "Did it feel like a sudden kick in the calf or heel, or is the calf swollen, warm and red without a knock?"
            }
        },
        flagLabel: { question in
            switch question {
            case .cannotWalk: "can't walk 4 steps"
            case .bonyTenderness: "the bone hurts when pressed"
            case .kneeBend: "can't bend the knee to 90°"
            case .popSwelling: "a pop with swelling"
            case .lockingGivingWay: "locking or giving way"
            case .numbness: "numbness, tingling or weakness"
            case .saddleNumbness: "numbness around the buttocks or bladder or bowel problems"
            case .systemic: "fever, weight loss or night pain"
            case .hardImpact: "a hard fall or collision"
            case .headKnock: "a knock to the head"
            case .chestPain: "chest pain or fainting during exercise"
            case .calfKick: "a sudden kick in the calf or a swollen, warm calf"
            }
        },
        flagSevere: "pain at 7/10 or more",
        flagRising: "pain rising from entry to entry",
        list: { joinedList($0, and: "and") },

        emergencyTitle: "Get medical help now",
        emergencyBack: { "Back pain together with numbness around the buttocks or new bladder or bowel problems needs urgent medical help. Call \($0), or go to an emergency department now." },
        emergencyChest: { "Chest pain, fainting, a racing heartbeat or unusual breathlessness during exercise needs urgent medical help. Stop exercising and call \($0), or go to an emergency department now." },
        referralTitle: "Have it checked",
        referralBody: { "Something you entered (\($0)) is a reason to have a doctor or physio look at it before you train this area. Football Buddy won't plan training for it until then." },
        referralToday: "Get it checked today.",
        headKnockTitle: "Knock to the head",
        headKnockBody: "After a knock to the head, a doctor or physio should check you before you train or play again and tell you when you may return. Football Buddy won't suggest any training until then.",
        headKnockTimeline: "UK guidelines for amateur sport (Concussion Guidelines for Non-Elite (Grassroots) Sport, 2024 update): have a healthcare professional check you within 24 hours; no sport or training for at least 24 hours. Training in which the head can be hit only after 14 days without symptoms, and a match no earlier than day 21 (the day of the knock is day 0). Symptoms for more than 28 days: see a doctor. A doctor or physio decides; Football Buddy cannot.",
        headKnockSigns: "Warning signs that need urgent medical help, an ambulance if needed (same guidelines): loss of consciousness, consciousness getting worse, memory loss, increasing confusion or irritability, a change in behaviour, new problems with speech, feeling, balance, strength or double vision, a seizure, a severe or worsening headache, repeated vomiting, severe neck pain, a suspected skull fracture, earlier brain surgery, a clotting disorder, blood thinners, being under the influence of alcohol or drugs.",
        callNumber: { "Call \($0)" },
        chestWarningTitle: "Chest pain or fainting",
        emergencyNumberLine: { "Emergency number: \($0)." },
        recordWarning: "Record it and stop training suggestions",
        clearButton: "A doctor or physio has checked it and said I may train",
        clearNote: "Only your word is stored, nothing about the visit.",
        restTitle: "Recovery only today",
        restLevel: { "\($0): \($1)/10. Today's suggestion is recovery only, and extras that load this area are left out." },
        restWorse: { "\($0): clearly worse than your last entry. Today's suggestion is recovery only, and extras that load this area are left out." },
        restNotSettled: { "\($0): it hadn't settled by the morning after training. Today's suggestion is recovery only, and extras that load this area are left out." },
        restSudden: "It started suddenly in the last few days: update this entry in two days.",
        restCommon: "Recovery means no hard football and no extras for this area, not lying in bed. If it isn't clearly better within a week, or it gets worse, see a doctor or physio.",
        mildTitle: "A lighter day",
        mildBody: { "\($0): \($1)/10. Today's suggestion is one step lighter, and extras that load this area are left out." },
        mildKeptTitle: "No extras that load this area",
        mildCoachTitle: "Talk to your coach",
        mildKeptBody: { "\($0): \($1)/10. Today's suggestion stays the same, and extras that load this area are left out." },
        guardLine: "If you train, stop anything that takes it above 3/10. Tomorrow morning the check-in asks whether it settled.",
        painFreeTitle: "No pain",
        painFreeBody: "Marked as gone. The usual plan applies again.",
        clearedLine: "You noted that a doctor or physio has checked it.",
        negativeScreen: "Nothing on the safety list applies, so the app keeps to its plan with the changes above. It can't tell what is wrong.",
        persistentLine: { "\($0): sore for two weeks or more, or again and again. A physio can look at it." },

        dayEmergency: "Pain log: get medical help first. No training today.",
        dayHeadKnock: "Pain log: knock to the head. No training until a doctor or physio says you may.",
        dayReferral: { "Pain log, \($0): have a doctor or physio check it before you train it. Recovery only until then." },
        dayRest: { "Pain log, \($0) \($1)/10: recovery only today. See a professional if it persists." },
        dayMild: { "Pain log, \($0) \($1)/10: one step lighter, no extras that load it. Stop anything that takes it above 3/10." },
        dayMildKept: { "Pain log, \($0) \($1)/10: no extras that load it. Stop anything that takes it above 3/10." },
        dayMatch: "Match today: talk to your coach before you play.",
        dayMatchTomorrow: "Match tomorrow: talk to your coach before you play.",

        statusEmergency: "Get medical help now",
        statusReferral: "Have it checked",
        statusHeadKnock: "No training until checked",
        statusRest: "Recovery only today",
        statusMild: "Lighter day, stop above 3/10",
        statusMildKept: "No extras that load it, stop above 3/10",
        statusMildCoach: "Talk to your coach, stop above 3/10",

        morningQuestion: { "\($0) after yesterday's training: back to how it was?" },
        morningSettled: "Yes, back to how it was",
        morningWorse: "No, worse",
        routineGuard: "You logged pain. Stop if it goes above 3/10; tomorrow morning the check-in asks how it feels.",
        routineStop: "Stop: pain above 3/10",

        consentIntro: "Before your first entry: what the pain log keeps and why. It is health data, so it stays off until you agree.",
        consentRestoreIntro: "This backup includes a pain log. It is health data, so it comes back only if you agree again. Without your agreement the rest of the backup is restored without the pain log.",
        consentWhat: "What: the area, how bad it is, how and when it started, your yes/no answers and your note.",
        consentWhy: "Why: to tell you when to see a professional and to make the app's suggestions lighter. Nothing else.",
        consentWhere: "Where: only on this iPhone and in your iPhone's backup. Never shared with the community or the league, never sent to analytics.",
        consentBackup: "Backups: the backup file you make in Settings includes it. The file has no password, so keep it somewhere private.",
        consentDelete: "Delete it any time in Settings. Withdrawing your agreement deletes the whole log.",
        consentNotMedical: "Football Buddy is a fitness app, not a medical device. It can't tell what is wrong.",
        consentAgree: "I agree",
        consentDecline: "Not now",
        settingsOn: { "On since \($0)" },
        settingsOff: "Off",
        settingsStart: "Turn on the pain log",
        settingsEntries: { simplePlural($0, "1 entry", "\($0) entries") },
        settingsExport: "Export the pain log (CSV)",
        settingsDelete: "Delete the pain log",
        settingsWithdraw: "Withdraw agreement and delete",
        settingsFooter: "Stays on this iPhone, in your iPhone's backup and in backups you make. Never shared with the community, the league or analytics.",
        settingsDeleteConfirm: "Every pain entry is deleted from this iPhone. Backups you saved are not touched."
    )
}
