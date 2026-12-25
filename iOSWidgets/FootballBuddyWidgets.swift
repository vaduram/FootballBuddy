import SwiftUI
import WidgetKit

/// Readiness, the next match, the week and the last session for the home and lock screen, and on iOS 18 the Morning check-in and
/// Add a training controls for Control Center, the Lock Screen and the Action button.
@main
struct FootballBuddyWidgets: WidgetBundle {
    var body: some Widget {
        ReadinessWidget()
        MatchWidget()
        WeekWidget()
        LastSessionWidget()
        if #available(iOS 18.0, *) {
            CheckInControl()
            AddTrainingControl()
        }
    }
}
