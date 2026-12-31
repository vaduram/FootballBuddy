import AppCore
import MapKit
import SwiftUI

/// The pitch on Apple Maps satellite imagery: drag the corners onto the lines, move or turn the
/// whole outline, or let the app find it. Edits a saved pitch or one session's own outline.
struct PitchMapEditor: View {
    let target: PitchEditorTarget
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var typeSize

    @State private var pitchID = UUID()
    @State private var corners: [CLLocationCoordinate2D] = []
    @State private var name = ""
    @State private var source: PitchSource = .manual
    @State private var osmID: Int64?
    /// The mapped pitch "Find automatically" returned, for its names; dropped once the outline is moved.
    @State private var osmPitch: OSMPitch?
    /// The name as the editor opened, so only a name the player typed renames or names a pitch.
    @State private var loadedName = ""
    @State private var camera: MapCameraPosition = .automatic
    @State private var finding = false
    @State private var note: String?
    /// Off by default: a session's outline is remembered as a pitch for the next time.
    @State private var dontRemember = false
    /// The drag under way: the finger's first point tells one drag from the next, also after a cancelled one.
    @State private var drag: (finger: CGPoint, handle: CGPoint, corners: [CLLocationCoordinate2D])?
    /// Counts the camera's changes, so the handles over the map follow it.
    @State private var cameraChanges = 0
    /// A handle stays inside the map: outside it would be hidden and its drag lost.
    @State private var mapSize = CGSize.zero
    @State private var loaded = false
    /// The AED question of a saved or new pitch; stays on the device with the pitch (docs/research/SAFETY_CARDS.md).
    @State private var aedAnswer: AEDAnswer?
    @State private var aedNote = ""

    private static let space = "pitchMap"

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                map
                // At accessibility text sizes the controls scroll in their half, instead of being cut off.
                if typeSize.isAccessibilitySize {
                    ScrollView { controls }
                        .scrollBounceBehavior(.basedOnSize)
                } else {
                    controls
                }
            }
            .background(Theme.background)
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { close() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    ReasonButton(Text("Save").bold(), reason: missing, action: save)
                }
            }
            .onAppear(perform: load)
        }
    }

    private var asksAboutAED: Bool {
        if case .session = target { return false }
        return true
    }

    private var missing: String? {
        let s = FeedbackStrings.current
        return corners.count != 4 ? s.needsCorners(corners.count) : problem != nil ? s.outlineWrong : nil
    }

    private var problem: PitchCalibration.Problem? {
        corners.count == 4 ? PitchCalibration(name: "", corners: corners.map(geo)).problem : nil
    }

    private var title: LocalizedStringKey {
        switch target {
        case .saved: "Edit pitch"
        case .newPitch: "New pitch"
        case .session: "Pitch for this match"
        }
    }

    // MARK: Map

    private var map: some View {
        MapReader { proxy in
            Map(position: $camera, interactionModes: .all) {
                if corners.count == 4 {
                    MapPolygon(coordinates: corners)
                        .foregroundStyle(Theme.accent.opacity(0.18))
                        .stroke(Theme.accent, lineWidth: 2)
                }
            }
            .mapStyle(.imagery(elevation: .flat))
            .mapControls {
                MapCompass()
                MapScaleView()
            }
            .onMapCameraChange(frequency: .continuous) { _ in cameraChanges &+= 1 }
            .overlay { handles(proxy: proxy, cameraChanges: cameraChanges) }
            .overlay(alignment: .topLeading) { sizeBadge }
            .overlay(alignment: .bottomLeading) { attribution }
            .coordinateSpace(.named(Self.space))
            // Touching the navigation bar, the map would grow under it and its points would lie a bar's height off the handles.
            .padding(.top, 1)
        }
    }

    /// The handles lie over the map, not in it as annotations: an annotation moves under the finger and its coordinate space
    /// with it, so the dragged point jumped away.
    private func handles(proxy: MapProxy, cameraChanges: Int) -> some View {
        GeometryReader { geometry in
            if corners.count == 4 {
                let area = CGRect(origin: .zero, size: geometry.size)
                let origin = geometry.frame(in: .global).origin
                let place = { (coordinate: CLLocationCoordinate2D) -> CGPoint? in
                    proxy.convert(coordinate, to: .global)
                        .map { CGPoint(x: $0.x - origin.x, y: $0.y - origin.y) }
                        .flatMap { area.contains($0) ? $0 : nil }
                }
                ForEach(0..<4, id: \.self) { index in
                    if let point = place(corners[index]) {
                        cornerHandle(index, proxy: proxy).position(point)
                    }
                }
                if let point = place(center) {
                    moveHandle(proxy: proxy).position(point)
                }
                if let point = place(turnHandleCoordinate) {
                    turnHandle(proxy: proxy).position(point)
                }
            }
        }
        .allowsHitTesting(!finding)
        .background {
            GeometryReader { geometry in
                Color.clear
                    .onAppear { mapSize = geometry.size }
                    .onChange(of: geometry.size) { _, size in mapSize = size }
            }
        }
    }

    /// Moves a handle by the finger's way, not to the finger, so it does not jump when it is taken at its edge. `change` gets the
    /// corners at the start and where the handle was and is.
    private func dragging(_ handle: CLLocationCoordinate2D, proxy: MapProxy,
                          change: @escaping (_ start: [CLLocationCoordinate2D], _ from: CLLocationCoordinate2D, _ to: CLLocationCoordinate2D) -> Void)
        -> some Gesture {
        DragGesture(minimumDistance: 1, coordinateSpace: .named(Self.space))
            .onChanged { value in
                if drag?.finger != value.startLocation, let point = proxy.convert(handle, to: .named(Self.space)) {
                    drag = (value.startLocation, point, corners)
                }
                guard let drag,
                      let from = proxy.convert(drag.handle, from: .named(Self.space)),
                      let to = proxy.convert(CGPoint(x: min(max(drag.handle.x + value.translation.width, 1), mapSize.width - 1),
                                                     y: min(max(drag.handle.y + value.translation.height, 1), mapSize.height - 1)),
                                             from: .named(Self.space)) else { return }
                change(drag.corners, from, to)
                markEdited()
            }
            .onEnded { _ in drag = nil }
    }

    private func cornerHandle(_ index: Int, proxy: MapProxy) -> some View {
        Text(verbatim: ["A", "B", "C", "D"][index])
            .font(.caption.bold())
            .foregroundStyle(Theme.onAccent)
            .frame(width: 28, height: 28)
            .background(Theme.accent, in: Circle())
            .frame(width: 44, height: 44)
            .contentShape(Circle())
            .highPriorityGesture(
                dragging(corners[index], proxy: proxy) { _, _, to in corners[index] = to }
            )
            .accessibilityLabel(Text("Corner \(["A", "B", "C", "D"][index])"))
    }

    private func moveHandle(proxy: MapProxy) -> some View {
        Image(systemName: "arrow.up.and.down.and.arrow.left.and.right")
            .font(.footnote.bold())
            .foregroundStyle(Theme.text)
            .frame(width: 34, height: 34)
            .background(.black.opacity(0.55), in: Circle())
            .frame(width: 44, height: 44)
            .contentShape(Circle())
            .highPriorityGesture(
                dragging(center, proxy: proxy) { start, from, to in
                    corners = start.map {
                        CLLocationCoordinate2D(latitude: $0.latitude + to.latitude - from.latitude,
                                               longitude: $0.longitude + to.longitude - from.longitude)
                    }
                }
            )
            .accessibilityLabel(Text("Move the pitch"))
    }

    private func turnHandle(proxy: MapProxy) -> some View {
        Image(systemName: "arrow.triangle.2.circlepath")
            .font(.footnote.bold())
            .foregroundStyle(Theme.text)
            .frame(width: 34, height: 34)
            .background(.black.opacity(0.55), in: Circle())
            .frame(width: 44, height: 44)
            .contentShape(Circle())
            .highPriorityGesture(
                dragging(turnHandleCoordinate, proxy: proxy) { start, from, to in
                    let projection = LocalProjection(origin: geo(Self.center(of: start)))
                    let angle = { (c: CLLocationCoordinate2D) -> Double in
                        let p = projection.meters(geo(c))
                        return atan2(p.y, p.x)
                    }
                    let delta = angle(to) - angle(from)
                    let (c, s) = (cos(delta), sin(delta))
                    corners = start.map {
                        let p = projection.meters(geo($0))
                        let rotated = projection.coordinate(x: p.x * c - p.y * s, y: p.x * s + p.y * c)
                        return CLLocationCoordinate2D(latitude: rotated.latitude, longitude: rotated.longitude)
                    }
                }
            )
            .accessibilityLabel(Text("Turn the pitch"))
    }

    private var sizeBadge: some View {
        Group {
            if corners.count == 4 {
                let size = PitchCalibration(name: "", corners: corners.map(geo)).size
                Text("\(Int(size.length.rounded())) × \(Int(size.width.rounded())) m")
                    .font(.footnote.bold())
                    .monospacedDigit()
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(.black.opacity(0.6), in: Capsule())
                    .foregroundStyle(.white)
                    .padding(10)
            }
        }
    }

    private var attribution: some View {
        Group {
            if source == .openStreetMap {
                Link(destination: URL(string: "https://www.openstreetmap.org/copyright")!) {
                    Text(verbatim: "© OpenStreetMap contributors")
                        .font(.caption2)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 3)
                        .background(.black.opacity(0.6), in: RoundedRectangle(cornerRadius: 4))
                        .foregroundStyle(.white)
                }
                .padding(.leading, 8)
                .padding(.bottom, 28)
            }
        }
    }

    // MARK: Controls

    private var controls: some View {
        VStack(alignment: .leading, spacing: 12) {
            sourceLine
            if let problem {
                Text(problem == .tooSmall || problem == .tooLarge
                     ? "This outline is not the size of a football pitch."
                     : "The corners cross or line up. Drag them so A, B, C and D go around the pitch in order, or tap Square up.")
                    .font(.footnote)
                    .foregroundStyle(Theme.heart)
            }
            if let note {
                Text(note).font(.footnote).foregroundStyle(Theme.secondary)
            }
            FittingStack(spacing: 10, stackedSpacing: 10) {
                Button {
                    find()
                } label: {
                    HStack(spacing: 6) {
                        if finding { ProgressView().controlSize(.small) } else { Image(systemName: "wand.and.stars") }
                        Text("Find automatically")
                    }
                    .font(.subheadline.weight(.semibold))
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .background(Theme.accent, in: RoundedRectangle(cornerRadius: Corner.chip))
                    .foregroundStyle(Theme.onAccent)
                }
                .buttonStyle(.press)
                .disabled(finding)
                Button {
                    squareUp()
                } label: {
                    Label("Square up", systemImage: "square.dashed")
                        .font(.subheadline.weight(.semibold))
                        .frame(minHeight: 44)
                        .padding(.horizontal, 14)
                        .background(Theme.raised, in: RoundedRectangle(cornerRadius: Corner.chip))
                        .foregroundStyle(Theme.text)
                }
                .buttonStyle(.press)
            }
            if !dontRemember {
                TextField("Pitch name", text: $name)
                    .textFieldStyle(.roundedBorder)
            }
            if isSession {
                HStack {
                    InfoTextButton(title: String(localized: "Don't remember this pitch"),
                                   lines: [String(localized: "Football Buddy remembers this pitch and picks it by itself next time you play here. Without a name, it takes one from the map or the address.")])
                    Toggle("Don't remember this pitch", isOn: $dontRemember)
                        .font(.subheadline)
                }
                if dontRemember {
                    Text("Only this session uses this outline.")
                        .font(.footnote)
                        .foregroundStyle(Theme.secondary)
                }
            }
            Text("Drag the corners onto the pitch lines. Drag the middle to move the outline, the arrows to turn it.")
                .fixedSize(horizontal: false, vertical: true)
                .font(.footnote)
                .foregroundStyle(Theme.secondary)
            if asksAboutAED {
                Divider().overlay(Theme.divider)
                AEDSection(answer: $aedAnswer, note: $aedNote)
            }
        }
        .padding(16)
    }

    private var sourceLine: some View {
        Label {
            switch source {
            case .openStreetMap: Text("Outline from OpenStreetMap")
            case .estimated: Text("Outline estimated from your track")
            case .manual: Text("Outline placed by hand on the map")
            case .watch: Text("Outline from four corners marked on the watch")
            }
        } icon: {
            Image(systemName: source == .openStreetMap ? "map" : source == .estimated ? "point.topleft.down.to.point.bottomright.curvepath" : "hand.draw")
        }
        .font(.subheadline.weight(.semibold))
    }

    private var isSession: Bool {
        if case .session = target { return true }
        return false
    }

    // MARK: Geometry helpers

    private var center: CLLocationCoordinate2D { Self.center(of: corners) }

    private static func center(of corners: [CLLocationCoordinate2D]) -> CLLocationCoordinate2D {
        guard corners.count == 4 else { return CLLocationCoordinate2D() }
        return CLLocationCoordinate2D(latitude: corners.map(\.latitude).reduce(0, +) / 4,
                                      longitude: corners.map(\.longitude).reduce(0, +) / 4)
    }

    /// The middle of the B–C end line, pushed a little outside: where the turn handle sits.
    private var turnHandleCoordinate: CLLocationCoordinate2D {
        guard corners.count == 4 else { return CLLocationCoordinate2D() }
        let mid = CLLocationCoordinate2D(latitude: (corners[1].latitude + corners[2].latitude) / 2,
                                         longitude: (corners[1].longitude + corners[2].longitude) / 2)
        let c = center
        return CLLocationCoordinate2D(latitude: c.latitude + (mid.latitude - c.latitude) * 1.25,
                                      longitude: c.longitude + (mid.longitude - c.longitude) * 1.25)
    }

    private func geo(_ c: CLLocationCoordinate2D) -> GeoCoordinate {
        GeoCoordinate(latitude: c.latitude, longitude: c.longitude)
    }

    private func clCoordinate(_ g: GeoCoordinate) -> CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: g.latitude, longitude: g.longitude)
    }

    // MARK: Actions

    private func load() {
        guard !loaded else { return }
        loaded = true
        let start = model.startingPitch(for: target)
        pitchID = start.id
        corners = start.corners.map(clCoordinate)
        // A saved pitch shows its name; a new outline starts empty and gets one automatically.
        if case .newPitch = target {
            name = ""
        } else {
            name = model.settings.pitch(start.id) == nil ? "" : start.name
        }
        loadedName = name
        if case .saved = target, let saved = model.settings.pitch(start.id) {
            aedAnswer = saved.aedAnswer
            aedNote = saved.aedNote ?? ""
        }
        source = start.source
        osmID = start.osmID
        frame()
    }

    private func frame() {
        guard corners.count == 4 else { return }
        let size = PitchCalibration(name: "", corners: corners.map(geo)).size
        let span = max(size.length, size.width) * 1.8 + 40
        camera = .region(MKCoordinateRegion(center: center, latitudinalMeters: span, longitudinalMeters: span))
    }

    private func markEdited() {
        source = .manual
        osmID = nil
        osmPitch = nil
        note = nil
    }

    private func squareUp() {
        guard let squared = PitchFinder.squaredCorners(corners.map(geo)) else { return }
        corners = squared.map(clCoordinate)
        markEdited()
    }

    private func find() {
        finding = true
        note = nil
        let current = corners.map(geo)
        let lookupOn = model.pitchLookupGate == .send
        let lookupOff = String(localized: "“Find pitches automatically” is off in Settings, so OpenStreetMap was not searched.")
        Task {
            let found = await model.findPitch(for: target, current: current)
            finding = false
            guard let found else {
                note = AppBuild.isStore ? String(localized: "Drag the corners onto the pitch.")
                    : lookupOn ? String(localized: "No mapped pitch found here. Drag the corners onto the pitch.") : lookupOff
                return
            }
            corners = found.corners.map(clCoordinate)
            source = found.source
            osmID = found.osmID
            osmPitch = found.osm
            if case .saved = target {
                if let mappedName = found.name, !mappedName.isEmpty {
                    name = mappedName
                }
            } else if name == loadedName {
                // Not typed by the player: show the name the map gives, still counted as automatic.
                name = found.name ?? ""
                loadedName = name
            }
            note = found.source == .openStreetMap ? String(localized: "Found on OpenStreetMap.")
                : AppBuild.isStore ? String(localized: "Outline estimated from your track")
                : lookupOn ? String(localized: "No mapped pitch found here, so this is the outline estimated from your track.")
                : lookupOff
            frame()
        }
    }

    private func save() {
        guard corners.count == 4, problem == nil else { return }
        let trimmed = name.trimmingCharacters(in: .whitespaces)
        let typedName = trimmed.isEmpty || trimmed == loadedName ? nil : trimmed
        let outline = corners.map(geo)
        switch target {
        case .saved(let id):
            model.updateSavedPitch(id, corners: outline, source: source, osmID: osmID, name: typedName)
            model.setPitchAED(id, answer: aedAnswer, note: aedNote)
        case .newPitch:
            let savedID = model.remember(ConfirmedOutline(corners: outline, source: source, osmID: osmID, osm: osmPitch, name: typedName,
                                                          confirmedByPlayer: true))
            model.setPitchAED(savedID, answer: aedAnswer, note: aedNote)
        case .session(let id):
            // The session's own outline never shares an id with a saved pitch, so editing one leaves the other.
            let ownID = model.settings.pitch(pitchID) == nil ? pitchID : UUID()
            let own = PitchCalibration(id: ownID, name: trimmed.isEmpty ? String(localized: "This match") : trimmed, corners: outline,
                                       source: source, osmID: osmID)
            model.saveSessionPitch(own, for: id, remember: !dontRemember, typedName: typedName, osm: osmPitch)
        }
        close()
    }

    private func close() {
        model.editingPitch = nil
        dismiss()
    }
}
