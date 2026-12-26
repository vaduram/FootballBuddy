import Foundation

private func nights(_ n: Int) -> String { n == 1 ? "1 night" : "\(n) nights" }

extension SleepStageStrings {
    static let en = SleepStageStrings(
        awake: "Awake",
        rem: "REM",
        core: "Core",
        deep: "Deep",
        awakeInSentence: "time awake",
        remInSentence: "REM sleep",
        coreInSentence: "core sleep",
        deepInSentence: "deep sleep",

        minutes: { "\($0) min" },
        share: { "\($0) % of sleep" },
        usual: { "usually \($0)–\($1)" },
        firstHalf: { "\($0) % of it in the first half of the night" },
        weekAbove: { "Last 7 nights more than usual (median \($0))" },
        weekBelow: { "Last 7 nights less than usual (median \($0))" },
        shorterNights: { "These nights were also shorter (median \($0), usually \($1)). A shorter night takes mostly REM and core sleep (Brunner 1990, experiment)." },
        intro: "Last night as your device estimated it. Tap a stage to see what it does and what helps it.",
        accuracyNote: "Stages are estimated from movement, much less accurately than total sleep; deep sleep often shows shorter than in a sleep lab. One night says little, so the app only compares your own nights from the same device.",
        estimateNote: "Stages are a rough estimate from movement.",
        gaugeNote: "Band: your usual. Dot: last night.",

        learning: { "Your usual range for each stage shows after \($0) more \($0 == 1 ? "night" : "nights") with stages." },
        noStages: "Last night has no sleep stages in Apple Health, only total sleep. Stages come from Apple Watch with watchOS 9 or later and from some other devices. Everything else on this page works without them.",
        noStagesSource: { "Your nights from \($0) have no sleep stages in Apple Health, only total sleep. Stages come from Apple Watch with watchOS 9 or later and from some other devices. Everything else on this page works without them." },
        noStagesLastNight: "Last night has no sleep stages recorded, only total sleep. Apple Watch records stages only when you sleep more than 3 hours.",

        shorter: { "\($0) min shorter" },
        longer: { "\($0) min longer" },
        patternHeavyDrinks: { "After 3 or more drinks your \($0) was \($1) than after evenings without alcohol (\($2) vs \(nights($3)))." },
        patternDrinks: { "After evenings with alcohol your \($0) was \($1) than after evenings without (\($2) vs \(nights($3)))." },
        patternEveningMatch: { "After evening matches your \($0) was \($1) than on other nights (\($2) vs \(nights($3)))." },
        patternMatch: { "After match days your \($0) was \($1) than on other nights (\($2) vs \(nights($3)))." },
        patternCaffeine: { "After late caffeine your \($0) was \($1) than without it (\($2) vs \(nights($3)))." },

        awakeSummary: "Short awakenings after you fall asleep.",
        awakeWhat: "Waking briefly during the night is normal and often not remembered. In sleep labs, healthy adults aged 20 to 50 spent about half an hour awake after first falling asleep, a little more with every decade of age. Your watch counts only the time between falling asleep and finally waking up, and it misses some of it.",
        awakeHelps: [
            "A bedroom that isn't hot and humid (Okamoto-Mizuno 2012, review).",
            "Caffeine only earlier in the day (Gardiner 2023, meta-analysis).",
        ],
        awakeDisrupts: [
            "Caffeine in the afternoon or evening: on average 12 min more awake after falling asleep (Gardiner 2023, meta-analysis).",
            "Heat in the bedroom (Okamoto-Mizuno 2012, review).",
            "Alcohol: the second half of the night gets more restless (Ebrahim 2013, review).",
        ],
        awakeEvidence: "Strong that brief awakenings are normal and that caffeine adds waking time; moderate for heat. Sources: Apple 2025, Robbins 2024 and Boulos 2019 (sleep lab data), Gardiner 2023, Okamoto-Mizuno 2012.",
        remSummary: "The dreaming stage, mostly in the second half of the night.",
        remWhat: "In REM sleep your muscles are relaxed, your eyes move quickly and your brain is nearly as active as when awake. The longer REM periods come towards morning, so a night cut short by an early alarm loses mostly REM; after a short night REM comes back over the next one or two nights. Researchers think REM helps memory and the handling of emotions, but this is still a hypothesis.",
        remHelps: [
            "A full night with your usual wake-up time: most REM comes in the last hours (Brunner 1990, experiment).",
            "Little or no alcohol in the evening (Gardiner 2025, meta-analysis).",
            "When you can, ending hard training at least 2 hours before bed: in studies sleep was then not disrupted (Frimpong 2021, meta-analysis).",
        ],
        remDisrupts: [
            "Alcohol: REM comes later and there is less of it, from about 2 drinks and more with each one (Gardiner 2025, meta-analysis).",
            "Cutting the night short (Brunner 1990, experiment).",
            "Hard training that ends shortly before bed: on average a little less REM (Frimpong 2021, meta-analysis).",
            "Reading on a light-emitting tablet for hours before bed: less REM, and later (Chang 2015, small experiment).",
        ],
        remEvidence: "Strong that alcohol and short nights reduce REM; moderate for late hard training; low for its exact role in memory and emotions. Sources: Gardiner 2025, Brunner 1990, Frimpong 2021, Chang 2015, Walker and van der Helm 2009.",
        coreSummary: "Light sleep, the largest part of the night.",
        coreWhat: "Core is Apple's name for light sleep (stages N1 and N2). It is usually more than half of the night and is normal sleep, not a lesser kind. Short bursts of brain activity in it, sleep spindles, go together with learning movement skills in lab studies, but a review of 34 studies found no proof that sleep itself improves motor learning. Watches put misread minutes of the other stages here, so core looks longer than it is.",
        coreHelps: [
            "A full night: a short night cuts core sleep along with REM (Brunner 1990, experiment).",
        ],
        coreDisrupts: [
            "Cutting the night short (Brunner 1990, experiment).",
            "Late caffeine: more of the lightest sleep and more waking (Gardiner 2023, meta-analysis).",
        ],
        coreEvidence: "Strong that core is the largest stage and is cut by short nights; low that more of it means better skill learning. Sources: Apple 2025, Brunner 1990, Walker 2002, Pan and Rickard 2015 (meta-analysis).",
        deepSummary: "The deepest stage, mostly in the first half of the night.",
        deepWhat: "Deep sleep (slow-wave sleep, stage N3) is the hardest stage to wake from and comes mostly in the first hours of the night. The night's largest release of growth hormone comes with it. That deep sleep speeds up muscle repair is a hypothesis that hasn't been shown in athletes. After a short night your body keeps deep sleep first and makes it up the next night.",
        deepHelps: [
            "Enough time asleep: deep sleep is protected and made up after a short night (Brunner 1990, experiment).",
            "Exercise, also in the evening: on average a little more deep sleep (Stutz 2019, meta-analysis).",
            "A bedroom that isn't hot and humid (Okamoto-Mizuno 2012, review).",
        ],
        deepDisrupts: [
            "Caffeine late in the day: on average 11 min less deep sleep and 45 min less sleep in total. A model estimate puts a coffee (about 107 mg) at about 9 hours before bed and a pre-workout drink (about 220 mg) at about 13 hours; a large dose can disturb sleep even 12 hours before (Gardiner 2023, meta-analysis; Gardiner 2025, trial).",
            "Heat with humidity in the bedroom (Okamoto-Mizuno 2012, review).",
            "Alcohol adds deep sleep early in the night but breaks up the second half (Ebrahim 2013, review).",
        ],
        deepEvidence: "Strong that deep sleep comes early and is made up after short sleep, and for its link with growth hormone; low that it repairs muscles. Sources: Brunner 1990, Van Cauter 2000, Gardiner 2023, Stutz 2019, Halson 2014.",
        accuracy: "Apple Watch estimates stages from the movement of your wrist and your breathing, not from brain waves. In lab studies it showed deep sleep 25–43 min shorter and core sleep 45–59 min longer than a sleep lab; for a single night the error can be an hour or more. Other devices err in other directions. Compare weeks of nights from the same device, not single nights (Apple 2025, Robbins 2024, Schyvens 2025)."
    )
}
