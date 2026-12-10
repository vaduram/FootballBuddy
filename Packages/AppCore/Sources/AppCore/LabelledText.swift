import Foundation

public extension AppLanguage {
    /// "label: text", with French's space before the colon.
    func labelled(_ label: String, _ text: String) -> String {
        label + (self == .fr ? " : " : ": ") + text
    }
}

public extension String {
    /// This label followed by `text` in the app's current language: "You need: a ball", "Il te faut : un ballon".
    func labelled(_ text: String) -> String { AppLanguage.current.labelled(self, text) }
}
