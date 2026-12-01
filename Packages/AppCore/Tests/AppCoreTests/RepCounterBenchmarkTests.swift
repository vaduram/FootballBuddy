@testable import AppCore
import Foundation
import Testing

/// The synthetic benchmark behind `RepCountingCatalog.validated` (GYM.md §4.7): every movement class the watch
/// counts must count ±1 rep in at least 90 % of the synthetic sets, the bar RecoFit and Soro reached in the lab
/// (GYM.md §4.1). The sets are my own model of real lifts, so passing is a floor: recordings from a real watch decide.
struct RepCounterBenchmarkTests {
    static let setsPerScenario = 25
    static let bar = 0.9

    struct Cell {
        var sets = 0
        var exact = 0
        var withinOne = 0
        var absoluteError = 0
        var over = 0
        var under = 0

        mutating func add(counted: Int, truth: Int) {
            sets += 1
            let error = counted - truth
            if error == 0 { exact += 1 }
            if abs(error) <= 1 { withinOne += 1 }
            absoluteError += abs(error)
            if error > 0 { over += 1 }
            if error < 0 { under += 1 }
        }

        mutating func merge(_ other: Cell) {
            sets += other.sets
            exact += other.exact
            withinOne += other.withinOne
            absoluteError += other.absoluteError
            over += other.over
            under += other.under
        }

        var withinOneShare: Double { sets == 0 ? 0 : Double(withinOne) / Double(sets) }

        var row: String {
            let pct = { (n: Int) in "\(Int((100 * Double(n) / Double(max(1, sets))).rounded())) %" }
            let mae = Double(absoluteError) / Double(max(1, sets))
            return "\(sets) | \(pct(exact)) | \(pct(withinOne)) | \(Format.number(mae, digits: 2)) | \(over)/\(under)"
        }
    }

    static func run(_ movement: RepMovement) -> (total: Cell, scenarios: [(RepScenario, Cell)]) {
        var total = Cell()
        var cells: [(RepScenario, Cell)] = []
        let profile = RepProfile.profile(movement.profile)
        for (n, scenario) in movement.scenarios.enumerated() {
            var cell = Cell()
            for seed in 0..<setsPerScenario {
                var random = RepRandom(seed: UInt64(1000 * (n + 1) + seed) &+ UInt64(movement.profile.rawValue.count) * 7919)
                let (synth, options) = movement.set(scenario, random: &random)
                let samples = synth.samples(options, random: &random)
                cell.add(counted: RepCounter.count(samples, profile: profile), truth: synth.truth)
            }
            total.merge(cell)
            cells.append((scenario, cell))
        }
        return (total, cells)
    }

    @Test(arguments: RepMovement.all.map(\.profile))
    func everyCountedClassMeetsTheBarOnSyntheticSets(_ id: RepProfileID) throws {
        let movement = try #require(RepMovement.all.first { $0.profile == id })
        let (total, scenarios) = Self.run(movement)
        var table = "\(id.rawValue): sets | exact | ±1 | mean abs error | over/under\n"
        for (scenario, cell) in scenarios { table += "  \(scenario.rawValue): \(cell.row)\n" }
        table += "  all: \(total.row)"
        print(table)
        if RepCountingCatalog.validated.contains(id) {
            #expect(total.withinOneShare >= Self.bar, "\(table)")
        }
    }

    /// Every class the catalogue enables has a synthetic movement behind it.
    @Test func everyValidatedClassIsBenchmarked() {
        let benchmarked = Set(RepMovement.all.map(\.profile))
        #expect(RepCountingCatalog.validated.isSubset(of: benchmarked))
    }
}
