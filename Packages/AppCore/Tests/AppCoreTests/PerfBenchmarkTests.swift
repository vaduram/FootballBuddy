import Foundation
import Testing

/// Timings on a realistic amount of data (PerfData, PhoneMirror). Opt-in: `FB_PERF=1 swift test --filter PerfBenchmark`
/// analyses two seasons of recordings and prints the table (`FB_PERF_OUT=<file>` also appends it there); the regular
/// suite keeps its own small guards (PerfGuardTests).
@Suite(.serialized, .enabled(if: ProcessInfo.processInfo.environment["FB_PERF"] != nil))
struct PerfBenchmarkTests {
    @Test func table() throws {
        try PerfTable.run()
    }
}
