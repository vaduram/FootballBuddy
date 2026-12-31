import Foundation

/// The app's public addresses, each on one line. Settings shows only those that exist, and `scripts/tf-main.sh --external`
/// refuses to upload while one is nil.
enum AppLinks {
    static let privacyPolicy: URL? = nil
    static let support: URL? = nil
}
