import Foundation

extension SRPEStrings {
    static let en = SRPEStrings(
        lateMark: "Added later",
        lateWhy: "Why? A rating given more than 48 hours after the session is marked, because the memory of the effort fades. In 38 adolescents the rating given after 24 hours was almost the same as the one given at once (r = 0.98); after 72 hours it was not (r = 0.73). One study, abstract only: Scantlebury 2018. The 48-hour limit is our choice. The rating still counts in full.",
        lateCount: { "Ratings added later: \($0)" },
        unrecordedTitle: "Did you train without the watch?",
        unrecordedBody: "A session without a recording is missing from your weekly load. Add it with its length and how hard it was.",
        unrecordedPlanned: { "No recording for the planned training: \($0)." },
        addSession: "Add a session",
        addSessionTitle: "Session without the watch",
        sessionStart: "Start",
        sessionLength: "Length",
        sessionEffort: "How hard was it?",
        minutesValue: { "\($0) min" },
        byHand: "Added by hand, no recording",
        returnShare: { "The last 7 days are \($0) % of your usual week before the break." },
        hardDayOutside: "Hard day outside football",
        hardDayOutsideNote: "Only a note for you. It changes no number and no advice."
    )
}
