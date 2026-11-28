import AppCore
import Foundation
import os

/// Asks the public Overpass API (OpenStreetMap) for football pitches around a session.
/// Follows the server's usage policy: one request at a time, answers cached by area, a pause after
/// an error, an app User-Agent. Only the search box is sent: nothing about the player.
actor PitchLookup {
    static let shared = PitchLookup()

    private static let userAgent = "FootballBuddy/1.0 (iOS app; football pitch outline lookup)"
    private static let log = os.Logger(subsystem: "com.martin.footballbuddy", category: "pitch")

    private var cache: PitchLookupCache
    private var busy = false
    private let cacheURL: URL

    init() {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        cacheURL = base.appendingPathComponent("pitch-lookup-cache.json")
        cache = (try? Data(contentsOf: cacheURL)).flatMap { try? JSONDecoder().decode(PitchLookupCache.self, from: $0) }
            ?? PitchLookupCache()
    }

    /// Mapped football pitches in `box`, from the cache when this area was looked up before;
    /// `nil` when the server could not be asked (offline, busy, or still pausing after an error).
    func pitches(in box: GeoBox, now: Date = Date()) async -> [OSMPitch]? {
        if let cached = cache.pitches(covering: box, now: now) { return cached }
        guard !busy, cache.mayQuery(now: now) else { return nil }
        busy = true
        defer { busy = false }

        var request = URLRequest(url: OverpassPitchQuery.endpoint, timeoutInterval: 30)
        request.httpMethod = "POST"
        request.setValue(Self.userAgent, forHTTPHeaderField: "User-Agent")
        request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
        let query = OverpassPitchQuery.query(for: box).addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? ""
        request.httpBody = Data("data=\(query)".utf8)
        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            let status = (response as? HTTPURLResponse)?.statusCode ?? 0
            guard status == 200 else {
                Self.log.notice("Overpass answered \(status, privacy: .public)")
                cache.recordFailure(now: now)
                save()
                return nil
            }
            let pitches = try OverpassPitchQuery.parse(data)
            cache.store(pitches, for: box, now: now)
            save()
            return pitches
        } catch {
            Self.log.notice("Overpass lookup failed: \(String(describing: error), privacy: .public)")
            cache.recordFailure(now: now)
            save()
            return nil
        }
    }

    private func save() {
        guard let data = try? JSONEncoder().encode(cache) else { return }
        try? FileManager.default.createDirectory(at: cacheURL.deletingLastPathComponent(), withIntermediateDirectories: true)
        try? data.write(to: cacheURL, options: .atomic)
    }
}
