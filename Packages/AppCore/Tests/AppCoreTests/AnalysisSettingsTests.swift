import Foundation
import Testing
@testable import AppCore

@Suite struct AnalysisSettingsTests {
    private static var unrelated: [(String, (inout AppSettings) -> Void)] { [
        ("nextMatchDate", { $0.nextMatchDate = Date(timeIntervalSince1970: 1_800_000_000) }),
        ("defaultHalfMinutes", { $0.defaultHalfMinutes = 40 }),
        ("saveToHealth", { $0.saveToHealth.toggle() }),
        ("warmUpReminder", { $0.warmUpReminder.toggle() }),
        ("collectKickData", { $0.collectKickData.toggle() }),
        ("collectRepMotion", { $0.collectRepMotion.toggle() }),
        ("waterLockInMatch", { $0.waterLockInMatch.toggle() }),
        ("halfTimeTips", { $0.halfTimeTips.toggle() }),
        ("checkInReminderHour", { $0.checkInReminderHour = 7 }),
        ("checkInHourChosen", { $0.checkInHourChosen.toggle() }),
        ("sleepSource", { $0.sleepSource = .source("Oura") }),
    ] }

    private static var related: [(String, (inout AppSettings) -> Void)] { [
        ("maxHeartRateSource", { $0.maxHeartRateSource = .custom(201) }),
        ("birthYear", { $0.birthYear = 1990 }),
        ("speedZoneMode", { $0.speedZoneMode = .personal }),
        ("heartRateZoneMode", { $0.heartRateZoneMode = .reserve }),
        ("sprintMinDuration", { $0.sprintMinDuration = 3 }),
        ("restingHeartRateSource", { $0.restingHeartRateSource = .source("Oura") }),
        ("position", { $0.position = .goalkeeper }),
        ("valuesFrom", { $0.valuesFrom = .women }),
        ("pitches", { $0.pitches = [PitchCalibration(name: "A", corners: [GeoCoordinate(latitude: 49, longitude: 17), GeoCoordinate(latitude: 49, longitude: 17.001), GeoCoordinate(latitude: 49.001, longitude: 17.001), GeoCoordinate(latitude: 49.001, longitude: 17)])] }),
    ] }

    @Test func settingsTheAnalysisDoesNotReadSkipTheRecompute() {
        for (name, change) in Self.unrelated {
            var next = AppSettings()
            change(&next)
            #expect(next != AppSettings(), "\(name) must change the settings")
            #expect(!AppSettings.changesAnalysis(from: AppSettings(), to: next), "\(name)")
        }
    }

    @Test func settingsTheAnalysisReadsStartTheRecompute() {
        for (name, change) in Self.related {
            var next = AppSettings()
            change(&next)
            #expect(next != AppSettings(), "\(name) must change the settings")
            #expect(AppSettings.changesAnalysis(from: AppSettings(), to: next), "\(name)")
        }
    }

    @Test func noChangeIsNoRecompute() {
        #expect(!AppSettings.changesAnalysis(from: AppSettings(), to: AppSettings()))
    }

    @Test func mixedEditCountsBecauseOfTheRelatedField() {
        var next = AppSettings()
        next.checkInReminderHour = 8
        next.birthYear = 2001
        #expect(AppSettings.changesAnalysis(from: AppSettings(), to: next))
    }

    /// The list of unrelated settings stays honest: the analysis of a session does not move when they change.
    @Test func unrelatedSettingsLeaveTheSummaryIdentical() {
        let record = DemoData.session(kind: .match, startDate: Date(timeIntervalSince1970: 1_795_870_800), effort: 7, seed: 18)
        let context = AnalysisContext(currentYear: 2026)
        let base = SessionSummary(record: record, analysis: SessionAnalysis(record: record, settings: AppSettings(), context: context))
        for (name, change) in Self.unrelated {
            var next = AppSettings()
            change(&next)
            let summary = SessionSummary(record: record, analysis: SessionAnalysis(record: record, settings: next, context: context))
            #expect(summary == base, "\(name)")
        }
    }
}
