import Foundation

extension BodySettings {
    /// Both levels on, for the body and trends demo screens.
    public static var demo: BodySettings {
        var settings = BodySettings()
        settings.enabled = true
        settings.composition = true
        return settings
    }
}

extension DemoData {
    public static let demoScale = HealthSource(id: "com.example.scale", name: "Smart Scale", isAppleWatch: false)

    /// Weigh-ins before and after three library sessions (days ago, minutes before the start,
    /// minutes after the end of the active time, kg before, kg after).
    static let weighIns: [(daysAgo: Int, before: Int, after: Int, pre: Double, post: Double)] = [
        (0, 40, 35, 77.9, 76.8), (5, 45, 30, 78.6, 77.0), (10, 40, 30, 78.9, 78.2),
    ]

    /// Twelve weeks of morning weigh-ins from a smart scale (body mass, body fat, lean mass) with
    /// the scatter of a home bioimpedance scale, a light morning today and weigh-ins around three sessions.
    public static func bodyReadings(now: Date, calendar: Calendar = Trends.weekCalendar()) -> [BodyReading] {
        var random = DemoRandom(seed: 61)
        let today = calendar.startOfDay(for: now)
        let days = 90
        var out: [BodyReading] = []
        for offset in (0..<days).reversed() {
            let draw = random.next(), minute = Int(random.next() * 30), noise = random.next() - 0.5, fatNoise = random.next() - 0.5
            guard offset < 8 || draw < 0.75,
                  let day = calendar.date(byAdding: .day, value: -offset, to: today),
                  let date = calendar.date(byAdding: .minute, value: 7 * 60 + minute, to: day) else { continue }
            let progress = Double(days - 1 - offset) / Double(days - 1)
            let afterMatch = matchDaysAgo.contains(offset + 1)
            var mass = 79.8 - 1.1 * progress + noise * 0.7 - (afterMatch ? 0.4 : 0)
            if offset == 0 { mass = 77.6 }
            let fat = 17.9 - 0.8 * progress + fatNoise * 1.8
            out.append(BodyReading(metric: .mass, date: date, value: rounded(mass), source: demoScale))
            out.append(BodyReading(metric: .fatPercentage, date: date, value: rounded(fat), source: demoScale))
            out.append(BodyReading(metric: .leanMass, date: date, value: rounded(mass * (1 - fat / 100)), source: demoScale))
        }
        for weighIn in weighIns {
            guard let entry = libraryPlan.first(where: { $0.daysAgo == weighIn.daysAgo }),
                  let day = calendar.date(byAdding: .day, value: -weighIn.daysAgo, to: today),
                  let start = calendar.date(byAdding: .hour, value: entry.kind == .match ? 10 : 18, to: day) else { continue }
            let activeMinutes = entry.kind == .match ? 90 : 70
            out.append(BodyReading(metric: .mass, date: start.addingTimeInterval(-Double(weighIn.before) * 60),
                                   value: weighIn.pre, source: demoScale))
            out.append(BodyReading(metric: .mass, date: start.addingTimeInterval(Double(activeMinutes + weighIn.after) * 60),
                                   value: weighIn.post, source: demoScale))
        }
        return out.sorted { $0.date < $1.date }
    }

    private static func rounded(_ value: Double) -> Double {
        (value * 10).rounded() / 10
    }
}
