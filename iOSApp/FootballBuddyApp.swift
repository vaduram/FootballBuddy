import AppCore
import SwiftUI

@main
struct FootballBuddyApp: App {
    var body: some Scene {
        WindowGroup {
            SummaryView(report: DemoData.report)
        }
    }
}
