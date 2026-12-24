import AppCore
import SwiftUI
import UIKit

/// The markers on a frame of the clip: placed already, dragged by a handle below the point so the
/// finger never covers it, with a magnifier while dragging and arrows for single pixels.
struct SprintMarkerEditor: View {
    /// `nil` on the demo screen, which shows `still`.
    let url: URL?
    let duration: Double
    let still: UIImage?
    /// The clip's low frame rate, when it has one.
    let note: String?
    @Binding var markers: SprintMarkers
    /// Video seconds of the frame shown.
    @Binding var time: Double
    let onDone: () -> Void
    @State private var image: UIImage?
    @State private var selected = SprintMarkers.Handle.last
    @State private var dragging: SprintMarkers.Handle?
    @State private var dragFrom: ImagePoint?

    /// Points from the marker down to the middle of its handle.
    private static let stem: CGFloat = 52
    private static let loupe: CGFloat = 128
    private static let zoom: CGFloat = 3

    init(url: URL?, duration: Double, still: UIImage? = nil, note: String?, markers: Binding<SprintMarkers>,
         time: Binding<Double>, showsLoupe: Bool = false, onDone: @escaping () -> Void) {
        self.url = url
        self.duration = duration
        self.still = still
        self.note = note
        _markers = markers
        _time = time
        self.onDone = onDone
        _image = State(initialValue: still)
        _dragging = State(initialValue: showsLoupe ? .last : nil)
    }

    var body: some View {
        let s = L10n.video
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Text(verbatim: s.placeMarkers).font(.headline)
                Text(verbatim: s.dragHint).font(.footnote).foregroundStyle(Theme.secondary)
                picture
                    .padding(.bottom, Self.stem)
                    .zIndex(1)
                if url != nil, duration > 0.5 {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(verbatim: s.markerPicture).font(.caption).foregroundStyle(Theme.secondary)
                            .accessibilityHidden(true)
                        Slider(value: $time, in: 0...(duration - 0.1))
                            .accessibilityLabel(Text(verbatim: s.markerPicture))
                    }
                }
                Picker(selection: $selected) {
                    ForEach(markers.handles, id: \.self) { handle in
                        Text(verbatim: name(handle)).tag(handle)
                    }
                } label: {
                    Text(verbatim: s.placeMarkers)
                }
                .pickerStyle(.segmented)
                HStack(spacing: 12) {
                    arrow("arrow.left", s.moveLeft, dx: -1, dy: 0)
                    arrow("arrow.up", s.moveUp, dx: 0, dy: -1)
                    arrow("arrow.down", s.moveDown, dx: 0, dy: 1)
                    arrow("arrow.right", s.moveRight, dx: 1, dy: 0)
                }
                Toggle(isOn: Binding(get: { markers.middle != nil }, set: setMiddle)) {
                    Text(verbatim: s.middleMarker(distance(.middle)))
                }
                Text(verbatim: s.middleHint).font(.footnote).foregroundStyle(Theme.secondary)
                if markers.lane == nil {
                    Text(verbatim: s.markersOutOfOrder).font(.footnote).foregroundStyle(Theme.heart)
                }
                if let note {
                    Text(verbatim: note).font(.footnote).foregroundStyle(Theme.heart)
                }
                Button(action: onDone) {
                    Text(verbatim: s.next).bold().frame(maxWidth: .infinity, minHeight: 40)
                }
                .buttonStyle(.action(.primary))
                .disabled(markers.lane == nil)
            }
            .padding(16)
        }
        .scrollDisabled(dragging != nil && still == nil)
        .task(id: time) {
            guard let url else { return }
            image = await VideoPoseReader.image(url, at: time, maxSide: 1920)
        }
    }

    private var picture: some View {
        Color.clear
            .aspectRatio(CGFloat(markers.width / max(1, markers.height)), contentMode: .fit)
            .frame(maxHeight: 420)
            .overlay {
                GeometryReader { proxy in
                    let size = proxy.size
                    let scale = size.width / CGFloat(max(1, markers.width))
                    ZStack(alignment: .topLeading) {
                        ZStack {
                            Color.black
                            if let image {
                                Image(uiImage: image).resizable()
                            } else {
                                ProgressView().tint(.white)
                            }
                        }
                        .frame(width: size.width, height: size.height)
                        laneLines(scale: scale)
                            .frame(width: size.width, height: size.height)
                            .allowsHitTesting(false)
                            .accessibilityHidden(true)
                        ForEach(markers.handles, id: \.self) { handle in
                            handleView(handle, scale: scale)
                        }
                        if let dragging, let image, let point = markers[dragging] {
                            magnifier(image, at: view(point, scale), in: size)
                        }
                    }
                }
            }
    }

    private func view(_ point: ImagePoint, _ scale: CGFloat) -> CGPoint {
        CGPoint(x: CGFloat(point.x) * scale, y: CGFloat(point.y) * scale)
    }

    /// The calculated line every 5 m, so the player sees whether the markers fit the ground.
    private func laneLines(scale: CGFloat) -> some View {
        Canvas { context, _ in
            guard let lane = markers.lane else { return }
            // Perpendicular to the lane, pointing up in the picture.
            var up = CGPoint(x: lane.axis.y, y: -lane.axis.x)
            if up.y > 0 { up = CGPoint(x: -up.x, y: -up.y) }
            let meter = CGFloat(lane.pixelsPerMeter) * scale
            for metres in stride(from: markers.distance(.first), through: markers.distance(.last), by: 5) {
                let foot = view(lane.point(meters: metres), scale)
                let top = CGPoint(x: foot.x + up.x * 1.5 * meter, y: foot.y + up.y * 1.5 * meter)
                var line = Path()
                line.move(to: CGPoint(x: foot.x - up.x * 0.3 * meter, y: foot.y - up.y * 0.3 * meter))
                line.addLine(to: top)
                context.stroke(line, with: .color(.white.opacity(0.85)), lineWidth: 1)
                context.draw(Text(verbatim: Fmt.number(metres, digits: 0)).font(.caption2.bold()).foregroundStyle(.white),
                             at: CGPoint(x: top.x, y: top.y - 8))
            }
        }
    }

    private func handleView(_ handle: SprintMarkers.Handle, scale: CGFloat) -> some View {
        let point = view(markers[handle] ?? markers.first, scale)
        let chosen = selected == handle
        return ZStack(alignment: .topLeading) {
            Path { path in
                path.move(to: point)
                path.addLine(to: CGPoint(x: point.x, y: point.y + Self.stem))
            }
            .stroke(Theme.accentFill, lineWidth: 2)
            .allowsHitTesting(false)
            Circle().stroke(Theme.accentFill, lineWidth: 2).frame(width: 11, height: 11).position(point)
                .allowsHitTesting(false)
            Circle().fill(Theme.accentFill).frame(width: 3, height: 3).position(point)
                .allowsHitTesting(false)
            Text(verbatim: Fmt.number(markers.distance(handle), digits: 0))
                .font(.footnote.bold())
                .foregroundStyle(.black)
                .frame(width: 36, height: 36)
                .background(Theme.accentFill, in: Circle())
                .overlay(Circle().stroke(.white, lineWidth: chosen ? 3 : 0))
                .frame(width: 48, height: 48)
                .contentShape(Circle())
                .highPriorityGesture(drag(handle, scale: scale))
                .accessibilityElement()
                .accessibilityLabel(Text(verbatim: name(handle)))
                .accessibilityIdentifier("sprint.handle.\(handle)")
                .accessibilityValue(Text(verbatim: "\(Int(((markers[handle]?.x ?? 0) / markers.width * 100).rounded())) %"))
                .accessibilityAdjustableAction { direction in
                    selected = handle
                    // A hundredth of the width; the arrow buttons move by single pixels.
                    switch direction {
                    case .increment: markers.nudge(handle, dx: markers.width / 100, dy: 0)
                    case .decrement: markers.nudge(handle, dx: -markers.width / 100, dy: 0)
                    @unknown default: break
                    }
                }
                .position(x: point.x, y: point.y + Self.stem)
        }
    }

    private func drag(_ handle: SprintMarkers.Handle, scale: CGFloat) -> some Gesture {
        // Global: the handle moves with the drag, so its own coordinates would not.
        DragGesture(minimumDistance: 0, coordinateSpace: .global)
            .onChanged { value in
                // The demo screen starts with `dragging` set, before any drag.
                if dragging != handle || dragFrom == nil {
                    dragging = handle
                    selected = handle
                    dragFrom = markers[handle]
                }
                guard let from = dragFrom, scale > 0 else { return }
                markers.move(handle, to: ImagePoint(x: from.x + Double(value.translation.width / scale),
                                                    y: from.y + Double(value.translation.height / scale)))
            }
            .onEnded { _ in
                dragging = nil
                dragFrom = nil
            }
    }

    /// The picture around the point, three times larger, above the finger.
    private func magnifier(_ image: UIImage, at point: CGPoint, in size: CGSize) -> some View {
        let side = Self.loupe, zoom = Self.zoom
        return ZStack(alignment: .topLeading) {
            Color.black
            Image(uiImage: image).resizable()
                .frame(width: size.width * zoom, height: size.height * zoom)
                .offset(x: side / 2 - point.x * zoom, y: side / 2 - point.y * zoom)
        }
        .frame(width: side, height: side, alignment: .topLeading)
        .clipShape(Circle())
        .overlay {
            Path { path in
                path.move(to: CGPoint(x: side / 2, y: side / 2 - 18))
                path.addLine(to: CGPoint(x: side / 2, y: side / 2 + 18))
                path.move(to: CGPoint(x: side / 2 - 18, y: side / 2))
                path.addLine(to: CGPoint(x: side / 2 + 18, y: side / 2))
            }
            .stroke(Theme.accentFill, lineWidth: 1)
        }
        .overlay(Circle().stroke(.white, lineWidth: 2))
        .position(x: min(max(side / 2, point.x), size.width - side / 2), y: point.y - side / 2 - 20)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func arrow(_ symbol: String, _ label: String, dx: Double, dy: Double) -> some View {
        Button { markers.nudge(selected, dx: dx, dy: dy) } label: {
            Image(systemName: symbol).frame(maxWidth: .infinity, minHeight: 36)
        }
        .buttonStyle(.bordered)
        .buttonRepeatBehavior(.enabled)
        .accessibilityLabel(Text(verbatim: label))
    }

    private func setMiddle(_ on: Bool) {
        markers.setMiddle(on)
        selected = on ? .middle : .last
    }

    private func distance(_ handle: SprintMarkers.Handle) -> String {
        Fmt.number(markers.distance(handle), digits: 0) + " m"
    }

    private func name(_ handle: SprintMarkers.Handle) -> String {
        L10n.video.markerName(distance(handle))
    }
}

/// The `sprintmarkers` demo screen: the editor on a drawn pitch, never a real picture.
struct SprintMarkerDemo: View {
    @Environment(\.dismiss) private var dismiss
    @State private var markers: SprintMarkers = {
        var markers = SprintMarkers(width: 1280, height: 720, setup: .wholeRun)
        markers.move(.first, to: ImagePoint(x: 215, y: 520))
        markers.move(.last, to: ImagePoint(x: 1065, y: 520))
        return markers
    }()
    @State private var time = 0.0

    var body: some View {
        NavigationStack {
            SprintMarkerEditor(url: nil, duration: 0, still: Self.drawing, note: nil, markers: $markers, time: $time,
                               showsLoupe: true) { dismiss() }
                .background(Theme.background)
                .navigationTitle(L10n.video.sprintTitle)
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button(L10n.video.cancel) { dismiss() }
                    }
                }
        }
    }

    private static let drawing: UIImage = {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        return UIGraphicsImageRenderer(size: CGSize(width: 1280, height: 720), format: format).image { context in
            func fill(_ color: UIColor, _ rect: CGRect) {
                color.setFill()
                context.fill(rect)
            }
            fill(UIColor(red: 0.62, green: 0.75, blue: 0.88, alpha: 1), CGRect(x: 0, y: 0, width: 1280, height: 330))
            fill(UIColor(red: 0.24, green: 0.48, blue: 0.24, alpha: 1), CGRect(x: 0, y: 330, width: 1280, height: 390))
            fill(UIColor(white: 0.95, alpha: 1), CGRect(x: 60, y: 517, width: 1160, height: 6))
            for x in [215.0, 1065.0] {
                UIColor.systemOrange.setFill()
                UIBezierPath(ovalIn: CGRect(x: x - 16, y: 514, width: 32, height: 12)).fill()
            }
            // A runner as a stick figure.
            UIColor(white: 0.12, alpha: 1).setStroke()
            UIColor(white: 0.12, alpha: 1).setFill()
            UIBezierPath(ovalIn: CGRect(x: 512, y: 392, width: 26, height: 26)).fill()
            let figure = UIBezierPath()
            figure.lineWidth = 9
            figure.lineCapStyle = .round
            for (from, to) in [((522, 420), (506, 466)), ((506, 466), (540, 488)), ((540, 488), (532, 516)),
                               ((506, 466), (482, 492)), ((482, 492), (456, 488)), ((518, 434), (546, 450)),
                               ((518, 434), (490, 440))] {
                figure.move(to: CGPoint(x: from.0, y: from.1))
                figure.addLine(to: CGPoint(x: to.0, y: to.1))
            }
            figure.stroke()
        }
    }()
}
