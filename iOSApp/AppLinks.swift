import Foundation

/// The app's public addresses, in one place.
enum AppLinks {
    static let privacyPolicy = URL(string: "https://github.com/vaduram/FootballBuddy/blob/main/docs/store/PRIVACY_POLICY.md")!
    /// The owner chooses it: `URL(string: "https://…")` or `URL(string: "mailto:…")`, kept on this one line.
    /// `scripts/testflight.sh --app-store` refuses to upload while it is nil.
    static let support: URL? = nil
}
