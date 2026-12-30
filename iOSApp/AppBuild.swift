import Foundation

/// What this build was made for (project.yml, scripts/testflight.sh).
enum AppBuild {
    /// `FOOTBALLBUDDY_APP_STORE`: a build for external testers and the App Store. It never asks the public Overpass server
    /// (not meant as an app's backend) and has no kick data folder.
    static let isStore = Bundle.main.object(forInfoDictionaryKey: "FootballBuddyStore") as? String == "YES"
}
