import SwiftUI
import WidgetKit

/// The start complication plus today's readiness for the watch face and the Smart Stack.
@main
struct WatchWidgets: WidgetBundle {
    var body: some Widget {
        StartComplication()
        ReadinessWidget()
    }
}
