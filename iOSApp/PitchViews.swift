import AppCore
import SwiftUI

struct PitchArrow: Hashable {
    var from: (u: Double, v: Double)
    var to: (u: Double, v: Double)

    static func == (a: PitchArrow, b: PitchArrow) -> Bool {
        a.from == b.from && a.to == b.to
    }

    func hash(into hasher: inout Hasher) {
        hasher.combine(from.u)
        hasher.combine(from.v)
        hasher.combine(to.u)
        hasher.combine(to.v)
    }
}

/// A football pitch in normalized coordinates: u along the length (own goal at 0), v across. Its proportions and lines
/// come from `PitchDrawing` (AppCore): the real length-to-width ratio, and the full markings only on a full-size pitch.
struct PitchCanvas: View {
    enum Orientation {
        /// Attacking to the right.
        case horizontal
        /// Attacking up.
        case vertical
    }

    let heatmap: Heatmap?
    var arrows: [PitchArrow] = []
    let orientation: Orientation
    var drawing = PitchDrawing.fullSize

    /// The lightest shade that is drawn still stands out from the pitch at 3 : 1 (calculated for `Theme.pitch`; our choice),
    /// and the steps up to the brightest differ in lightness, so the scale holds for the common kinds of colour-blindness.
    static let heatFloor = 0.36
    static let heatCeiling = 0.90

    static func heatOpacity(_ value: Double) -> Double {
        heatFloor + (heatCeiling - heatFloor) * value
    }

    var body: some View {
        Canvas { context, size in
            let frame = CGRect(origin: .zero, size: size)
            context.fill(Path(roundedRect: frame, cornerRadius: Corner.chip), with: .color(Theme.pitch))

            if let heatmap {
                context.drawLayer { layer in
                    layer.addFilter(.blur(radius: min(size.width, size.height) / 18))
                    for row in 0..<heatmap.rows {
                        for column in 0..<heatmap.columns {
                            let value = heatmap.value(column: column, row: row)
                            guard value > 0.02 else { continue }
                            let rect = cell(column: column, row: row, columns: heatmap.columns, rows: heatmap.rows, size: size)
                            layer.fill(Path(rect), with: .color(Theme.heat.opacity(Self.heatOpacity(value))))
                        }
                    }
                }
            }

            if drawing.showsOutline {
                let length = drawing.lengthMeters
                let width = drawing.widthMeters
                var lines = Path()
                lines.addPath(rectPath(u0: 0, v0: 0, u1: 1, v1: 1, size: size))
                lines.move(to: point(u: 0.5, v: 0, size: size))
                lines.addLine(to: point(u: 0.5, v: 1, size: size))
                if drawing.showsMarkings {
                    lines.addEllipse(in: rectFor(u0: 0.5 - 9.15 / length, v0: 0.5 - 9.15 / width,
                                                 u1: 0.5 + 9.15 / length, v1: 0.5 + 9.15 / width, size: size))
                    for end in [0.0, 1.0] {
                        for (depth, span) in [(16.5, 40.32), (5.5, 18.32)] {
                            let du = depth / length
                            let v0 = 0.5 - span / width / 2
                            let v1 = 0.5 + span / width / 2
                            lines.addPath(end == 0
                                ? rectPath(u0: 0, v0: v0, u1: du, v1: v1, size: size)
                                : rectPath(u0: 1 - du, v0: v0, u1: 1, v1: v1, size: size))
                        }
                    }
                }
                context.stroke(lines, with: .color(Theme.onPitch.opacity(0.4)), lineWidth: 1)
            }

            for arrow in arrows {
                let start = point(u: arrow.from.u, v: arrow.from.v, size: size)
                let end = point(u: arrow.to.u, v: arrow.to.v, size: size)
                var line = Path()
                line.move(to: start)
                line.addLine(to: end)
                context.stroke(line, with: .color(Theme.heat), style: StrokeStyle(lineWidth: 3, lineCap: .round))
                let angle = atan2(end.y - start.y, end.x - start.x)
                var head = Path()
                head.move(to: end)
                head.addLine(to: CGPoint(x: end.x - 9 * cos(angle - .pi / 7), y: end.y - 9 * sin(angle - .pi / 7)))
                head.addLine(to: CGPoint(x: end.x - 9 * cos(angle + .pi / 7), y: end.y - 9 * sin(angle + .pi / 7)))
                head.closeSubpath()
                context.fill(head, with: .color(Theme.heat))
                context.fill(Path(ellipseIn: CGRect(x: start.x - 4, y: start.y - 4, width: 8, height: 8)), with: .color(Theme.heat))
            }
        }
        .aspectRatio(orientation == .horizontal ? drawing.aspect : 1 / drawing.aspect, contentMode: .fit)
        .accessibilityLabel(arrows.isEmpty ? Text("Heatmap of time spent on the pitch") : Text("The longest sprints drawn on the pitch"))
        .accessibilityValue(Text(verbatim: spokenSummary))
        .accessibilityAddTraits(.isImage)
    }

    /// "Defensive third 30 %, middle third 45 %, attacking third 25 %", from the heatmap cells.
    private var spokenSummary: String {
        if !arrows.isEmpty { return String(localized: "Sprints drawn: \(arrows.count)") }
        guard drawing.showsOutline, let heatmap, heatmap.columns > 0 else { return "" }
        var thirds = [0.0, 0.0, 0.0]
        for row in 0..<heatmap.rows {
            for column in 0..<heatmap.columns {
                thirds[min(2, column * 3 / heatmap.columns)] += heatmap.value(column: column, row: row)
            }
        }
        let total = thirds.reduce(0, +)
        guard total > 0 else { return "" }
        let strings = L10n.motivation
        return PitchZoneTotals.Third.allCases.map { third in
            "\(strings.third(third)) \(Int((thirds[third.rawValue] / total * 100).rounded())) %"
        }
        .joined(separator: ", ")
    }

    private func point(u: Double, v: Double, size: CGSize) -> CGPoint {
        switch orientation {
        case .horizontal:
            // Attacking to the right, the left touchline (v = 0) is at the top.
            CGPoint(x: u * size.width, y: v * size.height)
        case .vertical:
            CGPoint(x: v * size.width, y: (1 - u) * size.height)
        }
    }

    private func rectFor(u0: Double, v0: Double, u1: Double, v1: Double, size: CGSize) -> CGRect {
        let a = point(u: u0, v: v0, size: size)
        let b = point(u: u1, v: v1, size: size)
        return CGRect(x: min(a.x, b.x), y: min(a.y, b.y), width: abs(a.x - b.x), height: abs(a.y - b.y))
    }

    private func rectPath(u0: Double, v0: Double, u1: Double, v1: Double, size: CGSize) -> Path {
        Path(rectFor(u0: u0, v0: v0, u1: u1, v1: v1, size: size).insetBy(dx: 0.5, dy: 0.5))
    }

    private func cell(column: Int, row: Int, columns: Int, rows: Int, size: CGSize) -> CGRect {
        rectFor(u0: Double(column) / Double(columns), v0: Double(row) / Double(rows),
                u1: Double(column + 1) / Double(columns), v1: Double(row + 1) / Double(rows), size: size)
    }
}

/// What the shades mean in absolute terms: brighter is more time, and the brightest square of the grid holds this share of the time on the pitch.
struct HeatmapLegend: View {
    let heatmap: Heatmap

    var body: some View {
        if let share = heatmap.peakShare {
            let percent = share * 100
            let peak = Fmt.number(percent, digits: percent < 10 ? 1 : 0)
            HStack {
                HStack(spacing: 8) {
                    Text(verbatim: "0 %")
                    LinearGradient(colors: [Theme.heat.opacity(PitchCanvas.heatFloor), Theme.heat.opacity(PitchCanvas.heatCeiling)],
                                   startPoint: .leading, endPoint: .trailing)
                        .frame(height: 10)
                        .background(Theme.pitch)
                        .clipShape(Capsule())
                    Text(verbatim: "\(peak) %")
                }
                .font(.caption.monospacedDigit())
                .foregroundStyle(Theme.secondary)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Text(verbatim: ReminderPlanStrings.current.heatLegend(peak, heatmap.columns * heatmap.rows)))
                InfoTextButton(title: String(localized: "Heatmap"),
                               lines: [ReminderPlanStrings.current.heatLegend(peak, heatmap.columns * heatmap.rows)])
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

/// Where the outline the heatmap uses came from.
struct PitchSourceText: View {
    let pitch: PitchCalibration?

    var body: some View {
        switch pitch?.source {
        case .openStreetMap: Text("Pitch outline from OpenStreetMap")
        case .watch: Text("Pitch outline from four corners marked on the watch")
        case .manual: Text("Pitch outline placed by hand on the map")
        case .estimated, nil: Text("Pitch outline estimated from your track")
        }
    }
}

struct PitchView: View {
    let id: UUID
    @Environment(AppModel.self) private var model
    @State private var part = Part.heatmap
    /// Not made in the body: it walks the whole track.
    @State private var replay: MatchReplay?

    private enum Part { case heatmap, sprints, replay }

    private var showSprints: Bool { part == .sprints }

    var body: some View {
        if let session = model.session(id) {
            let arrows = sprintArrows(record: session.record, analysis: session.analysis)
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(spacing: 14) {
                        Picker("View", selection: $part) {
                            Text("Heatmap").tag(Part.heatmap)
                            Text("Sprints").tag(Part.sprints)
                            if replay != nil { Text(verbatim: MatchReplayStrings.current.title).tag(Part.replay) }
                        }
                        .pickerStyle(.segmented)

                        if part != .heatmap && !model.allows(.replay) {
                            PlusLockedCard(feature: .replay).padding(.horizontal, 10)
                        } else if part == .replay, let replay {
                            MatchReplayView(replay: replay, heatmap: session.analysis.heatmap, drawing: session.analysis.pitchDrawing)
                        } else {
                            PitchCanvas(heatmap: showSprints ? nil : session.analysis.heatmap,
                                        arrows: showSprints ? arrows : [], orientation: .vertical,
                                        drawing: session.analysis.pitchDrawing)
                                .overlay(alignment: .topLeading) {
                                    if !session.analysis.pitchIsEstimated {
                                        Text("Attacking ↑").font(.caption.bold()).foregroundStyle(Theme.onPitch.opacity(0.75)).padding(10)
                                            .accessibilityHidden(true)
                                    }
                                }
                                .padding(.horizontal, 10)

                            if !showSprints, let heatmap = session.analysis.heatmap, heatmap.peakShare != nil {
                                HeatmapLegend(heatmap: heatmap)
                            } else {
                                (showSprints
                                     ? Text("\(arrows.count) longest of \(session.analysis.report.movement.sprints.count) sprints")
                                     : Text("Brighter means more time spent there"))
                                    .font(.footnote)
                                    .foregroundStyle(Theme.secondary)
                            }
                        }

                        Button {
                            model.editingPitch = .session(id)
                        } label: {
                            HStack(spacing: 12) {
                                Image(systemName: "map").foregroundStyle(Theme.secondary)
                                    .accessibilityHidden(true)
                                VStack(alignment: .leading, spacing: 2) {
                                    if session.record.details.pitchOverride == nil,
                                       let saved = model.settings.pitch(session.record.details.pitchID) {
                                        Text(saved.name)
                                            .font(.subheadline.weight(.semibold))
                                            .foregroundStyle(Theme.text)
                                    }
                                    PitchSourceText(pitch: session.record.details.pitch(in: model.settings))
                                        .font(.subheadline)
                                        .foregroundStyle(Theme.secondary)
                                    Text("Adjust pitch for this match")
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(Theme.accent)
                                }
                                Spacer()
                                Image(systemName: "chevron.right").font(.footnote.bold()).foregroundStyle(Theme.secondary)
                                    .accessibilityHidden(true)
                            }
                            .padding(14)
                            .background(Theme.surface, in: RoundedRectangle(cornerRadius: Corner.row))
                        }
                        .buttonStyle(.press)
                        if session.record.details.pitch(in: model.settings)?.source == .openStreetMap {
                            Text("Pitch outline © OpenStreetMap contributors")
                                .font(.caption2)
                                .foregroundStyle(Theme.secondary)
                        }

                        if let zones = session.analysis.pitchZones {
                            PitchZonesCard(zones: zones, isMatch: session.record.kind == .match)
                                .id("zones")
                        }

                        SafetyCardLink(card: .collapse)

                        if !session.analysis.pitchIsEstimated {
                            swapDirectionButton(flipped: session.record.details.attackingDirectionFlipped == true)
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 24)
                }
                .background(Theme.background)
                .navigationTitle("Pitch")
                .task(id: replayKey(session.record)) {
                    replay = session.analysis.pitchProjector.flatMap {
                        MatchReplay(record: session.record, sprints: session.analysis.report.movement.sprints, projector: $0)
                    }
                    if replay == nil, part == .replay { part = .heatmap }
                }
                .task {
                    guard model.scrollToZones else { return }
                    model.scrollToZones = false
                    try? await Task.sleep(for: .milliseconds(400))
                    withAnimation { proxy.scrollTo("zones", anchor: .top) }
                }
            }
        }
    }

    /// What the replay is drawn from besides the recording: the outline and the direction can change on this screen.
    private func replayKey(_ record: SessionRecord) -> [String] {
        [String(describing: record.details.pitch(in: model.settings)), String(record.details.attackingDirectionFlipped == true),
         String(record.activeSeconds)]
    }

    private func swapDirectionButton(flipped: Bool) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Button {
                    model.swapAttackingDirection(id)
                } label: {
                    Label("Swap attacking direction", systemImage: "arrow.up.arrow.down")
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                }
                InfoTextButton(title: String(localized: "Swap attacking direction"),
                               lines: [String(localized: "Football Buddy assumes you attack up in the first half. If the heatmap shows the opposite, swap it.")])
            }
            if flipped {
                Text("Swapped for this session. Tap again to go back.")
                    .font(.footnote)
                    .foregroundStyle(Theme.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func sprintArrows(record: SessionRecord, analysis: SessionAnalysis) -> [PitchArrow] {
        guard let projector = analysis.pitchProjector else { return [] }
        return SprintRoutes.longest(analysis.report.movement.sprints, in: record, projector: projector)
            .map { PitchArrow(from: $0.from, to: $0.to) }
    }
}
