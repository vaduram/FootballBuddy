import Foundation

/// The spoken and shown answers of the iPhone's Siri and Shortcuts actions. They carry only what
/// the Today screen's headline and the widgets show: never readiness signs, check-in answers,
/// heart rate or pain entries, which can shape the suggestion but stay in the app.
public enum IntentAnswers {
    /// Today's suggestion from the readiness snapshot (the same calculators as Today), the next match
    /// and whether the check-in is still open; `nil` or a stale snapshot asks to open the app. `onWatch`: the watch's own
    /// action (H18) answers from the snapshot the phone sent it, and only the iPhone app refreshes that.
    public static func todayPlan(_ snapshot: ReadinessSnapshot?, now: Date, calendar: Calendar,
                                 language: AppLanguage = .current, onWatch: Bool = false) -> String {
        let t = IntentStrings.strings(language)
        guard let snapshot, !snapshot.isStale(now: now, calendar: calendar),
              let type = TrainingType(rawValue: snapshot.adviceType) else { return onWatch ? t.openPhoneApp : t.openApp }
        var sentences = [t.plan(type.title(in: language), type.detail(in: language))]
        if let match = snapshot.upcomingMatch(now: now, calendar: calendar), let days = snapshot.daysToNextMatch(now: now, calendar: calendar) {
            sentences.append(t.nextMatch(WidgetStrings.strings(language).matchLine(match, days: days, separator: ", ")))
        }
        if !snapshot.checkInDone {
            sentences.append(t.checkInOpen)
        }
        return sentences.joined(separator: " ")
    }

    /// The latest match or training (fitness tests are left out): when, time played and, when it has
    /// GPS, the distance, sprints and top speed.
    public static func lastSession(_ sessions: [SessionSummary], now: Date, calendar: Calendar,
                                   language: AppLanguage = .current) -> String {
        let t = IntentStrings.strings(language)
        guard let last = sessions.filter({ $0.fitnessTest == nil }).max(by: { $0.startDate < $1.startDate }) else {
            return t.noSessions
        }
        let days = calendar.dateComponents([.day], from: calendar.startOfDay(for: last.startDate),
                                           to: calendar.startOfDay(for: now)).day ?? 0
        let typed = last.name.trimmingCharacters(in: .whitespacesAndNewlines)
        let name = typed.isEmpty ? last.kind.title(in: language) : last.name
        let when = L10n.insights(language).ago(max(0, days))
        let minutes = Int((last.activeSeconds / 60).rounded())
        // Indoors or with location off there is no distance, sprint or speed to tell, not "0 km, top speed 0 km/h".
        guard last.meters > 0 else { return t.lastSessionWithoutGPS(name, when, minutes) }
        return t.lastSession(name, when, minutes, Format.kilometers(last.meters, language: language), last.sprints,
                             Format.speedKmh(last.robustTopSpeed, language: language))
    }
}
