import Foundation

/// Where a pitch outline came from; the app shows it and credits OpenStreetMap when needed.
public enum PitchSource: String, Codable, Sendable, Hashable, CaseIterable {
    /// Four corners marked on the watch.
    case watch
    /// Placed or adjusted by hand on the map.
    case manual
    /// A football pitch mapped on OpenStreetMap (ODbL: credit "© OpenStreetMap contributors").
    case openStreetMap
    /// The rectangle around the GPS track, when nothing better is known.
    case estimated
}

/// A latitude/longitude box, the shape OpenStreetMap queries take.
public struct GeoBox: Codable, Sendable, Hashable {
    public var south: Double
    public var west: Double
    public var north: Double
    public var east: Double

    public init(south: Double, west: Double, north: Double, east: Double) {
        self.south = south
        self.west = west
        self.north = north
        self.east = east
    }

    public static func around(_ center: GeoCoordinate, radiusMeters: Double) -> GeoBox {
        let dLat = radiusMeters / (Geo.earthRadiusMeters * .pi / 180)
        let dLon = dLat / max(cos(center.latitude * .pi / 180), 0.01)
        return GeoBox(south: center.latitude - dLat, west: center.longitude - dLon,
                      north: center.latitude + dLat, east: center.longitude + dLon)
    }

    /// Smaller by `meters` on every side; a box narrower than that shrinks to its centre.
    func inset(meters: Double) -> GeoBox {
        let midLat = (south + north) / 2, midLon = (west + east) / 2
        let dLat = meters / (Geo.earthRadiusMeters * .pi / 180)
        let dLon = dLat / max(cos(midLat * .pi / 180), 0.01)
        return GeoBox(south: min(south + dLat, midLat), west: min(west + dLon, midLon),
                      north: max(north - dLat, midLat), east: max(east - dLon, midLon))
    }

    public func contains(_ other: GeoBox) -> Bool {
        other.south >= south && other.north <= north && other.west >= west && other.east <= east
    }

    public func contains(_ point: GeoCoordinate) -> Bool {
        point.latitude >= south && point.latitude <= north && point.longitude >= west && point.longitude <= east
    }
}

/// A football pitch mapped on OpenStreetMap: `leisure=pitch` (or `practice_pitch`) with `sport=soccer`.
public struct OSMPitch: Codable, Sendable, Hashable, Identifiable {
    /// Way ids are positive; relation ids are stored negative so the two never collide.
    public var id: Int64
    public var name: String?
    /// The outer ring, not closed (the first point is not repeated at the end).
    public var outline: [GeoCoordinate]
    /// The pitch's `operator` tag: who runs it, often the club.
    public var operatorName: String?
    /// The named sports ground or stadium the pitch lies in (`leisure=sports_centre|stadium`).
    public var groundName: String?

    public init(id: Int64, name: String?, outline: [GeoCoordinate], operatorName: String? = nil, groundName: String? = nil) {
        self.id = id
        self.name = name
        self.outline = outline
        self.operatorName = operatorName
        self.groundName = groundName
    }
}

/// The Overpass API request for football pitches in a box, and its JSON answer.
/// Only the box leaves the phone: no account, no identifiers.
public enum OverpassPitchQuery {
    public static let endpoint = URL(string: "https://overpass-api.de/api/interpreter")!

    /// Pitches, plus the named grounds around them: an unnamed pitch takes the ground's name.
    public static func query(for box: GeoBox) -> String {
        let bbox = String(format: "%.6f,%.6f,%.6f,%.6f", box.south, box.west, box.north, box.east)
        let filter = "[\"leisure\"~\"^(pitch|practice_pitch)$\"][\"sport\"~\"(^|;)soccer(;|$)\"]"
        let ground = "[\"leisure\"~\"^(sports_centre|stadium)$\"][\"name\"]"
        return "[out:json][timeout:25];(way\(filter)(\(bbox));relation\(filter)(\(bbox));"
            + "way\(ground)(\(bbox));relation\(ground)(\(bbox)););out geom;"
    }

    static let groundKinds: Set<String> = ["sports_centre", "stadium"]

    /// The server stopped the query (out of time or memory). Such an answer still comes with HTTP 200 and
    /// none or only some of the elements, so it says nothing about the area and must not be cached.
    public struct IncompleteAnswer: Error, Equatable {}

    private struct Response: Decodable {
        let elements: [Element]
        /// "runtime error: Query timed out …" when the server gave up.
        let remark: String?
    }

    private struct Element: Decodable {
        let type: String
        let id: Int64
        let tags: [String: String]?
        let geometry: [Point]?
        let members: [Member]?
    }

    private struct Member: Decodable {
        let type: String
        let role: String?
        let geometry: [Point]?
    }

    private struct Point: Decodable {
        let lat: Double
        let lon: Double
    }

    public static func parse(_ data: Data) throws -> [OSMPitch] {
        let response = try JSONDecoder().decode(Response.self, from: data)
        if let remark = response.remark, remark.lowercased().contains("error") { throw IncompleteAnswer() }
        var pitches: [OSMPitch] = []
        var grounds: [(name: String, outline: [GeoCoordinate])] = []
        for element in response.elements {
            let ring: [GeoCoordinate]?
            switch element.type {
            case "way":
                ring = element.geometry.map { $0.map { GeoCoordinate(latitude: $0.lat, longitude: $0.lon) } }
            case "relation":
                let outers = (element.members ?? [])
                    .filter { $0.type == "way" && ($0.role ?? "outer") == "outer" }
                    .compactMap { $0.geometry?.map { GeoCoordinate(latitude: $0.lat, longitude: $0.lon) } }
                ring = joinRing(outers)
            default:
                ring = nil
            }
            guard var outline = ring else { continue }
            if outline.count > 1, outline.first == outline.last { outline.removeLast() }
            guard Set(outline).count >= 3 else { continue }
            if let kind = element.tags?["leisure"], groundKinds.contains(kind) {
                if let name = cleaned(element.tags?["name"]) { grounds.append((name, outline)) }
                continue
            }
            let id = element.type == "relation" ? -element.id : element.id
            pitches.append(OSMPitch(id: id, name: element.tags?["name"], outline: outline,
                                    operatorName: cleaned(element.tags?["operator"])))
        }
        guard !grounds.isEmpty else { return pitches }
        return pitches.map { pitch in
            var named = pitch
            let projection = LocalProjection(origin: pitch.outline[0])
            let center = pitch.outline.map { projection.meters($0) }.reduce((x: 0.0, y: 0.0)) {
                (x: $0.x + $1.x / Double(pitch.outline.count), y: $0.y + $1.y / Double(pitch.outline.count))
            }
            // The smallest ground holding the pitch: a sports centre inside a bigger park, say.
            named.groundName = grounds
                .map { (name: $0.name, polygon: $0.outline.map { PitchGeometry.Point(x: projection.meters($0).x, y: projection.meters($0).y) }) }
                .filter { PitchGeometry.contains($0.polygon, PitchGeometry.Point(x: center.x, y: center.y)) }
                .min { PitchGeometry.area($0.polygon) < PitchGeometry.area($1.polygon) }?.name
            return named
        }
    }

    private static func cleaned(_ text: String?) -> String? {
        guard let trimmed = text?.trimmingCharacters(in: .whitespacesAndNewlines), !trimmed.isEmpty else { return nil }
        return trimmed
    }

    /// Multipolygon outer rings may be split over several ways; chains them end to end, or falls
    /// back to the longest single way.
    static func joinRing(_ parts: [[GeoCoordinate]]) -> [GeoCoordinate]? {
        guard var ring = parts.first else { return nil }
        var rest = Array(parts.dropFirst())
        while !rest.isEmpty, ring.first != ring.last {
            guard let end = ring.last,
                  let index = rest.firstIndex(where: { $0.first == end || $0.last == end }) else { break }
            let part = rest.remove(at: index)
            ring += (part.first == end ? part : part.reversed()).dropFirst()
        }
        if ring.first == ring.last { return ring }
        return parts.max { $0.count < $1.count }
    }
}

/// Flat geometry in meters, for pitch outlines.
enum PitchGeometry {
    struct Point: Equatable {
        var x: Double
        var y: Double
    }

    static func convexHull(_ points: [Point]) -> [Point] {
        let sorted = points.sorted { $0.x != $1.x ? $0.x < $1.x : $0.y < $1.y }
        guard sorted.count > 2 else { return sorted }
        func cross(_ o: Point, _ a: Point, _ b: Point) -> Double {
            (a.x - o.x) * (b.y - o.y) - (a.y - o.y) * (b.x - o.x)
        }
        var lower: [Point] = []
        for p in sorted {
            while lower.count >= 2, cross(lower[lower.count - 2], lower[lower.count - 1], p) <= 0 { lower.removeLast() }
            lower.append(p)
        }
        var upper: [Point] = []
        for p in sorted.reversed() {
            while upper.count >= 2, cross(upper[upper.count - 2], upper[upper.count - 1], p) <= 0 { upper.removeLast() }
            upper.append(p)
        }
        return Array(lower.dropLast() + upper.dropLast())
    }

    /// The smallest rectangle around the points (rotating calipers over the hull edges), corners in order.
    static func minimumAreaRectangle(_ points: [Point]) -> [Point]? {
        let hull = convexHull(points)
        guard hull.count >= 3 else { return nil }
        var best: (area: Double, corners: [Point])?
        for i in hull.indices {
            let a = hull[i], b = hull[(i + 1) % hull.count]
            let angle = atan2(b.y - a.y, b.x - a.x)
            let (c, s) = (cos(angle), sin(angle))
            let rotated = hull.map { Point(x: $0.x * c + $0.y * s, y: -$0.x * s + $0.y * c) }
            guard let minX = rotated.map(\.x).min(), let maxX = rotated.map(\.x).max(),
                  let minY = rotated.map(\.y).min(), let maxY = rotated.map(\.y).max() else { continue }
            let area = (maxX - minX) * (maxY - minY)
            if best == nil || area < best!.area {
                let corners = [(minX, minY), (maxX, minY), (maxX, maxY), (minX, maxY)].map { u, v in
                    Point(x: u * c - v * s, y: u * s + v * c)
                }
                best = (area, corners)
            }
        }
        return best?.corners
    }

    static func area(_ polygon: [Point]) -> Double {
        guard polygon.count >= 3 else { return 0 }
        var sum = 0.0
        for i in polygon.indices {
            let a = polygon[i], b = polygon[(i + 1) % polygon.count]
            sum += a.x * b.y - b.x * a.y
        }
        return abs(sum) / 2
    }

    static func contains(_ polygon: [Point], _ p: Point) -> Bool {
        var inside = false
        var j = polygon.count - 1
        for i in polygon.indices {
            let a = polygon[i], b = polygon[j]
            if (a.y > p.y) != (b.y > p.y), p.x < (b.x - a.x) * (p.y - a.y) / (b.y - a.y) + a.x {
                inside.toggle()
            }
            j = i
        }
        return inside
    }

    static func distanceToEdges(_ polygon: [Point], _ p: Point) -> Double {
        var best = Double.infinity
        for i in polygon.indices {
            let a = polygon[i], b = polygon[(i + 1) % polygon.count]
            let dx = b.x - a.x, dy = b.y - a.y
            let lengthSquared = dx * dx + dy * dy
            let t = lengthSquared > 0 ? max(0, min(1, ((p.x - a.x) * dx + (p.y - a.y) * dy) / lengthSquared)) : 0
            let ex = a.x + t * dx - p.x, ey = a.y + t * dy - p.y
            best = min(best, (ex * ex + ey * ey).squareRoot())
        }
        return best
    }
}

/// An OpenStreetMap pitch picked for a track, with the share of the track that lies on it.
public struct PitchMatch: Sendable, Equatable {
    public let pitch: OSMPitch
    public let share: Double
    /// The outline's smallest enclosing rectangle, as the four pitch corners.
    public let corners: [GeoCoordinate]
}

/// Finds the pitch a session was played on, most automatic first: a pitch the player already has,
/// then OpenStreetMap, then the rectangle around the track.
public enum PitchFinder {
    /// The area sent to OpenStreetMap: this far around the centre of the track.
    public static let searchRadiusMeters = 300.0
    /// Players run along the touchline and a GPS fix drifts a few meters; count those as on the pitch.
    public static let edgeToleranceMeters = 4.0
    public static let minimumShare = 0.5
    /// A mapped area outside these sizes is not a football pitch (or not a usable outline).
    public static let lengthRange = 20.0...130.0
    public static let widthRange = 12.0...100.0
    /// Up to this many track points are tested against each outline.
    static let sampleLimit = 600

    public static func center(of samples: [LocationSample]) -> GeoCoordinate? {
        guard !samples.isEmpty else { return nil }
        let n = Double(samples.count)
        return GeoCoordinate(latitude: samples.map(\.coordinate.latitude).reduce(0, +) / n,
                             longitude: samples.map(\.coordinate.longitude).reduce(0, +) / n)
    }

    public static func searchBox(for samples: [LocationSample]) -> GeoBox? {
        center(of: samples).map { GeoBox.around($0, radiusMeters: searchRadiusMeters) }
    }

    /// The OpenStreetMap pitch the track was played on: the one holding most of the track, and of
    /// nearly equal candidates (a five-a-side pitch inside a full pitch) the smaller one.
    public static func bestMatch(_ pitches: [OSMPitch], track: [LocationSample]) -> PitchMatch? {
        guard let origin = center(of: track) else { return nil }
        let projection = LocalProjection(origin: origin)
        let points = sampled(track).map { point(projection.meters($0.coordinate)) }
        struct Candidate {
            let pitch: OSMPitch
            let share: Double
            let area: Double
            let rectangle: [PitchGeometry.Point]
        }
        let candidates: [Candidate] = pitches.compactMap { pitch in
            let polygon = pitch.outline.map { point(projection.meters($0)) }
            guard let rectangle = PitchGeometry.minimumAreaRectangle(polygon), isPlausible(rectangle) else { return nil }
            let onPitch = points.filter {
                PitchGeometry.contains(polygon, $0) || PitchGeometry.distanceToEdges(polygon, $0) <= edgeToleranceMeters
            }.count
            return Candidate(pitch: pitch, share: Double(onPitch) / Double(max(points.count, 1)),
                             area: PitchGeometry.area(polygon), rectangle: rectangle)
        }
        guard let top = candidates.map(\.share).max(), top >= minimumShare else { return nil }
        let close = candidates.filter { $0.share >= max(minimumShare, top * 0.85) }
        guard let chosen = close.min(by: { $0.area < $1.area }) else { return nil }
        return PitchMatch(pitch: chosen.pitch, share: chosen.share,
                          corners: chosen.rectangle.map { projection.coordinate(x: $0.x, y: $0.y) })
    }

    /// The mapped pitch under an outline the player placed by hand (no track): points spread over
    /// the outline stand in for the track.
    public static func bestMatch(_ pitches: [OSMPitch], covering corners: [GeoCoordinate]) -> PitchMatch? {
        guard corners.count == 4 else { return nil }
        let projection = LocalProjection(origin: corners[0])
        let p = corners.map { projection.meters($0) }
        var samples: [LocationSample] = []
        for i in 1..<10 {
            for j in 1..<10 {
                let u = Double(i) / 10, v = Double(j) / 10
                let x = (1 - u) * (1 - v) * p[0].x + u * (1 - v) * p[1].x + u * v * p[2].x + (1 - u) * v * p[3].x
                let y = (1 - u) * (1 - v) * p[0].y + u * (1 - v) * p[1].y + u * v * p[2].y + (1 - u) * v * p[3].y
                samples.append(LocationSample(time: Double(samples.count), coordinate: projection.coordinate(x: x, y: y)))
            }
        }
        return bestMatch(pitches, track: samples)
    }

    public static func calibration(for match: PitchMatch, fallbackName: String) -> PitchCalibration {
        let name = match.pitch.name?.trimmingCharacters(in: .whitespaces)
        return PitchCalibration(name: (name?.isEmpty ?? true) ? fallbackName : name!, corners: match.corners,
                                source: .openStreetMap, osmID: match.pitch.id)
    }

    /// A pitch the player already has (any source) that holds most of the track: no lookup needed.
    /// Like `bestMatch`, the smallest of the pitches holding about as much wins, so a small pitch
    /// inside a big one keeps the sessions played on it.
    public static func savedPitch(matching track: [LocationSample], among pitches: [PitchCalibration],
                                  minimumShare: Double = 0.6) -> PitchCalibration? {
        guard let scored = scored(track, on: pitches), let top = scored.map(\.share).max(), top >= minimumShare else { return nil }
        return scored.filter { $0.share >= max(minimumShare, top * 0.85) }.min { $0.area < $1.area }?.pitch
    }

    /// The share of the track on each saved pitch, by id (Z21); empty without a track.
    public static func shares(of track: [LocationSample], on pitches: [PitchCalibration]) -> [UUID: Double] {
        Dictionary((scored(track, on: pitches) ?? []).map { ($0.pitch.id, $0.share) }, uniquingKeysWith: { max($0, $1) })
    }

    /// The share of the (sampled) track on each pitch, edges within `edgeToleranceMeters`, and the pitch's area;
    /// `nil` without a track.
    private static func scored(_ track: [LocationSample], on pitches: [PitchCalibration])
        -> [(pitch: PitchCalibration, share: Double, area: Double)]? {
        guard let origin = center(of: track) else { return nil }
        let projection = LocalProjection(origin: origin)
        let points = sampled(track).map { point(projection.meters($0.coordinate)) }
        guard !points.isEmpty else { return nil }
        return pitches.map { pitch -> (pitch: PitchCalibration, share: Double, area: Double) in
            let polygon = pitch.corners.map { point(projection.meters($0)) }
            let onPitch = points.filter {
                PitchGeometry.contains(polygon, $0) || PitchGeometry.distanceToEdges(polygon, $0) <= edgeToleranceMeters
            }.count
            return (pitch, Double(onPitch) / Double(points.count), PitchGeometry.area(polygon))
        }
    }

    /// Z8 (#148): the estimate leaves out this share of the fixes, the farthest out, so a few stray fixes or a walk to the
    /// bench do not stretch it. Design choice (audit PR #146; Martin, 4 Dec 2026: "~1 %"); real tracks not measured.
    public static let estimateTrimShare = 0.01

    /// The rectangle around the track, aligned with its main direction (principal axis), without the outermost
    /// `estimateTrimShare` of the fixes (`trimmedForEstimate`); it holds every fix that is left.
    public static func estimatedCorners(from samples: [LocationSample]) -> [GeoCoordinate]? {
        guard let first = samples.first, samples.count >= 3 else { return nil }
        let projection = LocalProjection(origin: first.coordinate)
        let points = trimmedForEstimate(samples.map { projection.meters($0.coordinate) })
        let frame = PrincipalFrame(points)
        let rotated = points.map { frame.rotate($0) }
        let us = rotated.map { $0.u }
        let vs = rotated.map { $0.v }
        guard let minU = us.min(), let maxU = us.max(), let minV = vs.min(), let maxV = vs.max(),
              maxU - minU > 1, maxV - minV > 1 else { return nil }
        return [(minU, minV), (maxU, minV), (maxU, maxV), (minU, maxV)].map { u, v in
            let p = frame.point(u: u, v: v)
            return projection.coordinate(x: p.x, y: p.y)
        }
    }

    /// Without the `estimateTrimShare` (floor) of the points farthest out. A point's distance is the larger of |u|/σu and
    /// |v|/σv in the principal frame of all points, so the trim follows the rectangle's sides, not a circle; on equal
    /// distances the later point goes. Under 100 points, or without spread on an axis, every point stays.
    static func trimmedForEstimate(_ points: [(x: Double, y: Double)]) -> [(x: Double, y: Double)] {
        let drop = Int(Double(points.count) * estimateTrimShare)
        guard drop > 0 else { return points }
        let frame = PrincipalFrame(points)
        let rotated = points.map { frame.rotate($0) }
        let n = Double(points.count)
        let su = (rotated.reduce(0) { $0 + $1.u * $1.u } / n).squareRoot()
        let sv = (rotated.reduce(0) { $0 + $1.v * $1.v } / n).squareRoot()
        guard su > 0, sv > 0 else { return points }
        let score = rotated.map { max(abs($0.u) / su, abs($0.v) / sv) }
        let outermost = Set(points.indices.sorted { score[$0] != score[$1] ? score[$0] > score[$1] : $0 > $1 }.prefix(drop))
        return points.indices.filter { !outermost.contains($0) }.map { points[$0] }
    }

    /// The mean and main direction of a point cloud: `rotate` gives a point's (along, across) coordinates, `point` the way back.
    struct PrincipalFrame {
        let mx: Double
        let my: Double
        let c: Double
        let s: Double

        init(_ points: [(x: Double, y: Double)]) {
            let n = Double(points.count)
            let mx = points.reduce(0) { $0 + $1.x } / n
            let my = points.reduce(0) { $0 + $1.y } / n
            var sxx = 0.0, syy = 0.0, sxy = 0.0
            for p in points {
                sxx += (p.x - mx) * (p.x - mx)
                syy += (p.y - my) * (p.y - my)
                sxy += (p.x - mx) * (p.y - my)
            }
            let angle = 0.5 * atan2(2 * sxy, sxx - syy)
            self.mx = mx
            self.my = my
            c = cos(angle)
            s = sin(angle)
        }

        func rotate(_ p: (x: Double, y: Double)) -> (u: Double, v: Double) {
            ((p.x - mx) * c + (p.y - my) * s, -(p.x - mx) * s + (p.y - my) * c)
        }

        func point(u: Double, v: Double) -> (x: Double, y: Double) {
            (mx + u * c - v * s, my + u * s + v * c)
        }
    }

    public static func estimatedPitch(from samples: [LocationSample], name: String) -> PitchCalibration? {
        estimatedCorners(from: samples).map { PitchCalibration(name: name, corners: $0, source: .estimated) }
    }

    /// A rectangle of the given size, its length along `bearingDegrees` (0 = north, 90 = east).
    public static func rectangle(center: GeoCoordinate, length: Double, width: Double, bearingDegrees: Double) -> [GeoCoordinate] {
        let projection = LocalProjection(origin: center)
        let a = bearingDegrees * .pi / 180
        let along = (x: sin(a), y: cos(a))
        let across = (x: cos(a), y: -sin(a))
        return [(-0.5, -0.5), (0.5, -0.5), (0.5, 0.5), (-0.5, 0.5)].map { l, w in
            projection.coordinate(x: l * length * along.x + w * width * across.x,
                                  y: l * length * along.y + w * width * across.y)
        }
    }

    /// The smallest rectangle around four corners moved by hand ("square up" in the editor).
    public static func squaredCorners(_ corners: [GeoCoordinate]) -> [GeoCoordinate]? {
        guard corners.count == 4 else { return nil }
        let projection = LocalProjection(origin: corners[0])
        let points = corners.map { point(projection.meters($0)) }
        guard let rectangle = PitchGeometry.minimumAreaRectangle(points) else { return nil }
        // Keep corner A where the player had it: rotate the rectangle's order to start nearest to it.
        let start = rectangle.indices.min { hypot(rectangle[$0].x - points[0].x, rectangle[$0].y - points[0].y)
            < hypot(rectangle[$1].x - points[0].x, rectangle[$1].y - points[0].y) } ?? 0
        return (0..<4).map { rectangle[(start + $0) % 4] }.map { projection.coordinate(x: $0.x, y: $0.y) }
    }

    private static func point(_ meters: (x: Double, y: Double)) -> PitchGeometry.Point {
        PitchGeometry.Point(x: meters.x, y: meters.y)
    }

    private static func sampled(_ track: [LocationSample]) -> [LocationSample] {
        guard track.count > sampleLimit else { return track }
        let step = Double(track.count) / Double(sampleLimit)
        return (0..<sampleLimit).map { track[Int(Double($0) * step)] }
    }

    private static func isPlausible(_ rectangle: [PitchGeometry.Point]) -> Bool {
        let a = hypot(rectangle[1].x - rectangle[0].x, rectangle[1].y - rectangle[0].y)
        let b = hypot(rectangle[2].x - rectangle[1].x, rectangle[2].y - rectangle[1].y)
        return lengthRange.contains(max(a, b)) && widthRange.contains(min(a, b))
    }
}

/// OpenStreetMap answers kept on the phone, so a ground is looked up once, not after every session.
public struct PitchLookupCache: Codable, Sendable, Equatable {
    public struct Entry: Codable, Sendable, Equatable {
        public var box: GeoBox
        public var fetched: Date
        public var pitches: [OSMPitch]
    }

    public static let maxAge: TimeInterval = 180 * 24 * 3600
    public static let maxEntries = 60
    /// After a refused or failed request, wait this long (the public server asks for at least 30 s).
    public static let retryAfter: TimeInterval = 60
    /// The next session on a ground searches around a centre a few metres off the last one, so its box is
    /// never quite inside the cached box. An answer still counts for a box shifted by up to this much: what
    /// it may lack lies at least 200 m from the new track's centre, too far to hold most of the track.
    /// Design choice.
    public static let reuseShiftMeters = 100.0

    public private(set) var entries: [Entry] = []
    public private(set) var lastFailure: Date?

    public init() {}

    /// The pitches of an earlier answer whose box covers `box` (less `reuseShiftMeters` on each side),
    /// if it is recent enough.
    public func pitches(covering box: GeoBox, now: Date) -> [OSMPitch]? {
        let core = box.inset(meters: Self.reuseShiftMeters)
        return entries.last { $0.box.contains(core) && now.timeIntervalSince($0.fetched) < Self.maxAge }?.pitches
    }

    public mutating func store(_ pitches: [OSMPitch], for box: GeoBox, now: Date) {
        entries.removeAll { box.contains($0.box) || now.timeIntervalSince($0.fetched) >= Self.maxAge }
        entries.append(Entry(box: box, fetched: now, pitches: pitches))
        entries = Array(entries.suffix(Self.maxEntries))
        lastFailure = nil
    }

    public mutating func recordFailure(now: Date) {
        lastFailure = now
    }

    public func mayQuery(now: Date) -> Bool {
        lastFailure.map { now.timeIntervalSince($0) >= Self.retryAfter } ?? true
    }
}

/// A session whose automatic pitch lookup the server could not answer (no signal in the changing room, an
/// error) waits on the phone and is asked again by the weather queue's rules: without a connection at the
/// next chance, uncounted; after a failure in an hour, then two, four …; given up after five failures or
/// 30 days. A retry sends the same search box as the first try. The pitch queue never passes `keepsGivenUp`, so a
/// given-up lookup leaves it.
public typealias PendingPitchLookup = PendingWeather
public typealias PendingPitchQueue = PendingWeatherQueue
