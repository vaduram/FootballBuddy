import Foundation

/// Who picked the saved pitch a session points to.
public enum PitchChoice: String, Codable, Sendable, Hashable {
    /// Recognized on the watch at the start or matched after sync; the check after sync may change it.
    case automatic
    /// Picked or confirmed by the player; the app never changes it.
    case player
}

/// The saved pitch a session counts for, kept in the summary so the pitch list needs no records.
public struct SessionPitchLink: Codable, Sendable, Hashable {
    /// `nil` when the session uses its own outline or none.
    public var pitchID: UUID?

    public init(pitchID: UUID?) {
        self.pitchID = pitchID
    }

    public init(_ details: SessionDetails) {
        pitchID = details.pitchOverride == nil ? details.pitchID : nil
    }
}

/// A saved pitch the player deleted (Z20). The map never adds its ground again on its own; "Find automatically" in the
/// editor still finds it, and saving that ground again (editor, watch corners) forgets this entry.
public struct DeletedPitch: Codable, Sendable, Hashable {
    public var corners: [GeoCoordinate]
    /// Its OpenStreetMap way or relation and those merged into it; empty for a pitch the player marked or drew.
    public var osmIDs: [Int64]
    public var deletedAt: Date

    public init(corners: [GeoCoordinate], osmIDs: [Int64], deletedAt: Date) {
        self.corners = corners
        self.osmIDs = osmIDs
        self.deletedAt = deletedAt
    }
}

/// A saved pitch as the watch gets it: just enough to recognize it at the start of a session.
public struct WatchPitch: Codable, Sendable, Hashable, Identifiable {
    public var id: UUID
    public var name: String
    public var corners: [GeoCoordinate]

    public init(id: UUID, name: String, corners: [GeoCoordinate]) {
        self.id = id
        self.name = name
        self.corners = corners
    }

    public init(_ pitch: PitchCalibration) {
        self.init(id: pitch.id, name: pitch.name, corners: pitch.corners)
    }
}

/// How often and how recently the player played on a saved pitch.
public struct PitchUsage: Sendable, Hashable {
    public var sessions: Int
    public var lastUsed: Date?

    public init(sessions: Int = 0, lastUsed: Date? = nil) {
        self.sessions = sessions
        self.lastUsed = lastUsed
    }
}

/// An outline the player confirmed for a session (editor, watch corners) or the app found on
/// OpenStreetMap, on its way into the saved pitches.
public struct ConfirmedOutline: Sendable {
    public var corners: [GeoCoordinate]
    public var source: PitchSource
    public var osmID: Int64?
    /// The mapped pitch's names (name, operator, ground), for naming a new pitch.
    public var osm: OSMPitch?
    /// What the player typed; `nil` or blank leaves the name to the app.
    public var name: String?
    /// The player confirmed this outline, so it replaces the saved pitch's outline. An outline the
    /// app found on its own only reuses the saved pitch: it never overwrites the player's.
    public var confirmedByPlayer: Bool
    /// A name to start with while the address is looked up (the watch names its marks by date).
    public var provisionalName: String?

    public init(corners: [GeoCoordinate], source: PitchSource, osmID: Int64? = nil, osm: OSMPitch? = nil, name: String? = nil,
                confirmedByPlayer: Bool, provisionalName: String? = nil) {
        self.corners = corners
        self.source = source
        self.osmID = osmID ?? osm?.id
        self.osm = osm
        self.name = name
        self.confirmedByPlayer = confirmedByPlayer
        self.provisionalName = provisionalName
    }
}

/// Pitch memory: every outline the player confirms becomes a saved pitch, each ground once; a
/// session started on a saved pitch gets it without asking; the list keeps count of their use.
public enum PitchMemory {
    /// Same ground, rule 1: the centres are closer than the larger of `sameGroundMinimumCenterMeters` and this share of the
    /// longer sides' mean. All four values of the rule are our choice (research Dec 2026, note 25, simulation, not a
    /// published result): a watch's corners and the map's outline differ by a few metres whatever the pitch's size, and the
    /// old rule (the overlap of the two outlines, at least 0.6) put a small pitch marked a few metres off on another ground.
    /// In the note's Monte Carlo runs a 37 x 27 m pitch with a position error of about 4 m per axis fell under 0.6 in about
    /// half the cases; a plain shift of the whole outline gives 0.61 at 4 m on both axes and 0.54 at 5 m (a 105 x 68 m
    /// pitch shifted by 5 m still has 0.79).
    public static let sameGroundCenterShare = 0.15
    public static let sameGroundMinimumCenterMeters = 8.0
    /// Rule 2: the longer sides differ by at most this share of the larger, and so do the shorter sides.
    public static let sameGroundSizeShare = 0.25
    /// Rule 3: the long axes differ by at most this many degrees (modulo 180).
    public static let sameGroundAxisDegrees = 15.0
    /// An outline whose longer side is under this multiple of its shorter one has no reliable long axis (a few metres of
    /// error turn it by 90 degrees): the axes are then compared modulo 90. Our choice.
    public static let nearlySquareRatio = 1.1
    /// The watch preselects a saved pitch when the session starts on it or this close to its lines
    /// (players warm up and leave their bag beside the pitch).
    public static let recognitionRadiusMeters = 100.0
    /// After sync, a saved pitch needs this share of the track on it (`PitchFinder.savedPitch`).
    public static let coverageShare = 0.6
    /// Z21: below `coverageShare`, the watch's choice still stays with this share when no other saved pitch holds more of
    /// the track (a long warm-up beside the pitch, a substitute on the bench). Design choice (Martin, 4 Dec 2026: "~30 %");
    /// real tracks not measured.
    public static let watchChoiceShare = 0.3
    /// Z20: how many deleted pitches are remembered; the oldest is forgotten first. Design choice: a few KB in the settings.
    public static let deletedPitchLimit = 50
    /// Below this many GPS fixes the coverage says little; the start position decides instead.
    public static let minimumTrackFixes = 60
    /// How many saved pitches the watch gets: the nearest to where the player played last.
    public static let watchPitchLimit = 8
    /// The start position is the median of this many good fixes...
    static let startFixes = 5
    /// ...no worse than this, in meters.
    static let startAccuracy = 25.0

    // MARK: Same ground

    /// The ground an outline stands on, as the rectangle around it: centre, sides and long axis.
    private struct Footprint {
        var x: Double
        var y: Double
        var longSide: Double
        var shortSide: Double
        /// 0..<180 from east.
        var axisDegrees: Double

        init?(_ corners: [GeoCoordinate], in projection: LocalProjection) {
            guard corners.count >= 3,
                  let rectangle = PitchGeometry.minimumAreaRectangle(corners.map { PitchMemory.point(projection.meters($0)) }),
                  rectangle.count == 4 else { return nil }
            let first = (x: rectangle[1].x - rectangle[0].x, y: rectangle[1].y - rectangle[0].y)
            let second = (x: rectangle[2].x - rectangle[1].x, y: rectangle[2].y - rectangle[1].y)
            let a = hypot(first.x, first.y), b = hypot(second.x, second.y)
            guard a > 0, b > 0 else { return nil }
            x = rectangle.map(\.x).reduce(0, +) / 4
            y = rectangle.map(\.y).reduce(0, +) / 4
            let long = a >= b ? first : second
            longSide = max(a, b)
            shortSide = min(a, b)
            var degrees = (atan2(long.y, long.x) * 180 / .pi).truncatingRemainder(dividingBy: 180)
            if degrees < 0 { degrees += 180 }
            axisDegrees = degrees
        }

        var isNearlySquare: Bool { longSide < PitchMemory.nearlySquareRatio * shortSide }
    }

    /// How far apart the centres of two outlines are when they are the same ground (all three rules above hold), else `nil`.
    /// The same rule for finding the saved pitch of an outline, for the memory of deleted pitches and for forgetting one.
    public static func sameGroundDistance(_ a: [GeoCoordinate], _ b: [GeoCoordinate]) -> Double? {
        guard let first = a.first else { return nil }
        let projection = LocalProjection(origin: first)
        guard let p = Footprint(a, in: projection), let q = Footprint(b, in: projection) else { return nil }
        let distance = hypot(p.x - q.x, p.y - q.y)
        let longer = (p.longSide + q.longSide) / 2
        guard distance < max(sameGroundMinimumCenterMeters, sameGroundCenterShare * longer) else { return nil }
        guard abs(p.longSide - q.longSide) <= sameGroundSizeShare * max(p.longSide, q.longSide),
              abs(p.shortSide - q.shortSide) <= sameGroundSizeShare * max(p.shortSide, q.shortSide) else { return nil }
        let period = p.isNearlySquare || q.isNearlySquare ? 90.0 : 180.0
        var turn = abs(p.axisDegrees - q.axisDegrees).truncatingRemainder(dividingBy: period)
        turn = min(turn, period - turn)
        return turn <= sameGroundAxisDegrees ? distance : nil
    }

    public static func isSameGround(_ a: [GeoCoordinate], _ b: [GeoCoordinate]) -> Bool {
        sameGroundDistance(a, b) != nil
    }

    /// The saved pitch an outline belongs to: the same OpenStreetMap way or relation (its own or one merged
    /// into it), else the one on the same ground (`sameGroundDistance`) with the nearest centre.
    public static func sameGround(as corners: [GeoCoordinate], osmID: Int64?, among pitches: [PitchCalibration]) -> PitchCalibration? {
        if let osmID, let mapped = pitches.first(where: { $0.osmID == osmID }) ?? pitches.first(where: { $0.answers(toOSM: osmID) }) {
            return mapped
        }
        return pitches
            .compactMap { pitch in sameGroundDistance(corners, pitch.corners).map { (pitch, $0) } }
            .min { $0.1 < $1.1 }?.0
    }

    // MARK: Remembering

    public struct Remembered: Sendable, Equatable {
        public var pitches: [PitchCalibration]
        /// The saved pitch the session now points to.
        public var pitchID: UUID
        /// A new pitch without a name from OpenStreetMap or the player: look up its address.
        public var needsPlaceName: Bool
    }

    /// Keeps an outline: the saved pitch on the same ground is updated (outline and `savedAt` when the
    /// player confirmed it, a typed name), otherwise a new pitch is added and named.
    public static func remember(_ outline: ConfirmedOutline, into pitches: [PitchCalibration], now: Date,
                                newID: UUID = UUID(), strings: PitchStrings = .current) -> Remembered {
        var pitches = pitches
        let typed = cleaned(outline.name)
        if let existing = sameGround(as: outline.corners, osmID: outline.osmID, among: pitches),
           let index = pitches.firstIndex(where: { $0.id == existing.id }) {
            var pitch = existing
            // A pitch the app finds again stays as it is: any change to the list re-analyses every session.
            if outline.confirmedByPlayer {
                pitch.corners = outline.corners
                pitch.source = outline.source
                pitch.osmID = outline.osmID
                pitch.savedAt = now
            }
            if let typed, typed != pitch.name {
                pitch.name = unique(typed, among: pitches, except: pitch.id)
                pitch.namedAutomatically = nil
            } else if pitch.namedAutomatically == true, let mapped = osmName(outline.osm), mapped != pitch.name {
                // An address or a number gives way to the name the map has.
                pitch.name = unique(mapped, among: pitches, except: pitch.id)
            }
            pitches[index] = pitch
            return Remembered(pitches: pitches, pitchID: pitch.id, needsPlaceName: false)
        }

        let name: String
        var automatic: Bool? = true
        var needsPlace = false
        if let typed {
            name = typed
            automatic = nil
        } else if let mapped = osmName(outline.osm) {
            name = mapped
        } else {
            name = cleaned(outline.provisionalName) ?? numberedName(among: pitches, strings: strings)
            needsPlace = true
        }
        let pitch = PitchCalibration(id: newID, name: unique(name, among: pitches, except: nil), corners: outline.corners,
                                     source: outline.source, osmID: outline.osmID, savedAt: now, namedAutomatically: automatic)
        pitches.append(pitch)
        return Remembered(pitches: pitches, pitchID: pitch.id, needsPlaceName: needsPlace)
    }

    // MARK: Naming

    /// What OpenStreetMap calls the pitch: its own name, then its operator (often the club), then
    /// the named sports ground or stadium around it. (`club=*` holds the kind of club, not a name.)
    public static func osmName(_ pitch: OSMPitch?) -> String? {
        guard let pitch else { return nil }
        return cleaned(pitch.name) ?? cleaned(pitch.operatorName) ?? cleaned(pitch.groundName)
    }

    /// "Pitch 3": the first number no saved pitch uses yet.
    public static func numberedName(among pitches: [PitchCalibration], strings: PitchStrings = .current) -> String {
        let names = Set(pitches.map(\.name))
        var n = pitches.count + 1
        while names.contains(strings.numbered(n)) { n += 1 }
        return strings.numbered(n)
    }

    /// The name from the address: the player's place for the street, district or town.
    public static func placeName(_ place: String, strings: PitchStrings = .current) -> String? {
        cleaned(place).map(strings.pitchAt)
    }

    /// A second pitch with the same name gets " 2", the third " 3".
    public static func unique(_ name: String, among pitches: [PitchCalibration], except id: UUID?) -> String {
        let taken = Set(pitches.filter { $0.id != id }.map(\.name))
        guard taken.contains(name) else { return name }
        var n = 2
        while taken.contains("\(name) \(n)") { n += 1 }
        return "\(name) \(n)"
    }

    /// The address came back: an automatically named pitch takes "Pitch at <place>", unless it got
    /// a better name meanwhile (renamed by the player, or a name from the map). `nil`: nothing changes.
    public static func applyingPlace(_ place: String, to id: UUID, provisionalName: String,
                                     in pitches: [PitchCalibration], strings: PitchStrings = .current) -> [PitchCalibration]? {
        guard let index = pitches.firstIndex(where: { $0.id == id }), pitches[index].namedAutomatically == true,
              pitches[index].name == provisionalName, let name = placeName(place, strings: strings) else { return nil }
        var pitches = pitches
        pitches[index].name = unique(name, among: pitches, except: id)
        return pitches
    }

    // MARK: The pitch list

    public static func rename(_ id: UUID, to name: String, in pitches: [PitchCalibration]) -> [PitchCalibration] {
        guard let name = cleaned(name), let index = pitches.firstIndex(where: { $0.id == id }) else { return pitches }
        var pitches = pitches
        pitches[index].name = name
        pitches[index].namedAutomatically = nil
        return pitches
    }

    /// `source` goes into `target`: the target keeps its outline and name, and sessions that point
    /// to the source (or to pitches merged into it before) use the target from now on. The source's map
    /// ways stay with the target, so finding them again on the map does not bring the source back.
    public static func merge(_ source: UUID, into target: UUID, in pitches: [PitchCalibration]) -> [PitchCalibration] {
        guard source != target, let from = pitches.first(where: { $0.id == source }),
              let index = pitches.firstIndex(where: { $0.id == target }) else { return pitches }
        var pitches = pitches
        var merged = pitches[index].mergedIDs ?? []
        for id in [from.id] + (from.mergedIDs ?? []) where !merged.contains(id) {
            merged.append(id)
        }
        pitches[index].mergedIDs = merged
        // The AED note is the player's own: the merged pitch keeps its own, or takes the one of the pitch merged into it.
        if pitches[index].aedAnswer == nil { pitches[index].aedAnswer = from.aedAnswer }
        if pitches[index].trimmedAEDNote == nil { pitches[index].aedNote = from.aedNote }
        if pitches[index].osmID == nil, let osmID = from.osmID, pitches[index].source == .openStreetMap {
            pitches[index].osmID = osmID
        }
        var mergedOSM = pitches[index].mergedOSMIDs ?? []
        for osmID in [from.osmID].compactMap({ $0 }) + (from.mergedOSMIDs ?? [])
        where osmID != pitches[index].osmID && !mergedOSM.contains(osmID) {
            mergedOSM.append(osmID)
        }
        pitches[index].mergedOSMIDs = mergedOSM.isEmpty ? nil : mergedOSM
        pitches.removeAll { $0.id == source }
        return pitches
    }

    /// Sessions on a deleted pitch fall back to the outline estimated from their track.
    public static func delete(_ id: UUID, from pitches: [PitchCalibration]) -> [PitchCalibration] {
        pitches.filter { $0.id != id }
    }

    /// Deletes a saved pitch (its sessions fall back to the outline estimated from their track) and remembers its ground,
    /// so the map does not bring it back (Z20). An unknown id changes nothing.
    public static func delete(_ id: UUID, from pitches: [PitchCalibration], remembering deleted: [DeletedPitch],
                              now: Date) -> (pitches: [PitchCalibration], deleted: [DeletedPitch]) {
        guard let pitch = pitches.first(where: { $0.id == id }) else { return (pitches, deleted) }
        let entry = DeletedPitch(corners: pitch.corners, osmIDs: [pitch.osmID].compactMap { $0 } + (pitch.mergedOSMIDs ?? []),
                                 deletedAt: now)
        return (delete(id, from: pitches), Array((deleted + [entry]).suffix(deletedPitchLimit)))
    }

    /// The map's pitches the app may add on its own after a session: none on the ground of a deleted pitch (one of its
    /// OpenStreetMap ids, or the same ground by `sameGroundDistance`).
    public static func notDeleted(_ mapped: [OSMPitch], deleted: [DeletedPitch]) -> [OSMPitch] {
        guard !deleted.isEmpty else { return mapped }
        return mapped.filter { pitch in
            !deleted.contains { $0.osmIDs.contains(pitch.id) || isSameGround(pitch.outline, $0.corners) }
        }
    }

    /// The player saved this ground again: it is no longer remembered as deleted.
    public static func restoring(_ corners: [GeoCoordinate], osmID: Int64?, in deleted: [DeletedPitch]) -> [DeletedPitch] {
        deleted.filter { entry in
            let sameWay = osmID.map { entry.osmIDs.contains($0) } ?? false
            return !sameWay && !isSameGround(corners, entry.corners)
        }
    }

    /// Sessions per saved pitch and the latest of them, merged pitches included.
    public static func usage(of pitches: [PitchCalibration], summaries: [SessionSummary]) -> [UUID: PitchUsage] {
        var counted: [UUID: PitchUsage] = [:]
        for summary in summaries {
            guard let id = summary.pitchLink?.pitchID,
                  let pitch = pitches.first(where: { $0.id == id }) ?? pitches.first(where: { $0.answers(to: id) }) else { continue }
            var entry = counted[pitch.id] ?? PitchUsage()
            entry.sessions += 1
            entry.lastUsed = max(entry.lastUsed ?? summary.startDate, summary.startDate)
            counted[pitch.id] = entry
        }
        return counted
    }

    /// Most recently played first; a pitch without sessions counts from when it was saved.
    public static func sortedByLastUse(_ pitches: [PitchCalibration], usage: [UUID: PitchUsage]) -> [PitchCalibration] {
        func key(_ pitch: PitchCalibration) -> Date {
            usage[pitch.id]?.lastUsed ?? pitch.savedAt ?? .distantPast
        }
        return pitches.enumerated().sorted { a, b in
            let ka = key(a.element), kb = key(b.element)
            return ka != kb ? ka > kb : a.offset < b.offset
        }.map(\.element)
    }

    // MARK: Recognition

    /// The saved pitches for the watch: the nearest to the pitch played on (or saved) most recently.
    /// About 0.3 KB each in the application context.
    public static func forWatch(_ pitches: [PitchCalibration], usage: [UUID: PitchUsage],
                                limit: Int = watchPitchLimit) -> [WatchPitch] {
        guard let latest = sortedByLastUse(pitches, usage: usage).first else { return [] }
        let reference = latest.center
        return pitches
            .sorted { Geo.distanceMeters($0.center, reference) < Geo.distanceMeters($1.center, reference) }
            .prefix(limit)
            .map(WatchPitch.init)
    }

    /// Where the session started: the median of the first good fixes; `nil` until there are enough.
    public static func startPosition(of track: [LocationSample]) -> GeoCoordinate? {
        let good = track.filter { ($0.horizontalAccuracy ?? 0) <= startAccuracy }.prefix(startFixes)
        guard good.count == startFixes else { return nil }
        let latitudes = good.map(\.coordinate.latitude).sorted()
        let longitudes = good.map(\.coordinate.longitude).sorted()
        return GeoCoordinate(latitude: latitudes[startFixes / 2], longitude: longitudes[startFixes / 2])
    }

    /// The saved pitch at `position`: one the position lies on (the smallest, when pitches nest),
    /// else the nearest whose lines are within `recognitionRadiusMeters`.
    public static func recognize(at position: GeoCoordinate, among outlines: [(id: UUID, corners: [GeoCoordinate])]) -> UUID? {
        let projection = LocalProjection(origin: position)
        let here = PitchGeometry.Point(x: 0, y: 0)
        let scored = outlines.compactMap { outline -> (id: UUID, inside: Bool, distance: Double, area: Double)? in
            guard outline.corners.count >= 3 else { return nil }
            let polygon = outline.corners.map { point(projection.meters($0)) }
            let inside = PitchGeometry.contains(polygon, here)
            let distance = inside ? 0 : PitchGeometry.distanceToEdges(polygon, here)
            guard distance <= recognitionRadiusMeters else { return nil }
            return (outline.id, inside, distance, PitchGeometry.area(polygon))
        }
        if let onPitch = scored.filter(\.inside).min(by: { $0.area < $1.area }) { return onPitch.id }
        return scored.min { $0.distance < $1.distance }?.id
    }

    public static func recognize(at position: GeoCoordinate, among pitches: [WatchPitch]) -> UUID? {
        recognize(at: position, among: pitches.map { (id: $0.id, corners: $0.corners) })
    }

    public static func recognize(at position: GeoCoordinate, among pitches: [PitchCalibration]) -> UUID? {
        recognize(at: position, among: pitches.map { (id: $0.id, corners: $0.corners) })
    }

    /// On the watch, before the session goes to the phone: the saved pitch it started on, unless
    /// the session already has one.
    public static func preselected(_ record: SessionRecord, among pitches: [WatchPitch]) -> SessionRecord {
        guard record.details.pitchID == nil, record.details.pitchOverride == nil,
              let start = startPosition(of: record.locations), let id = recognize(at: start, among: pitches) else { return record }
        var record = record
        record.details.pitchID = id
        record.details.pitchChoice = .automatic
        return record
    }

    /// What the phone does about a session's pitch after sync or import.
    public enum Check: Sendable, Equatable {
        case keep
        /// Point the session to this saved pitch (an automatic choice).
        case assign(UUID)
        /// No saved pitch holds the track: drop an automatic choice and look on OpenStreetMap.
        case lookUp
    }

    /// The check after a session arrives: the player's own choice and older sessions stay; with
    /// enough track the saved pitch holding `coverageShare` of it wins; without one the watch's choice
    /// stays from `watchChoiceShare` when no other saved pitch holds more (Z21), else the map is asked;
    /// with too little track the watch's choice stands or the start position decides.
    public static func check(_ details: SessionDetails, track: [LocationSample], pitches: [PitchCalibration]) -> Check {
        if details.pitchOverride != nil || details.pitchChoice == .player { return .keep }
        if details.pitchID != nil, details.pitchChoice == nil { return .keep }
        let current = pitches.first { $0.id == details.pitchID } ?? details.pitchID.flatMap { id in pitches.first { $0.answers(to: id) } }
        if track.count >= minimumTrackFixes {
            if let best = PitchFinder.savedPitch(matching: track, among: pitches, minimumShare: coverageShare) {
                return best.id == current?.id ? .keep : .assign(best.id)
            }
            if let current, keepsWatchChoice(current, track: track, pitches: pitches) { return .keep }
            return .lookUp
        }
        if details.pitchID != nil { return .keep }
        guard let start = startPosition(of: track), let id = recognize(at: start, among: pitches) else { return .keep }
        return .assign(id)
    }

    /// Z21: at least `watchChoiceShare` of the track on the pitch the session carries and no other saved pitch with a
    /// larger share (an equal share keeps it).
    static func keepsWatchChoice(_ current: PitchCalibration, track: [LocationSample], pitches: [PitchCalibration]) -> Bool {
        let shares = PitchFinder.shares(of: track, on: pitches)
        guard let own = shares[current.id], own >= watchChoiceShare else { return false }
        return !shares.contains { $0.key != current.id && $0.value > own }
    }

    // MARK: Geometry

    private static func point(_ meters: (x: Double, y: Double)) -> PitchGeometry.Point {
        PitchGeometry.Point(x: meters.x, y: meters.y)
    }

    private static func cleaned(_ text: String?) -> String? {
        guard let trimmed = text?.trimmingCharacters(in: .whitespacesAndNewlines), !trimmed.isEmpty else { return nil }
        return trimmed
    }
}
