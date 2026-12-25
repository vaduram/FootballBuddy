import AppCore
import SwiftUI
import UIKit

/// The settings, in groups under Me: one screen per group instead of one long list.
enum SettingsGroup: String, CaseIterable, Identifiable, Hashable {
    case profile, club, watch, reminders, body, data, about

    var id: Self { self }

    var title: String {
        switch self {
        case .profile: String(localized: "Profile and zones")
        case .club: String(localized: "Club, fixtures and pitches")
        case .watch: String(localized: "Watch and match")
        case .reminders: String(localized: "Reminders and check-in")
        case .body: String(localized: "Body, nutrition and pain")
        case .data: String(localized: "Health and data")
        case .about: String(localized: "About the app")
        }
    }

    /// A few of the rows inside, by their own names, so a setting can be found from the tile.
    var detail: String {
        let parts: [String] = switch self {
        case .profile: [String(localized: "Position"), String(localized: "Heart rate zones"), String(localized: "Speed zones")]
        case .club: [String(localized: "Club"), String(localized: "Team training"), String(localized: "Saved pitches")]
        case .watch: [String(localized: "Half length"), WatchPlayStrings.current.waterLockTitle, MatchDayStrings.current.settingsToggle]
        case .reminders: [String(localized: "Morning check-in"), String(localized: "Bedtime"), String(localized: "Habit questions")]
        case .body: [L10n.body.title, L10n.nutrition.settingsTitle, L10n.pain.logTitle]
        case .data: [String(localized: "Health data sources"), String(localized: "Backup"), String(localized: "Export sessions (CSV)")]
        case .about: [WatchPlayStrings.current.aboutTitle, L10n.safety.libraryTitle, String(localized: "Version")]
        }
        return parts.joined(separator: " · ")
    }

    var symbol: String {
        switch self {
        case .profile: "person.fill"
        case .club: "flag.fill"
        case .watch: "applewatch"
        case .reminders: "bell.fill"
        case .body: "figure.arms.open"
        case .data: "heart.text.square.fill"
        case .about: "info.circle.fill"
        }
    }

    var tint: Color {
        switch self {
        case .profile: Theme.accent
        case .club: Theme.seriesA
        case .watch: Theme.seriesB
        case .reminders: Theme.sleepCore
        case .body: Theme.heart
        case .data: Theme.sleepREM
        case .about: Theme.secondary
        }
    }
}

/// One group of settings, opened from its tile under Me.
struct SettingsGroupView: View {
    let group: SettingsGroup
    @Environment(AppModel.self) private var model
    @State private var confirmDeleteAll = false
    @State private var exportURLs: [URL] = []
    @State private var consentFiles: [URL] = []
    @State private var showsHalfByFormat = false

    private var sleepNeedSummary: String {
        guard let hours = model.settings.sleepProfile.needAnswerHours else { return L10n.sleepProfile.needNotSure }
        return L10n.strings(.current).hours(Int(hours * 60))
    }

    var body: some View {
        ScrollViewReader { proxy in
            List {
                switch group {
                case .profile:
                    youSection
                    zonesSection
                case .club:
                    clubSection
                    pitchesSection
                    TrainingWeekSection()
                case .watch:
                    watchSection
                    halfTimeTipsSection
                    playForFunSection
                    MatchDaySettingsSection()
                    kickDataSection
                    repCountingSection
                case .reminders:
                    remindersSection
                    checkInSection
                case .body:
                    BodySettingsSection()
                    NutritionSettingsSection()
                    SupplementSettingsSection()
                    HomeStrengthSettingsSection()
                    PainSettingsSection()
                case .data:
                    dataSection
                    BackupSection()
                case .about:
                    aboutSection
                }
            }
            .scrollContentBackground(.hidden)
            .readableWidth()
            .background(Theme.background)
            .navigationTitle(group.title)
            .navigationBarTitleDisplayMode(.inline)
            // Only the data group offers the recordings, so only it answers the consent request.
            .sheet(isPresented: Binding(
                get: { group == .data && model.showRecordingConsent }, set: { model.showRecordingConsent = $0 }
            ), onDismiss: {
                if model.settings.recordingSharingConsent != nil { exportURLs = consentFiles }
            }) {
                RecordingConsentSheet(files: consentFiles.isEmpty ? model.summaries.compactMap { model.exportFile($0.id) } : consentFiles)
            }
            // Prepared files are out of date after a new or deleted session, and gone after Delete all data.
            .onChange(of: model.summaries) {
                exportURLs = []
                consentFiles = []
            }
            .task { if model.demoScreen == "deleteall" { confirmDeleteAll = true } }
            // The `healthsave` and `notificationsoff` demo screens: scroll to their row once.
            .task {
                guard let target = model.settingsScrollTarget else { return }
                model.settingsScrollTarget = nil
                try? await Task.sleep(for: .milliseconds(400))
                withAnimation { proxy.scrollTo(target, anchor: .center) }
            }
        }
    }

    private var youSection: some View {
        Section {
            NavigationLink(value: Route.heartRate) {
                LabeledContent("Maximum heart rate", value: String(localized: "\(Int(model.currentMaxHeartRate.rounded())) bpm"))
            }
            Picker("Position", selection: Binding(
                get: { model.settings.position },
                set: { value in model.update { $0.position = value } }
            )) {
                Text("Not set").tag(PlayingPosition?.none)
                ForEach(PlayingPosition.allCases, id: \.self) { Text($0.title).tag(PlayingPosition?.some($0)) }
            }
            Picker("Stronger foot", selection: Binding(
                get: { model.settings.foot },
                set: { value in model.update { $0.foot = value } }
            )) {
                Text("Not set").tag(Foot?.none)
                ForEach(Foot.allCases, id: \.self) { Text($0.title).tag(Foot?.some($0)) }
            }
            Picker(selection: Binding(
                get: { model.settings.referenceValues },
                set: { value in model.update { $0.setReferenceValues(value) } }
            )) {
                ForEach(ReferenceValues.allCases, id: \.self) { Text(verbatim: ValuesStrings.current.name($0)).tag($0) }
            } label: {
                Text(verbatim: ValuesStrings.current.title)
            }
            .id("valuesfrom")
        } header: {
            Text("You")
        } footer: {
            Text(verbatim: ValuesStrings.current.footer)
        }
    }

    private var zonesSection: some View {
        Section("Zones") {
            NavigationLink(value: Route.speedZones) {
                LabeledContent("Speed zones", value: model.settings.speedZoneMode == .fixed ? L10n.metrics.modeStandard : L10n.metrics.modePersonal)
            }
            NavigationLink(value: Route.heartRate) {
                LabeledContent("Heart rate zones", value: model.settings.heartRateZoneMode == .reserve && model.restingHeartRateBaseline != nil
                               ? L10n.metrics.hrModeReserve : L10n.metrics.hrModeMaximum)
            }
        }
    }

    private var pitchesSection: some View {
        Section {
            NavigationLink(value: Route.pitches) {
                LabeledContent("Saved pitches", value: "\(model.settings.pitches.count)")
            }
            Toggle("Find pitches automatically", isOn: Binding(
                get: { model.settings.automaticPitchLookup },
                set: { value in model.updateWithoutReindex { $0.automaticPitchLookup = value } }
            ))
        } header: {
            Text("Pitches")
        } footer: {
            Text("After a session the app sends the area within about 300 m of it to OpenStreetMap's Overpass server to find the pitch, and the centre of a new pitch to Apple to name it after its street. Pitch outlines © OpenStreetMap contributors (ODbL).")
        }
    }

    private var clubSection: some View {
        Section("Club & fixtures") {
            NavigationLink(value: Route.club) {
                LabeledContent("Club", value: model.settings.club ?? String(localized: "Not set"))
            }
            NavigationLink(value: Route.fixtures) {
                LabeledContent("Fixtures", value: String(localized: "\(MatchSchedule.upcoming(model.fixtures, now: Date()).count) upcoming"))
            }
        }
    }

    private var watchSection: some View {
        Section {
            let status = model.watchStatus
            LabeledContent("Status", value: status.installed ? String(localized: "App installed")
                            : status.paired ? String(localized: "App not installed") : String(localized: "Not paired"))
            Stepper(value: Binding(
                get: { model.settings.defaultHalfMinutes },
                set: { value in model.update { $0.defaultHalfMinutes = value } }
            ), in: 10...60, step: 5) {
                LabeledContent("Half length", value: String(localized: "\(model.settings.defaultHalfMinutes) min"))
            }
            .accessibilityIdentifier("settings.halfLength")
            halfLengthByFormat
            Toggle(WatchPlayStrings.current.waterLockTitle, isOn: Binding(
                get: { model.settings.waterLock },
                set: { value in model.update { $0.waterLock = value } }
            ))
            .id("waterlock")
            NavigationLink(value: Route.liveScreen) {
                Text(verbatim: LiveScreenStrings.current.title)
            }
            Toggle(isOn: Binding(
                get: { model.settings.openGymOnWatch },
                set: { value in model.update { $0.openGymOnWatch = value } }
            )) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Open the gym session on the watch")
                    Text("Off: you can still start it on the watch yourself.")
                        .font(.footnote)
                        .foregroundStyle(Theme.secondary)
                }
            }
        } header: {
            Text("Apple Watch")
        } footer: {
            Text(verbatim: WatchPlayStrings.current.waterLockNote)
        }
    }

    private var halfTimeTipsSection: some View {
        Section {
            Toggle(HalfTimeTipStrings.current.switchTitle, isOn: Binding(
                get: { model.settings.halfTimeTips },
                set: { value in model.update { $0.halfTimeTips = value } }
            ))
            .id("halftimetips")
        } footer: {
            Text(verbatim: HalfTimeTipStrings.current.switchNote)
        }
    }

    private var playForFunSection: some View {
        Section {
            Toggle(MatchRecordStrings.current.funTitle, isOn: Binding(
                get: { model.settings.playForFun },
                set: { value in model.update { $0.playForFun = value } }
            ))
            .id("playforfun")
        } footer: {
            VStack(alignment: .leading, spacing: 8) {
                Text(verbatim: MatchRecordStrings.current.funDetail)
                Text(verbatim: MatchRecordStrings.current.funWhy)
            }
        }
    }

    private var dataSection: some View {
        Section("Data") {
            Toggle(isOn: Binding(
                get: { model.settings.saveToHealth },
                set: { value in model.update { $0.saveToHealth = value } }
            )) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Save effort to Health")
                    Text("Apple Watch always saves the workout itself to Health.")
                        .font(.footnote)
                        .foregroundStyle(Theme.secondary)
                }
            }
            .id("data")
            Toggle(isOn: Binding(
                get: { model.settings.automaticWeather },
                set: { value in model.setAutomaticWeather(value) }
            )) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Fill in weather automatically")
                    Text("Sends the session's position, rounded to about 1 km, and its time to Open-Meteo, which keeps its logs for up to 90 days.")
                        .font(.footnote)
                        .foregroundStyle(Theme.secondary)
                }
            }
            NavigationLink(value: Route.sleepSettings) {
                LabeledContent(L10n.sleepProfile.sleepSettingsTitle, value: sleepNeedSummary)
            }
            NavigationLink {
                HealthSourcesView()
            } label: {
                LabeledContent("Health data sources", value: model.settings.sleepSource == .automatic && model.settings.restingHeartRateSource == .automatic ? String(localized: "Automatic") : String(localized: "Chosen"))
            }
            ShareLink(item: model.csvExport(), preview: SharePreview("Football Buddy sessions.csv")) {
                Text("Export sessions (CSV)")
            }
            if exportURLs.isEmpty || model.settings.recordingSharingConsent == nil {
                ReasonButton(Text("Prepare all recordings for sharing"), reason: model.summaries.isEmpty && RepRecordingFolder.files().isEmpty
                             ? FeedbackStrings.current.nothingRecorded : nil) {
                    let files = model.summaries.compactMap { model.exportFile($0.id) } + RepRecordingFolder.files()
                    if model.settings.recordingSharingConsent == nil {
                        consentFiles = files
                        model.showRecordingConsent = true
                    } else {
                        exportURLs = files
                    }
                }
            } else {
                ShareLink(items: exportURLs) {
                    Text("Share \(exportURLs.count) recordings (JSON)")
                }
            }
            RecordingConsentRow()
            Button("Delete all data", role: .destructive) { confirmDeleteAll = true }
                .sheet(isPresented: $confirmDeleteAll) {
                    DeleteAllSheet {
                        model.deleteAll()
                        exportURLs = []
                        consentFiles = []
                    }
                }
        }
    }

    private var remindersSection: some View {
        Section {
            if model.notificationsDenied && remindersOn {
                NotificationsOffRow()
                    .id("reminders")
            }
            Toggle("Morning check-in", isOn: Binding(
                get: { model.settings.checkInReminderHour != nil },
                set: { on in setReminder(on ? model.learnedCheckInHour ?? 8 : nil) }
            ))
            if let hour = model.settings.checkInReminderHour {
                Stepper(value: Binding(get: { hour }, set: { value in
                    model.updateClub { $0.checkInHourChosen = true }
                    setReminder(value)
                }), in: RoutineLearner.checkInHours) {
                    LabeledContent("Time", value: ScheduleFormat.time(minutes: hour * 60, language: .current))
                }
                .accessibilityIdentifier("settings.checkInTime")
                if !model.settings.checkInHourChosen, let wake = model.usualWakeMinutes {
                    Text("Follows when you usually wake up (\(ScheduleFormat.time(minutes: wake, language: .current))). Change the time to set it yourself.")
                        .font(.footnote)
                        .foregroundStyle(Theme.secondary)
                }
            }
            Toggle("FIFA 11+ on training days", isOn: Binding(
                get: { model.settings.warmUpReminder },
                set: { value in
                    model.update { $0.warmUpReminder = value }
                    model.rescheduleWarmUpReminders()
                }
            ))
            if model.settings.warmUpReminder {
                NavigationLink(value: Route.schedule) {
                    LabeledContent("Team training", value: model.settings.schedule.sessions.isEmpty
                                   ? String(localized: "Not set") : ScheduleText.summary(model.settings.schedule))
                }
            }
            Toggle("Bedtime", isOn: Binding(
                get: { model.settings.bedtimeReminder },
                set: { value in
                    model.updateWithoutReindex { $0.bedtimeReminder = value }
                    model.rescheduleBedtimeReminders()
                }
            ))
            WeeklyReviewReminderRows()
            Toggle(MissedDayStrings.current.settingTitle, isOn: Binding(
                get: { model.settings.missedDayReminder },
                set: { value in
                    model.updateWithoutReindex { $0.missedDayReminder = value }
                    model.rescheduleMissedDayReminders()
                }
            ))
            ReminderCountsRows()
        } header: {
            Text("Reminders")
        } footer: {
            VStack(alignment: .leading, spacing: 4) {
                if model.settings.warmUpReminder {
                    Text("Two hours before each team training (the evening before for one that starts at \(ScheduleFormat.time(minutes: FIFA11Plus.eveningBeforeLatestStart, language: .current)) or earlier), until you have done the warm-up twice that week.")
                }
                if model.settings.bedtimeReminder {
                    Text("30 minutes before the suggested bedtime, worked out from your sleep need and tomorrow's kickoff.")
                }
                if model.settings.weeklyReviewReminder {
                    Text(verbatim: L10n.weekReview.reminderFooter)
                }
                if model.settings.missedDayReminder {
                    Text(verbatim: MissedDayStrings.current.settingFooter)
                }
            }
        }
    }

    private var checkInSection: some View {
        Section {
            Toggle("Habit questions", isOn: Binding(
                get: { model.settings.habitQuestions },
                set: { value in model.updateWithoutReindex { $0.habitQuestions = value } }
            ))
            EveningSettingsRows()
        } header: {
            Text("Check-in")
        } footer: {
            VStack(alignment: .leading, spacing: 8) {
                Text("Three optional questions: alcohol, caffeine after 2 pm and stress outside football. Form then shows how your sleep looks after each. The answers stay on your iPhone and in your own backups and are never sent anywhere.")
                EveningSettingsFooter()
            }
        }
    }

    private var kickDataSection: some View {
        Section {
            Toggle("Collect kick data", isOn: Binding(
                get: { model.settings.collectKickData },
                set: { value in model.update { $0.collectKickData = value } }
            ))
            KickDataShareRow()
                .id("kickdata")
            if model.settings.collectKickData || model.kickFolder != nil {
                KickFolderRow()
            }
        } header: {
            Text("Beta: shots and passes")
        } footer: {
            VStack(alignment: .leading, spacing: 8) {
                Text(verbatim: KickStrings.current.settingsFooter)
                Text(verbatim: KickStrings.current.shareNote)
            }
        }
    }

    private var repCountingSection: some View {
        Section {
            Toggle("Help improve rep counting", isOn: Binding(
                get: { model.settings.collectRepMotion },
                set: { value in model.update { $0.collectRepMotion = value } }
            ))
        } header: {
            Text("Beta: rep counting")
        } footer: {
            Text("In guided strength sets the watch counts the reps of some exercises from wrist motion, and you confirm or correct the number after each set. With this on, the watch also keeps the motion of each counted set with your number (about 40 kB a set), to tune the counting. It stays on your watch and iPhone and leaves them only if you share your recordings yourself.")
        }
    }

    private var aboutSection: some View {
        Section {
            NavigationLink(WatchPlayStrings.current.aboutTitle, value: Route.about)
            NavigationLink {
                MetricGuideView()
            } label: {
                Text("How readiness and load work")
            }
            Button(TourStrings.current.openRow) { model.showTour = true }
            NavigationLink(value: Route.safetyCards) {
                Text(verbatim: L10n.safety.libraryTitle)
            }
            LabeledContent("Version", value: Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "")
        }
    }

    private func setReminder(_ hour: Int?) {
        model.update { $0.checkInReminderHour = hour }
        model.rescheduleCheckInReminder(ask: true)
    }

    /// The half length of a format that differs from the one above (decision Q5). Another format starts from the length above.
    private var halfLengthByFormat: some View {
        let strings = MatchRecordStrings.current
        return DisclosureGroup(strings.halfByFormatTitle, isExpanded: $showsHalfByFormat) {
            ForEach([MatchFormat.nineASide, .sevenASide, .fiveASide, .indoor], id: \.self) { format in
                Stepper(value: Binding(
                    get: { model.settings.halfMinutes(for: format) },
                    set: { value in model.update { $0.setHalfMinutes(value, for: format) } }
                ), in: AppSettings.halfMinutesRange, step: 5) {
                    LabeledContent(strings.format(format), value: String(localized: "\(model.settings.halfMinutes(for: format)) min"))
                }
                .accessibilityIdentifier("settings.half.\(format.rawValue)")
            }
            if !model.settings.halfMinutesByFormat.isEmpty {
                Button(strings.halfByFormatReset) { model.update { $0.halfMinutesByFormat = [:] } }
            }
            Text(verbatim: strings.halfByFormatNote).font(.footnote).foregroundStyle(Theme.secondary)
        }
        .id("halfbyformat")
        .task { if model.demoScreen == "settingshalf" { showsHalfByFormat = true } }
    }

    /// A reminder switch is on (U2): the check-in, FIFA 11+, bedtime, the Sunday review, a missed day or the supplements.
    private var remindersOn: Bool {
        let s = model.settings
        return s.checkInReminderHour != nil || s.warmUpReminder || s.bedtimeReminder || s.weeklyReviewReminder || s.missedDayReminder
            || (s.supplements.notifications && !s.supplements.planned.isEmpty)
            || (s.homeStrength.reminder && s.homeStrength.isOn)
    }
}

/// U2: iOS Settings has notifications for Football Buddy off, so no reminder arrives whatever the switches say. The button
/// opens the app's notification settings.
private struct NotificationsOffRow: View {
    @Environment(\.openURL) private var openURL

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("Notifications are turned off in iOS Settings.", systemImage: "bell.slash")
                .foregroundStyle(Theme.heart)
            Button("Open Settings") {
                if let url = URL(string: UIApplication.openNotificationSettingsURLString) { openURL(url) }
            }
            .buttonStyle(.borderless)
        }
        .padding(.vertical, 4)
    }
}

struct SpeedZonesView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        let strings = L10n.metrics
        let thresholds = model.speedThresholds
        let zones = ZoneScale.speed(thresholds)
        List {
            Section {
                Picker("Zones", selection: Binding(
                    get: { model.settings.speedZoneMode },
                    set: { value in model.update { $0.speedZoneMode = value } }
                )) {
                    Text(strings.modeStandard).tag(SpeedZoneMode.fixed)
                    Text(strings.modePersonal).tag(SpeedZoneMode.personal)
                }
                .pickerStyle(.segmented)
                .listRowBackground(Color.clear)
            } footer: {
                VStack(alignment: .leading, spacing: 6) {
                    ForEach(explanation, id: \.self) { Text($0) }
                }
            }

            Section {
                ForEach(Array(zones.bands.enumerated()), id: \.offset) { index, band in
                    HStack {
                        RoundedRectangle(cornerRadius: 3).fill(Theme.speedZones[index % 5]).frame(width: 12, height: 12)
                        Text(band.title)
                        Spacer()
                        Text(Fmt.range(zones.bands, index: index)).monospacedDigit()
                    }
                }
            } header: {
                Text("Zones in km/h")
            } footer: {
                Text(strings.standardComparisonText(for: model.settings.referenceValues))
            }

            Section {
                Stepper(value: Binding(
                    get: { model.settings.sprintMinDuration },
                    set: { value in model.update { $0.sprintMinDuration = value } }
                ), in: SprintRule.minimumDuration...4, step: 0.5) {
                    LabeledContent("Sprint counts after", value: String(localized: "\(Fmt.number(model.settings.sprintMinDuration, digits: 1)) s"))
                }
                .accessibilityIdentifier("zones.sprintDuration")
            } footer: {
                Text("Changing zones recalculates every session. Your recordings stay unchanged.")
            }
        }
        .scrollContentBackground(.hidden)
        .readableWidth()
        .background(Theme.background)
        .navigationTitle("Speed zones")
    }

    private var explanation: [String] {
        let strings = L10n.metrics
        switch model.settings.speedZoneMode {
        case .fixed:
            return [strings.standardExplanationText(for: model.speedThresholds)]
        case .personal:
            let speeds = model.personalSpeeds
            return [strings.personalExplanation]
                + strings.personalZoneLines(speeds: speeds, thresholds: model.speedThresholds,
                                            testDate: speeds.viftDate.map(Fmt.day))
        }
    }
}

struct HeartRateSettingsView: View {
    @Environment(AppModel.self) private var model
    @State private var custom = ""
    @State private var birthYear = ""

    var body: some View {
        let maxHR = model.currentMaxHeartRate
        let resting = model.restingHeartRateBaseline
        let zones = model.settings.heartRateZones(maxHeartRate: maxHR, restingHeartRate: resting)
        let strings = L10n.metrics
        List {
            Section {
                option(title: "Automatic", detail: automaticDetail, source: .automatic)
                option(title: "Highest measured",
                       detail: model.measuredMaxHeartRate.map { String(localized: "\(Int($0.rounded())) bpm in your sessions of the last 12 months") }
                           ?? (model.summaries.isEmpty ? String(localized: "No sessions yet") : String(localized: "Not confirmed by two sessions yet")),
                       source: .measured)
                option(title: "Estimate from age", detail: String(localized: "208 − 0.7 × age (Tanaka et al. 2001)"), source: .estimate)
                if model.settings.maxHeartRateSource == .estimate || model.settings.maxHeartRateSource == .automatic {
                    LabeledContent("Year of birth") {
                        TextField("Year of birth", text: $birthYear)
                            .keyboardType(.numberPad)
                            .multilineTextAlignment(.trailing)
                            .onSubmit(saveBirthYear)
                    }
                }
                option(title: "Custom", detail: String(localized: "From a lab or field test"), source: MaxHeartRateSource.custom(typed: custom) ?? .custom(maxHR))
                if case .custom = model.settings.maxHeartRateSource {
                    LabeledContent("Maximum heart rate") {
                        TextField("bpm", text: $custom)
                            .keyboardType(.numberPad)
                            .multilineTextAlignment(.trailing)
                            .onSubmit(saveCustom)
                    }
                }
            } header: {
                Text("Maximum heart rate")
            } footer: {
                VStack(alignment: .leading, spacing: 6) {
                    if let note = strings.maxHeartRateNote(model.maxHeartRateBasis, source: model.settings.maxHeartRateSource) { Text(note) }
                    Text(verbatim: IFTMaxStrings.current.settingsLine)
                }
            }

            Section {
                Picker("Zones", selection: Binding(
                    get: { model.settings.heartRateZoneMode },
                    set: { value in model.update { $0.heartRateZoneMode = value } }
                )) {
                    Text(strings.hrModeMaximum).tag(HeartRateZoneMode.maximum)
                    Text(strings.hrModeReserve).tag(HeartRateZoneMode.reserve)
                }
                .pickerStyle(.segmented)
                .listRowBackground(Color.clear)
            } footer: {
                Text(zoneModeNote(resting: resting))
            }

            Section("Zones at \(Int(maxHR.rounded())) bpm") {
                ForEach(Array(zones.bands.enumerated()), id: \.offset) { index, band in
                    HStack {
                        RoundedRectangle(cornerRadius: 3).fill(Theme.heartZones[index % 5]).frame(width: 12, height: 12)
                        Text(band.title)
                        Spacer()
                        Text(Fmt.range(zones.bands, index: index, digits: 0)).monospacedDigit()
                    }
                }
            }
        }
        .scrollContentBackground(.hidden)
        .readableWidth()
        .background(Theme.background)
        .navigationTitle("Heart rate")
        .onAppear {
            birthYear = model.settings.birthYear.map(String.init) ?? ""
            if case .custom(let value) = model.settings.maxHeartRateSource { custom = "\(Int(value))" }
        }
        .onChange(of: birthYear) { saveBirthYear() }
        .onChange(of: custom) { saveCustom() }
        .onDisappear {
            saveBirthYear()
            saveCustom()
        }
    }

    private func option(title: LocalizedStringKey, detail: String, source: MaxHeartRateSource) -> some View {
        let selected: Bool = {
            switch (model.settings.maxHeartRateSource, source) {
            case (.automatic, .automatic), (.measured, .measured), (.estimate, .estimate), (.custom, .custom): return true
            default: return false
            }
        }()
        return Button {
            model.update { $0.maxHeartRateSource = source }
        } label: {
            HStack {
                Image(systemName: selected ? "largecircle.fill.circle" : "circle")
                    .foregroundStyle(selected ? Theme.accent : Theme.secondary)
                    .accessibilityHidden(true)
                VStack(alignment: .leading) {
                    Text(title).foregroundStyle(Theme.text)
                    Text(detail).font(.footnote).foregroundStyle(Theme.secondary)
                }
            }
        }
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private func saveBirthYear() {
        let currentYear = Calendar.current.gregorian.component(.year, from: Date())
        guard let year = AppSettings.birthYear(fromHealthYear: Int(birthYear), currentYear: currentYear) else { return }
        model.update { $0.birthYear = year }
    }

    private func zoneModeNote(resting: Double?) -> String {
        let strings = L10n.metrics
        guard model.settings.heartRateZoneMode == .reserve else { return strings.hrMaximumNote }
        if let resting { return strings.hrReserveNote(Int(resting.rounded())) }
        let since = Date().addingTimeInterval(-Double(RestingHeartRateBaseline.windowDays) * 86_400)
        let mornings = model.restingHeartRate.filter { $0.day > since }.count
        return strings.hrReserveMissing(mornings, RestingHeartRateBaseline.minimumDays)
    }

    private var automaticDetail: String {
        let estimate = Int(model.settings.estimatedMaxHeartRate(currentYear: Calendar.current.gregorian.component(.year, from: Date())).rounded())
        if let measured = model.measuredMaxHeartRate, Int(measured.rounded()) > estimate {
            return String(localized: "\(Int(measured.rounded())) bpm measured in two sessions, above the age estimate of \(estimate) bpm")
        }
        return String(localized: "Age estimate of \(estimate) bpm, raised when two sessions measure more")
    }

    private func saveCustom() {
        guard case .custom = model.settings.maxHeartRateSource, let source = MaxHeartRateSource.custom(typed: custom) else { return }
        model.update { $0.maxHeartRateSource = source }
    }
}

struct PitchesView: View {
    @Environment(AppModel.self) private var model
    @State private var renaming: PitchCalibration?
    @State private var draftName = ""
    @State private var merging: PitchMerge?
    @State private var deleting: PitchCalibration?

    struct PitchMerge {
        var source: PitchCalibration
        var target: PitchCalibration
    }

    var body: some View {
        let usage = model.pitchUsage
        let pitches = PitchMemory.sortedByLastUse(model.settings.pitches, usage: usage)
        List {
            if pitches.isEmpty {
                Text("No saved pitches yet. After a session the app finds the pitch on its own; you can also add one on the map.")
                    .foregroundStyle(Theme.secondary)
            }
            ForEach(pitches) { pitch in
                row(pitch, usage: usage[pitch.id], others: pitches.filter { $0.id != pitch.id })
                    .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                        Button(role: .destructive) {
                            deleting = pitch
                        } label: {
                            Label("Delete", systemImage: "trash")
                        }
                    }
            }
            Section {
                Button {
                    model.editingPitch = .newPitch
                } label: {
                    Label("Add pitch on the map", systemImage: "plus")
                }
            } footer: {
                Text("Sorted by last use. Football Buddy remembers every pitch you confirm and picks it by itself when you play there again. You can also mark the corners on the watch with Mark a pitch.")
            }
            Section {
                SafetyCardLink(card: .collapse)
            }
        }
        .scrollContentBackground(.hidden)
        .readableWidth()
        .background(Theme.background)
        .navigationTitle("Pitches")
        .alert("Rename pitch", isPresented: Binding(get: { renaming != nil }, set: { if !$0 { renaming = nil } })) {
            TextField("Pitch name", text: $draftName)
            Button("Save") {
                if let renaming { model.renamePitch(renaming.id, to: draftName) }
            }
            Button("Cancel", role: .cancel) {}
        }
        .confirmationDialog(Text("Merge \(merging?.source.name ?? "") into \(merging?.target.name ?? "")?"),
                            isPresented: Binding(get: { merging != nil }, set: { if !$0 { merging = nil } }),
                            titleVisibility: .visible) {
            Button("Merge") {
                if let merging { model.mergePitch(merging.source.id, into: merging.target.id) }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Its sessions move to \(merging?.target.name ?? ""), which keeps its outline and name.")
        }
        .confirmationDialog(Text("Delete \(deleting?.name ?? "")?"),
                            isPresented: Binding(get: { deleting != nil }, set: { if !$0 { deleting = nil } }),
                            titleVisibility: .visible) {
            Button("Delete", role: .destructive) {
                if let deleting { model.deletePitch(deleting.id) }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Sessions on this pitch go back to the outline estimated from their track. Football Buddy won't add this pitch from the map again by itself; Find automatically on the map still finds it.")
        }
    }

    private func row(_ pitch: PitchCalibration, usage: PitchUsage?, others: [PitchCalibration]) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            TrailingRow(alignment: .firstTextBaseline) {
                Text(pitch.name).font(.headline)
            } trailing: {
                Text("\(Int(pitch.size.length.rounded())) × \(Int(pitch.size.width.rounded())) m")
                    .foregroundStyle(Theme.secondary)
                Menu {
                    Button {
                        model.editingPitch = .saved(pitch.id)
                    } label: {
                        Label("Adjust on the map", systemImage: "map")
                    }
                    Button {
                        draftName = pitch.name
                        renaming = pitch
                    } label: {
                        Label("Rename", systemImage: "pencil")
                    }
                    if !others.isEmpty {
                        Menu {
                            ForEach(others) { other in
                                Button(other.name) { merging = PitchMerge(source: pitch, target: other) }
                            }
                        } label: {
                            Label("Merge into", systemImage: "arrow.triangle.merge")
                        }
                    }
                    Button(role: .destructive) {
                        deleting = pitch
                    } label: {
                        Label("Delete", systemImage: "trash")
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                        .font(.title3)
                        .foregroundStyle(Theme.accent)
                        .frame(minWidth: 44, minHeight: 44)
                }
                .accessibilityLabel(Text("Pitch options"))
            }
            usageLine(usage)
                .font(.subheadline)
                .foregroundStyle(Theme.secondary)
            PitchSourceText(pitch: pitch).font(.footnote).foregroundStyle(Theme.secondary)
            SavedPitchAED(pitchID: pitch.id)
            PitchOutline(pitch: pitch)
                .frame(height: 160)
                .contentShape(Rectangle())
                .onTapGesture { model.editingPitch = .saved(pitch.id) }
        }
        .padding(.vertical, 6)
    }

    private func usageLine(_ usage: PitchUsage?) -> Text {
        guard let usage, usage.sessions > 0, let last = usage.lastUsed else { return Text("No sessions yet") }
        return Text("\(L10n.s.sessionsCount(usage.sessions)) · last \(last.formatted(date: .abbreviated, time: .omitted))")
    }
}

/// The four marked corners as they lie on the ground, north up.
struct PitchOutline: View {
    let pitch: PitchCalibration

    var body: some View {
        Canvas { context, size in
            let projection = LocalProjection(origin: pitch.corners[0])
            let points = pitch.corners.map { projection.meters($0) }
            let xs = points.map { $0.x }
            let ys = points.map { $0.y }
            let minX = xs.min() ?? 0, maxX = xs.max() ?? 1
            let minY = ys.min() ?? 0, maxY = ys.max() ?? 1
            let scale = min((size.width - 24) / max(maxX - minX, 1), (size.height - 24) / max(maxY - minY, 1))
            let offsetX = (size.width - (maxX - minX) * scale) / 2
            let offsetY = (size.height - (maxY - minY) * scale) / 2
            let mapped = points.map { CGPoint(x: offsetX + ($0.x - minX) * scale, y: size.height - offsetY - ($0.y - minY) * scale) }
            context.fill(Path(roundedRect: CGRect(origin: .zero, size: size), cornerRadius: Corner.chip), with: .color(Theme.pitch))
            var outline = Path()
            outline.addLines(mapped)
            outline.closeSubpath()
            context.fill(outline, with: .color(Theme.accentFill.opacity(0.08)))
            context.stroke(outline, with: .color(Theme.accentFill), lineWidth: 2)
            for (index, point) in mapped.enumerated() {
                context.fill(Path(ellipseIn: CGRect(x: point.x - 9, y: point.y - 9, width: 18, height: 18)), with: .color(Theme.accentFill))
                context.draw(Text(["A", "B", "C", "D"][index]).font(.caption.bold()).foregroundStyle(Theme.onAccent), at: point)
            }
        }
        .accessibilityLabel(Text("The four marked corners, north up"))
        .accessibilityAddTraits(.isImage)
    }
}

/// Everything the deletion takes and leaves, then a button to hold: one tap by mistake deletes nothing.
private struct DeleteAllSheet: View {
    let delete: () -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        let s = FeedbackStrings.current
        NavigationStack {
            ScrollView {
                Text("Deleted from this iPhone: sessions, morning check-ins, morning HRV and heart rate, warm-ups, the extra-workout log, the strength log, camera tests, rep-counting and kick recordings, the pain log, body measurements with their settings, your approximate body weight, badges and your card photo. Kept: your other settings, pitches and fixtures. Not touched: backups you saved, and workouts in Apple Health (delete them in the Health app). A session the watch has not sent yet will still arrive.")
                    .font(.subheadline)
                    .foregroundStyle(Theme.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(20)
            }
            .background(Theme.background)
            .safeAreaInset(edge: .bottom) {
                VStack(spacing: 10) {
                    HoldButton(title: s.holdToDelete, holdingTitle: s.keepHolding) {
                        delete()
                        dismiss()
                    }
                    Text(verbatim: s.holdNote).font(.footnote).foregroundStyle(Theme.secondary).multilineTextAlignment(.center)
                }
                .padding(20)
                .background(Theme.background)
            }
            .navigationTitle("Delete all your data?")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
    }
}
