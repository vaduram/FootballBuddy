import AppCore
import SwiftUI

/// The numbers of one moment, for the fields of a live screen (`LiveScreenLayout`), the same for a match, a training and a run.
struct LiveReading {
    let kind: LiveScreenKind
    let metrics: LiveMetrics
    /// The heart-rate zone of `metrics.heartRate`, from 0.
    let zone: Int?
    let lowered: Bool
}

/// One number with its word or two underneath.
struct LiveNumber: View {
    let value: String
    var unit: String?
    let caption: String
    let size: CGFloat
    var color: Color = Theme.text
    /// Colours the caption like the heart-rate zone.
    var zone: Int?
    let name: String
    let spoken: String

    var body: some View {
        VStack(alignment: .leading, spacing: -2) {
            HStack(alignment: .firstTextBaseline, spacing: 2) {
                Text(verbatim: value)
                    .font(.system(size: size, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(color)
                if let unit {
                    Text(verbatim: unit).font(.system(size: 11)).foregroundStyle(Theme.secondary)
                }
            }
            .lineLimit(1)
            .minimumScaleFactor(0.5)
            Text(verbatim: caption)
                .font(.system(size: 11, weight: zone == nil ? .regular : .bold))
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .padding(.horizontal, zone == nil ? 0 : 5)
                .foregroundStyle(zone == nil ? Theme.secondary : Theme.onAccent)
                .background(zone.map { Theme.heartZones[$0] } ?? .clear, in: Capsule())
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: name))
        .accessibilityValue(Text(verbatim: spoken))
    }
}

extension LiveNumber {
    init(_ field: LiveField, _ reading: LiveReading, size: CGFloat, color: Color = Theme.text) {
        let strings = LiveScreenStrings.current
        let text = LiveFieldText(field, kind: reading.kind, metrics: reading.metrics, lowered: reading.lowered)
        let zone = field == .heartRate ? reading.zone : nil
        self.init(value: text.value, unit: text.unit,
                  caption: zone.map { "\(strings.zone) \($0 + 1)" } ?? strings.caption(field, in: reading.kind),
                  size: size, color: field == .heartRate ? Theme.heart : color, zone: zone,
                  name: strings.name(field, in: reading.kind), spoken: Self.spoken(field, reading, shown: text.value))
    }

    /// Units written out for VoiceOver.
    private static func spoken(_ field: LiveField, _ reading: LiveReading, shown: String) -> String {
        let m = reading.metrics
        let strings = LiveScreenStrings.current
        guard shown != LiveFieldText.none else { return shown }
        switch field {
        case .periodClock: return Spoken.duration(m.periodSeconds)
        case .totalTime: return Spoken.duration(m.totalSeconds)
        case .distance: return Spoken.km(m.meters)
        case .heartRate:
            let bpm = m.heartRate.map { Spoken.bpm($0) } ?? shown
            return reading.zone.map { "\(bpm), \(strings.zone) \($0 + 1)" } ?? bpm
        case .speed: return Spoken.kmh(m.speed ?? 0)
        case .topSpeed: return Spoken.kmh(m.topSpeed ?? 0)
        case .average:
            guard let pace = RunProgress.averagePaceSeconds(meters: m.meters, seconds: m.totalSeconds) else { return shown }
            return reading.kind == .run ? "\(Spoken.duration(pace)) \(strings.perKilometer)" : Spoken.kmh(1000 / pace)
        case .pace:
            guard let pace = m.speed.flatMap({ RunFormat.paceSeconds(kmh: $0 * 3.6) }) else { return shown }
            return "\(Spoken.duration(pace)) \(strings.perKilometer)"
        case .calories: return Spoken.measurement(Double(m.calories ?? 0), UnitEnergy.kilocalories, digits: 0)
        case .sprints, .accelerations, .kicks: return shown
        }
    }
}

/// The smaller numbers, two a row.
struct LiveGrid: View {
    let fields: [LiveField]
    let reading: LiveReading
    var size: CGFloat = 20

    var body: some View {
        Grid(alignment: .leading, horizontalSpacing: 8, verticalSpacing: 2) {
            ForEach(Array(stride(from: 0, to: fields.count, by: 2)), id: \.self) { start in
                GridRow {
                    LiveNumber(fields[start], reading, size: size)
                    if start + 1 < fields.count {
                        LiveNumber(fields[start + 1], reading, size: size)
                    } else {
                        Color.clear.gridCellUnsizedAxes([.horizontal, .vertical])
                    }
                }
            }
        }
    }
}
