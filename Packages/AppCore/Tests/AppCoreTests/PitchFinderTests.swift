@testable import AppCore
import Foundation
import Testing

struct PitchFinderTests {
    private let origin = GeoCoordinate(latitude: 49.2, longitude: 16.6)

    private func at(_ x: Double, _ y: Double) -> GeoCoordinate {
        LocalProjection(origin: origin).coordinate(x: x, y: y)
    }

    /// A rectangle `length` × `width` centred on (cx, cy), its length rotated `degrees` from east.
    private func rectangle(cx: Double, cy: Double, length: Double, width: Double, degrees: Double = 0) -> [GeoCoordinate] {
        let a = degrees * .pi / 180
        return [(-0.5, -0.5), (0.5, -0.5), (0.5, 0.5), (-0.5, 0.5)].map { l, w in
            let x = l * length, y = w * width
            return at(cx + x * cos(a) - y * sin(a), cy + x * sin(a) + y * cos(a))
        }
    }

    /// A player running around inside a box (deterministic zig-zag), one fix a second.
    private func track(cx: Double, cy: Double, length: Double, width: Double, degrees: Double = 0, count: Int = 900) -> [LocationSample] {
        let a = degrees * .pi / 180
        return (0..<count).map { i in
            let t = Double(i)
            let x = (sin(t * 0.013) * 0.45) * length
            let y = (sin(t * 0.071 + 1) * 0.45) * width
            return LocationSample(time: t, coordinate: at(cx + x * cos(a) - y * sin(a), cy + x * sin(a) + y * cos(a)))
        }
    }

    private func osm(_ id: Int64, _ outline: [GeoCoordinate], name: String? = nil) -> OSMPitch {
        OSMPitch(id: id, name: name, outline: outline)
    }

    @Test func queryAsksOnlyForFootballPitchesInTheBox() {
        let box = GeoBox.around(origin, radiusMeters: 300)
        let query = OverpassPitchQuery.query(for: box)

        #expect(query.contains("[\"sport\"~\"(^|;)soccer(;|$)\"]"))
        #expect(query.contains("pitch|practice_pitch"))
        #expect(query.contains(String(format: "%.6f", box.south)))
        #expect(query.hasSuffix("out geom;"))
        let height = Geo.distanceMeters(GeoCoordinate(latitude: box.south, longitude: origin.longitude),
                                        GeoCoordinate(latitude: box.north, longitude: origin.longitude))
        let width = Geo.distanceMeters(GeoCoordinate(latitude: origin.latitude, longitude: box.west),
                                       GeoCoordinate(latitude: origin.latitude, longitude: box.east))
        #expect(abs(height - 600) < 2)
        #expect(abs(width - 600) < 2)
    }

    @Test func parsesWaysAndSplitMultipolygons() throws {
        let json = """
        {"version":0.6,"generator":"Overpass API","elements":[
          {"type":"way","id":111,"bounds":{},"nodes":[1,2,3,4,1],
           "geometry":[{"lat":49.2000,"lon":16.6000},{"lat":49.2000,"lon":16.6014},{"lat":49.2006,"lon":16.6014},{"lat":49.2006,"lon":16.6000},{"lat":49.2000,"lon":16.6000}],
           "tags":{"leisure":"pitch","sport":"soccer;athletics","name":"Hlavní hřiště"}},
          {"type":"relation","id":222,"members":[
             {"type":"way","ref":5,"role":"outer","geometry":[{"lat":49.2010,"lon":16.6000},{"lat":49.2010,"lon":16.6010}]},
             {"type":"way","ref":6,"role":"outer","geometry":[{"lat":49.2015,"lon":16.6000},{"lat":49.2010,"lon":16.6000}]},
             {"type":"way","ref":7,"role":"outer","geometry":[{"lat":49.2010,"lon":16.6010},{"lat":49.2015,"lon":16.6010},{"lat":49.2015,"lon":16.6000}]},
             {"type":"way","ref":8,"role":"inner","geometry":[{"lat":49.2012,"lon":16.6004},{"lat":49.2013,"lon":16.6005}]}],
           "tags":{"type":"multipolygon","leisure":"pitch","sport":"soccer"}},
          {"type":"node","id":333,"lat":49.3,"lon":16.7,"tags":{"leisure":"pitch","sport":"soccer"}}
        ]}
        """

        let pitches = try OverpassPitchQuery.parse(Data(json.utf8))

        #expect(pitches.count == 2)
        let way = try #require(pitches.first { $0.id == 111 })
        let wayName = way.name ?? ""
        #expect(wayName == "Hlavní hřiště")
        #expect(way.outline.count == 4)
        let relation = try #require(pitches.first { $0.id == -222 })
        let relationHasName = relation.name != nil
        #expect(!relationHasName)
        #expect(relation.outline.count == 4)
    }

    /// Overpass reports a timeout with HTTP 200, a `remark` and none or only some elements. Cached, it would
    /// stand for "no pitch here" for 180 days, also for the editor's "Find automatically".
    @Test func anAnswerTheServerGaveUpOnIsAFailureNotAnEmptyArea() {
        let timedOut = """
        {"version":0.6,"generator":"Overpass API","elements":[
          {"type":"way","id":111,"geometry":[{"lat":49.2000,"lon":16.6000},{"lat":49.2000,"lon":16.6014},{"lat":49.2006,"lon":16.6014},{"lat":49.2006,"lon":16.6000}],
           "tags":{"leisure":"pitch","sport":"soccer"}}],
        "remark":"runtime error: Query timed out in \\"query\\" at line 1 after 26 seconds."}
        """
        let empty = #"{"version":0.6,"elements":[],"remark":"runtime error: Query ran out of memory in \"query\" at line 1."}"#
        #expect(throws: OverpassPitchQuery.IncompleteAnswer()) { try OverpassPitchQuery.parse(Data(timedOut.utf8)) }
        #expect(throws: OverpassPitchQuery.IncompleteAnswer()) { try OverpassPitchQuery.parse(Data(empty.utf8)) }
        let complete = try? OverpassPitchQuery.parse(Data(#"{"version":0.6,"elements":[]}"#.utf8))
        #expect(complete == [])
    }

    @Test func rotatedOutlineGivesTheRightSize() throws {
        let pitch = osm(1, rectangle(cx: 0, cy: 0, length: 100, width: 64, degrees: 30))
        let match = try #require(PitchFinder.bestMatch([pitch], track: track(cx: 0, cy: 0, length: 100, width: 64, degrees: 30)))
        let calibration = PitchFinder.calibration(for: match, fallbackName: "Pitch")

        #expect(abs(calibration.size.length - 100) < 1)
        #expect(abs(calibration.size.width - 64) < 1)
        #expect(calibration.source == .openStreetMap)
        let osmID = calibration.osmID ?? 0
        #expect(osmID == 1)
        #expect(calibration.name == "Pitch")
    }

    @Test func picksThePitchTheTrackIsOnAmongNeighbours() throws {
        let left = osm(1, rectangle(cx: -60, cy: 0, length: 100, width: 64, degrees: 90), name: "A")
        let right = osm(2, rectangle(cx: 60, cy: 0, length: 100, width: 64, degrees: 90), name: "B")

        let match = try #require(PitchFinder.bestMatch([left, right], track: track(cx: 60, cy: 0, length: 100, width: 64, degrees: 90)))

        #expect(match.pitch.id == 2)
        #expect(match.share > 0.95)
    }

    @Test func smallPitchInsideABigOneWinsOnlyWhenPlayedOn() throws {
        let big = osm(1, rectangle(cx: 0, cy: 0, length: 105, width: 68))
        let small = osm(2, rectangle(cx: -30, cy: 0, length: 40, width: 25))

        let fiveASide = try #require(PitchFinder.bestMatch([big, small], track: track(cx: -30, cy: 0, length: 40, width: 25)))
        let fullPitch = try #require(PitchFinder.bestMatch([big, small], track: track(cx: 0, cy: 0, length: 105, width: 68)))

        #expect(fiveASide.pitch.id == 2)
        #expect(fullPitch.pitch.id == 1)
    }

    @Test func noMatchWhenTheTrackIsElsewhereOrTheAreaIsNoPitch() {
        let pitch = osm(1, rectangle(cx: 0, cy: 0, length: 105, width: 68))
        let parkingLot = osm(2, rectangle(cx: 300, cy: 0, length: 300, width: 200))

        let elsewhere = PitchFinder.bestMatch([pitch], track: track(cx: 200, cy: 0, length: 60, width: 40)) != nil
        let tooBig = PitchFinder.bestMatch([parkingLot], track: track(cx: 300, cy: 0, length: 100, width: 60)) != nil
        let nothing = PitchFinder.bestMatch([], track: track(cx: 0, cy: 0, length: 100, width: 60)) != nil
        #expect(!elsewhere)
        #expect(!tooBig)
        #expect(!nothing)
    }

    @Test func irregularOutlineBecomesFourCorners() throws {
        // A mapped pitch with a dented corner and an extra vertex on a touchline.
        let outline = [at(0, 0), at(52, -1), at(104, 0), at(105, 68), at(60, 68), at(0, 67), at(-1, 30)]
        let match = try #require(PitchFinder.bestMatch([osm(9, outline)], track: track(cx: 52, cy: 34, length: 100, width: 64)))
        let calibration = PitchFinder.calibration(for: match, fallbackName: "Pitch")

        #expect(calibration.corners.count == 4)
        #expect(abs(calibration.size.length - 106) < 3)
        #expect(abs(calibration.size.width - 69) < 3)
    }

    @Test func outlinePlacedByHandSnapsToTheMappedPitch() throws {
        let mapped = osm(5, rectangle(cx: 0, cy: 0, length: 105, width: 68, degrees: 12))
        let neighbour = osm(6, rectangle(cx: 120, cy: 0, length: 100, width: 64, degrees: 12))
        let roughGuess = rectangle(cx: 8, cy: -4, length: 90, width: 60, degrees: 5)

        let match = try #require(PitchFinder.bestMatch([neighbour, mapped], covering: roughGuess))

        #expect(match.pitch.id == 5)
    }

    @Test func aSavedPitchIsReusedWithoutALookup() throws {
        let home = PitchCalibration(name: "Home", corners: rectangle(cx: 0, cy: 0, length: 105, width: 68))
        let away = PitchCalibration(name: "Away", corners: rectangle(cx: 2000, cy: 0, length: 100, width: 64))

        let found = PitchFinder.savedPitch(matching: track(cx: 0, cy: 0, length: 100, width: 60), among: [away, home])

        let foundName = try #require(found).name
        let nowhere = PitchFinder.savedPitch(matching: track(cx: 900, cy: 0, length: 100, width: 60), among: [away, home]) != nil
        #expect(foundName == "Home")
        #expect(!nowhere)
    }

    @Test func estimateFromTheTrackIsMarkedEstimated() throws {
        let pitch = try #require(PitchFinder.estimatedPitch(from: track(cx: 0, cy: 0, length: 100, width: 60, degrees: 20), name: "Estimated"))

        #expect(pitch.source == .estimated)
        #expect(pitch.size.length > 80)
        #expect(pitch.size.width > 45)
    }

    /// Z8: nine stray fixes 360 m away (1 % of 909) no longer stretch the estimate; under 100 fixes every fix still counts.
    @Test func strayFixesDoNotStretchTheEstimate() throws {
        let onPitch = track(cx: 0, cy: 0, length: 100, width: 60)
        let strays = (0..<9).map { LocationSample(time: Double(900 + $0), coordinate: at(300 + Double($0), 200)) }
        let trimmed = try #require(PitchFinder.estimatedPitch(from: onPitch + strays, name: "Estimated"))
        #expect(trimmed.size.length > 80 && trimmed.size.length < 110)
        #expect(trimmed.size.width > 45 && trimmed.size.width < 70)

        let stray = LocationSample(time: 1000, coordinate: at(300, 200))
        let hundred = try #require(PitchFinder.estimatedPitch(from: Array(onPitch.prefix(99)) + [stray], name: "Estimated"))
        let ninetyNine = try #require(PitchFinder.estimatedPitch(from: Array(onPitch.prefix(98)) + [stray], name: "Estimated"))
        #expect(hundred.size.length < 110)
        #expect(ninetyNine.size.length > 200)
    }

    @Test func squaringUpKeepsCornerAAndMakesARectangle() throws {
        var corners = rectangle(cx: 0, cy: 0, length: 100, width: 64)
        corners[2] = at(53, 36)
        let squared = try #require(PitchFinder.squaredCorners(corners))
        let calibration = PitchCalibration(name: "x", corners: squared)

        #expect(Geo.distanceMeters(squared[0], corners[0]) < 5)
        let ab = Geo.distanceMeters(squared[0], squared[1]), cd = Geo.distanceMeters(squared[2], squared[3])
        #expect(abs(ab - cd) < 0.5)
        #expect(calibration.size.length >= 100)
    }

    @Test func cacheAnswersForCoveredBoxesUntilItExpires() {
        var cache = PitchLookupCache()
        let now = Date(timeIntervalSince1970: 1_795_860_000)
        let wide = GeoBox.around(origin, radiusMeters: 300)
        let inside = GeoBox.around(at(50, 0), radiusMeters: 200)
        let elsewhere = GeoBox.around(at(5000, 0), radiusMeters: 300)
        cache.store([osm(1, rectangle(cx: 0, cy: 0, length: 105, width: 68))], for: wide, now: now)

        let covered = cache.pitches(covering: inside, now: now.addingTimeInterval(3600))?.count ?? 0
        let outside = cache.pitches(covering: elsewhere, now: now) != nil
        let expired = cache.pitches(covering: inside, now: now.addingTimeInterval(PitchLookupCache.maxAge + 1)) != nil
        #expect(covered == 1)
        #expect(!outside)
        #expect(!expired)

        cache.recordFailure(now: now)
        #expect(!cache.mayQuery(now: now.addingTimeInterval(10)))
        #expect(cache.mayQuery(now: now.addingTimeInterval(PitchLookupCache.retryAfter)))
    }

    /// The next session on a ground OpenStreetMap has no pitch for searches around a centre a few metres
    /// off the last one. Its box is never quite inside the cached one, yet the ground was asked about.
    @Test func nextSessionOnTheSameGroundUsesTheCache() {
        var cache = PitchLookupCache()
        let now = Date(timeIntervalSince1970: 1_795_860_000)
        cache.store([], for: PitchFinder.searchBox(for: track(cx: 0, cy: 0, length: 90, width: 60)) ?? GeoBox.around(origin, radiusMeters: 300), now: now)

        let next = PitchFinder.searchBox(for: track(cx: 12, cy: -7, length: 90, width: 60, count: 700))
        let nearby = PitchFinder.searchBox(for: track(cx: 400, cy: 0, length: 90, width: 60))
        let sameGround = next.flatMap { cache.pitches(covering: $0, now: now.addingTimeInterval(7 * 86_400)) } != nil
        let otherGround = nearby.flatMap { cache.pitches(covering: $0, now: now) } != nil

        #expect(sameGround)
        #expect(!otherGround)
    }

    /// Z23: "Find automatically" asks again when the kept answer has no match; the fresh answer then wins for the area.
    @Test func aRefreshedAnswerWinsOverTheKeptOne() {
        var cache = PitchLookupCache()
        let now = Date(timeIntervalSince1970: 1_795_860_000)
        let box = GeoBox.around(origin, radiusMeters: 300)
        let shifted = GeoBox.around(at(40, 0), radiusMeters: 300)
        cache.store([], for: box, now: now)
        cache.store([osm(7, rectangle(cx: 0, cy: 0, length: 105, width: 68))], for: shifted, now: now.addingTimeInterval(60))

        let fresh = cache.pitches(covering: GeoBox.around(at(20, 0), radiusMeters: 300), now: now.addingTimeInterval(120))?.map(\.id) ?? []
        #expect(fresh == [7])
        cache.store([osm(8, rectangle(cx: 0, cy: 0, length: 105, width: 68))], for: box, now: now.addingTimeInterval(180))
        let same = cache.pitches(covering: box, now: now.addingTimeInterval(240))?.map(\.id) ?? []
        #expect(same == [8])
    }

    /// No signal in the changing room: the lookup used to be dropped. It waits and is asked again at the next
    /// chance; a server error waits an hour; a session that found its pitch (or needs none) leaves the queue.
    @Test func aFailedPitchLookupIsAskedAgain() {
        let now = Date(timeIntervalSince1970: 1_795_860_000)
        let offline = UUID(), refused = UUID()
        var queue = PendingPitchQueue.adding(offline, to: [], now: now)
        queue = PendingPitchQueue.after(.offline, for: offline, in: queue, now: now)
        queue = PendingPitchQueue.adding(refused, to: queue, now: now)
        queue = PendingPitchQueue.after(.retry, for: refused, in: queue, now: now)

        let dueNow = PendingPitchQueue.due(queue, now: now.addingTimeInterval(60)).map(\.sessionID)
        let dueLater = PendingPitchQueue.due(queue, now: now.addingTimeInterval(3601)).map(\.sessionID)
        let afterFound = PendingPitchQueue.after(.done, for: offline, in: queue, now: now)

        #expect(dueNow == [offline])
        #expect(dueLater == [offline, refused])
        #expect(afterFound.map(\.sessionID) == [refused])
    }

    @Test func olderPitchesAndSessionsStillDecode() throws {
        let oldPitch = #"{"id":"6F1D8E2A-3C41-4B7E-9A55-0D2C7B1E9F01","name":"Home ground","corners":[{"latitude":49.2,"longitude":16.6},{"latitude":49.2,"longitude":16.601},{"latitude":49.201,"longitude":16.601},{"latitude":49.201,"longitude":16.6}]}"#
        let pitch = try JSONDecoder().decode(PitchCalibration.self, from: Data(oldPitch.utf8))
        let hasOSMID = pitch.osmID != nil
        #expect(pitch.source == .watch)
        #expect(!hasOSMID)

        let oldDetails = #"{"name":"Training","notes":""}"#
        let details = try JSONDecoder().decode(SessionDetails.self, from: Data(oldDetails.utf8))
        let hasOverride = details.pitchOverride != nil
        #expect(!hasOverride)

        let settings = try JSONDecoder().decode(AppSettings.self, from: Data(#"{"onboardingDone":true}"#.utf8))
        #expect(settings.automaticPitchLookup)
    }

    @Test func thisSessionsOutlineWinsOverTheSavedPitch() {
        var settings = AppSettings()
        let saved = PitchCalibration(name: "Home", corners: rectangle(cx: 0, cy: 0, length: 105, width: 68))
        settings.pitches = [saved]
        let adjusted = PitchCalibration(name: "Adjusted", corners: rectangle(cx: 5, cy: 0, length: 100, width: 64), source: .manual)

        let plain = SessionDetails(name: "Match", pitchID: saved.id)
        let overridden = SessionDetails(name: "Match", pitchID: saved.id, pitchOverride: adjusted)

        let plainName = plain.pitch(in: settings)?.name ?? ""
        let overriddenName = overridden.pitch(in: settings)?.name ?? ""
        #expect(plainName == "Home")
        #expect(overriddenName == "Adjusted")
    }
}
