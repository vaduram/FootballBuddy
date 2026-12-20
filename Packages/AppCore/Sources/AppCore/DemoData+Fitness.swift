import Foundation

extension DemoData {
    /// Three submax runs over six weeks, each a little fitter, and one 30-15 IFT.
    static let fitnessPlan: [(daysAgo: Int, stageBpm: [Double], temperature: Double, seed: UInt64)] = [
        (45, [147, 157, 169], 12, 31), (24, [144, 154, 165], 15, 32), (4, [139, 148, 158], 10, 33),
    ]

    /// `iftPeak` gives the demo 30-15 test a heart rate climbing to that value; without it the test has none.
    public static func fitnessTests(now: Date, calendar: Calendar = Trends.weekCalendar(), iftPeak: Double? = nil) -> [SessionRecord] {
        let today = calendar.startOfDay(for: now)
        func start(_ daysAgo: Int, hour: Int) -> Date? {
            calendar.date(byAdding: .day, value: -daysAgo, to: today)
                .flatMap { calendar.date(byAdding: .hour, value: hour, to: $0) }
        }
        var records = fitnessPlan.compactMap { entry in
            start(entry.daysAgo, hour: 18).map {
                withLookedUpWeather(submaxTest(startDate: $0, stageBpm: entry.stageBpm, temperatureC: entry.temperature, seed: entry.seed),
                                    daysAgo: entry.daysAgo)
            }
        }
        if let date = start(31, hour: 18) {
            var ift = SessionRecord(id: DemoRandom.uuid(seed: 34), kind: .training, startDate: date,
                                    details: SessionDetails(name: L10n.fitness.iftName, temperatureC: 13))
            let seconds = IFT3015.stageStart(20) + IFT3015.runSeconds / 2
            ift.intervals = [ActiveInterval(period: 0, start: 0, end: seconds)]
            ift.fitnessTest = FitnessTestRecord(kind: .ift3015, start: 0, completedStages: 19)
            if let iftPeak {
                for second in stride(from: 0, through: Int(seconds), by: 5) {
                    let bpm = min(iftPeak, 100 + (iftPeak - 95) * Double(second) / seconds)
                    ift.heartRates.append(HeartRateSample(time: Double(second), bpm: bpm.rounded()))
                }
            }
            records.append(ift)
        }
        return records
    }

    /// Laps of a 400 m loop next to the demo pitch at each stage's speed, heart rate settling
    /// towards `stageBpm` within each stage.
    public static func submaxTest(startDate: Date, stageBpm: [Double], temperatureC: Double?, seed: UInt64) -> SessionRecord {
        var random = DemoRandom(seed: seed)
        let plan = SubmaxProtocol.standard
        let lead = 5.0
        let radius = 400 / (2 * Double.pi)
        let metersPerDegree = Geo.earthRadiusMeters * .pi / 180
        let center = GeoCoordinate(latitude: pitchOrigin.latitude - 0.0012, longitude: pitchOrigin.longitude)
        var record = SessionRecord(id: DemoRandom.uuid(seed: seed), kind: .training, startDate: startDate,
                                   details: SessionDetails(name: L10n.fitness.submaxName, temperatureC: temperatureC))
        var along = 0.0
        var heartRate = 95.0
        let end = lead + plan.totalSeconds
        for second in 0...Int(end) {
            let t = Double(second)
            var speed = 0.0
            var target = 100.0
            switch plan.phase(at: t - lead) {
            case .stage(let index, _, _) where t >= lead:
                speed = plan.speedsKmh[index] / 3.6 * (0.99 + random.next() * 0.02)
                target = stageBpm[index]
            case .rest:
                target = stageBpm[0] - 25
            case .recovery, .done:
                target = (stageBpm.last ?? 160) - 45
            default:
                break
            }
            heartRate += (target - heartRate) / (target > heartRate ? 25 : 30)
            let angle = along / radius
            let coordinate = GeoCoordinate(
                latitude: center.latitude + radius * sin(angle) / metersPerDegree,
                longitude: center.longitude + radius * cos(angle) / (metersPerDegree * cos(center.latitude * .pi / 180))
            )
            record.locations.append(LocationSample(time: t, coordinate: coordinate, horizontalAccuracy: 4 + random.next() * 3))
            along += speed
            if second % 5 == 0 {
                record.heartRates.append(HeartRateSample(time: t, bpm: (heartRate + random.next() * 2 - 1).rounded()))
            }
        }
        record.intervals = [ActiveInterval(period: 0, start: 0, end: end)]
        record.fitnessTest = FitnessTestRecord(kind: .submax, start: lead, completedStages: plan.speedsKmh.count)
        return record
    }
}
