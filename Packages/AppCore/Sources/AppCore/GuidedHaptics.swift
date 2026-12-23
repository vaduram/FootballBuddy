import Foundation

/// The haptics of a guided workout's phase changes. Martin (22 Dec 2026): the single `.start` of a new phase was "hardly
/// felt" on a running wrist, so a change of phase is a sequence of strong system haptics. watchOS has no Core Haptics, so the app
/// plays the sequence itself (`HapticSequencer`); the gaps stay above the 0.3 s Apple's guidance leaves a haptic to finish.
/// Every number is a design choice (D) to tune on a wrist.
public enum GuidedHaptics {
    /// Seconds between the pulses of a phase change.
    public static let pulseGap = 0.6

    /// Work starts: three notification pulses.
    public static let workStart: [HapticStep] = (0..<3).map { HapticStep(offset: Double($0) * pulseGap, atom: .notification) }

    /// Rest starts: two notification pulses, then the "down" type for "ease off".
    public static let restStart: [HapticStep] = [
        HapticStep(offset: 0, atom: .notification),
        HapticStep(offset: pulseGap, atom: .notification),
        HapticStep(offset: 2 * pulseGap, atom: .directionDown),
    ]

    /// The workout's plan is done: the success haptic, then two notification pulses a little later (the success haptic is longer).
    public static let finished: [HapticStep] = [
        HapticStep(offset: 0, atom: .success),
        HapticStep(offset: 1.0, atom: .notification),
        HapticStep(offset: 1.0 + pulseGap, atom: .notification),
    ]

    /// Own runs: half of the goal done (two soft pulses and one strong), and each full kilometre (one pair).
    public static let halfway: [HapticStep] = [
        HapticStep(offset: 0, atom: .light), HapticStep(offset: pulseGap, atom: .light),
        HapticStep(offset: 2 * pulseGap, atom: .notification),
    ]
    public static let kilometer: [HapticStep] = [
        HapticStep(offset: 0, atom: .notification), HapticStep(offset: pulseGap, atom: .light),
    ]

    /// 3, 2, 1 before work starts: the strong tap, not the click.
    public static let countdownTick: [HapticStep] = [HapticStep(offset: 0, atom: .strong)]

    /// The pattern for the last event of a tick. A mobility set keeps one soft haptic per phase: its holds are short and calm.
    public static func pattern(_ event: GuidedEvent, calm: Bool = false) -> [HapticStep] {
        switch event {
        case .countdown: return countdownTick
        case .started(.work): return calm ? [HapticStep(offset: 0, atom: .strong)] : workStart
        case .started(.rest): return calm ? [HapticStep(offset: 0, atom: .stop)] : restStart
        case .finished: return calm ? [HapticStep(offset: 0, atom: .success)] : finished
        }
    }

    /// First to last pulse.
    public static func duration(_ steps: [HapticStep]) -> Double { steps.last?.offset ?? 0 }
}
