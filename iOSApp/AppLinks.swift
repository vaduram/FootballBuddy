import Foundation

/// The app's public addresses, each on one line. Settings shows only those that exist, and `scripts/tf-main.sh --external`
/// refuses to upload while one is nil.
enum AppLinks {
    static let privacyPolicy: URL? = URL(string: "https://vaduram.github.io/FootballBuddy/privacy.html")
    static let support: URL? = URL(string: "https://vaduram.github.io/FootballBuddy/")
}
