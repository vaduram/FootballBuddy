import SwiftUI
import WidgetKit

/// The start complication plus today's readiness and the next match for the watch face and the Smart Stack, and on
/// watchOS 26 the start controls for Control Center, the Smart Stack and the Action button.
@main
struct WatchWidgets: WidgetBundle {
    var body: some Widget {
        StartComplication()
        ReadinessWidget()
        MatchWidget()
        if #available(watchOS 26.0, *) {
            StartMatchControl()
            StartTrainingControl()
        }
    }
}
