import AppCore
import Charts
import CoreTransferable
import PhotosUI
import SwiftUI
import UniformTypeIdentifiers

/// Trends → Fitness test → 30 m sprint: the latest run, its force–velocity profile, the trend, setup, history.
struct SprintTestView: View {
    @Environment(AppModel.self) private var model
    @State private var testing = false
    @State private var showsMarkerDemo = false
    @State private var plus: PlusFeature?

    var body: some View {
        let s = L10n.video
        let tests = model.videoTests.sprints.filter { !model.isDeleting("videoTest", $0.id) }
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                if let latest = tests.last, let result = latest.result {
                    SprintResultCard(test: latest, result: result)
                    if let shown = model.videoTests.techniqueTest, let technique = shown.technique {
                        SprintTechniqueCard(test: shown, technique: technique, showsRun: shown.id != latest.id,
                                            start: model.videoTests.startLeanTest)
                    }
                    SprintProfileCard(test: latest, result: result)
                    if model.allows(.testTrends) { SprintTrendCard(tests: tests) } else { PlusLockedCard(feature: .testTrends) }
                } else {
                    Card {
                        Label { Text(verbatim: s.sprintEmpty) } icon: { Image(systemName: "figure.run") }
                            .foregroundStyle(Theme.secondary)
                    }
                }
                StartTestButton(title: s.startSprint) {
                    if model.allows(.testTrends) || !tests.contains(where: { $0.result != nil }) { testing = true } else { plus = .testTrends }
                }
                .plusSheet($plus)
                Card {
                    InfoTitle(s.howToFilm, [s.wearingWatchDetail])
                    SprintSetupDiagram(setup: .wholeRun, spacing: 5, distance: nil)
                    NumberedSteps(steps: [s.markerSteps, s.landscapeHint, s.levelHint, s.startHint])
                }
                if tests.count > 1 {
                    Card {
                        Text(verbatim: s.history).font(.headline)
                        ForEach(tests.reversed()) { test in
                            SprintHistoryRow(test: test)
                                .contextMenu {
                                    Button(role: .destructive) { model.deleteWithUndo(videoTest: test.id) } label: {
                                        Label { Text(verbatim: s.deleteTest) } icon: { Image(systemName: "trash") }
                                    }
                                }
                            if test.id != tests.first?.id { Divider() }
                        }
                    }
                }
                Card {
                    HStack {
                        Label { Text(verbatim: s.privacy) } icon: { Image(systemName: "lock.iphone") }
                            .font(.footnote)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        InfoTextButton(title: s.sprintTitle, lines: [s.profileMethod, s.sprintNoise, s.mssRule])
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 24)
        }
        .background(Theme.background)
        .navigationTitle(s.sprintTitle)
        .undoBar()
        .fullScreenCover(isPresented: $testing) { SprintCaptureFlow() }
        .fullScreenCover(isPresented: $showsMarkerDemo) { SprintMarkerDemo() }
        .onAppear { showsMarkerDemo = model.showsSprintMarkerDemo }
    }
}

func secondsText(_ value: Double) -> String { Fmt.number(value, digits: 2) + " s" }

struct SprintResultCard: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dynamicTypeSize) private var typeSize
    let test: SprintTest
    let result: SprintResult

    var body: some View {
        let s = L10n.video
        Card {
            HStack(alignment: .firstTextBaseline) {
                Text(verbatim: s.latest).font(.headline)
                Spacer()
                Text(Fmt.day(test.date)).font(.footnote).foregroundStyle(Theme.secondary)
            }
            let layout = typeSize.isAccessibilitySize
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: 12)) : AnyLayout(HStackLayout(alignment: .top, spacing: 16))
            layout {
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: s.time30).font(.footnote).foregroundStyle(Theme.secondary)
                    Text(verbatim: result.time30.map(secondsText) ?? "–")
                        .scaledFont(size: 34, weight: .bold, design: .rounded)
                        .foregroundStyle(Theme.accent)
                        .monospacedDigit()
                        .accessibilityLabel(Text(verbatim: result.time30.map { Spoken.seconds($0) } ?? "–"))
                }
                .accessibilityElement(children: .combine)
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: s.topSpeed).font(.footnote).foregroundStyle(Theme.secondary)
                    Text(verbatim: result.topSpeed.map { Fmt.kmh($0) + " km/h" } ?? "–")
                        .scaledFont(size: 34, weight: .bold, design: .rounded)
                        .monospacedDigit()
                        .accessibilityLabel(Text(verbatim: result.topSpeed.map { Spoken.kmh($0) } ?? "–"))
                    if let from = result.topSpeedFrom, let to = result.topSpeedTo {
                        Text(verbatim: s.fastestSegment(Fmt.number(from, digits: 0), Fmt.number(to, digits: 0)))
                            .font(.caption)
                            .foregroundStyle(Theme.secondary)
                    }
                }
            }
            Label {
                Text(verbatim: result.startSource == .watch ? s.startFromWatch : result.startSource == .video ? s.startFromVideo : s.startNone)
            } icon: {
                Image(systemName: result.startSource == .watch ? "applewatch" : "video")
            }
            .font(.footnote)
            .foregroundStyle(Theme.secondary)
            if test.approximateTiming == true {
                Text(verbatim: s.approximateTiming).font(.caption).foregroundStyle(Theme.heart)
            }
            if let note = test.watchNote, note != .used {
                Text(verbatim: s.watchNote(note)).font(.caption).foregroundStyle(Theme.secondary)
            } else if model.watchStartPending(test) {
                Text(verbatim: s.watchPending).font(.caption).foregroundStyle(Theme.secondary)
            }
            Divider()
            SplitTable(result: result)
            if let decision = model.mssDecision(for: test) {
                Label { Text(verbatim: s.mss(decision)) } icon: {
                    Image(systemName: decision == .counts ? "checkmark.circle" : "info.circle")
                }
                .font(.footnote)
                .foregroundStyle(decision == .counts ? Theme.accent : Theme.secondary)
            }
        }
    }
}

struct SplitTable: View {
    let result: SprintResult
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        if typeSize.isAccessibilitySize {
            list
        } else {
            table
        }
    }

    /// At accessibility sizes four columns would split the numbers: one block per marker instead.
    private var list: some View {
        let s = L10n.video
        return VStack(alignment: .leading, spacing: 10) {
            ForEach(Array(result.splits.enumerated()), id: \.offset) { _, split in
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: Fmt.number(split.distance, digits: 0) + " m").font(.headline)
                        .accessibilityLabel(Text(verbatim: "\(s.marker) \(Spoken.meters(split.distance))"))
                    Text(verbatim: "\(s.time) " + (split.time.map(secondsText) ?? "–"))
                        .accessibilityLabel(Text(verbatim: "\(s.time) \(split.time.map { Spoken.seconds($0) } ?? "–")"))
                    Text(verbatim: "\(s.segment) " + secondsText(split.segmentTime))
                        .accessibilityLabel(Text(verbatim: "\(s.segment) \(Spoken.seconds(split.segmentTime))"))
                    Text(verbatim: Fmt.kmh(split.segmentSpeed) + " km/h")
                        .accessibilityLabel(Text(verbatim: Spoken.kmh(split.segmentSpeed)))
                }
                .font(.subheadline.monospacedDigit())
                .accessibilityElement(children: .combine)
            }
        }
    }

    private var table: some View {
        let s = L10n.video
        return Grid(alignment: .leading, horizontalSpacing: 12, verticalSpacing: 6) {
            GridRow {
                Text(verbatim: s.marker).accessibilityHidden(true)
                Text(verbatim: s.time).gridColumnAlignment(.trailing).accessibilityHidden(true)
                Text(verbatim: s.segment).gridColumnAlignment(.trailing).accessibilityHidden(true)
                Text(verbatim: "km/h").gridColumnAlignment(.trailing).accessibilityHidden(true)
            }
            .font(.caption.weight(.semibold))
            .foregroundStyle(Theme.secondary)
            ForEach(Array(result.splits.enumerated()), id: \.offset) { _, split in
                GridRow {
                    Text(verbatim: Fmt.number(split.distance, digits: 0) + " m")
                        .accessibilityLabel(Text(verbatim: "\(s.marker) \(Spoken.meters(split.distance))"))
                    Text(verbatim: split.time.map(secondsText) ?? "–")
                        .accessibilityLabel(Text(verbatim: "\(s.time) \(split.time.map { Spoken.seconds($0) } ?? "–")"))
                    Text(verbatim: secondsText(split.segmentTime))
                        .accessibilityLabel(Text(verbatim: "\(s.segment) \(Spoken.seconds(split.segmentTime))"))
                    Text(verbatim: Fmt.kmh(split.segmentSpeed))
                        .accessibilityLabel(Text(verbatim: Spoken.kmh(split.segmentSpeed)))
                }
                .font(.subheadline.monospacedDigit())
            }
        }
    }
}

struct SprintProfileCard: View {
    @Environment(AppModel.self) private var model
    let test: SprintTest
    let result: SprintResult

    private var airSource: AttributedString? {
        guard test.temperatureC != nil, let source = model.sprintWeatherSource(test) else { return nil }
        let w = L10n.weather
        return w.linked("\(WeatherStrings.degrees(test.airTemperatureC)) · \(w.from(w.sourceName(source)))", source: source)
    }

    var body: some View {
        let s = L10n.video
        Card {
            HStack {
                Text(verbatim: s.profileTitle).font(.headline)
                if result.profile != nil, result.profileApproximate {
                    Text(verbatim: s.approximate)
                        .font(.caption2.bold())
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .overlay(RoundedRectangle(cornerRadius: 6).stroke(Theme.heart))
                        .foregroundStyle(Theme.heart)
                }
                Spacer()
            }
            if let profile = result.profile {
                // Newtons and watts need the player's own mass; without one (under 18) only per kg.
                let massGiven = test.bodyMassKg != nil
                ProfileRow(label: s.f0, value: Fmt.number(profile.f0PerKg, digits: 1) + " N/kg",
                           detail: massGiven ? Fmt.number(profile.f0, digits: 0) + " N" : nil)
                ProfileRow(label: s.v0, value: Fmt.number(profile.v0, digits: 2) + " m/s", detail: Fmt.kmh(profile.v0) + " km/h")
                ProfileRow(label: s.pmax, value: Fmt.number(profile.pmaxPerKg, digits: 1) + " W/kg",
                           detail: massGiven ? Fmt.number(profile.pmax, digits: 0) + " W" : nil)
                ProfileRow(label: s.slope, value: Fmt.number(profile.slopePerKg, digits: 2), detail: nil)
                ProfileRow(label: s.vmax, value: Fmt.kmh(profile.vmax) + " km/h", detail: "τ " + Fmt.number(profile.tau, digits: 2) + " s")
                if result.profileApproximate {
                    Text(verbatim: s.approximateNote).font(.footnote).foregroundStyle(Theme.secondary)
                }
                HStack {
                    Spacer()
                    InfoTextButton(title: s.profileTitle, lines: [s.air(test)], source: airSource)
                        .padding(.vertical, -10)
                }
            } else {
                Text(verbatim: s.profileMissing).font(.subheadline).foregroundStyle(Theme.secondary)
            }
        }
    }
}

struct ProfileRow: View {
    let label: String
    let value: String
    let detail: String?

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(verbatim: label).font(.subheadline)
            Spacer()
            if let detail {
                Text(verbatim: detail).font(.caption).foregroundStyle(Theme.secondary).monospacedDigit()
            }
            Text(verbatim: value).font(.subheadline.bold()).monospacedDigit()
        }
    }
}

struct SprintTrendCard: View {
    let tests: [SprintTest]

    var body: some View {
        let s = L10n.video
        let points = tests.compactMap { test in test.result?.time30.map { (date: test.date, seconds: $0) } }
        Card {
            Text(verbatim: s.trendTitle).font(.headline)
            if let comparison = SprintTrend.compare(tests, calendar: .current) {
                if let verdict = comparison.timeVerdict, let change = comparison.timeChangePercent {
                    Text(verbatim: s.timeTrend.labelled(s.verdict(verdict) + " · " + VideoTestStrings.signedPercent(change)))
                        .font(.subheadline.weight(.semibold))
                }
                if let verdict = comparison.speedVerdict, let change = comparison.speedChangePercent {
                    Text(verbatim: s.speedTrend.labelled(s.verdict(verdict) + " · " + VideoTestStrings.signedPercent(change)))
                        .font(.subheadline.weight(.semibold))
                }
                Text(verbatim: s.baselineNote(comparison.baselineTests)).font(.footnote).foregroundStyle(Theme.secondary)
            } else {
                Text(verbatim: s.needsMore).font(.subheadline).foregroundStyle(Theme.secondary)
            }
            if points.count >= 2 {
                Chart {
                    ForEach(Array(points.enumerated()), id: \.offset) { _, point in
                        LineMark(x: .value("Date", point.date), y: .value("s", point.seconds)).foregroundStyle(Theme.accent)
                            .accessibilityHidden(true)
                        PointMark(x: .value("Date", point.date), y: .value("s", point.seconds))
                            .foregroundStyle(Theme.accent)
                            .accessibilityLabel(Text(verbatim: Fmt.day(point.date)))
                            .accessibilityValue(Text(verbatim: Spoken.seconds(point.seconds)))
                            .annotation(position: .top) {
                                Text(verbatim: Fmt.number(point.seconds, digits: 2)).font(.caption2).foregroundStyle(Theme.secondary)
                            }
                    }
                }
                .chartYScale(domain: .automatic(includesZero: false))
                .frame(height: 140)
            }
        }
    }
}

struct SprintHistoryRow: View {
    let test: SprintTest

    var body: some View {
        let result = test.result
        HStack {
            Image(systemName: test.startSource == .watch ? "applewatch" : "figure.run").foregroundStyle(Theme.accent).frame(width: 24)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(Fmt.day(test.date)).font(.subheadline.weight(.semibold))
                Text(verbatim: result?.topSpeed.map { Fmt.kmh($0) + " km/h" } ?? "–").font(.footnote).foregroundStyle(Theme.secondary)
                    .accessibilityLabel(Text(verbatim: result?.topSpeed.map { Spoken.kmh($0) } ?? "–"))
            }
            Spacer()
            Text(verbatim: result?.time30.map(secondsText) ?? "–").font(.subheadline.bold()).monospacedDigit()
                .accessibilityLabel(Text(verbatim: result?.time30.map { Spoken.seconds($0) } ?? "–"))
        }
        .padding(.vertical, 4)
        // Holding the gap before the value opens the menu too.
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("video.sprintRow")
    }
}

/// Top view: the markers on the running line, the phone side-on with its view.
struct SprintSetupDiagram: View {
    let setup: SprintSetup
    let spacing: Double
    /// Metres from the line, when the camera is known.
    let distance: Double?

    var body: some View {
        Canvas { context, size in
            let inset: CGFloat = 16
            let laneY: CGFloat = 22
            let width = size.width - 2 * inset
            func x(_ meters: Double) -> CGFloat { inset + width * CGFloat(meters / SprintTest.lengthMeters) }
            var lane = Path()
            lane.move(to: CGPoint(x: x(0), y: laneY))
            lane.addLine(to: CGPoint(x: x(SprintTest.lengthMeters), y: laneY))
            context.stroke(lane, with: .color(Theme.secondary), style: StrokeStyle(lineWidth: 1, dash: [4, 4]))
            let seen = Set(SprintTest.markers(setup: setup, spacing: spacing))
            for marker in SprintTest.markers(setup: .wholeRun, spacing: spacing) {
                let visible = seen.contains(marker)
                let real = marker == seen.min() || marker == seen.max()
                let size = real ? CGSize(width: 10, height: 10) : CGSize(width: 2, height: 8)
                context.fill(Path(ellipseIn: CGRect(x: x(marker) - size.width / 2, y: laneY - size.height / 2,
                                                    width: size.width, height: size.height)),
                             with: .color(visible ? Theme.accent : Theme.divider))
            }
            let phoneX = x(SprintPlacement.standAt(setup))
            let phoneY = size.height - 26
            var view = Path()
            let span = SprintPlacement.span(setup) * 1.1 / 2
            view.move(to: CGPoint(x: phoneX, y: phoneY))
            view.addLine(to: CGPoint(x: x(SprintPlacement.standAt(setup) - span), y: laneY))
            view.addLine(to: CGPoint(x: x(SprintPlacement.standAt(setup) + span), y: laneY))
            view.closeSubpath()
            context.fill(view, with: .color(Theme.accent.opacity(0.1)))
            context.fill(Path(roundedRect: CGRect(x: phoneX - 10, y: phoneY - 4, width: 20, height: 10), cornerRadius: 2),
                         with: .color(Theme.text))
        }
        .frame(height: 96)
        .overlay(alignment: .top) {
            HStack {
                Text(verbatim: "0 m")
                Spacer()
                Text(verbatim: "15 m")
                Spacer()
                Text(verbatim: "30 m")
            }
            .font(.caption2)
            .foregroundStyle(Theme.secondary)
            .padding(.horizontal, 4)
        }
        .overlay(alignment: .bottom) {
            if let distance {
                Text(verbatim: Fmt.number(distance, digits: 1) + " m").font(.caption2.bold()).foregroundStyle(Theme.secondary)
            }
        }
        .accessibilityHidden(true)
    }
}

// MARK: Capture

struct SprintClip {
    var url: URL
    var info: VideoInfo
    var recordingStart: Date
    /// Chosen from the library rather than filmed here.
    var imported = false

    /// Set for a clip under 100 fps: how far one frame can move a time.
    var frameRateNote: String? {
        guard info.fps > 0, info.fps < SprintChecks.minimumFPS else { return nil }
        return L10n.video.clipFrameRate(Int(info.fps.rounded()), Fmt.number(1 / info.fps, digits: 3))
    }
}

struct SprintDraft {
    var test: SprintTest
    var clip: SprintClip
    /// Where the clap scrubber opens, video seconds.
    var clapCandidate: Double?
}

/// A movie from the photo library, copied to the temporary folder under the camera clips' name, so
/// it is deleted like one. The picker needs no photo permission.
struct PickedVideo: Transferable {
    let url: URL

    static var transferRepresentation: some TransferRepresentation {
        FileRepresentation(contentType: .movie) { video in
            SentTransferredFile(video.url)
        } importing: { received in
            let suffix = received.file.pathExtension.isEmpty ? "mov" : received.file.pathExtension
            let url = FileManager.default.temporaryDirectory
                .appendingPathComponent("\(TemporaryExports.cameraClipPrefix)\(UUID().uuidString).\(suffix)")
            try FileManager.default.copyItem(at: received.file, to: url)
            return PickedVideo(url: url)
        }
    }
}

/// Setup → camera or a chosen video → place the markers → analysis on the phone → check (and mark
/// the clap) → save.
struct SprintCaptureFlow: View {
    enum Stage {
        case setup, camera, loading, markers(SprintClip), analyzing(String), review(SprintDraft)
        /// With the clip when the markers can be adjusted and tried again.
        case failed(SprintClip?, String)
    }

    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @State private var camera = HighSpeedCamera()
    @State private var stage = Stage.setup
    @State private var setup = SprintSetup.wholeRun
    @State private var spacing = 5.0
    @State private var wearingWatch = false
    /// `nil` under 18: no kilograms are shown or asked for.
    @State private var bodyMass: Double? = SprintTest.defaultBodyMassKg
    @State private var height = SprintTest.defaultHeightM
    @State private var clipURL: URL?
    @State private var markers = SprintMarkers(width: 1920, height: 1080, setup: .wholeRun)
    @State private var markerTime = 0.0
    @State private var picking = false
    @State private var picked: PhotosPickerItem?
    @State private var work: Task<Void, Never>?

    var body: some View {
        let s = L10n.video
        NavigationStack {
            Group {
                switch stage {
                case .setup: setupForm
                case .camera: cameraScreen
                case .loading: progress(s.loadingVideo)
                case .markers(let clip):
                    SprintMarkerEditor(url: clip.url, duration: clip.info.duration, note: clip.frameRateNote,
                                       markers: $markers, time: $markerTime) { analyze(clip) }
                case .analyzing(let text): progress(text)
                case .review(let draft):
                    SprintReviewView(draft: draft, wearingWatch: wearingWatch, onSave: save, onRetake: retake)
                case .failed(let clip, let message):
                    VStack(spacing: 16) {
                        Image(systemName: "exclamationmark.triangle").font(.largeTitle).foregroundStyle(Theme.heart)
                        Text(verbatim: message).multilineTextAlignment(.center)
                        if let clip {
                            Button { stage = .markers(clip) } label: { Text(verbatim: s.adjustMarkers).bold() }
                                .buttonStyle(.action(.primary))
                        }
                        Button(action: retake) { Text(verbatim: s.retake).bold() }.buttonStyle(.action(.secondary))
                    }
                    .padding(24)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            }
            .background(Theme.background)
            .navigationTitle(s.sprintTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(s.cancel) { close() }
                }
            }
        }
        // On the whole flow, not on the setup form: the form goes away as soon as a video is chosen, while the picker is still
        // closing, and a picker that loses the view that opened it can close this screen too.
        .photosPicker(isPresented: $picking, selection: $picked, matching: .videos, preferredItemEncoding: .current)
        .onAppear {
            bodyMass = SprintTest.setupBodyMass(isMinor: model.isBodyMinor, scaleKg: model.latestBodyMassKg,
                                                previousTestKg: model.videoTests.sprints.last?.bodyMassKg)
            height = model.videoTests.sprints.last?.heightM ?? SprintTest.defaultHeightM
        }
        .onChange(of: picked) { _, item in
            guard let item else { return }
            picked = nil
            load(item)
        }
        .onDisappear {
            work?.cancel()
            camera.shutDown()
        }
    }

    private func progress(_ text: String) -> some View {
        VStack(spacing: 12) {
            ProgressView()
            Text(verbatim: text).foregroundStyle(Theme.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var setupForm: some View {
        let s = L10n.video
        return Form {
            Section {
                Picker(selection: $setup) {
                    Text(verbatim: s.setupWholeRun).tag(SprintSetup.wholeRun)
                    Text(verbatim: s.setupFinishZone).tag(SprintSetup.finishZone)
                } label: {
                    Text(verbatim: s.setupWholeRun)
                }
                .pickerStyle(.segmented)
                Text(verbatim: setup == .wholeRun ? s.setupWholeRunDetail : s.setupFinishZoneDetail)
                    .font(.footnote)
                    .foregroundStyle(Theme.secondary)
                Label { Text(verbatim: L10n.technique.setupNote) } icon: { Image(systemName: "figure.run") }
                    .font(.footnote)
                    .foregroundStyle(setup == .finishZone ? Theme.accent : Theme.secondary)
                SprintSetupDiagram(setup: setup, spacing: spacing, distance: nil)
            }
            Section {
                Picker(selection: $spacing) {
                    Text(verbatim: "5 m").tag(5.0)
                    Text(verbatim: "10 m").tag(10.0)
                } label: {
                    Text(verbatim: s.markersEvery)
                }
                .pickerStyle(.segmented)
                if spacing > 5, setup == .wholeRun {
                    Text(verbatim: s.profileNeeds5).font(.footnote).foregroundStyle(Theme.secondary)
                }
            } header: {
                Text(verbatim: s.markersEvery)
            } footer: {
                Text(verbatim: s.markerSteps)
            }
            Section {
                Toggle(isOn: $wearingWatch) { Text(verbatim: s.wearingWatch) }
                Text(verbatim: s.wearingWatchDetail).font(.footnote).foregroundStyle(Theme.secondary)
                if setup == .finishZone, !wearingWatch {
                    Text(verbatim: s.finishZoneNeedsWatch).font(.footnote).foregroundStyle(Theme.heart)
                }
            }
            Section {
                if let mass = bodyMass {
                    Stepper(value: Binding(get: { mass }, set: { bodyMass = $0 }), in: 35...140, step: 1) {
                        LabeledContent { Text(verbatim: Fmt.number(mass, digits: 0) + " kg") } label: { Text(verbatim: s.bodyMass) }
                    }
                }
                Stepper(value: $height, in: 1.4...2.15, step: 0.01) {
                    LabeledContent { Text(verbatim: Fmt.number(height, digits: 2) + " m") } label: { Text(verbatim: s.height) }
                }
            } footer: {
                Text(verbatim: s.airNote)
            }
            Section {
                Button {
                    stage = .camera
                    Task { if !model.demo { await camera.prepare(widestView: true) } }
                } label: {
                    Text(verbatim: s.next).bold().frame(maxWidth: .infinity)
                }
            }
            Section {
                Button { picking = true } label: {
                    Label { Text(verbatim: s.chooseVideo) } icon: { Image(systemName: "photo.on.rectangle") }
                        .frame(maxWidth: .infinity)
                }
            } footer: {
                Text(verbatim: s.chooseVideoHint)
            }
        }
        .scrollContentBackground(.hidden)
    }

    private var cameraScreen: some View {
        let s = L10n.video
        let distance = SprintPlacement.distance(fieldOfViewDegrees: camera.fieldOfView, setup: setup)
        let place = distance.map { Fmt.number($0, digits: 1) } ?? "–"
        return VStack(spacing: 12) {
            ZStack {
                Color.black
                switch camera.status {
                case .ready, .recording: CameraPreview(camera: camera)
                case .denied: CameraUnavailableView(denied: true).background(Theme.background)
                case .idle where !model.demo: ProgressView().tint(.white)
                default: CameraUnavailableView(denied: false).background(Theme.background)
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: Corner.row, style: .continuous))
            VStack(alignment: .leading, spacing: 6) {
                Text(verbatim: setup == .wholeRun ? s.placeWholeRun(place) : s.placeFinishZone(place)).font(.subheadline)
                Text(verbatim: s.landscapeHint + " " + s.levelHint).font(.footnote).foregroundStyle(Theme.secondary)
                Text(verbatim: s.startHint).font(.footnote).foregroundStyle(Theme.secondary)
                if camera.fps > 0, camera.fps < 120 {
                    Text(verbatim: s.lowFrameRate(Int(camera.fps))).font(.footnote).foregroundStyle(Theme.heart)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            if camera.status == .recording {
                Button { camera.stopRecording() } label: {
                    Label { Text(verbatim: s.stop) } icon: { Image(systemName: "stop.circle") }
                        .font(.headline)
                        .frame(maxWidth: .infinity, minHeight: 44)
                }
                .buttonStyle(.action(.heart))
            } else {
                Button(action: record) {
                    Label { Text(verbatim: s.record) } icon: { Image(systemName: "record.circle") }
                        .font(.headline)
                        .frame(maxWidth: .infinity, minHeight: 44)
                }
                .buttonStyle(.action(.heart))
                .disabled(camera.status != .ready)
            }
        }
        .padding(16)
    }

    private func record() {
        TestBeep.go()
        camera.startRecording(maxSeconds: 60) { url in
            guard let url else { return }
            clipURL = url
            let start = camera.recordingStart ?? Date()
            Task {
                guard let info = try? await VideoPoseReader.info(url) else {
                    stage = .failed(nil, L10n.video.videoUnreadable)
                    return
                }
                placeMarkers(SprintClip(url: url, info: info, recordingStart: start))
            }
        }
    }

    private func load(_ item: PhotosPickerItem) {
        stage = .loading
        work = Task {
            let video = try? await item.loadTransferable(type: PickedVideo.self)
            // Closed while the video was still loading.
            guard !Task.isCancelled else {
                VideoPoseReader.delete(video?.url)
                return
            }
            // The markers come only after the picker is gone.
            while picking, !Task.isCancelled { try? await Task.sleep(for: .milliseconds(50)) }
            clipURL = video?.url
            guard let url = video?.url, let info = try? await VideoPoseReader.info(url) else {
                stage = .failed(nil, L10n.video.videoUnreadable)
                return
            }
            let date = await VideoPoseReader.recordingDate(url) ?? Date()
            placeMarkers(SprintClip(url: url, info: info, recordingStart: date, imported: true))
        }
    }

    private func placeMarkers(_ clip: SprintClip) {
        markers = SprintMarkers(width: Double(clip.info.size.width), height: Double(clip.info.size.height), setup: setup)
        markerTime = min(0.2, clip.info.duration / 2)
        stage = .markers(clip)
    }

    /// First who ran the whole lane, from the movement alone; then the body pose along that path.
    private func analyze(_ clip: SprintClip) {
        let s = L10n.video
        let from = markers.distance(.first), to = markers.distance(.last)
        guard let lane = markers.lane, let band = LaneBand(lane: lane, from: from, to: to, width: markers.width) else {
            stage = .failed(clip, s.markersOutOfOrder)
            return
        }
        stage = .analyzing(s.findingRun)
        let distances = SprintTest.markers(setup: setup, spacing: spacing)
        let chosen = (setup: self.setup, spacing: self.spacing, watch: self.wearingWatch, mass: self.bodyMass, height: self.height)
        work = Task {
            let info = clip.info
            let ppm = lane.pixelsPerMeter
            let motion = (try? await VideoPoseReader.laneMotion(clip.url, info: info, band: band)) ?? []
            let found = await Task.detached { LaneMotion.find(motion, band: band, from: from, to: to) }.value
            guard !Task.isCancelled else { return }
            guard let run = found else {
                stage = .failed(clip, s.noRunner)
                return
            }
            let crop = CGFloat(max(256, 4.5 * ppm))
            let focus: @Sendable (Double) -> CGPoint = { time in
                let torso = PersonTracker.expectedTorso(run, lane: lane, at: time)
                return CGPoint(x: torso.x, y: torso.y)
            }
            var clap: Double?
            if chosen.watch, run.window.lowerBound > 0.5 {
                let before = max(0, run.window.lowerBound - 20)...run.window.lowerBound
                let coarseStride = max(1, Int((info.fps / 30).rounded()))
                let coarse = (try? await VideoPoseReader.poses(clip.url, info: info, range: before, stride: coarseStride,
                                                                focus: focus, cropSide: crop)) ?? []
                let gaps = coarse.map { $0.body(nearest: focus($0.time))?.wristGap }
                clap = SprintDetector.clapCandidate(wristGaps: gaps, times: coarse.map(\.time), before: run.window.lowerBound)
            }

            stage = .analyzing(s.analyzingRun)
            let fineStride = info.fps > 180 ? 2 : 1
            let fineFPS = info.fps / Double(fineStride)
            let range = max(0, run.window.lowerBound - 2.5)...min(info.duration, run.window.upperBound + 0.5)
            // Where the pose fails altogether the moving shape still times the run.
            let fine = (try? await VideoPoseReader.poses(clip.url, info: info, range: range, stride: fineStride,
                                                          focus: focus, cropSide: crop)) ?? []
            guard !Task.isCancelled else { return }
            let track = PersonTracker.track(fine.map(\.torsoPoints), times: fine.map(\.time), run: run, lane: lane, fps: fineFPS)
            let positions = SprintDetector.positions(track, lane: lane)
            let clock = FrameClock(times: fine.map(\.time), fps: fineFPS)
            let videoStart = chosen.setup == .wholeRun ? SprintDetector.movementOnset(positions: positions, clock: clock) : nil
            let body = SprintDetector.crossings(positions: positions, clock: clock, markers: distances, after: videoStart)
            let shape = run.crossings(markers: distances).map { time in time.flatMap { $0 > (videoStart ?? -1) ? $0 : nil } }
            var test = SprintTest(date: clip.recordingStart, setup: chosen.setup, spacing: chosen.spacing, fps: info.fps, gates: [],
                                  videoStart: videoStart, bodyMassKg: chosen.mass, heightM: chosen.height)
            test.setGates(distances: distances, body: body, motion: shape)
            guard test.result != nil else {
                stage = .failed(clip, s.resultImplausible)
                return
            }
            let samples = Array(zip(fine, track)).compactMap { frame, point in
                point.flatMap { frame.body(at: $0) }.map { $0.poseSample(time: frame.time) }
            }
            var technique = await Self.technique(clip: clip, lane: lane, gates: test.gates, samples: samples, fps: fineFPS,
                                                 crop: crop, resume: Array(zip(fine, track)))
            if let lean = TechniqueAnalyzer.startLean(samples, lane: lane) { technique.add(lean) }
            test.technique = technique
            guard !Task.isCancelled else { return }
            stage = .review(SprintDraft(test: test, clip: clip, clapCandidate: clap))
        }
    }

    /// Technique hints read the 20–30 m zone again at the full frame rate when the run pass skipped
    /// frames: around touchdown the shin turns several degrees per 120 fps frame [Inferred].
    private static func technique(clip: SprintClip, lane: LaneMapping, gates: [SprintGateTime], samples: [PoseSample], fps: Double,
                                  crop: CGFloat, resume: [(PoseFrame, ImagePoint?)]) async -> SprintTechnique {
        let info = clip.info
        let quick = TechniqueAnalyzer.analyze(samples, fps: fps, lane: lane)
        if quick.notice == .runnerTooSmall || quick.notice == .zoneNotSeen { return quick }
        let times = gates.reduce(into: [Double: Double]()) { result, gate in result[gate.distance] = gate.time }
        guard info.fps > fps + 1, let entry = times[TechniqueAnalyzer.zone.lowerBound],
              let exit = times[TechniqueAnalyzer.zone.upperBound], exit > entry else { return quick }
        let range = max(0, entry - 0.4)...min(info.duration, exit + 0.4)
        guard let from = resume.last(where: { $0.0.time <= range.lowerBound && $0.1 != nil })?.1,
              let full = try? await VideoPoseReader.poses(clip.url, info: info, range: range, stride: 1,
                                                          follow: CGPoint(x: from.x, y: from.y), cropSide: crop),
              !full.isEmpty else { return quick }
        let ppm = lane.pixelsPerMeter
        let track = PersonTracker.track(full.map(\.torsoPoints), near: from, maxStep: 12 / info.fps * ppm * 1.5 + 10)
        let fullSamples = Array(zip(full, track)).compactMap { frame, point in
            point.flatMap { frame.body(at: $0) }.map { $0.poseSample(time: frame.time) }
        }
        return TechniqueAnalyzer.analyze(fullSamples, fps: info.fps, lane: lane)
    }

    private func save(_ test: SprintTest) {
        model.saveSprintTest(test)
        VideoPoseReader.delete(clipURL)
        clipURL = nil
        dismiss()
    }

    private func retake() {
        VideoPoseReader.delete(clipURL)
        clipURL = nil
        // Without the camera running, back to the setup with both ways to get a clip.
        stage = camera.status == .ready ? .camera : .setup
    }

    private func close() {
        VideoPoseReader.delete(clipURL)
        dismiss()
    }
}

extension PoseFrame {
    var torsoPoints: [ImagePoint] {
        people.compactMap(\.torso).map { ImagePoint(x: Double($0.x), y: Double($0.y)) }
    }

    func body(nearest point: CGPoint) -> BodyPoints? {
        func away(_ person: BodyPoints) -> CGFloat {
            guard let torso = person.torso else { return .infinity }
            return hypot(torso.x - point.x, torso.y - point.y)
        }
        return people.min { away($0) < away($1) }
    }

    /// The person whose torso is at `point`.
    func body(at point: ImagePoint) -> BodyPoints? {
        people.first { person in
            guard let torso = person.torso else { return false }
            return Double(torso.x) == point.x && Double(torso.y) == point.y
        }
    }
}

/// The analysed run: crossings, the start, the clap for the watch, then save.
struct SprintReviewView: View {
    let draft: SprintDraft
    let wearingWatch: Bool
    let onSave: (SprintTest) -> Void
    let onRetake: () -> Void
    @State private var clapFrame: Int
    @State private var useClap: Bool
    @State private var busy = false
    /// Video seconds of the clap scrubber's first frame.
    private let clapStart: Double

    private static let clapSpan = 1.5

    init(draft: SprintDraft, wearingWatch: Bool, onSave: @escaping (SprintTest) -> Void, onRetake: @escaping () -> Void) {
        self.draft = draft
        self.wearingWatch = wearingWatch
        self.onSave = onSave
        self.onRetake = onRetake
        let scrubber = SprintDetector.clapScrubber(candidate: draft.clapCandidate, videoStart: draft.test.videoStart,
                                                   span: Self.clapSpan, fps: draft.clip.info.fps)
        clapStart = scrubber.start
        _clapFrame = State(initialValue: scrubber.frame)
        _useClap = State(initialValue: wearingWatch)
    }

    var body: some View {
        let s = L10n.video
        let result = draft.test.result
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                if let result {
                    Card {
                        HStack(alignment: .firstTextBaseline) {
                            Text(verbatim: s.time30).font(.footnote).foregroundStyle(Theme.secondary)
                            Spacer()
                            Text(verbatim: result.time30.map(secondsText) ?? "–").font(.title2.bold()).monospacedDigit()
                        }
                        SplitTable(result: result)
                        Text(verbatim: result.startSource == .video ? s.startFromVideo : s.startNone)
                            .font(.footnote)
                            .foregroundStyle(Theme.secondary)
                        if draft.test.approximateTiming == true {
                            Text(verbatim: s.approximateTiming).font(.footnote).foregroundStyle(Theme.heart)
                        }
                    }
                } else {
                    Text(verbatim: s.noRunner).foregroundStyle(Theme.heart)
                }
                if let technique = draft.test.technique {
                    SprintTechniqueCard(test: draft.test, technique: technique, clip: draft.clip)
                }
                ForEach(draft.test.gates.filter { $0.time == nil }, id: \.distance) { gate in
                    Text(verbatim: s.markerMissed(Fmt.number(gate.distance, digits: 0) + " m")).font(.footnote).foregroundStyle(Theme.heart)
                }
                if wearingWatch {
                    Card {
                        Text(verbatim: s.markClap).font(.headline)
                        Text(verbatim: s.clapHint).font(.footnote).foregroundStyle(Theme.secondary)
                        if useClap {
                            FrameScrubber(url: draft.clip.url, fps: draft.clip.info.fps, firstTime: clapStart,
                                          frameCount: max(2, Int(2 * Self.clapSpan * draft.clip.info.fps)), frame: $clapFrame)
                        }
                        Toggle(isOn: Binding(get: { !useClap }, set: { useClap = !$0 })) { Text(verbatim: s.skipClap) }
                            .font(.subheadline)
                    }
                }
                Text(verbatim: s.filmedAt(Int(draft.test.fps.rounded()))).font(.caption).foregroundStyle(Theme.secondary)
                if let note = draft.clip.frameRateNote {
                    Text(verbatim: note).font(.caption).foregroundStyle(Theme.heart)
                }
                // A chosen video is in the library already.
                if !draft.clip.imported {
                    SaveClipButton(url: draft.clip.url, busy: $busy)
                }
                HStack(spacing: 12) {
                    Button(action: onRetake) {
                        Text(verbatim: L10n.video.retake).frame(maxWidth: .infinity, minHeight: 40)
                    }
                    .buttonStyle(.action(.secondary))
                    Button {
                        var test = draft.test
                        if wearingWatch, useClap { test.clapTime = clapStart + Double(clapFrame) / max(1, draft.clip.info.fps) }
                        onSave(test)
                    } label: {
                        Text(verbatim: s.save).bold().frame(maxWidth: .infinity, minHeight: 40)
                    }
                    .buttonStyle(.action(.primary))
                    .disabled(result == nil)
                }
                .disabled(busy)
            }
            .padding(16)
        }
    }
}
