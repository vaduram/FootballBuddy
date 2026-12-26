/// One colour per activity on every screen, chart, widget and the watch. It is never the only sign: an icon or a word goes
/// with it.
public enum ActivityColor: CaseIterable, Sendable {
    case match, training, run, gym, stretching

    public var lightHex: UInt32 {
        switch self {
        case .match: 0x2A66C2
        case .training: 0x4A740E
        case .run: 0xB83D0A
        case .gym: 0x0B7373
        case .stretching: 0x6A55C9
        }
    }

    public var darkHex: UInt32 {
        switch self {
        case .match: 0x5E97F0
        case .training: 0x93BF3F
        case .run: 0xFF8A4C
        case .gym: 0x3CC4C4
        case .stretching: 0xA993F5
        }
    }
}

extension SessionKind {
    public var activityColor: ActivityColor {
        switch self {
        case .match: .match
        case .training: .training
        }
    }
}

// Swimming and cycling have no colour of their own.

extension WorkoutActivity {
    public var activityColor: ActivityColor? {
        switch self {
        case .running: .run
        case .gym, .core: .gym
        case .mobility: .stretching
        case .swimming, .cycling: nil
        }
    }
}

extension ActivityKind {
    public var activityColor: ActivityColor? {
        switch self {
        case .gymStrength, .gymUpperCore: .gym
        case .easyRun, .intervals: .run
        case .mobility: .stretching
        case .swimming, .cycling: nil
        }
    }
}

extension ActivitySlot {
    public var activityColor: ActivityColor {
        switch self {
        case .strength, .upperCore: .gym
        case .conditioning: .run
        case .mobility: .stretching
        }
    }
}

extension WeekDayMark.Kind {
    /// `nil` for a day without a session and for an activity without a colour.
    public var activityColor: ActivityColor? {
        switch self {
        case .match: .match
        case .training: .training
        case .run: .run
        case .extra(let activity): activity.activityColor
        case .nothing, .ahead: nil
        }
    }
}
