import Foundation

/// A made-up group from one regional competition for demo mode, screenshots and tests.
public enum CommunityDemo {
    public static let meID = UUID(uuidString: "6F1C2A10-0000-4000-8000-0000000000A1")!
    static let petrID = UUID(uuidString: "6F1C2A10-0000-4000-8000-0000000000B2")!
    static let ondraID = UUID(uuidString: "6F1C2A10-0000-4000-8000-0000000000C3")!
    static let tomasID = UUID(uuidString: "6F1C2A10-0000-4000-8000-0000000000D4")!
    static let jakubID = UUID(uuidString: "6F1C2A10-0000-4000-8000-0000000000E5")!
    static let lukasID = UUID(uuidString: "6F1C2A10-0000-4000-8000-0000000000F6")!
    static let filipID = UUID(uuidString: "6F1C2A10-0000-4000-8000-000000000107")!

    public static let competition = "I. A třída, skupina B"

    private static func profile(_ id: UUID, _ handle: String, _ club: String, _ position: PlayingPosition) -> PlayerShareProfile {
        PlayerShareProfile(id: id, handle: handle, country: "CZ", competition: competition, club: club, position: position,
                           sharing: SharingOptions(appearInCompetition: true, acceptFollowRequests: true),
                           consentedAt: Date(timeIntervalSince1970: 1_793_000_000))
    }

    public static let me = profile(meID, "#MartinV", "TJ Sokol Lipová", .midfielder)

    public static let others: [PlayerShareProfile] = [
        profile(petrID, "#PetrK", "FK Dubina", .midfielder),
        profile(ondraID, "#OndraB", "SK Horní Ves", .midfielder),
        profile(tomasID, "#TomasD", "FC Rybníky", .forward),
        profile(jakubID, "#JakubS", "TJ Družstevník", .defender),
        profile(lukasID, "#LukasH", "TJ Sokol Lipová", .goalkeeper),
        profile(filipID, "#FilipN", "FK Dubina", .forward),
    ]

    public static var profiles: [PlayerShareProfile] { [me] + others }

    /// Per-90 profile: distance km, high-speed m, sprints, top speed km/h, accelerations, minutes a week.
    /// Martin covers the most ground and accelerates most among the midfielders but runs fast the least,
    /// so the demo breakdown shows where points are won and lost.
    private static let shape: [UUID: (Double, Double, Double, Double, Double, Double)] = [
        meID: (10.6, 400, 12, 28.2, 23, 185),
        petrID: (10.2, 520, 11, 30.4, 21, 190),
        ondraID: (9.1, 430, 8, 28.6, 17, 170),
        tomasID: (8.7, 610, 14, 31.5, 23, 175),
        jakubID: (8.9, 380, 7, 29.1, 16, 180),
        lukasID: (5.1, 60, 1, 24.0, 6, 180),
        filipID: (9.0, 560, 12, 30.9, 20, 25),
    ]

    /// Four weeks for every demo player, ending with the week of `now`.
    public static func weeks(now: Date, calendar: Calendar = Trends.weekCalendar()) -> [SharedWeekStats] {
        guard let thisWeek = calendar.dateInterval(of: .weekOfYear, for: now)?.start else { return [] }
        var out: [SharedWeekStats] = []
        for (index, player) in profiles.enumerated() {
            guard let s = shape[player.id] else { continue }
            for back in 0..<4 {
                guard let start = calendar.date(byAdding: .weekOfYear, value: -back, to: thisWeek) else { continue }
                let wobble = 1 + 0.04 * sin(Double(index * 7 + back * 3))
                let minutes = s.5 * (1 + 0.06 * cos(Double(index + back)))
                let factor = minutes / 90 * wobble
                let matchMinutes = minutes > 60 ? 90 - 10 * Double(back % 2) : 0
                let matchFactor = matchMinutes / 90 * wobble
                let match = SharedMatchTotals(minutes: matchMinutes, distanceMeters: s.0 * 1000 * matchFactor,
                                              highSpeedMeters: s.1 * matchFactor, sprints: Int((s.2 * matchFactor).rounded()),
                                              accelerations: Int((s.4 * matchFactor).rounded()))
                out.append(SharedWeekStats(
                    playerID: player.id, weekStart: start, minutes: minutes,
                    distanceMeters: s.0 * 1000 * factor, highSpeedMeters: s.1 * factor,
                    sprints: Int((s.2 * factor).rounded()), topSpeed: s.3 / 3.6 * (1 - 0.01 * Double(back)),
                    accelerations: Int((s.4 * factor).rounded()), sessions: minutes > 60 ? 3 : 1, matches: minutes > 60 ? 1 : 0,
                    matchTotals: match))
            }
        }
        return out
    }

    /// Martin follows Petr (accepted) and Tomas follows Martin; Jakub asked Martin; Martin asked Ondra.
    public static func graph(now: Date) -> FollowGraph {
        FollowGraph(requests: [
            FollowRequest(from: meID, to: petrID, date: now.addingTimeInterval(-10 * 86_400), status: .accepted),
            FollowRequest(from: petrID, to: meID, date: now.addingTimeInterval(-9 * 86_400), status: .accepted),
            FollowRequest(from: tomasID, to: meID, date: now.addingTimeInterval(-6 * 86_400), status: .accepted),
            FollowRequest(from: jakubID, to: meID, date: now.addingTimeInterval(-86_400), status: .pending),
            FollowRequest(from: meID, to: ondraID, date: now.addingTimeInterval(-2 * 86_400), status: .pending),
        ])
    }
}
