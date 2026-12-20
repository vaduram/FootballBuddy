import Foundation

extension SleepProfileStrings {
    static let en = SleepProfileStrings(
        sleepSettingsTitle: "Sleep",
        needQuestion: "How many hours of sleep do you need to feel rested?",
        needQuestionNote: "Your answer is the starting estimate for your sleep plan until the app has enough nights of yours. Afterwards it is shown next to the value from your nights when the two are an hour or more apart. The plan never goes under 7 or over 10 hours. It stays on this iPhone and in your own backup.",
        needNotSure: "Not sure",
        needAnswered: "Your sleep need is your own answer until the watch has recorded a week of your nights.",
        needCheck: { answer, computed in "You answered that you need about \(answer); your nights suggest about \(computed). The plan uses your nights." },
        worksShifts: "I work shifts",
        worksShiftsNote: "Regularity is then shown as information only, never as a goal. Mark the nights after a night shift in the Sleep sheet: they are left out of your usual range.",
        markNightTitle: "Mark a night",
        markNightNote: "A marked night is left out of your usual range, your sleep need, your usual wake-up time and the regularity. Sleeping longer to catch up is normal and never counted against you. A marked night of 6 hours or less still shows as a short night.",
        labelNightShift: "Night shift",
        labelUnusual: "Unusual night",
        labelNone: "No label",
        markedNight: "You marked this night, so it is not compared with your usual nights and stays out of your usual range.",
        regularityTitle: "Regularity",
        regularityLearning: "Average times show after a week of recorded nights.",
        regularityAverages: { fall, wake in "Over the last four weeks you usually fell asleep around \(fall) and woke around \(wake)." },
        regularityVariation: { "Over the last twelve weeks your fall-asleep time varied by about \($0) min from night to night (standard deviation)." },
        regularityVariationLater: "How much your fall-asleep time varies from night to night shows after about six weeks of nights.",
        regularityLeftOut: "Nights you marked are left out.",
        regularityNote: "This is information about your own nights, not a goal.",
        regularityShiftNote: "Your hours follow your shifts, so they can differ a lot from night to night. This is information, not a goal.",
        departureLabel: "Departure time",
        departureNone: "Not set",
        departureNote: "For an away match the sleep plan wakes you at least an hour before you leave, when that is earlier than 3 hours before kickoff. The hour is the app's own estimate, not a tested rule. No reminder is added.",
        planDeparture: { "You leave at \($0), so the plan wakes you an hour before that. The hour to get ready is an estimate: allow more if you need it." },
        stagesNewAlgorithm: { major, date in "Since \(date) your watch has been on watchOS \(major), whose sleep algorithm probably differs from the one before, so the usual range of the stages starts again." },
        stagesShow: "Show sleep stages",
        stagesHide: "Hide sleep stages",
        matchDayOff: { list, line in capitalisedSentence("\(list) outside your normal, so below \(line).") }
    )
}
