import AppCore
import Foundation

/// Feeds the readiness widgets (iPhone through the App Group, watch through the application
/// context) and opens the screen a widget tap asks for.
extension AppModel {
    var readinessSnapshot: ReadinessSnapshot {
        let now = Date()
        let calendar = Calendar.current
        let nextDate = MatchSchedule.nextMatch(fixtures: fixtures, manual: settings.nextMatchDate, now: now, calendar: calendar)
        let fixture = nextFixture
        let match = nextDate.map { date -> ReadinessSnapshot.NextMatch in
            if let fixture, calendar.isDate(fixture.kickoff, inSameDayAs: date) {
                return ReadinessSnapshot.NextMatch(date: fixture.kickoff, hasKickoffTime: fixture.hasKickoffTime,
                                                   opponent: fixture.opponent, isHome: fixture.isHome)
            }
            return ReadinessSnapshot.NextMatch(date: date, hasKickoffTime: false, opponent: nil, isHome: nil)
        }
        let light = readiness
        return ReadinessSnapshot(readiness: light, advice: advice, nextMatch: match, load: loadTrend,
                                 checkInDone: todayCheckIn != nil, now: now,
                                 score: ReadinessScoring.score(light, input: readinessInput, calendar: calendar))
    }

    func publishWidgetSnapshot() {
        guard !demo else { return }
        let snapshot = readinessSnapshot
        guard let data = try? snapshot.encoded() else { return }
        ReadinessSnapshotStore.save(data)
        if let sent = receiver.readinessSnapshot.flatMap(ReadinessSnapshot.decode), sent.hasSameContent(as: snapshot) { return }
        receiver.readinessSnapshot = data
    }

    /// `footballbuddy://today` and `footballbuddy://checkin` from the widgets.
    func openDeepLink(_ url: URL) -> Bool {
        guard url.scheme == "footballbuddy" else { return false }
        tab = .today
        if url.host == "checkin" && todayCheckIn == nil {
            showCheckIn = true
        }
        return true
    }
}
