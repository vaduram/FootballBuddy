import Foundation

/// Copies the iPhone app writes to its temporary folder: a session's recording and GPX for the share sheet, a backup
/// file, the pain log CSV and a camera test's movie. They hold the GPS track, heart rate, the pain log or video. iOS
/// purges the folder only when it decides to, and Apple asks apps to remove such files themselves, so the app removes
/// them at launch, when nothing is being shared, and with Delete all data (docs/PRIVACY.md).
public enum TemporaryExports {
    public static let sessionPrefix = "FootballBuddy-"
    public static let cameraClipPrefix = "camera-test-"
    public static let painLogCSVName = "Football Buddy pain log.csv"

    public static func isExport(_ fileName: String) -> Bool {
        fileName.hasPrefix(sessionPrefix) || fileName.hasPrefix(cameraClipPrefix) || fileName == painLogCSVName
            || fileName.hasSuffix("." + BackupArchive.fileExtension)
    }

    /// Only files directly in `directory`: a backup opened from Files, Mail or AirDrop arrives in an `-Inbox` folder
    /// inside it and is removed once read (`BackupFile.removeReceivedCopy`).
    @discardableResult
    public static func remove(in directory: URL) -> Int {
        let fileManager = FileManager.default
        let files = (try? fileManager.contentsOfDirectory(at: directory, includingPropertiesForKeys: nil)) ?? []
        var removed = 0
        for file in files where isExport(file.lastPathComponent) {
            var isDirectory: ObjCBool = false
            guard fileManager.fileExists(atPath: file.path, isDirectory: &isDirectory), !isDirectory.boolValue else { continue }
            if (try? fileManager.removeItem(at: file)) != nil { removed += 1 }
        }
        return removed
    }
}
