@testable import AppCore
import Foundation
import Testing

struct SupplementTests {
    let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Europe/Prague")!
        return calendar
    }()

    func date(_ month: Int, _ day: Int, _ hour: Int, _ minute: Int = 0) -> Date {
        calendar.date(from: DateComponents(year: 2027, month: month, day: day, hour: hour, minute: minute))!
    }

    func settings(_ supplements: Set<Supplement>, notifications: Bool = true) -> SupplementSettings {
        var settings = SupplementSettings()
        settings.noticeRead = date(1, 1, 8)
        settings.atHome = supplements
        settings.reminders = supplements
        settings.notifications = notifications
        return settings
    }

    @Test func nothingIsPlannedBeforeTheSafetyNoticeIsRead() {
        var settings = settings([.creatine])
        #expect(settings.planned == [.creatine])
        settings.noticeRead = nil
        #expect(settings.planned.isEmpty)
        #expect(SupplementPlanner.reminders(now: date(1, 16, 6), settings: settings, football: SupplementDay(), calendar: calendar).isEmpty)
    }

    @Test func onlyWhatMakesSenseForMostStartsWithItsReminder() {
        var settings = SupplementSettings()
        for supplement in Supplement.allCases { settings.setAtHome(supplement, true) }
        #expect(settings.reminders == [.creatine, .protein, .carbs, .vitaminD, .electrolytes, .vitaminB12])
        #expect(!settings.reminders.contains(where: { $0.verdict == .skip }))
        settings.setAtHome(.creatine, false)
        #expect(!settings.atHome.contains(.creatine) && !settings.reminders.contains(.creatine))
    }

    @Test func tickingTheSameThingTwiceKeepsAReminderTurnedOff() {
        var settings = SupplementSettings()
        settings.setAtHome(.creatine, true)
        settings.reminders.remove(.creatine)
        settings.setAtHome(.creatine, true)
        #expect(settings.reminders.isEmpty)
    }

    @Test func boostersAreNeverPlanned() {
        let settings = settings([.preWorkout])
        let football = SupplementDay(kickoffs: [date(1, 16, 15)])
        #expect(settings.planned.isEmpty)
        #expect(SupplementPlanner.doses(on: date(1, 16, 8), settings: settings, football: football, calendar: calendar).isEmpty)
    }

    @Test func aMatchDayIsOrderedByTime() {
        let settings = settings([.creatine, .caffeine, .protein, .carbs, .vitaminD, .beetroot])
        let football = SupplementDay(kickoffs: [date(1, 16, 14)], caffeineCutoffMinutes: 14 * 60)
        let doses = SupplementPlanner.doses(on: date(1, 16, 7), settings: settings, football: football, calendar: calendar)
        #expect(doses.map(\.supplement) == [.creatine, .carbs, .beetroot, .caffeine, .protein, .vitaminD])
        #expect(doses.map(\.due) == [date(1, 16, 8), date(1, 16, 11), date(1, 16, 11, 30), date(1, 16, 12, 55), date(1, 16, 16, 15),
                                     date(1, 16, 19)])
    }

    @Test func aDayWithoutFootballKeepsOnlyTheMeals() {
        let settings = settings([.creatine, .caffeine, .protein, .carbs, .vitaminD])
        let doses = SupplementPlanner.doses(on: date(1, 18, 7), settings: settings, football: SupplementDay(kickoffs: [date(1, 16, 14)]),
                                            calendar: calendar)
        #expect(doses.map(\.supplement) == [.creatine, .vitaminD])
    }

    @Test func lateCaffeineIsLeftOutAndSaid() {
        let settings = settings([.caffeine])
        let late = SupplementDay(kickoffs: [date(1, 16, 18)], caffeineCutoffMinutes: 14 * 60)
        #expect(SupplementPlanner.doses(on: date(1, 16, 7), settings: settings, football: late, calendar: calendar).isEmpty)
        #expect(SupplementPlanner.leavesOutCaffeine(on: date(1, 16, 7), settings: settings, football: late, calendar: calendar))
        let early = SupplementDay(kickoffs: [date(1, 16, 10, 15)], caffeineCutoffMinutes: 14 * 60)
        #expect(!SupplementPlanner.leavesOutCaffeine(on: date(1, 16, 7), settings: settings, football: early, calendar: calendar))
        #expect(!SupplementPlanner.leavesOutCaffeine(on: date(1, 17, 7), settings: settings, football: late, calendar: calendar))
    }

    @Test func vitaminDRunsFromOctoberToMarch() {
        let settings = settings([.vitaminD])
        for month in 1...12 {
            let doses = SupplementPlanner.doses(on: date(month, 10, 7), settings: settings, football: SupplementDay(), calendar: calendar)
            #expect(doses.isEmpty == (4...9).contains(month), "\(month)")
        }
    }

    @Test func proteinFollowsTheTrainingOrTheLastMatch() {
        let settings = settings([.protein])
        let training = SupplementDay(trainingEnds: [date(1, 19, 19, 30)])
        #expect(SupplementPlanner.doses(on: date(1, 19, 7), settings: settings, football: training, calendar: calendar).map(\.due)
            == [date(1, 19, 20)])
        let tournament = SupplementDay(kickoffs: [date(1, 16, 9), date(1, 16, 13)])
        #expect(SupplementPlanner.doses(on: date(1, 16, 7), settings: settings, football: tournament, calendar: calendar).map(\.due)
            == [date(1, 16, 15, 15)])
    }

    @Test func remindersGroupByTimeAndSkipWhatIsTaken() {
        var settings = settings([.creatine, .vitaminB12, .vitaminD])
        let now = date(1, 18, 6)
        settings.setTaken([.creatine], true, day: now, calendar: calendar)
        let reminders = SupplementPlanner.reminders(now: now, settings: settings, football: SupplementDay(), calendar: calendar)
        // Two times a day for seven days would be 14.
        #expect(reminders.count == SupplementPlanner.reminderLimit)
        #expect(reminders[0] == SupplementReminder(date: date(1, 18, 8), supplements: [.vitaminB12]))
        #expect(reminders[1] == SupplementReminder(date: date(1, 18, 19), supplements: [.vitaminD]))
        #expect(reminders[2] == SupplementReminder(date: date(1, 19, 8), supplements: [.creatine, .vitaminB12]))
    }

    @Test func remindersOffOrPastAreNotScheduled() {
        let off = settings([.creatine], notifications: false)
        #expect(SupplementPlanner.reminders(now: date(1, 18, 6), settings: off, football: SupplementDay(), calendar: calendar).isEmpty)
        let on = settings([.creatine])
        #expect(SupplementPlanner.reminders(now: date(1, 18, 9), settings: on, football: SupplementDay(), calendar: calendar).first?.date
            == date(1, 19, 8))
    }

    @Test func noReminderComesInTheHourBeforeAKickoff() {
        let settings = settings([.caffeine, .omega3, .creatine])
        let kickoffs = [date(1, 16, 8, 30), date(1, 17, 10, 15), date(1, 18, 19, 30)]
        let football = SupplementDay(kickoffs: kickoffs)
        let reminders = SupplementPlanner.reminders(now: date(1, 16, 5), settings: settings, football: football, calendar: calendar)
        #expect(!reminders.contains { QuietBeforeKickoff.isQuiet($0.date, kickoffs: kickoffs) })
        // Breakfast at 8:00 and dinner at 19:00 come before the quiet hour, caffeine keeps its time.
        #expect(reminders.contains(SupplementReminder(date: date(1, 16, 7, 29), supplements: [.creatine])))
        #expect(reminders.contains(SupplementReminder(date: date(1, 17, 9, 10), supplements: [.caffeine])))
        #expect(reminders.contains(SupplementReminder(date: date(1, 18, 18, 29), supplements: [.omega3])))
    }

    @Test func theRemindersStayUnderTheirLimit() {
        let kickoffs = (16...22).map { date(1, $0, 13) }
        let reminders = SupplementPlanner.reminders(now: date(1, 16, 5), settings: settings(Set(Supplement.allCases)),
                                                    football: SupplementDay(kickoffs: kickoffs), calendar: calendar)
        #expect(reminders.count == SupplementPlanner.reminderLimit)
        #expect(reminders == reminders.sorted { $0.date < $1.date })
    }

    @Test func ticksCountForTheirDayOnly() {
        var settings = settings([.creatine, .vitaminD])
        settings.setTaken([.creatine], true, day: date(1, 18, 8), calendar: calendar)
        settings.setTaken([.vitaminD], true, day: date(1, 18, 19), calendar: calendar)
        #expect(settings.taken(on: date(1, 18, 23), calendar: calendar) == [.creatine, .vitaminD])
        #expect(settings.taken(on: date(1, 19, 1), calendar: calendar).isEmpty)
        settings.setTaken([.creatine], false, day: date(1, 18, 20), calendar: calendar)
        #expect(settings.taken(on: date(1, 18, 23), calendar: calendar) == [.vitaminD])
        settings.setTaken([.creatine], true, day: date(1, 19, 8), calendar: calendar)
        #expect(settings.taken(on: date(1, 19, 9), calendar: calendar) == [.creatine])
    }

    @Test func onlyAKnownAdultGetsAdvice() {
        let now = date(6, 1, 12)
        #expect(SupplementAccess.of(birthYear: nil, now: now, calendar: calendar) == .unknownAge)
        #expect(SupplementAccess.of(birthYear: 2012, now: now, calendar: calendar) == .minor)
        #expect(SupplementAccess.of(birthYear: 1990, now: now, calendar: calendar) == .adult)
    }

    @Test func settingsSurviveOldUnknownAndDamagedValues() throws {
        let old = try JSONDecoder().decode(AppSettings.self, from: Data("{}".utf8))
        #expect(old.supplements == SupplementSettings())
        let odd = try JSONDecoder().decode(SupplementSettings.self, from: Data(
            #"{"atHome":["creatine","unobtainium"],"reminders":["creatine"],"morningMinutes":5000,"eveningMinutes":1200}"#.utf8))
        #expect(odd.atHome == [.creatine] && odd.reminders == [.creatine])
        #expect(odd.morningMinutes == SupplementSettings.defaultMorningMinutes && odd.eveningMinutes == 1200)
        var app = AppSettings()
        app.supplements = settings([.creatine, .iron])
        app.supplements.setTaken([.iron], true, day: date(1, 18, 8), calendar: calendar)
        let back = try JSONDecoder().decode(AppSettings.self, from: JSONEncoder().encode(app))
        #expect(back.supplements == app.supplements)
        app.supplements.clear()
        #expect(app.supplements == SupplementSettings())
    }

    @Test func theReminderIsRecognisedAndNeverThinned() {
        let id = PhoneReminder.identifier(PhoneReminder.supplementPrefix, at: date(1, 18, 8))
        let parsed = PhoneReminder(identifier: id)
        let expected = PhoneReminder.supplements
        #expect(parsed == expected)
        #expect(ReminderKind.supplements.canThin == false)
    }

    @Test func ironComesFastingAndWhatGetsInItsWayMoves() {
        let settings = settings([.iron, .multivitamin, .calcium, .creatine])
        let doses = SupplementPlanner.doses(on: date(1, 18, 6), settings: settings, football: SupplementDay(), calendar: calendar)
        #expect(doses.map(\.supplement) == [.iron, .creatine, .calcium, .multivitamin])
        #expect(doses.map(\.due) == [date(1, 18, 7), date(1, 18, 8), date(1, 18, 19), date(1, 18, 19)])
        #expect(doses.map(\.timing) == [.beforeBreakfast, .breakfast, .dinner, .dinner])
    }

    @Test func withoutIronNothingMoves() {
        let doses = SupplementPlanner.doses(on: date(1, 18, 6), settings: settings([.multivitamin, .calcium, .zinc]),
                                            football: SupplementDay(), calendar: calendar)
        #expect(doses.map(\.supplement) == [.multivitamin, .calcium, .zinc])
        #expect(doses.map(\.due) == [date(1, 18, 8), date(1, 18, 19), date(1, 18, 19)])
    }

    @Test func aVeryEarlyBreakfastKeepsIronOnTheSameDayAndSaysSo() {
        var settings = settings([.iron])
        settings.morningMinutes = 30
        let doses = SupplementPlanner.doses(on: date(1, 18, 6), settings: settings, football: SupplementDay(), calendar: calendar)
        #expect(doses.map(\.due) == [date(1, 18, 0)])
        #expect(SupplementPlanner.ironLacksTimeBeforeBreakfast(settings))
        settings.morningMinutes = 60
        #expect(!SupplementPlanner.ironLacksTimeBeforeBreakfast(settings))
    }

    @Test func noBreakfastAndDinnerTimePutsAPairCloserThanTheGap() {
        let times = Array(stride(from: 0, to: 1440, by: 15)) + [1, 59, 61, 119, 121, 1439]
        var settings = settings([.iron, .calcium, .zinc, .magnesium, .multivitamin])
        var broken: [String] = []
        for morning in times {
            for evening in times {
                settings.morningMinutes = morning
                settings.eveningMinutes = evening
                let iron = SupplementSpacing.ironMinutes(breakfast: morning)
                if iron < 0 || iron > morning { broken.append("iron \(morning)") }
                for supplement in SupplementSpacing.keptFromIron {
                    let slot = SupplementSpacing.slot(for: supplement, settings: settings)
                    let kept = slot.map { (0..<1440).contains($0.minutes) && !$0.tooClose
                        && SupplementSpacing.distance($0.minutes, iron) >= SupplementSpacing.gapMinutes } ?? false
                    if !kept { broken.append("\(supplement) \(morning) \(evening)") }
                }
            }
        }
        #expect(broken.isEmpty, "\(broken.prefix(10))")
    }

    /// The quiet hour brings reminders forward; a pair must not meet that way either, unless the card says so.
    @Test func noKickoffBringsAPairOfRemindersCloserThanTheGap() {
        var settings = settings([.iron, .calcium, .multivitamin])
        var broken: [String] = []
        for morning in stride(from: 6 * 60, through: 11 * 60, by: 30) {
            for kickoff in stride(from: 7 * 60, through: 22 * 60, by: 15) {
                settings.morningMinutes = morning
                settings.eveningMinutes = morning + 30
                let football = SupplementDay(kickoffs: [date(1, 16, kickoff / 60, kickoff % 60)])
                let reminders = SupplementPlanner.reminders(now: date(1, 16, 0), settings: settings, football: football, calendar: calendar)
                    .filter { calendar.isDate($0.date, inSameDayAs: date(1, 16, 12)) }
                let flagged = SupplementPlanner.tooCloseToIron(on: date(1, 16, 0), settings: settings, football: football,
                                                               calendar: calendar)
                guard let iron = reminders.first(where: { $0.supplements.contains(.iron) }) else { continue }
                for reminder in reminders {
                    for supplement in reminder.supplements where supplement != .iron && !flagged.contains(supplement) {
                        if abs(reminder.date.timeIntervalSince(iron.date)) < Double(SupplementSpacing.gapMinutes * 60) {
                            broken.append("\(supplement) \(morning) \(kickoff)")
                        }
                    }
                }
            }
        }
        #expect(broken.isEmpty, "\(broken.prefix(10))")
    }

    @Test func hintsAreShortAndTheIronOneIsInTheReminder() {
        for language in AppLanguage.allCases {
            let strings = SupplementStrings.strings(language)
            for supplement in Supplement.allCases {
                let explained = (strings.hint(supplement) == nil) == (strings.reason(supplement) == nil)
                #expect(explained, "\(language) \(supplement)")
                if let hint = strings.hint(supplement) {
                    #expect((2...5).contains(hint.split(separator: " ").count), "\(language) \(hint)")
                }
            }
        }
        #expect(SupplementStrings.en.list([.iron, .creatine]) == "Iron (empty stomach, no coffee), Creatine")
    }

    /// The numbers must be the same in every language, whatever its thousands separator.
    @Test func everyLanguageGivesTheSameDoses() {
        func numbers(_ text: String) -> [String] {
            let joined = text.replacingOccurrences(of: "(?<=[0-9])[ .,\u{00A0}\u{202F}](?=[0-9]{3})", with: "", options: .regularExpression)
            return joined.split { !$0.isNumber }.map(String.init).filter { !$0.isEmpty }.sorted()
        }
        for supplement in Supplement.allCases {
            let english = numbers(SupplementStrings.en.advice(supplement) + (SupplementStrings.en.reason(supplement) ?? ""))
            for language in AppLanguage.allCases {
                let strings = SupplementStrings.strings(language)
                #expect(numbers(strings.advice(supplement) + (strings.reason(supplement) ?? "")) == english, "\(supplement) \(language)")
            }
        }
        for language in AppLanguage.allCases {
            #expect(SupplementStrings.strings(language).safety.count == SupplementStrings.en.safety.count)
        }
    }
}

extension LocalizationAuditTests {
    static func fields(of s: SupplementStrings) -> [String: [String]] {
        ["title": [s.title], "offer": [s.offer], "offerOpen": [s.offerOpen], "offerDismiss": [s.offerDismiss], "intro": [s.intro],
         "atHome": [s.atHome], "verdict": Supplement.Verdict.allCases.map(s.verdict), "name": Supplement.allCases.map(s.name),
         "advice": Supplement.allCases.map(s.advice), "when": Supplement.Timing.allCases.map(s.when), "remind": [s.remind],
         "hint": Supplement.allCases.compactMap(s.hint), "reason": Supplement.allCases.compactMap(s.reason),
         "ironDoctor": [s.ironDoctor], "ironTooEarly": [s.ironTooEarly], "tooCloseToIron": [s.tooCloseToIron], "apartNote": [s.apartNote],
         "timesTitle": [s.timesTitle], "morning": [s.morning], "evening": [s.evening], "notifications": [s.notifications],
         "notificationsNote": [s.notificationsNote], "todayTitle": [s.todayTitle], "taken": [s.taken], "change": [s.change],
         "lateCaffeine": [s.lateCaffeine], "safetyTitle": [s.safetyTitle], "safety": s.safety, "safetyConfirm": [s.safetyConfirm],
         "needsBirthYear": [s.needsBirthYear], "adultsOnly": [s.adultsOnly], "sourcesTitle": [s.sourcesTitle]]
    }
}
