import AppCore
import Foundation

/// Feeds the readiness widgets (iPhone through the App Group, watch through the application
/// context) and opens the screen a widget tap asks for.
extension AppModel {
    var readinessSnapshot: ReadinessSnapshot {
        let now = Date()
        let calendar = Calendar.current
        let matches = ReadinessSnapshot.matches(fixtures: fixtures, manual: settings.nextMatchDate, now: now, calendar: calendar)
        let light = readiness
        return ReadinessSnapshot(readiness: light, advice: advice, nextMatch: matches.next, followingMatch: matches.following,
                                 load: loadTrend, checkInDone: todayCheckIn != nil, now: now,
                                 score: ReadinessScoring.score(light, input: readinessInput, calendar: calendar))
    }

    func publishWidgetSnapshot() {
        guard !demo, openedSinceLaunch else { return }
        let snapshot = readinessSnapshot
        guard let data = try? snapshot.encoded() else { return }
        ReadinessSnapshotStore.save(data)
        if let sent = receiver.readinessSnapshot.flatMap(ReadinessSnapshot.decode), sent.hasSameContent(as: snapshot) { return }
        receiver.readinessSnapshot = data
    }

    /// `footballbuddy://today` and `footballbuddy://checkin` from the widgets. Today opens from its top, the readiness the
    /// player tapped in view, unless a gym session is running there (U3).
    func openDeepLink(_ url: URL) -> Bool {
        guard url.scheme == "footballbuddy" else { return false }
        // During the onboarding the link only opens the app; the check-in would pop up once it ends.
        guard settings.onboardingDone else { return true }
        tab = .today
        if gymSession == nil {
            todayPath = []
            todayTopRequests += 1
        }
        if url.host == "checkin" && todayCheckIn == nil {
            showCheckIn = true
        }
        return true
    }
}
