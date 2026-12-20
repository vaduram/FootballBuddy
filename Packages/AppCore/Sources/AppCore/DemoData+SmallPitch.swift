import Foundation

public extension DemoData {
    /// The size of the small demo pitch (a training pitch of the kind a 5-a-side or a 7-a-side game uses).
    static let smallPitchLength = 40.0
    static let smallPitchWidth = 25.0

    /// The demo pitches on a 40 x 25 m outline from the same first corner, with the same ids and names, for the demo screens
    /// that show how a small pitch is drawn.
    static var smallPitches: [PitchCalibration] {
        pitches.map { pitch in
            var small = pitch
            let projection = LocalProjection(origin: pitch.corners[0])
            small.corners = [(0.0, 0.0), (smallPitchLength, 0), (smallPitchLength, smallPitchWidth), (0, smallPitchWidth)]
                .map { projection.coordinate(x: $0.0, y: $0.1) }
            return small
        }
    }

    /// The record's track squeezed from the 105 x 68 m outline of its demo pitch onto the small one, so the session was
    /// "played" on the small pitch. A record on none of the demo pitches stays as it is.
    static func onSmallPitch(_ record: SessionRecord) -> SessionRecord {
        guard let id = record.details.pitchID, let pitch = pitches.first(where: { $0.id == id }) else { return record }
        let projection = LocalProjection(origin: pitch.corners[0])
        let full = pitch.size
        var squeezed = record
        squeezed.locations = record.locations.map { sample in
            let p = projection.meters(sample.coordinate)
            var moved = sample
            moved.coordinate = projection.coordinate(x: p.x * smallPitchLength / full.length, y: p.y * smallPitchWidth / full.width)
            return moved
        }
        return squeezed
    }
}
