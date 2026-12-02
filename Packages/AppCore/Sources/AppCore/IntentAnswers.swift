import Foundation

/// The spoken and shown answers of the iPhone's Siri and Shortcuts actions. They carry only what
/// the Today screen's headline and the widgets show: never readiness signs, check-in answers,
/// heart rate or pain entries, which can shape the suggestion but stay in the app.
public enum IntentAnswers {
    /// Today's suggestion from the readiness snapshot (the same calculators as Today), the next match
    /// and whether the check-in is still open; `nil` or a stale snapshot asks to open the app.
    public static func todayPlan(_ snapshot: ReadinessSnapshot?, now: Date, calendar: Calendar,
                                 language: AppLanguage = .current) -> String {
        let t = IntentStrings.strings(language)
        guard let snapshot, !snapshot.isStale(now: now, calendar: calendar),
              let type = TrainingType(rawValue: snapshot.adviceType) else { return t.openApp }
        var sentences = [t.plan(type.title(in: language), type.detail(in: language))]
        if let match = snapshot.upcomingMatch(now: now, calendar: calendar), let days = snapshot.daysToNextMatch(now: now, calendar: calendar) {
            sentences.append(t.nextMatch(WidgetStrings.strings(language).matchLine(match, days: days, separator: ", ")))
        }
        if !snapshot.checkInDone {
            sentences.append(t.checkInOpen)
        }
        return sentences.joined(separator: " ")
    }

    /// The latest match or training (fitness tests are left out): when, time played, distance,
    /// sprints and top speed.
    public static func lastSession(_ sessions: [SessionSummary], now: Date, calendar: Calendar,
                                   language: AppLanguage = .current) -> String {
        let t = IntentStrings.strings(language)
        guard let last = sessions.filter({ $0.fitnessTest == nil }).max(by: { $0.startDate < $1.startDate }) else {
            return t.noSessions
        }
        let days = calendar.dateComponents([.day], from: calendar.startOfDay(for: last.startDate),
                                           to: calendar.startOfDay(for: now)).day ?? 0
        return t.lastSession(last.name, L10n.insights(language).ago(max(0, days)), Int((last.activeSeconds / 60).rounded()),
                             Format.kilometers(last.meters, language: language), last.sprints,
                             Format.speedKmh(last.robustTopSpeed, language: language))
    }
}
