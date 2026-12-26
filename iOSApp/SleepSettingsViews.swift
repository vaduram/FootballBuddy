import AppCore
import SwiftUI

extension AppModel {
    /// The sleep need answer, the shift switch, the night labels and the departure times (SleepProfile). They move the plan, so the
    /// bedtime reminders are worked out again by the existing computation.
    func updateSleepProfile(_ change: (inout SleepProfile) -> Void) {
        updateWithoutReindex { change(&$0.sleepProfile) }
        rescheduleBedtimeReminders()
    }
}

/// "How many hours of sleep do you need to feel rested?": in the onboarding and in the sleep settings.
struct SleepNeedRow: View {
    private let showsNote: Bool
    @Environment(AppModel.self) private var model

    init(showsNote: Bool = true) {
        self.showsNote = showsNote
    }

    var body: some View {
        let t = L10n.sleepProfile
        VStack(alignment: .leading, spacing: 8) {
            Text(verbatim: t.needQuestion)
                .font(.subheadline.weight(.semibold))
                .fixedSize(horizontal: false, vertical: true)
            Picker(selection: Binding(
                get: { model.settings.sleepProfile.needAnswerHours },
                set: { value in model.updateSleepProfile { $0.needAnswerHours = value } }
            )) {
                Text(verbatim: t.needNotSure).tag(Double?.none)
                ForEach(SleepProfile.answerChoices, id: \.self) { hours in
                    Text(verbatim: L10n.strings(.current).hours(Int(hours * 60))).tag(Double?.some(hours))
                }
            } label: {
                Text(verbatim: t.needQuestion)
            }
            .labelsHidden()
            .pickerStyle(.menu)
            if showsNote {
                Text(verbatim: t.needQuestionNote)
                    .font(.footnote)
                    .foregroundStyle(Theme.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

/// Settings → Sleep: the need question, the shift switch and the labels for the last nights.
struct SleepSettingsView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        let t = L10n.sleepProfile
        List {
            Section {
                SleepNeedRow(showsNote: false)
            } header: {
                SettingsHeader(about: t.sleepSettingsTitle, [t.needQuestionNote])
            } footer: {
                Text(verbatim: MeStrings.current.choiceStays)
            }
            Section {
                Toggle(isOn: Binding(
                    get: { model.settings.sleepProfile.worksShifts },
                    set: { value in model.updateSleepProfile { $0.worksShifts = value } }
                )) {
                    Text(verbatim: t.worksShifts)
                }
            } header: {
                SettingsHeader(about: t.worksShifts, [t.worksShiftsNote])
            }
            Section {
                MarkNightsList()
            } header: {
                SettingsHeader(t.markNightTitle, [t.markNightNote])
            }
        }
        .scrollContentBackground(.hidden)
        .readableWidth()
        .background(Theme.background)
        .navigationTitle(Text(verbatim: t.sleepSettingsTitle))
        .navigationBarTitleDisplayMode(.inline)
    }
}

/// The last nights, each with a label the player can put on it (night shift, unusual night). A labelled night is left out of the
/// usual range and the regularity; it is never a verdict. Rows of a List: outside one a menu picker hides the night it belongs to.
struct MarkNightsList: View {
    @Environment(AppModel.self) private var model
    private static let shown = 10

    var body: some View {
        let t = L10n.sleepProfile
        let nights = Array(model.sleepNights.filter(\.countsAsNight).sorted { $0.day > $1.day }.prefix(Self.shown))
        ForEach(nights, id: \.day) { (night: SleepNight) in
            Picker(selection: Binding(
                get: { model.settings.sleepProfile.label(ofNight: night.day, calendar: .current) },
                set: { label in model.updateSleepProfile { $0.setLabel(label, ofNight: night.day, calendar: .current) } }
            )) {
                Text(verbatim: t.labelNone).tag(NightLabel?.none)
                Text(verbatim: t.labelNightShift).tag(NightLabel?.some(.nightShift))
                Text(verbatim: t.labelUnusual).tag(NightLabel?.some(.unusual))
            } label: {
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: ScheduleFormat.dayMonth(Calendar.current.storedDay(night.day), language: .current))
                        .font(.subheadline.weight(.semibold))
                    Text(verbatim: L10n.strings(.current).hours(Int((night.hours * 60).rounded())))
                        .font(.caption)
                        .foregroundStyle(Theme.secondary)
                }
            }
            .pickerStyle(.menu)
        }
    }
}

/// The labels for the last nights on their own screen, opened from the Sleep sheet so that the sheet stays short.
struct MarkNightsView: View {
    var body: some View {
        let t = L10n.sleepProfile
        List {
            Section {
                MarkNightsList()
            } header: {
                SettingsHeader(about: t.markNightTitle, [t.markNightNote])
            }
        }
        .scrollContentBackground(.hidden)
        .readableWidth()
        .background(Theme.background)
        .navigationTitle(Text(verbatim: t.markNightTitle))
        .navigationBarTitleDisplayMode(.inline)
    }
}

/// On the Sleep sheet: average fall-asleep and wake-up time after a week, the variation after about six weeks, and the
/// way to the labels for the last nights. Information only.
struct SleepRegularitySection: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        let t = L10n.sleepProfile
        let report = SleepRegularityCalculator.report(nights: model.sleepNights, profile: model.settings.sleepProfile,
                                                      today: Date(), calendar: .current)
        Divider().overlay(Theme.divider)
        VStack(alignment: .leading, spacing: 10) {
            Text(verbatim: t.regularityTitle.uppercased())
                .font(.caption.weight(.bold))
                .kerning(0.8)
                .foregroundStyle(Theme.secondary)
            ForEach(Array(report.lines().enumerated()), id: \.offset) { index, line in
                Text(verbatim: line)
                    .font(index == 0 ? .subheadline : .footnote)
                    .foregroundStyle(index == 0 ? Theme.text : Theme.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        Divider().overlay(Theme.divider)
        NavigationLink {
            MarkNightsView()
        } label: {
            HStack(spacing: 10) {
                Text(verbatim: t.markNightTitle)
                    .font(.subheadline.weight(.semibold))
                Spacer(minLength: 8)
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Theme.secondary)
                    .accessibilityHidden(true)
            }
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.press)
    }
}

/// The optional departure time of an away match: the toggle and the time.
struct DepartureFields: View {
    @Binding var departs: Bool
    @Binding var departure: Date

    var body: some View {
        let t = L10n.sleepProfile
        Toggle(isOn: $departs) {
            Text(verbatim: t.departureLabel)
        }
        if departs {
            DatePicker(selection: $departure, displayedComponents: .hourAndMinute) {
                Text(verbatim: t.departureLabel)
            }
        }
    }

    static func date(minutes: Int?) -> Date {
        let minutes = minutes ?? 9 * 60
        return Calendar.current.date(bySettingHour: minutes / 60, minute: minutes % 60, second: 0, of: Date()) ?? Date()
    }

    static func minutes(_ date: Date) -> Int {
        let parts = Calendar.current.dateComponents([.hour, .minute], from: date)
        return (parts.hour ?? 0) * 60 + (parts.minute ?? 0)
    }
}

/// For a fixture from the calendar, which the app does not edit: only the departure time.
struct DepartureSheet: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    let fixture: Fixture
    @State private var departs = false
    @State private var departure = DepartureFields.date(minutes: nil)

    var body: some View {
        let t = L10n.sleepProfile
        NavigationStack {
            Form {
                Section {
                    FixtureRow(fixture: fixture)
                }
                Section {
                    DepartureFields(departs: $departs, departure: $departure)
                } footer: {
                    Text(verbatim: t.departureNote)
                }
            }
            .scrollContentBackground(.hidden)
            .readableWidth()
            .background(Theme.background)
            .navigationTitle(Text(verbatim: t.departureLabel))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        let minutes = departs ? DepartureFields.minutes(departure) : nil
                        model.updateSleepProfile { $0.setDeparture(minutes: minutes, fixture: fixture.id) }
                        model.doneNotice = DoneNotice(text: FeedbackStrings.current.saved)
                        dismiss()
                    }
                    .bold()
                }
            }
            .onAppear {
                if let minutes = model.settings.sleepProfile.departureMinutes[fixture.id] {
                    departs = true
                    departure = DepartureFields.date(minutes: minutes)
                }
            }
        }
    }
}
