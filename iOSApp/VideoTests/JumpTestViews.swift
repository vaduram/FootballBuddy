import AppCore
import Charts
import SwiftUI

/// Trends → Fitness test → Jump test: the latest best jump, the trend, how to film, history.
struct JumpTestView: View {
    @Environment(AppModel.self) private var model
    @State private var testing = false
    @State private var plus: PlusFeature?

    var body: some View {
        let s = L10n.video
        let tests = model.videoTests.jumps.filter { !model.isDeleting("videoTest", $0.id) }
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                if let latest = tests.last, let best = latest.best {
                    JumpResultCard(test: latest, best: best)
                    if model.allows(.testTrends) { JumpTrendCard(tests: tests) } else { PlusLockedCard(feature: .testTrends) }
                } else {
                    Card {
                        Label { Text(verbatim: s.jumpEmpty) } icon: { Image(systemName: "figure.jumprope") }
                            .foregroundStyle(Theme.secondary)
                    }
                }
                StartTestButton(title: s.startJump) {
                    // The first measured test is free.
                    if model.allows(.testTrends) || !tests.contains(where: { $0.best != nil }) { testing = true } else { plus = .testTrends }
                }
                .plusSheet($plus)
                Card {
                    Text(verbatim: s.howToFilm).font(.headline)
                    JumpSetupDiagram()
                    NumberedSteps(steps: s.jumpSteps)
                }
                if tests.count > 1 {
                    Card {
                        Text(verbatim: s.history).font(.headline)
                        ForEach(tests.reversed()) { test in
                            JumpHistoryRow(test: test)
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
                        InfoTextButton(title: s.jumpTitle, lines: [s.jumpMethod, s.jumpNoise])
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 24)
        }
        .background(Theme.background)
        .navigationTitle(s.jumpTitle)
        .undoBar()
        .fullScreenCover(isPresented: $testing) { JumpCaptureFlow() }
    }
}

struct JumpResultCard: View {
    let test: JumpTest
    let best: JumpTrial

    var body: some View {
        let s = L10n.video
        Card {
            HStack(alignment: .firstTextBaseline) {
                Text(verbatim: s.latest).font(.headline)
                Spacer()
                Text(Fmt.day(test.date)).font(.footnote).foregroundStyle(Theme.secondary)
            }
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(verbatim: Fmt.number(best.heightCm, digits: 1))
                    .scaledFont(size: 40, weight: .bold, design: .rounded)
                    .foregroundStyle(Theme.accent)
                    .monospacedDigit()
                Text(verbatim: "cm").font(.title3.weight(.semibold)).foregroundStyle(Theme.secondary)
                Spacer()
                Text(verbatim: s.best).font(.footnote.weight(.semibold)).foregroundStyle(Theme.secondary)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(verbatim: s.best))
            .accessibilityValue(Text(verbatim: Spoken.centimeters(best.heightCm, digits: 1)))
            HStack(spacing: 8) {
                ForEach(Array(test.trials.enumerated()), id: \.offset) { index, trial in
                    VStack(spacing: 2) {
                        Text(verbatim: s.jumpNumber(index + 1)).font(.caption2).foregroundStyle(Theme.secondary)
                        Text(verbatim: trial.isPlausible ? Fmt.number(trial.heightCm, digits: 1) : "–")
                            .font(.subheadline.weight(trial.id == best.id ? .bold : .regular))
                            .monospacedDigit()
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 6)
                    .background(trial.id == best.id ? Theme.accent.opacity(0.15) : Color.clear, in: RoundedRectangle(cornerRadius: 8))
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(Text(verbatim: s.jumpNumber(index + 1)))
                    .accessibilityValue(Text(verbatim: (trial.isPlausible ? Spoken.centimeters(trial.heightCm, digits: 1) : "–")
                        + (trial.id == best.id ? ", " + s.best : "")))
                }
            }
            Text(verbatim: s.flightTime(Fmt.number(best.flightTime, digits: 3)) + " · " + s.filmedAt(Int(best.fps.rounded())))
                .font(.footnote)
                .foregroundStyle(Theme.secondary)
            Text(verbatim: s.frameResolution(Fmt.number(best.frameResolutionCm, digits: 1)))
                .font(.caption)
                .foregroundStyle(Theme.secondary)
        }
    }
}

struct JumpTrendCard: View {
    let tests: [JumpTest]

    var body: some View {
        let s = L10n.video
        let points = tests.compactMap { test in test.bestHeightCm.map { (date: test.date, cm: $0) } }
        Card {
            Text(verbatim: s.trendTitle).font(.headline)
            if let comparison = JumpTrend.compare(tests, calendar: .current) {
                Text(verbatim: s.verdict(comparison.verdict) + " · " + VideoTestStrings.signedPercent(comparison.changePercent))
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(comparison.verdict == .worse ? Theme.heart : Theme.text)
                Text(verbatim: s.baselineNote(comparison.baselineTests)).font(.footnote).foregroundStyle(Theme.secondary)
            } else {
                Text(verbatim: s.needsMore).font(.subheadline).foregroundStyle(Theme.secondary)
            }
            if points.count >= 2 {
                Chart {
                    ForEach(Array(points.enumerated()), id: \.offset) { _, point in
                        LineMark(x: .value("Date", point.date), y: .value("cm", point.cm)).foregroundStyle(Theme.accent)
                            .accessibilityHidden(true)
                        PointMark(x: .value("Date", point.date), y: .value("cm", point.cm))
                            .foregroundStyle(Theme.accent)
                            .accessibilityLabel(Text(verbatim: Fmt.day(point.date)))
                            .accessibilityValue(Text(verbatim: Spoken.centimeters(point.cm, digits: 1)))
                            .annotation(position: .top) {
                                Text(verbatim: Fmt.number(point.cm, digits: 1)).font(.caption2).foregroundStyle(Theme.secondary)
                            }
                    }
                }
                .chartYScale(domain: .automatic(includesZero: false))
                .frame(height: 140)
            }
        }
    }
}

struct JumpHistoryRow: View {
    let test: JumpTest

    var body: some View {
        HStack {
            Image(systemName: "figure.jumprope").foregroundStyle(Theme.accent).frame(width: 24)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(Fmt.day(test.date)).font(.subheadline.weight(.semibold))
                Text(verbatim: test.trials.filter(\.isPlausible).map { Fmt.number($0.heightCm, digits: 1) }.joined(separator: " · "))
                    .font(.footnote)
                    .foregroundStyle(Theme.secondary)
            }
            Spacer()
            Text(verbatim: test.bestHeightCm.map { Fmt.number($0, digits: 1) + " cm" } ?? "–").font(.subheadline.bold()).monospacedDigit()
                .accessibilityLabel(Text(verbatim: test.bestHeightCm.map { Spoken.centimeters($0, digits: 1) } ?? "–"))
        }
        .padding(.vertical, 4)
        // Holding the gap before the value opens the menu too.
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("video.jumpRow")
    }
}

/// Side view: the phone low on the ground 2–3 m away, the whole body and the feet in the picture.
struct JumpSetupDiagram: View {
    var body: some View {
        Canvas { context, size in
            let ground = size.height - 14
            var line = Path()
            line.move(to: CGPoint(x: 8, y: ground))
            line.addLine(to: CGPoint(x: size.width - 8, y: ground))
            context.stroke(line, with: .color(Theme.secondary), lineWidth: 1)
            // Phone on the ground, its view cone towards the player.
            let phone = CGRect(x: 18, y: ground - 22, width: 10, height: 20)
            context.fill(Path(roundedRect: phone, cornerRadius: 2), with: .color(Theme.text))
            var cone = Path()
            cone.move(to: CGPoint(x: phone.maxX, y: phone.midY))
            cone.addLine(to: CGPoint(x: size.width * 0.72, y: 8))
            cone.addLine(to: CGPoint(x: size.width * 0.72, y: ground))
            cone.closeSubpath()
            context.fill(cone, with: .color(Theme.accent.opacity(0.12)))
            // Player, hands on hips.
            let x = size.width * 0.62
            context.fill(Path(ellipseIn: CGRect(x: x - 7, y: ground - 92, width: 14, height: 14)), with: .color(Theme.accent))
            var figure = Path()
            figure.move(to: CGPoint(x: x, y: ground - 78))
            figure.addLine(to: CGPoint(x: x, y: ground - 44))
            figure.move(to: CGPoint(x: x, y: ground - 44))
            figure.addLine(to: CGPoint(x: x - 8, y: ground - 2))
            figure.move(to: CGPoint(x: x, y: ground - 44))
            figure.addLine(to: CGPoint(x: x + 8, y: ground - 2))
            figure.move(to: CGPoint(x: x, y: ground - 70))
            figure.addLine(to: CGPoint(x: x - 10, y: ground - 58))
            figure.addLine(to: CGPoint(x: x, y: ground - 50))
            context.stroke(figure, with: .color(Theme.accent), style: StrokeStyle(lineWidth: 4, lineCap: .round, lineJoin: .round))
            var arrow = Path()
            arrow.move(to: CGPoint(x: x + 26, y: ground - 40))
            arrow.addLine(to: CGPoint(x: x + 26, y: ground - 88))
            arrow.move(to: CGPoint(x: x + 20, y: ground - 80))
            arrow.addLine(to: CGPoint(x: x + 26, y: ground - 88))
            arrow.addLine(to: CGPoint(x: x + 32, y: ground - 80))
            context.stroke(arrow, with: .color(Theme.secondary), lineWidth: 2)
        }
        .frame(height: 110)
        .overlay(alignment: .bottom) {
            Text(verbatim: "2–3 m").font(.caption2).foregroundStyle(Theme.secondary).offset(y: 2)
        }
        .accessibilityHidden(true)
    }
}

struct NumberedSteps: View {
    let steps: [String]

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            ForEach(Array(steps.enumerated()), id: \.offset) { index, step in
                HStack(alignment: .firstTextBaseline, spacing: 10) {
                    Text(verbatim: "\(index + 1)")
                        .font(.caption.bold())
                        .frame(width: 20, height: 20)
                        .background(Theme.accent.opacity(0.2), in: Circle())
                    Text(verbatim: step).font(.subheadline).fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }
}

struct StartTestButton: View {
    let title: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Label { Text(verbatim: title) } icon: { Image(systemName: "video.fill") }
                .font(.headline)
                .frame(maxWidth: .infinity, minHeight: 44)
        }
        .buttonStyle(.action(.primary))
    }
}

// MARK: Capture

struct JumpClip {
    var url: URL
    var fps: Double
    var firstTime: Double
    var frameCount: Int
    var detection: JumpDetection?
    /// The frames' own video times; `nil` when the clip could not be read.
    var times: [Double]?
}

/// Three jumps: countdown, 4 s of slow motion, analysis on the phone, check the frames, next jump.
struct JumpCaptureFlow: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @State private var camera = HighSpeedCamera()
    @State private var trials: [JumpTrial] = []
    @State private var countdown: Int?
    @State private var analyzing = false
    @State private var clip: JumpClip?
    /// The test is saved; Finish stays on screen while the cover slides away and must not save it again.
    @State private var saved = false
    /// The countdown or the analysis still running; Cancel stops it.
    @State private var pending: Task<Void, Never>?

    var body: some View {
        let s = L10n.video
        NavigationStack {
            Group {
                if let clip {
                    JumpReviewView(clip: clip, onUse: use, onRetake: retake)
                } else if analyzing {
                    VStack(spacing: 12) {
                        ProgressView()
                        Text(verbatim: s.analyzing).foregroundStyle(Theme.secondary)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    cameraScreen
                }
            }
            .background(Theme.background)
            .navigationTitle(s.jumpOf(min(trials.count + 1, JumpTest.trialsPerTest), JumpTest.trialsPerTest))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(s.cancel) { close() }
                }
                if !trials.isEmpty, clip == nil {
                    ToolbarItem(placement: .confirmationAction) {
                        Button(s.finish) { finish() }.bold()
                    }
                }
            }
        }
        .task {
            if !model.demo { await camera.prepare(widestView: false) }
        }
        .onDisappear {
            pending?.cancel()
            camera.shutDown()
        }
    }

    private var cameraScreen: some View {
        let s = L10n.video
        return VStack(spacing: 14) {
            ZStack {
                Color.black
                switch camera.status {
                case .ready, .recording: CameraPreview(camera: camera)
                case .denied: CameraUnavailableView(denied: true).background(Theme.background)
                case .idle where !model.demo: ProgressView().tint(.white)
                default: CameraUnavailableView(denied: false).background(Theme.background)
                }
                if let countdown {
                    Text(verbatim: countdown > 0 ? s.countdown(countdown) : s.jumpNow)
                        .font(.largeTitle.bold())
                        .padding(.horizontal, 20)
                        .padding(.vertical, 10)
                        .background(.ultraThinMaterial, in: Capsule())
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: Corner.row, style: .continuous))
            if camera.fps > 0, camera.fps < 120 {
                Text(verbatim: s.lowFrameRate(Int(camera.fps))).font(.footnote).foregroundStyle(Theme.heart)
            }
            Text(verbatim: s.jumpSteps[1]).font(.footnote).foregroundStyle(Theme.secondary)
            Button(action: record) {
                Label { Text(verbatim: s.record) } icon: { Image(systemName: "record.circle") }
                    .font(.headline)
                    .frame(maxWidth: .infinity, minHeight: 44)
            }
            .buttonStyle(.action(.heart))
            .disabled(camera.status != .ready || countdown != nil)
        }
        .padding(16)
    }

    /// Five seconds to walk into place, a beep, then four seconds of recording.
    private func record() {
        pending = Task {
            for left in stride(from: 5, through: 1, by: -1) {
                countdown = left
                TestBeep.tick()
                try? await Task.sleep(nanoseconds: 1_000_000_000)
                if Task.isCancelled { return }
            }
            countdown = 0
            TestBeep.go()
            camera.startRecording(maxSeconds: 4) { url in
                countdown = nil
                if let url { analyze(url) }
            }
        }
    }

    private func analyze(_ url: URL) {
        analyzing = true
        pending = Task {
            var result = JumpClip(url: url, fps: max(1, camera.fps), firstTime: 0, frameCount: max(2, Int(4 * camera.fps)), detection: nil)
            if let info = try? await VideoPoseReader.info(url), let frames = try? await VideoPoseReader.poses(url, info: info), frames.count > 2 {
                let span = (frames.last?.time ?? 0) - (frames.first?.time ?? 0)
                let fps = span > 0 ? Double(frames.count - 1) / span : info.fps
                let bodies = frames.map { frame in
                    frame.people.map { person in
                        JumpBody(hips: person.hips.map { ImagePoint(x: Double($0.x), y: Double($0.y)) },
                                 ankles: person.ankles.map { ImagePoint(x: Double($0.x), y: Double($0.y)) })
                    }
                }
                // The hips move at most about 1.5 picture heights a second.
                let people = JumpSeries.jumper(bodies, maxStep: 1.5 * Double(max(info.size.width, info.size.height)) / fps)
                let ankles = people.map { $0?.ankles }
                let hips = people.map { $0?.hips }
                let series = JumpSeries.heights(ankles: ankles, hips: hips)
                let detection = series.flatMap { JumpFlightDetector.detect(heights: $0.heights, fps: fps, legLength: $0.legLength) }
                result = JumpClip(url: url, fps: fps, firstTime: frames.first?.time ?? 0, frameCount: frames.count, detection: detection,
                                  times: frames.map(\.time))
            }
            if Task.isCancelled {
                VideoPoseReader.delete(url)
                return
            }
            clip = result
            analyzing = false
        }
    }

    private func use(_ trial: JumpTrial) {
        trials.append(trial)
        VideoPoseReader.delete(clip?.url)
        clip = nil
        if trials.count >= JumpTest.trialsPerTest { finish() }
    }

    private func retake() {
        VideoPoseReader.delete(clip?.url)
        clip = nil
    }

    private func finish() {
        guard !saved else { return }
        saved = true
        if !trials.isEmpty { model.saveJumpTest(JumpTest(date: Date(), trials: trials)) }
        dismiss()
    }

    private func close() {
        pending?.cancel()
        VideoPoseReader.delete(clip?.url)
        dismiss()
    }
}

/// Check the detected frames (or set them), see the height, keep or retake.
struct JumpReviewView: View {
    enum Mark: Hashable { case takeOff, landing }

    let clip: JumpClip
    let onUse: (JumpTrial) -> Void
    let onRetake: () -> Void
    @State private var takeOff: Int
    @State private var landing: Int
    @State private var editing = Mark.takeOff
    @State private var moved = false
    @State private var busy = false

    init(clip: JumpClip, onUse: @escaping (JumpTrial) -> Void, onRetake: @escaping () -> Void) {
        self.clip = clip
        self.onUse = onUse
        self.onRetake = onRetake
        let marks = JumpDetection.reviewMarks(clip.detection, frameCount: clip.frameCount)
        _takeOff = State(initialValue: marks.takeOff)
        _landing = State(initialValue: marks.landing)
    }

    var body: some View {
        let s = L10n.video
        let times = clip.times
        let trial = JumpTrial(takeOffFrame: takeOff, landingFrame: landing, fps: clip.fps, source: moved ? .adjusted : .automatic,
                              takeOffTime: times.flatMap { $0.indices.contains(takeOff) ? $0[takeOff] : nil },
                              landingTime: times.flatMap { $0.indices.contains(landing) ? $0[landing] : nil })
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text(verbatim: Fmt.number(trial.heightCm, digits: 1))
                        .scaledFont(size: 40, weight: .bold, design: .rounded)
                        .foregroundStyle(trial.isPlausible ? Theme.accent : Theme.secondary)
                        .monospacedDigit()
                        .accessibilityLabel(Text(verbatim: Spoken.centimeters(trial.heightCm, digits: 1)))
                    Text(verbatim: "cm").font(.title3.weight(.semibold)).foregroundStyle(Theme.secondary)
                        .accessibilityHidden(true)
                    Spacer()
                    Text(verbatim: s.flightTime(Fmt.number(trial.flightTime, digits: 3))).font(.footnote).foregroundStyle(Theme.secondary)
                }
                if clip.detection == nil {
                    Text(verbatim: s.notFound).font(.footnote).foregroundStyle(Theme.heart)
                }
                if clip.detection?.legsBent == true {
                    Text(verbatim: s.legsBent).font(.footnote).foregroundStyle(Theme.heart)
                }
                if !trial.isPlausible {
                    Text(verbatim: s.implausible).font(.footnote).foregroundStyle(Theme.heart)
                }
                Picker(selection: $editing) {
                    Text(verbatim: s.takeOff).tag(Mark.takeOff)
                    Text(verbatim: s.landing).tag(Mark.landing)
                } label: {
                    Text(verbatim: s.takeOff)
                }
                .pickerStyle(.segmented)
                FrameScrubber(url: clip.url, fps: clip.fps, firstTime: clip.firstTime, frameCount: clip.frameCount,
                              times: clip.times, frame: editing == .takeOff ? $takeOff : $landing)
                Text(verbatim: s.adjustHint).font(.footnote).foregroundStyle(Theme.secondary)
                SaveClipButton(url: clip.url, busy: $busy)
                HStack(spacing: 12) {
                    Button(action: onRetake) {
                        Text(verbatim: s.retake).frame(maxWidth: .infinity, minHeight: 40)
                    }
                    .buttonStyle(.action(.secondary))
                    Button { onUse(trial) } label: {
                        Text(verbatim: s.useJump).bold().frame(maxWidth: .infinity, minHeight: 40)
                    }
                    .buttonStyle(.action(.primary))
                    .disabled(!trial.isPlausible)
                }
                .disabled(busy)
            }
            .padding(16)
        }
        .onChange(of: takeOff) { moved = true }
        .onChange(of: landing) { moved = true }
    }
}

/// On the Fitness test page, next to the watch tests: the two camera tests with their latest result.
struct CameraTestsCard: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        let s = L10n.video
        let jump = model.videoTests.jumps.last
        let sprint = model.videoTests.sprints.last
        Card {
            Text(verbatim: s.cameraTests).font(.headline)
            NavigationLink(value: Route.jumpTest) {
                CameraTestRow(symbol: "figure.jumprope", title: s.jumpTitle,
                              spark: !model.allows(.testTrends) ? [] : model.videoTests.jumps.sorted { $0.date < $1.date }.compactMap(\.bestHeightCm).suffix(8).map { $0 }, tint: Theme.accent,
                              detail: jump.flatMap { test in test.bestHeightCm.map { Fmt.day(test.date) + " · " + Fmt.number($0, digits: 1) + " cm" } }
                                  ?? s.jumpSubtitle)
            }
            .buttonStyle(.press)
            Divider()
            NavigationLink(value: Route.sprintTest) {
                CameraTestRow(symbol: "figure.run", title: s.sprintTitle,
                              spark: !model.allows(.testTrends) ? [] : model.videoTests.sprints.sorted { $0.date < $1.date }.compactMap { $0.result?.time30 }.suffix(8).map { -$0 }, // up = faster
                              tint: Theme.seriesB,
                              detail: sprint.flatMap { test in
                                  test.result.map { result in
                                      Fmt.day(test.date) + " · " + (result.time30.map(secondsText) ?? "–") + " · "
                                          + (result.topSpeed.map { Fmt.kmh($0) + " km/h" } ?? "–")
                                  }
                              } ?? s.sprintSubtitle)
            }
            .buttonStyle(.press)
        }
    }
}

struct CameraTestRow: View {
    let symbol: String
    let title: String
    var spark: [Double] = []
    var tint: Color = Theme.accent
    let detail: String

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: symbol).foregroundStyle(tint).frame(width: 24)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: title).font(.subheadline.weight(.semibold))
                Text(verbatim: detail).font(.footnote).foregroundStyle(Theme.secondary)
            }
            Spacer()
            if spark.count >= 2 {
                Sparkline(values: spark, tint: tint).frame(width: 56, height: 28)
            }
            Image(systemName: "chevron.right").font(.footnote.bold()).foregroundStyle(Theme.secondary).accessibilityHidden(true)
        }
        .padding(.vertical, 4)
        .contentShape(Rectangle())
    }
}
