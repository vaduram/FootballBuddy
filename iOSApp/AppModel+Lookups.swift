import AppCore
import Foundation

extension AppModel {
    /// A store build searches no pitch and names none through Apple's geocoder: its consent screen and Settings offer
    /// neither, so nothing may go out for them, whatever the stored switch says.
    var pitchLookupGate: LookupGate { AppBuild.isStore ? .drop : settings.pitchLookupGate }

    /// The answer to "Weather and pitch lookup" (S1). Allow sends what waited in the two queues; Don't allow empties them,
    /// so a session recorded before the answer is never looked up (a switch turned on later covers new sessions only).
    func answerLookups(allow: Bool) {
        updateWithoutReindex { $0.answerLookups(allow: allow, at: Date()) }
        guard !demo else { return }
        if allow {
            Task { await fillPendingWeather() }
            Task { await retryPendingPitchLookups() }
        } else {
            setWeatherQueue([])
            PendingPitchStore.list = []
        }
    }
}
