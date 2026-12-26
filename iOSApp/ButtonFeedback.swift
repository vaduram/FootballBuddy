import AppCore
import SwiftUI

// MARK: Press

/// Every card and custom button answers the finger: it dips a little and dims. Without the movement under Reduce Motion.
struct PressButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        PressLabel(configuration: configuration)
    }

    private struct PressLabel: View {
        let configuration: Configuration
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @Environment(\.isEnabled) private var isEnabled

        var body: some View {
            configuration.label
                // A custom style takes taps only where the label draws: the gap between a row's title and its value did nothing.
                .contentShape(Rectangle())
                .scaleEffect(configuration.isPressed && !reduceMotion ? 0.96 : 1)
                .opacity(!isEnabled ? 0.5 : configuration.isPressed ? 0.75 : 1)
                .animation(configuration.isPressed ? .easeOut(duration: 0.08) : .spring(duration: 0.3, bounce: 0.35),
                           value: configuration.isPressed)
        }
    }
}

extension ButtonStyle where Self == PressButtonStyle {
    static var press: PressButtonStyle { PressButtonStyle() }
}

// MARK: Action

/// The filled button of a screen's actions: lime for the screen's main one, grey for the others. Under the finger it dips, darkens and taps back lightly; under Reduce Motion
/// it only darkens and taps. The label decides the width unless `wide`. No haptic in `PressButtonStyle`: cards are touched to scroll.
struct ActionButtonStyle: ButtonStyle {
    enum Tone {
        case primary, secondary
        /// Recording and stopping.
        case heart
        /// Secondary with its own text colour.
        case tinted(Color)

        var fill: Color {
            switch self {
            case .primary: Theme.accentFill
            case .heart: Theme.heartFill
            case .secondary, .tinted: Theme.raised
            }
        }

        var text: Color {
            switch self {
            case .primary, .heart: Theme.onAccent
            case .secondary: Theme.accentOnTint
            case .tinted(let color): color
            }
        }
    }

    let tone: Tone
    /// The screen's button across its whole width.
    var wide = false

    func makeBody(configuration: Configuration) -> some View {
        ActionLabel(configuration: configuration, tone: tone, wide: wide)
    }

    private struct ActionLabel: View {
        let configuration: Configuration
        let tone: Tone
        let wide: Bool
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @Environment(\.isEnabled) private var isEnabled

        var body: some View {
            configuration.label
                .transformEnvironment(\.font) { if wide && $0 == nil { $0 = .headline } }
                .multilineTextAlignment(.center)
                .foregroundStyle(tone.text)
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .frame(maxWidth: wide ? .infinity : nil, minHeight: wide ? 52 : 44)
                .background(tone.fill, in: RoundedRectangle(cornerRadius: Corner.button, style: .continuous))
                .contentShape(RoundedRectangle(cornerRadius: Corner.button, style: .continuous))
                .brightness(configuration.isPressed ? -0.1 : 0)
                .scaleEffect(configuration.isPressed && !reduceMotion ? 0.95 : 1)
                .opacity(isEnabled ? 1 : 0.5)
                .animation(configuration.isPressed ? .easeOut(duration: 0.08) : .spring(duration: 0.35, bounce: 0.45),
                           value: configuration.isPressed)
                .sensoryFeedback(.impact(weight: .light), trigger: configuration.isPressed) { _, pressed in pressed }
        }
    }
}

extension ButtonStyle where Self == ActionButtonStyle {
    static func action(_ tone: ActionButtonStyle.Tone, wide: Bool = false) -> ActionButtonStyle {
        ActionButtonStyle(tone: tone, wide: wide)
    }
}

// MARK: Not yet

/// A few quick sideways moves, back to the start: "no" without a word.
struct Shake: GeometryEffect {
    var animatableData: CGFloat

    init(turns: Int) { animatableData = CGFloat(turns) }

    func effectValue(size: CGSize) -> ProjectionTransform {
        ProjectionTransform(CGAffineTransform(translationX: 6 * sin(animatableData * .pi * 6), y: 0))
    }
}

/// A button that says why it can't be used yet, instead of a grey one that stays silent. With a `reason` it looks
/// unavailable, and a tap shakes it and shows the reason beside it.
struct ReasonButton<Label: View>: View {
    let reason: String?
    let action: () -> Void
    @ViewBuilder let label: () -> Label
    @State private var refusals = 0
    @State private var showsReason = false
    @Environment(AppModel.self) private var model
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Button {
            guard reason != nil else { return action() }
            withAnimation(reduceMotion ? nil : .linear(duration: 0.4)) { refusals += 1 }
            showsReason = true
        } label: {
            label()
                .opacity(reason == nil ? 1 : 0.45)
                .modifier(Shake(turns: refusals))
        }
        .sensoryFeedback(.error, trigger: refusals)
        .accessibilityHint(reason.map { Text(verbatim: $0) } ?? Text(verbatim: ""))
        .popover(isPresented: $showsReason) {
            Text(verbatim: reason ?? "")
                .font(.subheadline)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: 260, alignment: .leading)
                .padding(14)
                .presentationCompactAdaptation(.popover)
        }
        .task {
            guard model.demoScreen == "whynot", reason != nil else { return }
            try? await Task.sleep(for: .milliseconds(900))
            showsReason = true
        }
        .onChange(of: reason) { _, new in
            if new == nil { showsReason = false }
        }
    }
}

extension ReasonButton where Label == Text {
    init(_ title: Text, reason: String?, action: @escaping () -> Void) {
        self.init(reason: reason, action: action) { title }
    }
}

// MARK: Hold

/// For what can't be taken back: the button fills while it is held and acts only when full. Assistive technologies
/// press it once, because they can't hold; the screen around it asks already.
struct HoldButton: View {
    let title: String
    let holdingTitle: String
    let action: () -> Void
    static let seconds = 1.5
    @State private var holding = false
    @State private var done = false

    var body: some View {
        Text(verbatim: holding ? holdingTitle : title)
            .font(.headline)
            .foregroundStyle(holding ? Theme.onAccent : Theme.heart)
            .frame(maxWidth: .infinity, minHeight: 52)
            .background(alignment: .leading) {
                GeometryReader { proxy in
                    Theme.heartFill.frame(width: holding ? proxy.size.width : 0)
                }
            }
            .background(Theme.heart.opacity(0.16))
            .clipShape(RoundedRectangle(cornerRadius: Corner.button, style: .continuous))
            .contentShape(Rectangle())
            .onLongPressGesture(minimumDuration: Self.seconds, maximumDistance: 80) {
                done = true
                action()
            } onPressingChanged: { pressing in
                withAnimation(pressing ? .linear(duration: Self.seconds) : .easeOut(duration: 0.2)) { holding = pressing }
            }
            .sensoryFeedback(.warning, trigger: done)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(verbatim: title))
            .accessibilityAddTraits(.isButton)
            .accessibilityAction { action() }
    }
}

// MARK: Save

/// Saves on the tap, shrinks to a circle that draws its tick, then calls `finish`, which closes the sheet.
/// With a `reason` it can't be used yet and says why in place of its title.
struct SaveButton: View {
    let title: String
    var reason: String?
    let save: () -> Void
    let finish: () -> Void
    static let seconds = 0.8
    @State private var saved = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Button {
            guard !saved else { return }
            save()
            withAnimation(reduceMotion ? nil : .spring(duration: 0.35, bounce: 0.25)) { saved = true }
        } label: {
            Group {
                if saved {
                    DrawnTick()
                } else {
                    Text(verbatim: reason ?? title).font(.headline).padding(.horizontal, 12).transition(.opacity)
                }
            }
            .frame(maxWidth: saved ? 52 : .infinity, minHeight: 52)
            .foregroundStyle(reason == nil ? Theme.onAccent : Theme.secondary)
            .background(reason == nil ? Theme.accentFill : Theme.raised,
                        in: RoundedRectangle(cornerRadius: saved ? 26 : Corner.button, style: .continuous))
        }
        .buttonStyle(.press)
        .disabled(reason != nil)
        .frame(maxWidth: .infinity)
        .sensoryFeedback(.success, trigger: saved)
        .accessibilityLabel(Text(verbatim: saved ? FeedbackStrings.current.saved : reason ?? title))
        .task(id: saved) {
            guard saved else { return }
            AccessibilityNotification.Announcement(FeedbackStrings.current.saved).post()
            try? await Task.sleep(for: .seconds(Self.seconds))
            if !Task.isCancelled { finish() }
        }
    }
}

private struct DrawnTick: View {
    @State private var drawn = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Tick()
            .trim(from: 0, to: drawn || reduceMotion ? 1 : 0)
            .stroke(style: StrokeStyle(lineWidth: 3.5, lineCap: .round, lineJoin: .round))
            .frame(width: 20, height: 15)
            .onAppear { withAnimation(.easeOut(duration: 0.28).delay(0.14)) { drawn = true } }
    }

    private struct Tick: Shape {
        func path(in rect: CGRect) -> Path {
            Path { path in
                path.move(to: CGPoint(x: rect.minX, y: rect.midY))
                path.addLine(to: CGPoint(x: rect.minX + rect.width * 0.36, y: rect.maxY))
                path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
            }
        }
    }
}

extension View {
    /// The save button of a sheet, at its bottom edge.
    func saveBar(_ title: String, reason: String? = nil, save: @escaping () -> Void, finish: @escaping () -> Void) -> some View {
        safeAreaInset(edge: .bottom, spacing: 0) {
            SaveButton(title: title, reason: reason, save: save, finish: finish)
                .accessibilityIdentifier("saveBar")
                .padding(.horizontal, 20)
                .padding(.vertical, 12)
                .background(.bar)
        }
    }
}

// MARK: Done

/// A short "Saved" with a tick over the screen the sheet went back to, and a buzz.
struct DonePill: ViewModifier {
    @Environment(AppModel.self) private var model
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content
            .overlay(alignment: .top) {
                if let notice = model.doneNotice {
                    Label { Text(verbatim: notice.text) } icon: { DrawnCheck() }
                        .font(.subheadline.weight(.semibold))
                        .padding(.horizontal, 16)
                        .frame(minHeight: 40)
                        .background(Theme.accentFill, in: Capsule())
                        .foregroundStyle(Theme.onAccent)
                        .shadow(color: .black.opacity(0.2), radius: 8, y: 3)
                        .padding(.top, 8)
                        .transition(reduceMotion ? .opacity : .move(edge: .top).combined(with: .opacity))
                        .allowsHitTesting(false)
                        .id(notice.id)
                }
            }
            .animation(.spring(duration: 0.35, bounce: 0.3), value: model.doneNotice)
            .sensoryFeedback(trigger: model.doneNotice) { _, new in new == nil ? nil : .success }
            .task(id: model.doneNotice) {
                guard let notice = model.doneNotice else { return }
                AccessibilityNotification.Announcement(notice.text).post()
                try? await Task.sleep(for: .seconds(1.6))
                if !Task.isCancelled, model.demoScreen != "savednotice" { model.doneNotice = nil }
            }
    }
}

struct DoneNotice: Equatable {
    let id = UUID()
    let text: String
}

private struct DrawnCheck: View {
    @State private var shown = false

    var body: some View {
        Image(systemName: "checkmark")
            .fontWeight(.bold)
            .symbolEffect(.bounce, value: shown)
            .onAppear { shown = true }
    }
}

// MARK: Grow into the next screen

/// The rows of one navigation stack that a pushed screen can grow out of. A screen opened from elsewhere, e.g. from a
/// notification, keeps the usual push.
@MainActor
final class ZoomOrigins {
    fileprivate var routes: Set<Route> = []
}

private struct ZoomSpace {
    let namespace: Namespace.ID
    let origins: ZoomOrigins
}

private struct ZoomSpaceKey: EnvironmentKey {
    static let defaultValue: ZoomSpace? = nil
}

private extension EnvironmentValues {
    var zoomSpace: ZoomSpace? {
        get { self[ZoomSpaceKey.self] }
        set { self[ZoomSpaceKey.self] = newValue }
    }
}

private struct ZoomStack: ViewModifier {
    @Namespace private var namespace
    @State private var origins = ZoomOrigins()

    func body(content: Content) -> some View {
        content.environment(\.zoomSpace, ZoomSpace(namespace: namespace, origins: origins))
    }
}

private struct ZoomSource: ViewModifier {
    let route: Route
    let cornerRadius: CGFloat
    @Environment(\.zoomSpace) private var space

    func body(content: Content) -> some View {
        if #available(iOS 18.0, *), let space {
            content
                .matchedTransitionSource(id: route, in: space.namespace) {
                    $0.clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
                }
                .onAppear { space.origins.routes.insert(route) }
        } else {
            content
        }
    }
}

private struct ZoomTarget: ViewModifier {
    let route: Route
    @Environment(\.zoomSpace) private var space

    func body(content: Content) -> some View {
        if #available(iOS 18.0, *), let space, space.origins.routes.contains(route) {
            content.navigationTransition(.zoom(sourceID: route, in: space.namespace))
        } else {
            content
        }
    }
}

extension View {
    /// On a `NavigationStack` whose cards grow into the screens they open.
    func zoomStack() -> some View { modifier(ZoomStack()) }
    func zoomSource(_ route: Route, cornerRadius: CGFloat = Corner.row) -> some View {
        modifier(ZoomSource(route: route, cornerRadius: cornerRadius))
    }
    func zoomTarget(_ route: Route) -> some View { modifier(ZoomTarget(route: route)) }
}
