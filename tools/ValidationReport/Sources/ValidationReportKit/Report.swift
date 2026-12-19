import AppCore
import Foundation

public struct ReportOptions {
    public var maxHeartRate: Double?
    public var timeZone: TimeZone
    public var compare: SessionRecord?

    public init(maxHeartRate: Double? = nil, timeZone: TimeZone = .current, compare: SessionRecord? = nil) {
        self.maxHeartRate = maxHeartRate
        self.timeZone = timeZone
        self.compare = compare
    }
}

/// The short text report (Czech, plain). It lists numbers only; each calculation and its formula is documented on the
/// function of `Measure` that makes it. It names no threshold the notes do not give.
public enum ReportBuilder {
    public static func make(index: Int, record: SessionRecord, blocks: [Block], options: ReportOptions) -> String {
        let track = Track(record)
        var out: [String] = []
        let formatter = ISO8601DateFormatter()
        formatter.timeZone = options.timeZone
        out.append("Ověřovací den: report")
        out.append("Relace \(index): \(formatter.string(from: record.startDate)), \(record.kind.rawValue), \(record.details.name.isEmpty ? "bez názvu" : record.details.name)")
        out.append("ID \(record.id.uuidString.lowercased()), hodinky: \(record.watchModel ?? "model není uložen")")
        out.append("Aktivní intervaly: \(record.intervals.count), součet \(f(record.intervals.reduce(0) { $0 + $1.duration } / 60, 1)) min")
        out.append("")

        let whole = track.span
        out.append("== Celá nahrávka ==")
        out += quality(track, whole)
        out += bands(track, whole)
        out += heartRate(track, whole, options)
        out += best(track, whole)
        out += agreement(track, whole, options)

        for block in blocks {
            let range = block.start...block.end
            out.append("")
            out.append("== \(block.label) (\(block.kind.rawValue)), \(f(block.start, 0))–\(f(block.end, 0)) s, \(f(block.duration, 0)) s ==")
            switch block.kind {
            case .stand: out += standing(track, range)
            case .corner: out += corner(track, range)
            case .lap: out += lap(track, range, block)
            case .fly: out += flying(track, range, block)
            case .free: out += bands(track, range) + best(track, range)
            case .other: break
            }
            out += quality(track, range)
            out += heartRate(track, range, options)
            out += agreement(track, range, options)
        }
        out.append("")
        out.append("Žádné číslo výše není vyhodnocení. Rozhodnutí a prahy jsou v docs/VALIDATION_DAY.md.")
        return out.joined(separator: "\n") + "\n"
    }

    static func quality(_ track: Track, _ range: ClosedRange<Double>) -> [String] {
        let q = Measure.quality(track, range)
        return [
            "Polohy: \(q.fixes) fixů, z toho \(q.withReceiverSpeed) s rychlostí přijímače",
            "  přesnost: medián \(f(q.medianAccuracy, 1)) m, podíl fixů do 10 m \(pct(q.shareAccuracyWithin10m)); mezer nad 10 s: \(q.gapsOver10s), nejdelší \(f(q.longestGap, 1)) s",
        ]
    }

    static func standing(_ track: Track, _ range: ClosedRange<Double>) -> [String] {
        let s = Measure.standing(track, range)
        return [
            "Stání: \(s.fixes) fixů, \(s.segmentCount) úseků aplikace",
            "  \"ušlo\" se podle aplikace: \(f(s.appMeters, 1)) m (\(f(s.appMetersPerMinute, 1)) m/min); bez jakéhokoli filtru \(f(s.rawMeters, 1)) m",
            "  odchylka od průměrné polohy: medián \(f(s.radiusMedian, 1)) m, 95. percentil \(f(s.radius95, 1)) m, největší \(f(s.radiusMax, 1)) m",
            "  po vynechání úseků s rychlostí přijímače pod \(f(Measure.stationarySpeed, 1)) m/s: \(f(s.metersAfterSpeedRule, 1)) m (úseků bez rychlosti přijímače: \(s.segmentsWithoutReceiverSpeed))",
            "  po vynechání úseků kratších než jejich přesnost: \(f(s.metersAfterAccuracyRule, 1)) m",
            "  příznak stationary (watchOS 11+) se neukládá, nelze ho vyzkoušet",
        ]
    }

    static func corner(_ track: Track, _ range: ClosedRange<Double>) -> [String] {
        let s = Measure.standing(track, range)
        guard let centre = s.centre else { return ["Roh: žádné fixy"] }
        return [
            "Roh: \(s.fixes) fixů, průměrná poloha \(String(format: "%.7f, %.7f", centre.latitude, centre.longitude)) (šířka, délka; vlož do mapy a porovnej s ortofotem)",
            "  odchylka od průměrné polohy: medián \(f(s.radiusMedian, 1)) m, 95. percentil \(f(s.radius95, 1)) m, největší \(f(s.radiusMax, 1)) m",
        ]
    }

    static func lap(_ track: Track, _ range: ClosedRange<Double>, _ block: Block) -> [String] {
        let l = Measure.lap(track, range, knownMeters: block.knownMeters)
        var lines = ["Kolo: podle aplikace \(f(l.appMeters, 1)) m, bez filtru \(f(l.rawMeters, 1)) m"]
        if let known = l.knownMeters {
            lines.append("  změřeno ručně \(f(known, 1)) m; rozdíl aplikace \(signed(l.appErrorPercent)) %, bez filtru \(signed(l.rawErrorPercent)) %")
        } else {
            lines.append("  délka kola není zadaná (sloupec known_m), rozdíl se nepočítá")
        }
        return lines
    }

    static func flying(_ track: Track, _ range: ClosedRange<Double>, _ block: Block) -> [String] {
        let x = Measure.flying(track, range, knownMeters: block.knownMeters, handSeconds: block.handSeconds)
        var lines = [
            "Letmý úsek: nejvyšší rychlost z poloh (2 úseky) \(kmh(x.positionalSustained)), nejrychlejší jeden úsek \(kmh(x.positionalSingle))",
            "  nejvyšší rychlost přijímače: jeden fix \(kmh(x.receiverSingle)), dva fixy po sobě \(kmh(x.receiverSustained)); jeho udaná přesnost u nejrychlejšího fixu \(f(x.receiverSpeedAccuracyAtMax, 2)) m/s",
        ]
        lines.append("  0,80 × nejvyšší rychlost (pro srovnání s pevným prahem aplikace \(f(SpeedThresholds.standardSprintKmh, 1)) km/h; MSS aplikace je jiná veličina): poloha \(kmh(x.positionalSustained * 0.8)), přijímač \(kmh(x.receiverSustained.map { $0 * 0.8 }))")
        if let hand = x.handAverage {
            lines.append("  ručně měřeno: \(f(block.knownMeters, 0)) m za \(f(block.handSeconds, 2)) s = průměr \(kmh(hand))")
            lines.append("  rozdíl nejvyšší rychlosti proti ručnímu průměru: poloha \(signed(x.positionalMinusHand.map { $0 * 3.6 })) km/h, přijímač \(signed(x.receiverMinusHand.map { $0 * 3.6 })) km/h")
        } else {
            lines.append("  ruční čas není zadaný (known_m a hand_s), srovnání se nepočítá")
        }
        return lines
    }

    static func bands(_ track: Track, _ range: ClosedRange<Double>) -> [String] {
        let rows = Measure.speedBands(track, range)
        guard !rows.isEmpty else { return ["Dvě rychlosti podle pásma: žádný úsek nemá rychlost přijímače"] }
        var lines = ["Dvě rychlosti podle pásma (pásmo podle průměru obou; rozdíl = přijímač minus poloha, km/h):"]
        for r in rows {
            lines.append("  \(r.id) od \(f(r.lowerKmh, 1)) km/h: \(r.pairs) párů, poloha \(f(r.meanPositional * 3.6, 2)), přijímač \(f(r.meanReceiver * 3.6, 2)), průměrný rozdíl \(signed(r.meanDifference * 3.6)), průměr |rozdíl| \(f(r.meanAbsoluteDifference * 3.6, 2))")
        }
        return lines
    }

    static func best(_ track: Track, _ range: ClosedRange<Double>) -> [String] {
        guard range.upperBound - range.lowerBound >= Measure.windowSeconds else {
            return ["Nejintenzivnějších 5 minut: úsek je kratší než 5 minut"]
        }
        var lines: [String] = []
        for (name, pieces) in [("z poloh", Measure.positionalPieces(track, range)), ("z rychlosti přijímače", Measure.receiverPieces(track, range))] {
            if let w = Measure.bestWindow(pieces: pieces, range) {
                lines.append("Nejintenzivnějších 5 minut \(name): \(f(w.metersPerMinute, 1)) m/min od \(f(w.start, 0)) s, sledováno \(pct(w.trackedShare)) okna")
            } else {
                lines.append("Nejintenzivnějších 5 minut \(name): nelze spočítat")
            }
        }
        return lines
    }

    static func heartRate(_ track: Track, _ range: ClosedRange<Double>, _ options: ReportOptions) -> [String] {
        let h = Measure.heartRate(track, range, maxHeartRate: options.maxHeartRate)
        var lines = [
            "Tep: \(h.samples) vzorků, pokrytí \(pct(h.coverage)) (\(f(h.coveredSeconds, 0)) z \(f(h.seconds, 0)) s); typický odstup vzorků \(f(h.medianInterval, 1)) s; mezer nad 30 s: \(h.gapsOver30s), nejdelší \(f(h.longestGap, 0)) s",
            "  průměr \(f(h.mean, 1)), nejvyšší \(f(h.maximum, 0)) tepů/min",
        ]
        if let max = h.maxHeartRate, let a85 = h.secondsAtOrAbove85, let a90 = h.secondsAtOrAbove90 {
            lines.append("  při maximu \(f(max, 0)): nad 85 % \(f(a85 / 60, 1)) min, nad 90 % \(f(a90 / 60, 1)) min")
        } else {
            lines.append("  minuty nad 85 a 90 % maxima: zadej --max-hr")
        }
        return lines
    }

    static func agreement(_ track: Track, _ range: ClosedRange<Double>, _ options: ReportOptions) -> [String] {
        guard let other = options.compare else { return [] }
        guard let a = Measure.agreement(track, range, with: other) else { return ["Srovnání tepu s druhou nahrávkou: žádné společné vzorky"] }
        return ["Srovnání tepu s druhou nahrávkou: \(a.pairs) párů, průměrný rozdíl (druhá minus tato) \(signed(a.meanDifference)) tepů/min, průměr |rozdíl| \(f(a.meanAbsoluteDifference, 1)), do 5 tepů \(pct(a.shareWithin5))"]
    }

    static func f(_ value: Double?, _ digits: Int) -> String {
        guard let value, value.isFinite else { return "–" }
        return String(format: "%.\(digits)f", value)
    }

    static func signed(_ value: Double?) -> String {
        guard let value, value.isFinite else { return "–" }
        return String(format: "%+.2f", value)
    }

    static func pct(_ share: Double?) -> String {
        guard let share, share.isFinite else { return "–" }
        return String(format: "%.0f %%", share * 100)
    }

    static func kmh(_ metersPerSecond: Double?) -> String {
        guard let metersPerSecond, metersPerSecond.isFinite else { return "–" }
        return String(format: "%.2f km/h (%.2f m/s)", metersPerSecond * 3.6, metersPerSecond)
    }
}
