import AppCore
import SwiftUI

struct StartView: View {
    @Environment(WorkoutController.self) private var controller
    @Environment(FitnessTestController.self) private var fitnessTest
    @Environment(GuidedWorkoutController.self) private var guided
    @Environment(KickRecorderController.self) private var kicks
    @Environment(GymWatchController.self) private var gym

    var body: some View {
        TimelineView(.everyMinute) { context in
            content(match: FixtureAutofill.currentMatch(controller.upcomingMatches, now: context.date), now: context.date)
        }
    }

    private func content(match: WatchMatch?, now: Date) -> some View {
        let today = WatchToday.of(guided.catalogue, now: now, calendar: .current, done: WatchDoneStore.load(now: now),
                                  matchNow: match != nil)
        let offered = Set(today.entries.map(\.kind))
        return ScrollView {
            VStack(alignment: .leading, spacing: 8) {
                Text("Football Buddy")
                    .font(.headline)
                    .foregroundStyle(Theme.accent)
                if let match {
                    MatchNowTile(match: match, halves: controller.halves, halfMinutes: controller.halfMinutes) {
                        controller.choose(.match)
                    }
                }
                WatchTodayView(today: today, highlightsFirst: match == nil, now: now)
                if match == nil && !offered.contains(.match) {
                    StartTile(title: "Match", subtitle: "\(controller.halves) × \(controller.halfMinutes) min", symbol: "soccerball", activity: .match) {
                        controller.choose(.match)
                    }
                }
                if !offered.contains(.training) {
                    StartTile(title: "Training", subtitle: "Open session", symbol: "figure.run", activity: .training) {
                        controller.choose(.training)
                    }
                }
                RunTile()
                if !offered.contains(.gym) || gym.offerIsRunning {
                    GymWatchTile()
                }
                if let plan = guided.freshPlan {
                    GuidedPlanTile(plan: plan, highlighted: true) { guided.open(plan) }
                }
                if guided.catalogue?.items.isEmpty == false {
                    Button {
                        guided.openCatalogue()
                    } label: {
                        Label { Text(verbatim: WatchStartStrings.current.allWorkouts) } icon: { Image(systemName: "list.bullet") }
                            .font(.headline)
                            .frame(maxWidth: .infinity, minHeight: 44)
                            .background(Theme.card, in: RoundedRectangle(cornerRadius: 20))
                    }
                    .buttonStyle(.plain)
                }
                HStack(spacing: 10) {
                    StatusDot(title: "GPS", on: controller.capabilities.gps)
                    StatusDot(title: "Heart rate", on: controller.capabilities.heartRate)
                }
                .frame(maxWidth: .infinity)
                .padding(.top, 4)
                Button {
                    controller.openStrap()
                } label: {
                    Label(strapLabel, systemImage: "heart.circle")
                        .font(.footnote)
                        .foregroundStyle(Theme.secondary)
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.plain)
                .padding(.top, 6)
                Button {
                    controller.startMarking()
                } label: {
                    Label("Mark a pitch", systemImage: "mappin.and.ellipse")
                        .font(.footnote)
                        .foregroundStyle(Theme.secondary)
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.plain)
                .padding(.top, 2)
                Button {
                    fitnessTest.open()
                } label: {
                    Label("Fitness test", systemImage: "stopwatch")
                        .font(.footnote)
                        .foregroundStyle(Theme.secondary)
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.plain)
                .padding(.top, 2)
                if !guided.plans.isEmpty || guided.planNeedsUpdate {
                    Button {
                        guided.open()
                    } label: {
                        Label { Text(verbatim: L10n.guided.title) } icon: { Image(systemName: "list.bullet.clipboard") }
                            .font(.footnote)
                            .foregroundStyle(Theme.secondary)
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.plain)
                    .padding(.top, 2)
                }
                if controller.collectMotion {
                    Button {
                        kicks.open()
                    } label: {
                        Label { Text(verbatim: KickStrings.current.title) } icon: { Image(systemName: "soccerball") }
                            .font(.footnote)
                            .foregroundStyle(Theme.accent)
                            .frame(maxWidth: .infinity, minHeight: 32)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }
}

extension StartView {
    var strapLabel: LocalizedStringKey {
        switch controller.strapStatus {
        case .connected(let name): "Strap: \(name)"
        case .connecting: "Strap: connecting"
        default: controller.hasSavedStrap ? "Strap: not connected" : "Add heart rate strap"
        }
    }
}

struct StrapView: View {
    @Environment(WorkoutController.self) private var controller

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 8) {
                Button {
                    controller.screen = .start
                } label: {
                    Label("Heart rate strap", systemImage: "chevron.left")
                        .font(.headline)
                        .foregroundStyle(Theme.accent)
                }
                .buttonStyle(.plain)

                switch controller.strapStatus {
                case .connected(let name):
                    Label(name, systemImage: "checkmark.circle.fill").foregroundStyle(Theme.accent)
                    Text("Heart rate every second while you play. The watch sensor takes over if the strap drops out.")
                        .font(.caption2).foregroundStyle(Theme.secondary)
                    Button("Forget strap", role: .destructive) { controller.forgetStrap() }
                case .connecting(let name):
                    ProgressView("Connecting to \(name)")
                case .bluetoothUnavailable:
                    Text("Bluetooth is off or not allowed for Football Buddy.").font(.caption2).foregroundStyle(Theme.heart)
                case .searching, .off:
                    Text("Wear the strap, wet the electrodes, then pick it here.")
                        .font(.caption2).foregroundStyle(Theme.secondary)
                    if controller.strapCandidates.isEmpty {
                        ProgressView()
                    }
                    ForEach(controller.strapCandidates) { candidate in
                        Button(candidate.name) { controller.connectStrap(candidate.id) }
                    }
                    Button("Search again") { controller.searchStrap() }
                        .font(.footnote)
                }
            }
        }
    }
}

struct PitchMarkingView: View {
    @Environment(WorkoutController.self) private var controller

    var body: some View {
        let letters = ["A", "B", "C", "D"]
        ScrollView {
            VStack(alignment: .leading, spacing: 8) {
                if let pitch = controller.markedPitch {
                    Image(systemName: "checkmark.circle.fill").font(.title2).foregroundStyle(Theme.accent)
                        .accessibilityHidden(true)
                    Text("Pitch saved").font(.headline)
                    Text("\(Int(pitch.size.length.rounded())) × \(Int(pitch.size.width.rounded())) m · sent to iPhone")
                        .font(.caption2).foregroundStyle(Theme.secondary)
                    if let line = controller.markedResultLine {
                        Text(verbatim: line).font(.caption2).foregroundStyle(Theme.secondary)
                    }
                    Button("Done") { controller.closeMarking() }
                } else if let marking = controller.marking {
                    HStack {
                        Text("Corner \(letters[min(marking.nextCornerIndex, 3)])")
                            .font(.headline).foregroundStyle(Theme.accent)
                        Spacer()
                        Text("\(marking.nextCornerIndex) of 4").font(.caption2).foregroundStyle(Theme.secondary)
                    }
                    Text(marking.nextCornerIndex == 0
                         ? "Stand on any corner flag. Then go around the pitch in order."
                         : "Walk to the next corner flag along the line.")
                        .font(.caption2)
                        .foregroundStyle(Theme.secondary)
                    Text(verbatim: PitchStrings.current.markingHint)
                        .font(.caption2)
                        .foregroundStyle(Theme.secondary)
                    ProgressView(value: Double(min(marking.current.fixes.count, marking.current.requiredFixes)),
                                 total: Double(marking.current.requiredFixes)) {
                        Text(marking.current.isReady ? "GPS ready" : "Waiting for GPS")
                            .font(.caption2)
                    }
                    .tint(Theme.accent)
                    Button("Mark corner") { controller.markCorner() }
                        .buttonStyle(.borderedProminent)
                        .foregroundStyle(Theme.onAccent)
                        .disabled(!marking.current.isReady)
                    if let message = controller.errorMessage {
                        Text(message).font(.caption2).foregroundStyle(Theme.heart)
                    }
                    Button("Cancel", role: .cancel) { controller.closeMarking() }
                }
            }
        }
    }
}

private struct StartTile: View {
    let title: LocalizedStringKey
    let subtitle: LocalizedStringKey
    let symbol: String
    let activity: ActivityColor
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                Image(systemName: symbol)
                    .font(.title2)
                    .foregroundStyle(Theme.activity(activity))
                    .frame(width: 32)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(.headline)
                    Text(subtitle).font(.caption2).foregroundStyle(Theme.secondary)
                }
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 12)
            .frame(maxWidth: .infinity, minHeight: 72)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 20))
        }
        .buttonStyle(.plain)
    }
}

/// "Run": open goal, time, distance, calories, pace goal and My runs, without the phone.
private struct RunTile: View {
    @Environment(GuidedWorkoutController.self) private var guided

    var body: some View {
        let s = MyRunStrings.current
        StartTile(title: LocalizedStringKey(s.run), subtitle: LocalizedStringKey(s.myRuns), symbol: "figure.run.circle", activity: .run) {
            guided.openRunMenu()
        }
    }
}

/// The match kicking off now, from the club's fixtures, in place of the plain Match tile.
private struct MatchNowTile: View {
    let match: WatchMatch
    let halves: Int
    let halfMinutes: Int
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 2) {
                Label("Kick-off \(match.kickoff.formatted(date: .omitted, time: .shortened))", systemImage: "soccerball")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(Theme.activity(.match))
                if let title = match.title() {
                    Text(verbatim: title).font(.headline).lineLimit(2)
                } else {
                    Text("Match").font(.headline)
                }
                Text("\(halves) × \(halfMinutes) min").font(.caption2).foregroundStyle(Theme.secondary)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .frame(maxWidth: .infinity, minHeight: 72, alignment: .leading)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 20))
            .overlay(RoundedRectangle(cornerRadius: 20).stroke(Theme.activity(.match), lineWidth: 2))
        }
        .buttonStyle(.plain)
    }
}

/// Filled when the sensor is there, an empty ring when not: the shape says it, not only the colour.
private struct StatusDot: View {
    let title: LocalizedStringKey
    let on: Bool

    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: on ? "circle.fill" : "circle")
                .font(.system(size: 7, weight: .bold))
                .foregroundStyle(on ? Theme.accent : Theme.secondary)
            Text(title).font(.caption2).foregroundStyle(Theme.secondary)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(title))
        .accessibilityValue(on ? Text("Available") : Text("Not available"))
    }
}

/// The match about to start: Start stays on the screen, the length is one tap further for the game played differently.
struct SetupView: View {
    @Environment(WorkoutController.self) private var controller
    @State private var changingLength = false

    var body: some View {
        if changingLength {
            MatchLengthView { changingLength = false }
        } else {
            start
        }
    }

    private var start: some View {
        let match = FixtureAutofill.currentMatch(controller.upcomingMatches, now: Date())
        return ScrollView {
            VStack(alignment: .leading, spacing: 4) {
                // One row for both: the length has to fit above Start.
                HStack {
                    Button {
                        controller.screen = .start
                    } label: {
                        Label("Match", systemImage: "chevron.left")
                            .font(.headline)
                            .foregroundStyle(Theme.accent)
                    }
                    .buttonStyle(.plain)
                    Spacer(minLength: 4)
                    if let match {
                        Text("Kick-off \(match.kickoff.formatted(date: .omitted, time: .shortened))")
                            .font(.caption2).foregroundStyle(Theme.secondary)
                    }
                }
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                if let title = match?.title() {
                    Text(verbatim: title).font(.headline).lineLimit(2)
                }
                Button {
                    changingLength = true
                } label: {
                    HStack {
                        Text(verbatim: "\(controller.halves) × \(controller.halfMinutes)")
                            .font(.title3.bold())
                            .monospacedDigit()
                        Spacer(minLength: 4)
                        Text(verbatim: WatchStartStrings.current.change)
                            .font(.caption2)
                            .foregroundStyle(Theme.secondary)
                    }
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    .padding(.horizontal, 12)
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .background(Theme.card, in: RoundedRectangle(cornerRadius: 16))
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Text(verbatim: "\(controller.halves) × \(controller.halfMinutes) min"))
                .accessibilityHint(Text(verbatim: WatchStartStrings.current.change))
                .accessibilityIdentifier("setup.change")
            }
        }
        // Outside the scrolled content, so no watch size or text size pushes it off the screen.
        .safeAreaInset(edge: .bottom) {
            Button("Start") {
                controller.begin()
            }
            .buttonStyle(.borderedProminent)
            .foregroundStyle(Theme.onAccent)
        }
    }
}

private struct MatchLengthView: View {
    @Environment(WorkoutController.self) private var controller
    let done: () -> Void

    var body: some View {
        @Bindable var controller = controller
        ScrollView {
            VStack(alignment: .leading, spacing: 8) {
                Text("Half length").font(.caption2).foregroundStyle(Theme.secondary)
                    .accessibilityHidden(true)
                Stepper(value: $controller.halfMinutes, in: 10...60, step: 5) {
                    Text("\(controller.halfMinutes) min").font(.title3.bold()).monospacedDigit()
                }
                .accessibilityLabel(Text("Half length"))
                .accessibilityIdentifier("setup.halfMinutes")
                .accessibilityValue(Text(verbatim: Spoken.minutes(Double(controller.halfMinutes))))
                Text("Halves").font(.caption2).foregroundStyle(Theme.secondary)
                    .accessibilityHidden(true)
                Stepper(value: $controller.halves, in: 1...4) {
                    Text("\(controller.halves)").font(.title3.bold()).monospacedDigit()
                }
                .accessibilityLabel(Text("Halves"))
                .accessibilityIdentifier("setup.halves")
                .accessibilityValue(Text(verbatim: "\(controller.halves)"))
                Button("Done", action: done)
            }
        }
    }
}

/// Once, before the first match recording (`WatchPlayPolicy.needsRefereeNotice`). It never says the watch is allowed.
/// The title is the way back, as on the setup screen: the notice tells the player to ask first, so it must not force a start.
struct RefereeNoticeView: View {
    @Environment(WorkoutController.self) private var controller

    var body: some View {
        let s = WatchPlayStrings.current
        ScrollView {
            VStack(alignment: .leading, spacing: 8) {
                Button {
                    controller.leaveRefereeNotice()
                } label: {
                    Label(s.refereeTitle, systemImage: "chevron.left")
                        .font(.headline)
                        .foregroundStyle(Theme.accent)
                }
                .buttonStyle(.plain)
                Text(verbatim: s.referee).font(.footnote)
                Button(s.refereeStart) { controller.acknowledgeRefereeNotice() }
                    .buttonStyle(.borderedProminent)
                    .foregroundStyle(Theme.onAccent)
            }
        }
    }
}

struct WorkoutPagesView: View {
    @Environment(WorkoutController.self) private var controller

    var body: some View {
        @Bindable var controller = controller
        TabView(selection: $controller.page) {
            ControlsView().tag(WorkoutPage.controls)
            MetricsView().tag(WorkoutPage.metrics)
            ZonesView().tag(WorkoutPage.zones)
        }
        .tabViewStyle(.page)
        .sheet(isPresented: Binding(get: { controller.breakSuggestion != nil },
                                    set: { if !$0 { controller.dismissBreak() } })) {
            if let suggestion = controller.breakSuggestion {
                BreakPromptView(suggestion: suggestion)
            }
        }
    }
}

/// Asked after a long stillness; the half or match ends only when the player taps.
struct BreakPromptView: View {
    @Environment(WorkoutController.self) private var controller
    let suggestion: BreakSuggestion

    var body: some View {
        let halfTime = suggestion == .halfTime(since: suggestion.since)
        let minutes = max(1, Int((controller.time(at: Date()) - suggestion.since) / 60))
        ScrollView {
            VStack(alignment: .leading, spacing: 8) {
                Image(systemName: halfTime ? "circle.lefthalf.filled" : "flag.checkered")
                    .font(.title2)
                    .foregroundStyle(Theme.accent)
                    .accessibilityHidden(true)
                Text(halfTime ? "Half-time?" : "End match?" as LocalizedStringKey).font(.headline)
                Text("No movement for \(minutes) min.")
                    .font(.caption2)
                    .foregroundStyle(Theme.secondary)
                Text("The end counts from when you stopped moving.")
                    .font(.caption2)
                    .foregroundStyle(Theme.secondary)
                Button(halfTime ? "Half-time" : "End session" as LocalizedStringKey) { controller.acceptBreak() }
                    .buttonStyle(.borderedProminent)
                    .foregroundStyle(Theme.onAccent)
                    .doubleTapPrimaryAction()
                Button("Not now") { controller.dismissBreak() }
            }
        }
    }
}

/// The live screen the player composed: the big number and four small ones, the rest a turn of the crown further.
struct MetricsView: View {
    @Environment(WorkoutController.self) private var controller
    // Without a selection watchOS sometimes opens the second page first.
    @State private var page = 0

    var body: some View {
        let pages = controller.liveLayout.pages()
        if pages.more.isEmpty {
            firstPage(pages)
        } else {
            TabView(selection: $page) {
                firstPage(pages).tag(0)
                ForEach(Array(pages.more.enumerated()), id: \.offset) { index, fields in
                    LiveMatchPage { reading in
                        LiveGrid(fields: fields, reading: reading)
                    }
                    .tag(index + 1)
                }
            }
            .tabViewStyle(.verticalPage)
        }
    }

    private func firstPage(_ pages: LiveScreenLayout.Pages) -> some View {
        LiveMatchPage { reading in
            // The smaller sizes are for the 41 mm watch: the first page never scrolls.
            ViewThatFits(in: .vertical) {
                numbers(pages, reading, big: 44, small: 22)
                numbers(pages, reading, big: 34, small: 17)
            }
        }
    }

    private func numbers(_ pages: LiveScreenLayout.Pages, _ reading: LiveReading, big: CGFloat, small: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            if let field = pages.big {
                LiveNumber(field, reading, size: big, color: controller.isPaused ? Theme.pause : Theme.accent)
            }
            LiveGrid(fields: pages.grid, reading: reading, size: small)
        }
    }
}

/// Where the player is, over the numbers of one page.
private struct LiveMatchPage<Content: View>: View {
    @Environment(WorkoutController.self) private var controller
    @Environment(\.isLuminanceReduced) private var isLuminanceReduced
    @ViewBuilder let content: (LiveReading) -> Content

    var body: some View {
        // With the wrist down the screen redraws only every 15 s and drops the seconds.
        TimelineView(.periodic(from: .now, by: isLuminanceReduced ? 15 : 1)) { context in
            let metrics = controller.metrics(at: context.date)
            VStack(alignment: .leading, spacing: 2) {
                HStack {
                    Text(controller.periodTitle).foregroundStyle(Theme.accent)
                    Spacer(minLength: 4)
                    if controller.isPaused {
                        Group {
                            if controller.kind == .match {
                                Text(verbatim: RecordingEditStrings.current.offThePitch)
                            } else {
                                Text("Paused")
                            }
                        }
                        .foregroundStyle(Theme.pause)
                    } else if let notice = controller.notice {
                        RecordingNoticeLine(notice: notice)
                            .layoutPriority(1)
                            .padding(.trailing, 10)  // clear of the page dots
                    }
                }
                .font(.caption.weight(.semibold))
                .lineLimit(1)
                .minimumScaleFactor(0.7)

                content(LiveReading(kind: LiveScreenKind(controller.kind), metrics: metrics,
                                    zone: metrics.heartRate.flatMap { controller.heartRateZones.bandIndex(for: $0) },
                                    lowered: isLuminanceReduced))
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 4)
            // A fixed layout read at a glance mid-run: beyond this size the lines would fall off the screen.
            .dynamicTypeSize(...DynamicTypeSize.xxLarge)
        }
    }
}

struct ZonesView: View {
    @Environment(WorkoutController.self) private var controller

    var body: some View {
        let summary = controller.currentPeriodZones
        let longest = summary?.zones.map(\.seconds).max() ?? 0
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text("Heart rate").foregroundStyle(Theme.heart)
                Spacer()
                Text(controller.periodTitle).foregroundStyle(Theme.secondary)
            }
            .font(.caption.weight(.semibold))

            Text(controller.recorder?.record.heartRates.last.map { "\(Int($0.bpm.rounded()))" } ?? "--")
                .font(.system(size: 34, weight: .bold, design: .rounded))
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .accessibilityLabel(Text("Heart rate"))
                .accessibilityValue(Text(verbatim: controller.recorder?.record.heartRates.last.map { Spoken.bpm($0.bpm) } ?? "--"))

            ForEach((0..<5).reversed(), id: \.self) { index in
                let seconds = summary?.zones[index].seconds ?? 0
                HStack(spacing: 6) {
                    Text("Z\(index + 1)").font(.caption2).foregroundStyle(Theme.secondary)
                        .fixedSize().frame(minWidth: 20, alignment: .leading)
                    GeometryReader { proxy in
                        RoundedRectangle(cornerRadius: 3)
                            .fill(Theme.heartZones[index])
                            .frame(width: longest > 0 ? max(2, proxy.size.width * seconds / longest) : 2)
                    }
                    .frame(height: 8)
                    Text(Format.duration(seconds))
                        .font(.caption2)
                        .monospacedDigit()
                        .lineLimit(1)
                        .fixedSize()
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Text("Zone \(index + 1)"))
                .accessibilityValue(Text(verbatim: Spoken.duration(seconds)))
            }
        }
        .padding(.horizontal, 4)
        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
    }
}

struct ControlsView: View {
    @Environment(WorkoutController.self) private var controller
    @State private var confirmEnd = false

    var body: some View {
        let columns = [GridItem(.flexible()), GridItem(.flexible())]
        LazyVGrid(columns: columns, spacing: 8) {
            // In a match the clock stops for a substitution or a rest, so the control says where the player is (D1).
            if controller.kind == .match {
                let words = RecordingEditStrings.current
                ControlButton(verbatimTitle: controller.isPaused ? words.backOn : words.offThePitch,
                              symbol: controller.isPaused ? "play.fill" : "pause.fill",
                              color: Theme.pause) {
                    controller.togglePause()
                }
            } else {
                ControlButton(title: controller.isPaused ? "Resume" : "Pause",
                              symbol: controller.isPaused ? "play.fill" : "pause.fill",
                              color: Theme.pause) {
                    controller.togglePause()
                }
            }
            if controller.hasNextHalf {
                ControlButton(title: "Half-time", symbol: "circle.lefthalf.filled", color: Theme.accent) {
                    controller.halftime()
                }
            }
            ControlButton(title: "End", symbol: "xmark", color: Theme.heart) {
                confirmEnd = true
            }
        }
        .confirmationDialog("End this session?", isPresented: $confirmEnd) {
            Button("End session", role: .destructive) { controller.end() }
        }
    }
}

private struct ControlButton: View {
    let title: Text
    let symbol: String
    let color: Color
    let action: () -> Void

    init(title: LocalizedStringKey, symbol: String, color: Color, action: @escaping () -> Void) {
        self.init(label: Text(title), symbol: symbol, color: color, action: action)
    }

    /// A text that is already in the app's language (`RecordingEditStrings`).
    init(verbatimTitle: String, symbol: String, color: Color, action: @escaping () -> Void) {
        self.init(label: Text(verbatim: verbatimTitle), symbol: symbol, color: color, action: action)
    }

    private init(label: Text, symbol: String, color: Color, action: @escaping () -> Void) {
        title = label
        self.symbol = symbol
        self.color = color
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            VStack(spacing: 4) {
                Image(systemName: symbol)
                    .font(.title3)
                    .foregroundStyle(color)
                    .frame(width: 56, height: 56)
                    .background(color.opacity(0.2), in: Circle())
                    .accessibilityHidden(true)
                title.font(.caption2)
                    .lineLimit(2)
                    .multilineTextAlignment(.center)
                    .minimumScaleFactor(0.8)
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(title)
    }
}

struct HalftimeView: View {
    @Environment(WorkoutController.self) private var controller
    @State private var confirmEnd = false

    var body: some View {
        let half = controller.recorder.map { controller.analysis(of: $0.record).periods.last }
        // With the tips on they come first with the button right under them, so the button stays on the first screen and
        // the numbers follow. Without the switch the screen has exactly the views it had before.
        let tips = !controller.halfTimeTipLines(at: Date()).isEmpty
        ScrollView {
            VStack(alignment: .leading, spacing: 8) {
                HStack(alignment: .firstTextBaseline) {
                    Text("Half-time").font(.headline).foregroundStyle(Theme.accent)
                    Spacer()
                    Text(Format.duration(half??.activeSeconds ?? 0)).font(.caption2).foregroundStyle(Theme.secondary)
                        .accessibilityLabel(Text(verbatim: Spoken.duration(half??.activeSeconds ?? 0)))
                }
                if tips {
                    HalftimeTipsView()
                    startNextButton
                }
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], alignment: .leading, spacing: 6) {
                    Stat(value: ((half??.movement.meters ?? 0) / 1000).formatted(.number.precision(.fractionLength(2))), label: "km",
                         spoken: (Text("Distance"), Spoken.km(half??.movement.meters ?? 0)))
                    Stat(value: "\(half??.movement.sprints.count ?? 0)", label: "sprints")
                    Stat(value: half??.heartRate.map { "\(Int($0.average.rounded()))" } ?? "--", label: "avg bpm",
                         spoken: (Text("Average heart rate"), half??.heartRate.map { Spoken.bpm($0.average) } ?? "--"))
                    Stat(value: ((half??.movement.sustainedTopSpeed ?? 0) * 3.6).formatted(.number.precision(.fractionLength(1))), label: "top km/h",
                         spoken: (Text("Top speed"), Spoken.kmh(half??.movement.sustainedTopSpeed ?? 0)))
                }
                if !tips {
                    startNextButton
                }
                Button("End session", role: .destructive) { confirmEnd = true }
            }
        }
        .confirmationDialog("End this session?", isPresented: $confirmEnd) {
            Button("End session", role: .destructive) { controller.end() }
        }
    }

    private var startNextButton: some View {
        Button(controller.startNextTitle) { controller.startNextHalf() }
            .buttonStyle(.borderedProminent)
            .foregroundStyle(Theme.onAccent)
    }
}

/// The two optional lines under the half-time heading (`HalfTimeTips`, package D3b). The controller decides which lines
/// there are; the lines wrap and the screen scrolls, so no text is cut at any text size.
private struct HalftimeTipsView: View {
    @Environment(WorkoutController.self) private var controller
    @Environment(\.isLuminanceReduced) private var isLuminanceReduced

    var body: some View {
        TimelineView(.periodic(from: .now, by: isLuminanceReduced ? 15 : 5)) { context in
            let lines = controller.halfTimeTipLines(at: context.date)
            if !lines.isEmpty {
                let words = HalfTimeTipStrings.current
                VStack(alignment: .leading, spacing: 6) {
                    ForEach(Array(lines.enumerated()), id: \.offset) { _, line in
                        VStack(alignment: .leading, spacing: 0) {
                            if case .warmUp(now: true) = line {
                                Text(verbatim: words.now).font(.caption2.weight(.bold)).foregroundStyle(Theme.accent)
                            }
                            Text(verbatim: words.text(for: line))
                                .font(.footnote)
                                .foregroundStyle(Theme.secondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .accessibilityElement(children: .combine)
                    }
                }
                .dynamicTypeSize(...DynamicTypeSize.xxLarge)
            }
        }
    }
}

/// Right after End: session RPE on the CR-10 scale with the Digital Crown or a tap; Skip leaves
/// it to the phone.
struct EffortView: View {
    @Environment(WorkoutController.self) private var controller

    var body: some View {
        @Bindable var controller = controller
        EffortPicker(effort: $controller.effort, estimate: controller.effortEstimate, onSkip: { controller.saveEffort(nil) }, onSave: { controller.saveEffort($0) })
    }
}

/// The effort question after a match, a training or a guided workout.
struct EffortPicker: View {
    @Binding var effort: Int
    /// The value filled in from the data, marked as such until the player turns away from it.
    var estimate: Int?
    let onSkip: () -> Void
    let onSave: (Int) -> Void
    @State private var crown = 5.0
    @FocusState private var crownFocused: Bool

    var body: some View {
        VStack(spacing: 4) {
            // One adjustable element for VoiceOver: swipe up or down instead of turning the crown.
            VStack(spacing: 4) {
                Text("How hard was it?").font(.headline).foregroundStyle(Theme.accent)
                HStack(alignment: .firstTextBaseline, spacing: 2) {
                    Text(verbatim: "\(effort)")
                        .font(.system(size: 44, weight: .bold, design: .rounded))
                        .monospacedDigit()
                    Text(verbatim: "/10").font(.caption2).foregroundStyle(Theme.secondary)
                }
                Text(Self.label(effort)).font(.footnote).foregroundStyle(Theme.secondary)
                if effort == estimate {
                    Text("Estimate from your data").font(.caption2).foregroundStyle(Theme.accent)
                        .lineLimit(1).minimumScaleFactor(0.5)
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text("How hard was it?"))
            .accessibilityValue(Text(verbatim: "\(effort), ") + Text(Self.label(effort))
                + (effort == estimate ? Text(verbatim: ", ") + Text("Estimate from your data") : Text(verbatim: "")))
            .accessibilityAdjustableAction { direction in
                switch direction {
                case .increment: crown = Double(min(10, effort + 1))
                case .decrement: crown = Double(max(1, effort - 1))
                @unknown default: break
                }
            }
            HStack(spacing: 2) {
                ForEach(1...10, id: \.self) { value in
                    Button {
                        crown = Double(value)
                    } label: {
                        Capsule()
                            .fill(value <= effort ? Theme.accent : Theme.card)
                            .frame(height: 6)
                            .frame(maxWidth: .infinity, minHeight: 20)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
            }
            .accessibilityHidden(true)
            // The picker does not scroll: at large text sizes the labels shrink instead of ending in "…" ("Übers…").
            HStack {
                Button { onSkip() } label: { Text("Skip").lineLimit(1).minimumScaleFactor(0.5) }
                Button { onSave(effort) } label: { Text("Save").lineLimit(1).minimumScaleFactor(0.5) }
                    .buttonStyle(.borderedProminent)
                    .foregroundStyle(Theme.onAccent)
                    .doubleTapPrimaryAction()
            }
        }
        .focusable()
        .focused($crownFocused)
        .digitalCrownRotation($crown, from: 1, through: 10, by: 1, sensitivity: .low,
                              isContinuous: false, isHapticFeedbackEnabled: true)
        .onChange(of: crown) { effort = min(10, max(1, Int(crown.rounded()))) }
        .onAppear {
            crown = Double(effort)
            crownFocused = true
        }
    }

    /// Words of the CR-10 scale, the same as on the iPhone.
    static func label(_ value: Int) -> LocalizedStringKey {
        switch value {
        case 1: "Very easy"
        case 2: "Easy"
        case 3: "Moderate"
        case 4: "Somewhat hard"
        case 5, 6: "Hard"
        case 7, 8, 9: "Very hard"
        default: "Maximal"
        }
    }
}

struct FinishedView: View {
    @Environment(WorkoutController.self) private var controller
    @State private var confirmDiscard = false

    var body: some View {
        let report = controller.finishedRecord.map { controller.analysis(of: $0) }?.report
        let lowBattery = controller.savedOnLowBattery
        let meters = report?.movement.meters ?? 0
        let duration = report?.duration ?? 0
        let heartRate = report?.heartRate?.average
        ScrollView {
            VStack(alignment: .leading, spacing: 8) {
                if !controller.notStored {
                    SavedHeader(title: Text(lowBattery ? "Battery low — session saved" : "Saved" as LocalizedStringKey),
                                lowBattery: lowBattery)
                }
                SavedFigures(summary: .session(
                    seconds: duration, meters: meters, sprints: report?.movement.sprints.count ?? 0,
                    topSpeed: report.map { $0.movement.sustainedTopSpeed ?? $0.movement.topSpeed } ?? 0,
                    heartRate: heartRate, praise: controller.finishedPraise))
                if let message = controller.errorMessage {
                    Text(message).font(.caption2).foregroundStyle(Theme.heart)
                }
                Text("\(controller.kind.title) · \(Format.duration(duration))")
                    .font(.caption2).foregroundStyle(Theme.secondary)
                    .padding(.top, 8)
                    .accessibilityLabel(Text(verbatim: "\(controller.kind.title), \(Spoken.duration(duration))"))
                if let pitchName = controller.finishedPitchName {
                    Label {
                        Text(verbatim: pitchName).lineLimit(1)
                    } icon: {
                        Image(systemName: "sportscourt")
                    }
                    .font(.caption2)
                    .foregroundStyle(Theme.secondary)
                    .accessibilityLabel(Text("Pitch: \(pitchName)"))
                }
                // Without GPS the heart rate is already under the big number.
                if meters > 0 {
                    Stat(value: heartRate.map { "\(Int($0.rounded()))" } ?? "--", label: "avg bpm",
                         spoken: (Text("Average heart rate"), heartRate.map { Spoken.bpm($0) } ?? "--"))
                }
                if controller.notStored {
                    let s = RecordingNoticeStrings.current
                    Button { controller.retrySave() } label: { Text(verbatim: s.tryAgain) }
                        .buttonStyle(.borderedProminent)
                        .foregroundStyle(Theme.onAccent)
                    Button(role: .destructive) { confirmDiscard = true } label: { Text(verbatim: s.discard) }
                        .confirmationDialog(Text(verbatim: s.discard), isPresented: $confirmDiscard) {
                            Button(role: .destructive) { controller.done() } label: { Text(verbatim: s.discard) }
                        }
                } else {
                    if !controller.sendFailed { transfer(lowBattery: lowBattery) }
                    Button("Done") { controller.done() }
                        .doubleTapPrimaryAction()
                }
            }
        }
    }

    private func transfer(lowBattery: Bool) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            if controller.transferDone {
                Label("On your iPhone", systemImage: "iphone").font(.caption)
            } else if lowBattery {
                // Mid-session the phone is usually elsewhere: the record is safe on the watch and the
                // queued transfer finishes whenever the two are close again, so no waiting indicator.
                Label("Saved on this watch", systemImage: "applewatch").font(.caption)
                Text("It goes to your iPhone by itself the next time they are close, even after charging.")
                    .font(.caption2).foregroundStyle(Theme.secondary)
            } else {
                Text("Sending to iPhone").font(.caption)
                ProgressView().tint(Theme.accent)
                Text("Waits until your iPhone is near").font(.caption2).foregroundStyle(Theme.secondary)
            }
        }
        .padding(8)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 14))
    }
}

/// What is wrong with the running recording, on the live screens.
struct RecordingNoticeLine: View {
    let notice: RecordingNotice

    var body: some View {
        Label { Text(verbatim: notice.text()) } icon: { Image(systemName: "exclamationmark.triangle.fill") }
            .labelStyle(.titleAndIcon)
            .foregroundStyle(Theme.warningFill)
            .lineLimit(1)
            .minimumScaleFactor(0.7)
    }
}

/// Another app ended the workout. Asked, not done: a new workout ends the one the other app may be running.
struct ResumeTrackingAlert: ViewModifier {
    @Binding var isPresented: Bool
    let resume: () -> Void

    func body(content: Content) -> some View {
        let s = RecordingNoticeStrings.current
        content.alert(Text(verbatim: s.resumeQuestion), isPresented: $isPresented) {
            Button { resume() } label: { Text(verbatim: s.resume) }
            Button(role: .cancel) {} label: { Text(verbatim: s.notNow) }
        } message: {
            Text(verbatim: s.resumeDetail)
        }
    }
}

extension View {
    /// Double tap (index finger and thumb, Apple Watch Series 9 / Ultra 2 and later, watchOS 11)
    /// triggers this button. Only for a confirmation the player is looking at, one per screen:
    /// it does not fire with the wrist down, in Low Power Mode or with AssistiveTouch.
    @ViewBuilder
    func doubleTapPrimaryAction() -> some View {
        if #available(watchOS 11.0, *) {
            handGestureShortcut(.primaryAction)
        } else {
            self
        }
    }
}

private struct Stat: View {
    let value: String
    let label: LocalizedStringKey
    /// What VoiceOver says instead of the short unit label: the name and the value with its unit.
    var spoken: (name: Text, value: String)?

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(value).font(.system(.title3, design: .rounded).bold()).monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Text(label).font(.caption2).foregroundStyle(Theme.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: spoken == nil ? .combine : .ignore)
        .accessibilityLabel(spoken?.name ?? Text(verbatim: value))
        .accessibilityValue(spoken.map { Text(verbatim: $0.value) } ?? Text(label))
    }
}
