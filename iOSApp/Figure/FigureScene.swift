import AppCore
import simd

/// What one picture of the body shows.
struct FigureScene: Equatable {
    var exercise: String
    var time: Double = 0
    /// A faint second body at another moment: where the movement ends.
    var ghostTime: Double?
    var mirrored = false
    var main: Set<String> = []
    var second: Set<String> = []
    /// Added to the angle from which the working muscles show.
    var turn: Float = 0
    /// Centre x y z, half height, half width; the exercise's own when missing.
    var box: [Float]?
}

/// Looks at the box from a little above, far enough to see all of it.
struct FigureCamera {
    let matrix: simd_float4x4
    let eye: SIMD3<Float>
    let key: SIMD3<Float>

    init(box: [Float], azimuth: Float, aspect: Float, tilt: Float = 0.12) {
        let half = tan(Float.pi * 17 / 360), centre = SIMD3(box[0], box[1], box[2])
        let distance = max(box[3] / half, box[4] / half / max(aspect, 0.01)) * 1.06
        eye = centre + SIMD3(sin(azimuth) * cos(tilt), sin(tilt), cos(azimuth) * cos(tilt)) * distance
        key = SIMD3(sin(azimuth + 0.75), 1.25, cos(azimuth + 0.75))
        let z = normalize(eye - centre), x = normalize(cross(SIMD3<Float>(0, 1, 0), z)), y = cross(z, x)
        let view = simd_float4x4(SIMD4(x.x, y.x, z.x, 0), SIMD4(x.y, y.y, z.y, 0), SIMD4(x.z, y.z, z.z, 0),
                                 SIMD4(-dot(x, eye), -dot(y, eye), -dot(z, eye), 1))
        let near: Float = 1, far: Float = 400, depth = far / (near - far)
        let lens = simd_float4x4(SIMD4(1 / half / max(aspect, 0.01), 0, 0, 0), SIMD4(0, 1 / half, 0, 0),
                                 SIMD4(0, 0, depth, -1), SIMD4(0, 0, depth * near, 0))
        matrix = lens * view
    }

    /// Where a point of the body's space is on the picture, 0–1 from the top left.
    func place(_ p: SIMD3<Float>) -> SIMD2<Float> {
        let q = matrix * SIMD4(p.x, p.y, p.z, 1)
        return SIMD2(q.x / q.w * 0.5 + 0.5, 0.5 - q.y / q.w * 0.5)
    }
}
