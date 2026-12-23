@testable import AppCore
import Foundation
import Testing

private let (i1, i2) = (Probe.ints[0], Probe.ints[1])
private let (s1, s2) = (Probe.texts[0], Probe.texts[1])

private func probe(_ v: String) -> [String] { [v] }
private func probe(_ v: [String]) -> [String] { v }
private func probe(_ f: (Int) -> String) -> [String] { [f(i1)] + Probe.counts.map(f) }
private func probe(_ f: (String) -> String) -> [String] { [f(s1)] }
private func probe(_ f: (Int, Int) -> String) -> [String] { [f(i1, i2), f(1, 4), f(2, 4), f(5, 22)] }
private func probe(_ f: (String, String) -> String) -> [String] { [f(s1, s2)] }
private func probe(_ f: (Int, String) -> String) -> [String] { [f(i1, s1)] }
private func probe(_ f: (VideoTrendVerdict) -> String) -> [String] { VideoTrendVerdict.allCases.map(f) }

extension LocalizationAuditTests {
    static func fields(of s: VideoTestStrings) -> [String: [String]] {
        [
            "cameraTests": probe(s.cameraTests), "jumpTitle": probe(s.jumpTitle), "jumpSubtitle": probe(s.jumpSubtitle),
            "sprintTitle": probe(s.sprintTitle), "sprintSubtitle": probe(s.sprintSubtitle), "startJump": probe(s.startJump),
            "startSprint": probe(s.startSprint), "jumpEmpty": probe(s.jumpEmpty), "sprintEmpty": probe(s.sprintEmpty),
            "latest": probe(s.latest), "history": probe(s.history), "howToFilm": probe(s.howToFilm),
            "measureSpeed": probe(s.measureSpeed),
            "jumpSteps": probe(s.jumpSteps), "jumpOf": probe(s.jumpOf), "countdown": probe(s.countdown),
            "jumpNow": probe(s.jumpNow), "record": probe(s.record), "stop": probe(s.stop), "analyzing": probe(s.analyzing),
            "takeOff": probe(s.takeOff), "landing": probe(s.landing), "flightTime": probe(s.flightTime),
            "adjustHint": probe(s.adjustHint), "notFound": probe(s.notFound), "legsBent": probe(s.legsBent),
            "implausible": probe(s.implausible), "frameResolution": probe(s.frameResolution), "retake": probe(s.retake),
            "useJump": probe(s.useJump), "finish": probe(s.finish), "cancel": probe(s.cancel), "best": probe(s.best),
            "jumpNumber": probe(s.jumpNumber),
            "trendTitle": probe(s.trendTitle), "verdict": probe(s.verdict), "baselineNote": probe(s.baselineNote),
            "needsMore": probe(s.needsMore), "jumpMethod": probe(s.jumpMethod), "jumpNoise": probe(s.jumpNoise),
            "setupWholeRun": probe(s.setupWholeRun), "setupWholeRunDetail": probe(s.setupWholeRunDetail),
            "setupFinishZone": probe(s.setupFinishZone), "setupFinishZoneDetail": probe(s.setupFinishZoneDetail),
            "markersEvery": probe(s.markersEvery), "profileNeeds5": probe(s.profileNeeds5), "markerSteps": probe(s.markerSteps),
            "placeWholeRun": probe(s.placeWholeRun), "placeFinishZone": probe(s.placeFinishZone), "landscapeHint": probe(s.landscapeHint), "levelHint": probe(s.levelHint),
            "startHint": probe(s.startHint), "wearingWatch": probe(s.wearingWatch), "wearingWatchDetail": probe(s.wearingWatchDetail),
            "finishZoneNeedsWatch": probe(s.finishZoneNeedsWatch), "bodyMass": probe(s.bodyMass), "height": probe(s.height),
            "airNote": probe(s.airNote), "next": probe(s.next),
            "placeMarkers": probe(s.placeMarkers), "dragHint": probe(s.dragHint), "markerName": probe(s.markerName),
            "middleMarker": probe(s.middleMarker), "middleHint": probe(s.middleHint), "moveLeft": probe(s.moveLeft),
            "moveRight": probe(s.moveRight), "moveUp": probe(s.moveUp), "moveDown": probe(s.moveDown),
            "markerPicture": probe(s.markerPicture), "markersOutOfOrder": probe(s.markersOutOfOrder),
            "chooseVideo": probe(s.chooseVideo), "chooseVideoHint": probe(s.chooseVideoHint),
            "loadingVideo": probe(s.loadingVideo), "videoUnreadable": probe(s.videoUnreadable),
            "resultImplausible": probe(s.resultImplausible), "adjustMarkers": probe(s.adjustMarkers),
            "approximateTiming": probe(s.approximateTiming), "clipFrameRate": probe(s.clipFrameRate), "findingRun": probe(s.findingRun),
            "analyzingRun": probe(s.analyzingRun), "markClap": probe(s.markClap), "clapHint": probe(s.clapHint),
            "skipClap": probe(s.skipClap), "noRunner": probe(s.noRunner), "markerMissed": probe(s.markerMissed), "save": probe(s.save),
            "time30": probe(s.time30), "topSpeed": probe(s.topSpeed), "fastestSegment": probe(s.fastestSegment),
            "splits": probe(s.splits), "marker": probe(s.marker), "time": probe(s.time), "segment": probe(s.segment),
            "startFromWatch": probe(s.startFromWatch), "startFromVideo": probe(s.startFromVideo), "startNone": probe(s.startNone),
            "watchUsed": probe(s.watchUsed), "watchNoMotionData": probe(s.watchNoMotionData), "watchNoClap": probe(s.watchNoClap),
            "watchClapNotFound": probe(s.watchClapNotFound), "watchStartNotFound": probe(s.watchStartNotFound),
            "watchStartMismatch": probe(s.watchStartMismatch), "watchPending": probe(s.watchPending),
            "profileTitle": probe(s.profileTitle), "f0": probe(s.f0), "v0": probe(s.v0), "pmax": probe(s.pmax),
            "slope": probe(s.slope), "vmax": probe(s.vmax), "approximate": probe(s.approximate),
            "approximateNote": probe(s.approximateNote), "profileMethod": probe(s.profileMethod),
            "profileMissing": probe(s.profileMissing), "sprintNoise": probe(s.sprintNoise), "timeTrend": probe(s.timeTrend),
            "speedTrend": probe(s.speedTrend),
            "mssCounts": probe(s.mssCounts), "mssNeedsGPS": probe(s.mssNeedsGPS), "mssSlower": probe(s.mssSlower),
            "mssFaster": probe(s.mssFaster), "mssRule": probe(s.mssRule),
            "privacy": probe(s.privacy), "saveToPhotos": probe(s.saveToPhotos), "savedToPhotos": probe(s.savedToPhotos),
            "cameraDenied": probe(s.cameraDenied), "openSettings": probe(s.openSettings),
            "cameraUnavailable": probe(s.cameraUnavailable), "filmedAt": probe(s.filmedAt), "lowFrameRate": probe(s.lowFrameRate),
            "deleteTest": probe(s.deleteTest), "airFromSession": probe(s.airFromSession), "airAssumed": probe(s.airAssumed),
        ]
    }
}

struct VideoTestLocalizationTests {
    /// One previous test reads differently from several in every language.
    @Test func baselineOfOneTestHasItsOwnSentence() {
        for language in AppLanguage.allCases {
            let s = L10n.video(language)
            #expect(s.baselineNote(1) != s.baselineNote(2).replacingOccurrences(of: "2", with: "1"), "\(language)")
            #expect(!s.baselineNote(1).contains("1"), "\(language)")
        }
    }

    /// The sessions count is 3 in practice: Czech uses the 2–4 form there, and 5 another.
    @Test func czechSessionsPlural() {
        let cs = L10n.video(.cs)
        #expect(cs.mssNeedsGPS(3, 1).contains("3 tréninky"))
        #expect(cs.mssNeedsGPS(5, 1).contains("5 tréninků"))
        #expect(L10n.video(.en).mssNeedsGPS(3, 2).contains("3 sessions"))
    }

    @Test func everyVerdictAndWatchNoteHasText() {
        for language in AppLanguage.allCases {
            let s = L10n.video(language)
            let verdicts = Set(VideoTrendVerdict.allCases.map(s.verdict))
            #expect(verdicts.count == VideoTrendVerdict.allCases.count, "\(language)")
            let notes: [SprintWatchNote] = [.used, .noMotionData, .noClap, .clapNotFound, .startNotFound, .startMismatch]
            #expect(Set(notes.map(s.watchNote)).count == notes.count, "\(language)")
            #expect(!s.mss(.needsGPS(sessions: 1)).isEmpty)
        }
    }

    @Test func signedPercentUsesTheLanguagesSeparator() {
        #expect(VideoTestStrings.signedPercent(3.14, language: .en) == "+3.1 %")
        #expect(VideoTestStrings.signedPercent(-3.14, language: .cs) == "−3,1 %")
        #expect(VideoTestStrings.signedPercent(0.01, language: .de) == "±0,0 %")
    }
}
