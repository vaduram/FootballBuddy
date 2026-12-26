@testable import AppCore
import Foundation
import Testing

struct LiveScreenTests {
    @Test func theDefaultsStartWithTheirBigNumber() {
        #expect(LiveScreenLayout(kind: .match).fields.prefix(5) == [.periodClock, .heartRate, .distance, .topSpeed, .sprints])
        #expect(LiveScreenLayout(kind: .training).fields.first == .totalTime)
        let run = LiveScreenLayout(kind: .run).pages()
        #expect(run.big == .pace)
        #expect(run.grid == [.heartRate, .distance, .totalTime, .average])
        #expect(run.more == [[.calories, .topSpeed]])
        for kind in LiveScreenKind.allCases {
            #expect(kind.defaultFields.allSatisfy(kind.available.contains))
        }
    }

    @Test func onlyFieldsWithALiveSourceAreOffered() {
        #expect(!LiveScreenKind.run.available.contains(.kicks))
        #expect(!LiveScreenKind.run.available.contains(.periodClock))
        #expect(!LiveScreenKind.match.available.contains(.calories))
        #expect(!LiveScreenKind.training.available.contains(.periodClock))
    }

    @Test func pagesHoldOneBigFourAndThenSix() {
        let all = LiveScreenLayout(kind: .match, fields: LiveScreenKind.match.available)
        let pages = all.pages()
        #expect(all.fields.count == 11)
        #expect(pages.grid.count == 4)
        #expect(pages.more.map(\.count) == [6])
        #expect(LiveScreenLayout(kind: .match, fields: [.kicks]).pages() == .init(big: .kicks, grid: [], more: []))
    }

    @Test func aStepWithAGoalTakesTheBigPlace() {
        let pages = LiveScreenLayout(kind: .run).pages(goalIsBig: true)
        #expect(pages.big == nil)
        #expect(pages.grid == [.pace, .heartRate, .distance, .totalTime])
        #expect(pages.more == [[.average, .calories, .topSpeed]])
    }

    @Test func addingRemovingAndMovingKeepOneFieldAtLeast() {
        var layout = LiveScreenLayout(kind: .training, fields: [.distance, .sprints])
        layout.add(.kicks)
        layout.add(.kicks)
        layout.add(.calories)
        #expect(layout.fields == [.distance, .sprints, .kicks])
        layout.move(from: [2], to: 0)
        #expect(layout.fields == [.kicks, .distance, .sprints])
        layout.move(from: [0], to: 3)
        #expect(layout.fields == [.distance, .sprints, .kicks])
        layout.remove(.distance)
        layout.remove(.sprints)
        layout.remove(.kicks)
        #expect(layout.fields == [.kicks])
        #expect(!layout.canRemove)
    }

    @Test func decodingSkipsWhatItDoesNotKnowAndFallsBack() throws {
        let json = #"{"match":["jumps","kicks","kicks","calories","distance"],"training":[],"run":["jumps"]}"#
        let layouts = try JSONDecoder().decode(LiveScreenLayouts.self, from: Data(json.utf8))
        #expect(layouts[.match].fields == [.kicks, .distance])
        #expect(layouts[.training].fields == LiveScreenKind.training.defaultFields)
        #expect(layouts[.run].fields == LiveScreenKind.run.defaultFields)
    }

    @Test func oldSettingsLoadAndTheChoiceSurvivesAndReachesTheWatch() throws {
        let old = try JSONDecoder().decode(AppSettings.self, from: Data("{}".utf8))
        #expect(old.liveScreens == LiveScreenLayouts())
        var settings = AppSettings()
        settings.liveScreens[.run] = LiveScreenLayout(kind: .run, fields: [.distance, .pace])
        let back = try JSONDecoder().decode(AppSettings.self, from: JSONEncoder().encode(settings))
        #expect(back.liveScreens[.run].fields == [.distance, .pace])
        #expect(!AppSettings.changesAnalysis(from: AppSettings(), to: settings))

        let watch = WatchSettings(settings: settings, maxHeartRate: 190)
        let received = try #require(WatchSettings(context: watch.context()))
        #expect(received.liveScreens?[.run].fields == [.distance, .pace])
        let olderPhone = try JSONDecoder().decode(WatchSettings.self, from: Data(#"{"maxHeartRate":190,"halfMinutes":45}"#.utf8))
        #expect(olderPhone.liveScreens == nil)
    }

    @Test func theDefaultIsNotStoredAsAChoice() {
        var layouts = LiveScreenLayouts()
        layouts[.match] = LiveScreenLayout(kind: .match)
        #expect(layouts == LiveScreenLayouts())
    }

    @Test func missingDataReadsAsDashes() {
        let empty = LiveMetrics()
        for field in [LiveField.heartRate, .speed, .topSpeed, .kicks, .pace, .average, .calories] {
            let kind: LiveScreenKind = field == .kicks ? .match : .run
            #expect(LiveFieldText(field, kind: kind, metrics: empty).value == "--", "\(field)")
        }
        #expect(LiveFieldText(.sprints, kind: .match, metrics: empty).value == "0")
    }

    @Test func valuesAreWrittenInTheAppsWay() {
        let metrics = LiveMetrics(periodSeconds: 1_421, totalSeconds: 1_500, meters: 3_240, speed: 3.5, topSpeed: 7.5)
        #expect(LiveFieldText(.periodClock, kind: .match, metrics: metrics, language: .en).value == "23:41")
        #expect(LiveFieldText(.periodClock, kind: .match, metrics: metrics, lowered: true, language: .en).value == "23′")
        #expect(LiveFieldText(.distance, kind: .match, metrics: metrics, language: .cs).value == "3,24")
        #expect(LiveFieldText(.topSpeed, kind: .match, metrics: metrics, language: .en).value == "27.0")
        #expect(LiveFieldText(.average, kind: .run, metrics: metrics, language: .en).value == "7:43")
        #expect(LiveFieldText(.average, kind: .training, metrics: metrics, language: .en).value == "7.8")
    }
}
