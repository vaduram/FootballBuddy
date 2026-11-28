public enum LogLevel: Int, Sendable, Comparable {
    case debug, info, warning, error

    public static func < (lhs: LogLevel, rhs: LogLevel) -> Bool {
        lhs.rawValue < rhs.rawValue
    }
}

/// AppCore logs through this protocol; the apps adapt it to os.Logger.
public protocol Logger: Sendable {
    func log(_ level: LogLevel, _ message: @autoclosure () -> String)
}

public struct NullLogger: Logger {
    public init() {}
    public func log(_ level: LogLevel, _ message: @autoclosure () -> String) {}
}
