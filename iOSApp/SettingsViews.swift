import AppCore
import SwiftUI

struct SettingsView: View {
    @Environment(AppModel.self) private var model
    @State private var confirmDeleteAll = false
    @State private var exportURLs: [URL] = []

    var body: some View {
        @Bindable var model = model
        NavigationStack(path: $model.settingsPath) {
            List {
                Section("You") {
                    NavigationLink(value: Route.heartRate) {
                        LabeledContent("Maximum heart rate", value: "\(Int(model.currentMaxHeartRate.rounded())) bpm")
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
                }

                Section("Zones") {
                    NavigationLink(value: Route.speedZones) {
                        LabeledContent("Speed zones", value: model.settings.speedZoneMode == .fixed ? String(localized: "Fixed") : String(localized: "Personal"))
                    }
                    NavigationLink(value: Route.heartRate) {
                        LabeledContent("Heart rate zones", value: String(localized: "% of maximum"))
                    }
                }

                Section {
                    NavigationLink(value: Route.pitches) {
                        LabeledContent("Saved pitches", value: "\(model.settings.pitches.count)")
                    }
                    Toggle("Find pitches automatically", isOn: Binding(
                        get: { model.settings.automaticPitchLookup },
                        set: { value in model.update { $0.automaticPitchLookup = value } }
                    ))
                } header: {
                    Text("Pitches")
                } footer: {
                    Text("After a session the app looks the pitch up on OpenStreetMap. Only the area around the session is sent, nothing about you. Pitch outlines © OpenStreetMap contributors (ODbL).")
                }

                Section("Club & fixtures") {
                    NavigationLink(value: Route.club) {
                        LabeledContent("Club", value: model.settings.club ?? String(localized: "Not set"))
                    }
                    NavigationLink(value: Route.fixtures) {
                        LabeledContent("Fixtures", value: String(localized: "\(MatchSchedule.upcoming(model.fixtures, now: Date()).count) upcoming"))
                    }
                }

                Section("Apple Watch") {
                    let status = model.watchStatus
                    LabeledContent("Status", value: status.installed ? String(localized: "App installed")
                                    : status.paired ? String(localized: "App not installed") : String(localized: "Not paired"))
                    Stepper(value: Binding(
                        get: { model.settings.defaultHalfMinutes },
                        set: { value in model.update { $0.defaultHalfMinutes = value } }
                    ), in: 10...60, step: 5) {
                        LabeledContent("Half length", value: String(localized: "\(model.settings.defaultHalfMinutes) min"))
                    }
                }

                Section("Data") {
                    Toggle("Save workouts to Health", isOn: Binding(
                        get: { model.settings.saveToHealth },
                        set: { value in model.update { $0.saveToHealth = value } }
                    ))
                    ShareLink(item: model.csvExport(), preview: SharePreview("Football Buddy sessions.csv")) {
                        Text("Export sessions (CSV)")
                    }
                    if exportURLs.isEmpty {
                        Button("Prepare all recordings for sharing") {
                            exportURLs = model.summaries.compactMap { model.exportFile($0.id) }
                        }
                        .disabled(model.summaries.isEmpty)
                    } else {
                        ShareLink(items: exportURLs) {
                            Text("Share \(exportURLs.count) recordings (JSON)")
                        }
                    }
                    Button("Delete all data", role: .destructive) { confirmDeleteAll = true }
                        .confirmationDialog("Delete every session?", isPresented: $confirmDeleteAll, titleVisibility: .visible) {
                            Button("Delete all", role: .destructive) { model.deleteAll() }
                        }
                }

                BackupSection()

                Section {
                    Toggle("Morning check-in", isOn: Binding(
                        get: { model.settings.checkInReminderHour != nil },
                        set: { on in setReminder(on ? 8 : nil) }
                    ))
                    if let hour = model.settings.checkInReminderHour {
                        Stepper(value: Binding(get: { hour }, set: { setReminder($0) }), in: 5...11) {
                            LabeledContent("Time", value: "\(hour):00")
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
                        TrainingDaysPicker(days: Binding(
                            get: { model.settings.trainingDays },
                            set: { days in
                                model.update { $0.trainingDays = days }
                                model.rescheduleWarmUpReminders()
                            }
                        ))
                    }
                    Toggle("Bedtime", isOn: Binding(
                        get: { model.settings.bedtimeReminder },
                        set: { value in
                            model.updateWithoutReindex { $0.bedtimeReminder = value }
                            model.rescheduleBedtimeReminders()
                        }
                    ))
                } header: {
                    Text("Reminders")
                } footer: {
                    VStack(alignment: .leading, spacing: 4) {
                        if model.settings.warmUpReminder {
                            Text("At \(AppModel.warmUpReminderHour):00 on the days you pick, until you have done the warm-up twice that week.")
                        }
                        if model.settings.bedtimeReminder {
                            Text("30 minutes before the suggested bedtime, worked out from your sleep need and tomorrow's kickoff.")
                        }
                    }
                }

                Section {
                    Toggle("Habit questions", isOn: Binding(
                        get: { model.settings.habitQuestions },
                        set: { value in model.updateWithoutReindex { $0.habitQuestions = value } }
                    ))
                } header: {
                    Text("Check-in")
                } footer: {
                    Text("Three optional questions: alcohol, caffeine after 2 pm and stress outside football. Trends then shows how your sleep looks after each. The answers stay on your iPhone and in your own backups and are never sent anywhere.")
                }

                Section {
                    Toggle("Collect kick data", isOn: Binding(
                        get: { model.settings.collectKickData },
                        set: { value in model.update { $0.collectKickData = value } }
                    ))
                } header: {
                    Text("Beta: shots and passes")
                } footer: {
                    Text("Apple Watch Series 8, Ultra or newer keeps 2-second bursts of wrist motion around possible kicks (about 1 MB per match). Mark your shots on the watch: the marks label the data that kick detection will learn from. Uses more battery.")
                }

                Section {
                    LabeledContent("Version", value: Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "")
                }
            }
            .scrollContentBackground(.hidden)
            .readableWidth()
            .background(Theme.background)
            .navigationTitle("Settings")
            .navigationDestination(for: Route.self) { RouteView(route: $0) }
        }
    }

    private func setReminder(_ hour: Int?) {
        model.update { $0.checkInReminderHour = hour }
        Task { await Reminders.scheduleCheckIn(hour: hour) }
    }
}

/// Weekdays as `Calendar` numbers (1 = Sunday), shown Monday first.
struct TrainingDaysPicker: View {
    @Binding var days: Set<Int>
    private let order = [2, 3, 4, 5, 6, 7, 1]

    var body: some View {
        let calendar = Calendar.current
        HStack(spacing: 6) {
            ForEach(order, id: \.self) { day in
                let on = days.contains(day)
                Button {
                    if on { days.remove(day) } else { days.insert(day) }
                } label: {
                    Text(calendar.shortStandaloneWeekdaySymbols[day - 1])
                        .font(.subheadline.weight(.bold))
                        .frame(maxWidth: .infinity, minHeight: 40)
                        .background(on ? Theme.accentFill : Theme.raised, in: RoundedRectangle(cornerRadius: 10))
                        .foregroundStyle(on ? Theme.onAccent : Theme.text)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(calendar.standaloneWeekdaySymbols[day - 1])
                .accessibilityAddTraits(on ? .isSelected : [])
            }
        }
        .padding(.vertical, 4)
    }
}

struct SpeedZonesView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        let zones = model.settings.speedZones(personalTopSpeedKmh: model.personalTopSpeedKmh)
        List {
            Section {
                Picker("Zones", selection: Binding(
                    get: { model.settings.speedZoneMode },
                    set: { value in model.update { $0.speedZoneMode = value } }
                )) {
                    Text("Fixed").tag(SpeedZoneMode.fixed)
                    Text("Personal").tag(SpeedZoneMode.personal)
                }
                .pickerStyle(.segmented)
                .listRowBackground(Color.clear)
            } footer: {
                Text(explanation)
            }

            Section("Zones in km/h") {
                ForEach(Array(zones.bands.enumerated()), id: \.offset) { index, band in
                    HStack {
                        RoundedRectangle(cornerRadius: 3).fill(Theme.speedZones[index % 5]).frame(width: 12, height: 12)
                        Text(band.title)
                        Spacer()
                        VStack(alignment: .trailing) {
                            Text(Fmt.range(zones.bands, index: index)).monospacedDigit()
                            if model.settings.speedZoneMode == .personal, model.personalTopSpeedKmh != nil {
                                Text(share(index)).font(.caption).foregroundStyle(Theme.secondary)
                            }
                        }
                    }
                }
            }

            Section {
                Stepper(value: Binding(
                    get: { model.settings.sprintMinDuration },
                    set: { value in model.update { $0.sprintMinDuration = value } }
                ), in: 0.5...3, step: 0.5) {
                    LabeledContent("Sprint counts after", value: String(localized: "\(Fmt.number(model.settings.sprintMinDuration, digits: 1)) s"))
                }
            } footer: {
                Text("Changing zones recalculates every session. Your recordings stay unchanged.")
            }
        }
        .scrollContentBackground(.hidden)
        .readableWidth()
        .background(Theme.background)
        .navigationTitle("Speed zones")
    }

    private var explanation: String {
        switch model.settings.speedZoneMode {
        case .fixed:
            return String(localized: "The thresholds most football GPS systems use. They come from professional football, so amateurs reach the top zones less often.")
        case .personal:
            guard let top = model.personalTopSpeedKmh else {
                return String(localized: "Zones scale with your top speed. Record a session first; until then the fixed zones apply.")
            }
            return String(localized: "Zones scale with your top speed of \(Fmt.number(top, digits: 1)) km/h. The shares are app defaults, not a research standard.")
        }
    }

    private func share(_ index: Int) -> String {
        let shares = ZoneScale.personalSpeedShares
        let low = Int((shares[index] * 100).rounded())
        if index == shares.count - 1 { return String(localized: "over \(low) % of top speed") }
        let high = Int((shares[index + 1] * 100).rounded())
        return index == 0 ? String(localized: "under \(high) %") : "\(low)–\(high) %"
    }
}

struct HeartRateSettingsView: View {
    @Environment(AppModel.self) private var model
    @State private var custom = ""
    @State private var birthYear = ""

    var body: some View {
        let maxHR = model.currentMaxHeartRate
        let zones = ZoneScale.heartRate(maxHeartRate: maxHR)
        List {
            Section("Maximum heart rate") {
                option(title: "Highest measured",
                       detail: model.measuredMaxHeartRate.map { String(localized: "\(Int($0.rounded())) bpm in your sessions") } ?? String(localized: "No sessions yet"),
                       source: .measured)
                option(title: "Estimate from age", detail: String(localized: "208 − 0.7 × age (Tanaka et al. 2001)"), source: .estimate)
                if model.settings.maxHeartRateSource == .estimate {
                    TextField("Year of birth", text: $birthYear)
                        .keyboardType(.numberPad)
                        .onSubmit(saveBirthYear)
                }
                option(title: "Custom", detail: String(localized: "From a lab or field test"), source: .custom(Double(custom) ?? maxHR))
                if case .custom = model.settings.maxHeartRateSource {
                    TextField("bpm", text: $custom)
                        .keyboardType(.numberPad)
                        .onSubmit(saveCustom)
                }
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
        .onDisappear {
            saveBirthYear()
            saveCustom()
        }
    }

    private func option(title: LocalizedStringKey, detail: String, source: MaxHeartRateSource) -> some View {
        let selected: Bool = {
            switch (model.settings.maxHeartRateSource, source) {
            case (.measured, .measured), (.estimate, .estimate), (.custom, .custom): return true
            default: return false
            }
        }()
        return Button {
            model.update { $0.maxHeartRateSource = source }
        } label: {
            HStack {
                Image(systemName: selected ? "largecircle.fill.circle" : "circle")
                    .foregroundStyle(selected ? Theme.accent : Theme.secondary)
                VStack(alignment: .leading) {
                    Text(title).foregroundStyle(Theme.text)
                    Text(detail).font(.footnote).foregroundStyle(Theme.secondary)
                }
            }
        }
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private func saveBirthYear() {
        guard let year = Int(birthYear), (1930...2020).contains(year) else { return }
        model.update { $0.birthYear = year }
    }

    private func saveCustom() {
        guard case .custom = model.settings.maxHeartRateSource, let value = Double(custom), (120...230).contains(value) else { return }
        model.update { $0.maxHeartRateSource = .custom(value) }
    }
}

struct PitchesView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        List {
            if model.settings.pitches.isEmpty {
                Text("No saved pitches yet. After a session the app finds the pitch on its own; you can also add one on the map.")
                    .foregroundStyle(Theme.secondary)
            }
            ForEach(model.settings.pitches) { pitch in
                Button {
                    model.editingPitch = .saved(pitch.id)
                } label: {
                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            Text(pitch.name).font(.headline)
                            Spacer()
                            Text("\(Int(pitch.size.length.rounded())) × \(Int(pitch.size.width.rounded())) m")
                                .foregroundStyle(Theme.secondary)
                        }
                        PitchSourceText(pitch: pitch).font(.footnote).foregroundStyle(Theme.secondary)
                        PitchOutline(pitch: pitch).frame(height: 160)
                    }
                    .padding(.vertical, 6)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
            .onDelete { offsets in
                model.update { $0.pitches.remove(atOffsets: offsets) }
            }
            Section {
                Button {
                    model.editingPitch = .newPitch
                } label: {
                    Label("Add pitch on the map", systemImage: "plus")
                }
            } footer: {
                Text("Tap a pitch to adjust it on the map. You can also mark the corners on the watch with Mark a pitch.")
            }
        }
        .scrollContentBackground(.hidden)
        .readableWidth()
        .background(Theme.background)
        .navigationTitle("Pitches")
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
            context.fill(Path(roundedRect: CGRect(origin: .zero, size: size), cornerRadius: 12), with: .color(Theme.pitch))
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
    }
}
