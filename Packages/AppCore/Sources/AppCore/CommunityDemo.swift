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

    private typealias Shape = (Double, Double, Double, Double, Double, Double)

    /// Per-90 match profile: distance km, metres ≥ 19.8 km/h, sprints ≥ 25.2 km/h, top speed km/h,
    /// accelerations, match minutes a week. Martin covers the most ground and accelerates most among
    /// the midfielders but runs fast the least, so the demo breakdown shows where points are won and
    /// lost; Filip only comes on for short spells, which the comparison leaves out.
    private static let shape: [UUID: Shape] = [
        meID: (10.6, 400, 3, 28.2, 23, 88),
        petrID: (10.2, 520, 4, 30.4, 21, 90),
        ondraID: (9.1, 430, 2, 28.6, 17, 85),
        tomasID: (8.7, 610, 6, 31.5, 23, 84),
        jakubID: (8.9, 380, 2, 29.1, 16, 90),
        lukasID: (5.1, 60, 0, 24.0, 6, 90),
        filipID: (9.0, 560, 4, 30.9, 20, 0),
    ]

    /// Six weeks (one match each) for every demo player, ending with the week of `now`.
    public static func weeks(now: Date, calendar: Calendar = Trends.weekCalendar()) -> [SharedWeekStats] {
        weeks(profiles.compactMap { p in shape[p.id].map { (p.id, $0) } }, now: now, calendar: calendar)
    }

    private static func weeks(_ players: [(UUID, Shape)], now: Date, calendar: Calendar) -> [SharedWeekStats] {
        guard let thisWeek = calendar.dateInterval(of: .weekOfYear, for: now)?.start else { return [] }
        var out: [SharedWeekStats] = []
        for (index, (id, s)) in players.enumerated() {
            for back in 0..<LeagueComparison.defaultWeeks {
                guard let start = calendar.date(byAdding: .weekOfYear, value: -back, to: thisWeek) else { continue }
                let wobble = 1 + 0.04 * sin(Double(index * 7 + back * 3))
                let matchMinutes = s.5 * (1 + 0.04 * cos(Double(index + back)))
                let factor = matchMinutes / 90 * wobble
                let topSpeed = s.3 / 3.6 * (1 - 0.01 * Double(back))
                let match = SharedMatchTotals(minutes: matchMinutes, distanceMeters: s.0 * 1000 * factor,
                                              highSpeedMeters: s.1 * factor, sprints: Int((s.2 * factor).rounded()),
                                              accelerations: Int((s.4 * factor).rounded()), topSpeed: topSpeed)
                // Two trainings a week on top, which the comparison leaves out.
                let training = (minutes: 150.0, meters: 9_000.0, highSpeed: 150.0, sprints: 1, accelerations: 20)
                out.append(SharedWeekStats(
                    playerID: id, weekStart: start, minutes: matchMinutes + training.minutes,
                    distanceMeters: match.distanceMeters + training.meters, highSpeedMeters: match.highSpeedMeters + training.highSpeed,
                    sprints: match.sprints + training.sprints, topSpeed: topSpeed,
                    accelerations: match.accelerations + training.accelerations, sessions: matchMinutes > 0 ? 3 : 2,
                    matches: matchMinutes > 0 ? 1 : 0, matchTotals: match))
            }
        }
        return out
    }

    /// Made-up competitions around the demo one, for the levels screen: target medians (distance km,
    /// metres at or above 19.8 km/h, sprints, top speed km/h, per 90 on the watch) and ranked players.
    /// Czech tiers rise from okresní přebor to divize; ČFL has too few players to show a median.
    static let otherCompetitions: [(name: String, country: String, median: (Double, Double, Double, Double), players: Int)] = [
        ("Divize D", "CZ", (10.3, 540, 4.4, 30.5), 8),
        ("Krajský přebor", "CZ", (9.9, 490, 3.8, 30.0), 9),
        ("I. B třída, skupina C", "CZ", (8.8, 380, 2.4, 28.6), 6),
        ("Okresní přebor", "CZ", (8.5, 340, 2.0, 28.1), 5),
        ("ČFL", "CZ", (10.6, 620, 5.2, 31.0), 3),
        ("Kreisliga A", "DE", (9.4, 450, 3.2, 29.3), 7),
        ("Klasa okręgowa", "PL", (9.2, 420, 2.9, 29.0), 6),
    ]

    /// The players of `otherCompetitions`, spread evenly around each median, plus one goalkeeper each.
    /// Their handles never reach the screen: other competitions show only medians.
    public static var otherProfiles: [PlayerShareProfile] { otherPlayers.map(\.profile) }

    public static func otherWeeks(now: Date, calendar: Calendar = Trends.weekCalendar()) -> [SharedWeekStats] {
        weeks(otherPlayers.map { ($0.profile.id, $0.shape) }, now: now, calendar: calendar)
    }

    private static var otherPlayers: [(profile: PlayerShareProfile, shape: Shape)] {
        let positions: [PlayingPosition] = [.midfielder, .defender, .forward]
        var out: [(profile: PlayerShareProfile, shape: Shape)] = []
        for (c, competition) in otherCompetitions.enumerated() {
            let m = competition.median
            for p in 0...competition.players {
                let id = UUID(uuidString: String(format: "6F1C2A10-0000-4000-81%02X-0000000000%02X", c, p))!
                let keeper = p == competition.players
                let offset = Double(p) - Double(competition.players - 1) / 2
                let shape: Shape = keeper ? (5.0, 50, 0, 24.0, 5, 90)
                    : (m.0 + 0.35 * offset, m.1 + 45 * offset, max(0, m.2 + 0.6 * offset), m.3 + 0.6 * offset,
                       18 + offset, 86 + Double(p % 3) * 2)
                let profile = PlayerShareProfile(
                    id: id, handle: "#Demo\(c)x\(p)", country: competition.country, competition: competition.name,
                    position: keeper ? .goalkeeper : positions[p % positions.count],
                    sharing: SharingOptions(appearInCompetition: true, acceptFollowRequests: false),
                    consentedAt: Date(timeIntervalSince1970: 1_793_000_000))
                out.append((profile, shape))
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
