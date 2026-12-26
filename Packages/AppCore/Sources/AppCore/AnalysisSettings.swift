import Foundation

extension AppSettings {
    /// Whether going from `old` to `new` can change what the session analysis computes, which is the only reason to
    /// recompute every stored summary (docs/PERFORMANCE.md T2). The analysis reads the maximum heart rate, the zone
    /// modes, the sprint rule and the pitches (`SessionAnalysis.init`); the fields below are read by none of it.
    /// A field that is not listed counts as analysis input, so a new setting errs toward a recompute, never toward a
    /// stale summary.
    public static func changesAnalysis(from old: AppSettings, to new: AppSettings) -> Bool {
        var probe = new
        probe.nextMatchDate = old.nextMatchDate
        probe.defaultHalfMinutes = old.defaultHalfMinutes
        probe.saveToHealth = old.saveToHealth
        probe.openGymOnWatch = old.openGymOnWatch
        probe.warmUpReminder = old.warmUpReminder
        probe.kickDataChoice = old.kickDataChoice
        probe.kickNoticeAnswered = old.kickNoticeAnswered
        probe.kickPlayerNumber = old.kickPlayerNumber
        probe.collectRepMotion = old.collectRepMotion
        probe.waterLock = old.waterLock
        probe.halfTimeTips = old.halfTimeTips
        probe.liveScreens = old.liveScreens
        probe.checkInReminderHour = old.checkInReminderHour
        probe.checkInHourChosen = old.checkInHourChosen
        probe.sleepSource = old.sleepSource
        probe.sleepProfile = old.sleepProfile
        probe.matchDay = old.matchDay
        return probe != old
    }
}
