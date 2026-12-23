import Foundation

extension L10n {
    /// Text for the camera jump and sprint tests in the current language.
    public static var video: VideoTestStrings { video(.current) }

    public static func video(_ language: AppLanguage) -> VideoTestStrings {
        switch language {
        case .en: .en
        case .cs: .cs
        case .de: .de
        case .fr: .fr
        case .es: .es
        case .pl: .pl
        }
    }
}

/// Every text of the camera tests; its own table so this work stays in its own files. Adding a
/// field forces every language to fill it in.
public struct VideoTestStrings: Sendable {
    // Names
    public let cameraTests: String
    public let jumpTitle: String
    public let jumpSubtitle: String
    public let sprintTitle: String
    public let sprintSubtitle: String
    public let startJump: String
    public let startSprint: String
    public let jumpEmpty: String
    public let sprintEmpty: String
    public let latest: String
    public let history: String
    public let howToFilm: String
    public let measureSpeed: String

    // Jump: setup and capture
    public let jumpSteps: [String]
    /// Jump number, jumps per test.
    public let jumpOf: @Sendable (Int, Int) -> String
    /// Seconds left before the recording starts.
    public let countdown: @Sendable (Int) -> String
    public let jumpNow: String
    public let record: String
    public let stop: String
    public let analyzing: String
    public let takeOff: String
    public let landing: String
    /// Formatted seconds.
    public let flightTime: @Sendable (String) -> String
    public let adjustHint: String
    public let notFound: String
    public let legsBent: String
    public let implausible: String
    /// Formatted centimetres.
    public let frameResolution: @Sendable (String) -> String
    public let retake: String
    public let useJump: String
    public let finish: String
    public let cancel: String
    public let best: String
    /// Jump number.
    public let jumpNumber: @Sendable (Int) -> String

    // Jump: results and trend
    public let trendTitle: String
    public let verdict: @Sendable (VideoTrendVerdict) -> String
    /// Tests in the baseline.
    public let baselineNote: @Sendable (Int) -> String
    public let needsMore: String
    public let jumpMethod: String
    public let jumpNoise: String

    // Sprint: setup
    public let setupWholeRun: String
    public let setupWholeRunDetail: String
    public let setupFinishZone: String
    public let setupFinishZoneDetail: String
    public let markersEvery: String
    public let profileNeeds5: String
    public let markerSteps: String
    /// Formatted metres from the line.
    public let placeWholeRun: @Sendable (String) -> String
    public let placeFinishZone: @Sendable (String) -> String
    public let landscapeHint: String
    public let levelHint: String
    public let startHint: String
    public let wearingWatch: String
    public let wearingWatchDetail: String
    public let finishZoneNeedsWatch: String
    public let bodyMass: String
    public let height: String
    public let airNote: String
    public let next: String

    // Sprint: capture and analysis
    public let placeMarkers: String
    public let dragHint: String
    /// Formatted marker distance such as "30 m".
    public let markerName: @Sendable (String) -> String
    /// Formatted marker distance.
    public let middleMarker: @Sendable (String) -> String
    public let middleHint: String
    public let moveLeft: String
    public let moveRight: String
    public let moveUp: String
    public let moveDown: String
    /// The slider that picks the frame the markers are placed on.
    public let markerPicture: String
    public let markersOutOfOrder: String
    public let chooseVideo: String
    public let chooseVideoHint: String
    public let loadingVideo: String
    public let videoUnreadable: String
    public let resultImplausible: String
    public let adjustMarkers: String
    public let approximateTiming: String
    /// Frames per second and the formatted seconds of one frame.
    public let clipFrameRate: @Sendable (Int, String) -> String
    public let findingRun: String
    public let analyzingRun: String
    public let markClap: String
    public let clapHint: String
    public let skipClap: String
    public let noRunner: String
    /// Formatted marker distance.
    public let markerMissed: @Sendable (String) -> String
    public let save: String

    // Sprint: results
    public let time30: String
    public let topSpeed: String
    /// From and to, formatted metres.
    public let fastestSegment: @Sendable (String, String) -> String
    public let splits: String
    public let marker: String
    public let time: String
    public let segment: String
    public let startFromWatch: String
    public let startFromVideo: String
    public let startNone: String
    public let watchUsed: String
    public let watchNoMotionData: String
    public let watchNoClap: String
    public let watchClapNotFound: String
    public let watchStartNotFound: String
    public let watchStartMismatch: String
    public let watchPending: String
    public let profileTitle: String
    public let f0: String
    public let v0: String
    public let pmax: String
    public let slope: String
    public let vmax: String
    public let approximate: String
    public let approximateNote: String
    public let profileMethod: String
    public let profileMissing: String
    public let sprintNoise: String
    public let timeTrend: String
    public let speedTrend: String

    // Top speed and MSS
    public let mssCounts: String
    /// Sessions needed, sessions so far.
    public let mssNeedsGPS: @Sendable (Int, Int) -> String
    /// Percent of the GPS top speed.
    public let mssSlower: @Sendable (Int) -> String
    public let mssFaster: @Sendable (Int) -> String
    public let mssRule: String

    // Privacy and camera
    public let privacy: String
    public let saveToPhotos: String
    public let savedToPhotos: String
    public let cameraDenied: String
    public let openSettings: String
    public let cameraUnavailable: String
    /// Frames per second.
    public let filmedAt: @Sendable (Int) -> String
    public let lowFrameRate: @Sendable (Int) -> String
    public let deleteTest: String
    /// Formatted temperature such as "14 °C".
    public let airFromSession: @Sendable (String) -> String
    public let airAssumed: @Sendable (String) -> String
}

extension VideoTestStrings {
    public func watchNote(_ note: SprintWatchNote) -> String {
        switch note {
        case .used: watchUsed
        case .noMotionData: watchNoMotionData
        case .noClap: watchNoClap
        case .clapNotFound: watchClapNotFound
        case .startNotFound: watchStartNotFound
        case .startMismatch: watchStartMismatch
        }
    }

    public func mss(_ decision: VideoSprintMSSRule.Decision) -> String {
        switch decision {
        case .counts: mssCounts
        case .needsGPS(let sessions): mssNeedsGPS(VideoSprintMSSRule.minimumGPSSessions, sessions)
        case .slowerThanGPS(let percent): mssSlower(percent)
        case .fasterThanGPS(let percent): mssFaster(percent)
        }
    }

    /// Which temperature the air resistance used: a covering session's, or the 20 °C default.
    public func air(_ test: SprintTest) -> String {
        let degrees = WeatherStrings.degrees(test.airTemperatureC)
        return test.temperatureC != nil ? airFromSession(degrees) : airAssumed(degrees)
    }

    /// "+3.1 %" with the language's decimal separator. Cut to one decimal, not rounded, so the number
    /// beside a trend verdict sits on the verdict's side of its threshold (2.8 %, 2.9 %, 2 %, …):
    /// 2.76 % reads "+2.7 %" beside "No clear change", and only 2.8 % and above reads "+2.8 %".
    public static func signedPercent(_ value: Double, language: AppLanguage = .current) -> String {
        let cut = (abs(value) * 10 + 1e-9).rounded(.down) / 10
        let sign = cut == 0 ? "±" : value < 0 ? "−" : "+"
        return sign + Format.number(cut, digits: 1, language: language) + " %"
    }
}
