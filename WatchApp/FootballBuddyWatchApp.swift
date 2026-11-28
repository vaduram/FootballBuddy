import AppCore
import SwiftUI

@main
struct FootballBuddyWatchApp: App {
    var body: some Scene {
        WindowGroup {
            WatchHomeView(capabilities: HardwareProbe.current())
        }
    }
}
