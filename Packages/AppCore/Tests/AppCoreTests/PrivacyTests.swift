@testable import AppCore
import Foundation
import Testing
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

struct TemporaryExportsTests {
    func folder() throws -> URL {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("fb-tmp-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }

    func write(_ name: String, in folder: URL) throws {
        try Data("x".utf8).write(to: folder.appendingPathComponent(name))
    }

    func names(in folder: URL) throws -> Set<String> {
        Set(try FileManager.default.contentsOfDirectory(atPath: folder.path))
    }

    @Test func removesTheShareCopiesAndCameraClips() throws {
        let tmp = try folder()
        defer { try? FileManager.default.removeItem(at: tmp) }
        let exports = [
            "FootballBuddy-2026-12-01-match-1A2B3C4D.json",
            "FootballBuddy-2026-12-01-match.gpx",
            "camera-test-\(UUID().uuidString).mov",
            TemporaryExports.painLogCSVName,
            "Football Buddy 2026-12-01.\(BackupArchive.fileExtension)",
        ]
        for name in exports + ["notes.txt", "com.apple.dyld"] {
            try write(name, in: tmp)
        }

        let removed = TemporaryExports.remove(in: tmp)
        let left = try names(in: tmp)

        #expect(removed == exports.count)
        #expect(left == ["notes.txt", "com.apple.dyld"])
    }

    /// A backup opened from Mail or AirDrop waits in the inbox folder until the app has read it.
    @Test func leavesTheInboxFolderAlone() throws {
        let tmp = try folder()
        defer { try? FileManager.default.removeItem(at: tmp) }
        let inbox = tmp.appendingPathComponent("com.martin.footballbuddy-Inbox", isDirectory: true)
        try FileManager.default.createDirectory(at: inbox, withIntermediateDirectories: true)
        let opened = "Football Buddy 2026-11-30.\(BackupArchive.fileExtension)"
        try write(opened, in: inbox)

        let removed = TemporaryExports.remove(in: tmp)
        let inInbox = try names(in: inbox)

        #expect(removed == 0)
        #expect(inInbox == [opened])
    }

    @Test func aMissingFolderRemovesNothing() {
        let missing = FileManager.default.temporaryDirectory.appendingPathComponent("fb-missing-\(UUID().uuidString)")
        #expect(TemporaryExports.remove(in: missing) == 0)
    }
}

struct ErrorLogTextTests {
    let lookup = WeatherLookup(latitude: 50.0812, longitude: 14.4234, hour: Date(timeIntervalSince1970: 1_795_953_600))

    /// A URLError carries the request URL, and the weather request's URL holds the session's place.
    @Test func aURLErrorKeepsItsCodeAndDropsTheURL() {
        let url = OpenMeteo.url(for: lookup, now: Date(timeIntervalSince1970: 1_795_953_600))
        let error = URLError(.secureConnectionFailed, userInfo: [NSURLErrorFailingURLErrorKey: url,
                                                                  NSURLErrorFailingURLStringErrorKey: url.absoluteString])
        let text = ErrorLogText.text(error)
        let expected = "URLError \(URLError.Code.secureConnectionFailed.rawValue)"

        #expect(text == expected)
        #expect(!text.contains("50.08"))
        #expect(!text.contains("14.42"))
    }

    @Test func aWeatherErrorKeepsTheStatusButNotTheServiceText() {
        let rejected = ErrorLogText.text(WeatherFetchError.rejected("Latitude must be in range of -90 to 90°. Given: 50.08."))
        let http = ErrorLogText.text(WeatherFetchError.http(429))

        #expect(!rejected.contains("50.08"))
        #expect(http == "HTTP 429")
    }

    @Test func anyOtherErrorIsNamedByItsType() {
        struct Failure: Error { let place = "50.08, 14.42" }
        let text = ErrorLogText.text(Failure())

        #expect(text.hasSuffix("Failure"))
        #expect(!text.contains("50.08"))
    }
}
