import Foundation
import Testing
@testable import AppCore

/// Not a check: writes the drawings' poses for `tools/figure` when FIGURE_POSES names a file.
@Test(.enabled(if: ProcessInfo.processInfo.environment["FIGURE_POSES"] != nil))
func writeFigurePoses() throws {
    let file = try #require(ProcessInfo.processInfo.environment["FIGURE_POSES"])
    let steps = 48
    var all: [String: Any] = [:]
    for id in ExerciseAnimationID.allCases {
        let animation = id.animation
        let moments = (0..<steps).map { animation.frame(at: animation.duration * Double($0) / Double(steps)) }
        all[id.rawValue] = [
            "view": animation.view.rawValue, "duration": animation.duration,
            "frames": moments.map { moment in
                Dictionary(uniqueKeysWithValues: moment.pose.joints.map { ($0.key.rawValue, [$0.value.x, $0.value.y]) })
            },
            "equipment": moments.map { moment in
                moment.equipment.map { item -> [String: Any] in
                    ["kind": item.kind.rawValue, "c": [item.center.x, item.center.y], "s": [item.size.x, item.size.y],
                     "a": item.start.map { [$0.x, $0.y] } ?? [], "side": item.side?.rawValue ?? ""]
                }
            },
        ]
    }
    try JSONSerialization.data(withJSONObject: all).write(to: URL(fileURLWithPath: file))
}
