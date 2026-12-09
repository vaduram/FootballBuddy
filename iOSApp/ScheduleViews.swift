import AppCore
import SwiftUI

extension ActivityKind {
    var symbol: String {
        switch self {
        case .gymStrength: "dumbbell"
        case .gymUpperCore: "figure.strengthtraining.traditional"
        case .swimming: "figure.pool.swim"
        case .cycling: "figure.outdoor.cycle"
        case .mobility: "figure.yoga"
        case .easyRun: "figure.run"
        case .intervals: "stopwatch"
        }
    }
}

enum ScheduleText {
    static func weekday(_ weekday: Int, short: Bool = false) -> String {
        let symbols = short ? Calendar.current.shortStandaloneWeekdaySymbols : Calendar.current.standaloneWeekdaySymbols
        return symbols[(weekday - 1 + 7) % 7]
    }

    /// "Tue 18:00, Thu 18:00"
    static func summary(_ schedule: WeeklySchedule) -> String {
        schedule.ordered.map { session in
            [weekday(session.weekday, short: true), session.timeText()].compactMap { $0 }.joined(separator: " ")
        }.joined(separator: ", ")
    }
}

/// Settings section: the team's trainings and the opt-in extra activities.
struct TrainingWeekSection: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        Section {
            NavigationLink(value: Route.schedule) {
                LabeledContent("Team training", value: model.settings.schedule.sessions.isEmpty
                               ? String(localized: "Not set") : ScheduleText.summary(model.settings.schedule))
            }
            Toggle("Suggest extra activities", isOn: Binding(
                get: { model.settings.suggestExtraActivities },
                set: { value in model.updateClub { $0.suggestExtraActivities = value } }
            ))
            if model.settings.suggestExtraActivities {
                ActivityChips(selection: Binding(
                    get: { model.settings.extraActivities },
                    set: { value in model.updateClub { $0.extraActivities = value } }
                ))
            }
            NavigationLink(value: Route.week) {
                Label("Week plan", systemImage: "calendar")
            }
            PlanLinkRow()
        } header: {
            Text("Training week")
        } footer: {
            Text("Gym, swimming and more, planned around your team's trainings and matches. Only what you pick.")
        }
    }
}

/// Multi-select chips for the activities the player likes or has access to.
struct ActivityChips: View {
    @Binding var selection: Set<ActivityKind>

    var body: some View {
        FlowChips(items: ActivityKind.allCases) { kind in
            let on = selection.contains(kind)
            Button {
                if on { selection.remove(kind) } else { selection.insert(kind) }
            } label: {
                // In a regular-width Form (iPad, open iPhone Duo) the chips came out one icon wide with the title
                // squeezed to nothing; a chip keeps its whole title on one line.
                Label(kind.title(), systemImage: kind.symbol)
                    .labelStyle(.titleAndIcon)
                    .lineLimit(1)
                    .fixedSize()
                    .font(.footnote.weight(.semibold))
                    .padding(.horizontal, 10)
                    .frame(minHeight: 34)
                    .background(on ? Theme.accentFill : Theme.raised, in: Capsule())
                    .foregroundStyle(on ? Theme.onAccent : Theme.text)
            }
            .buttonStyle(.plain)
            .accessibilityAddTraits(on ? .isSelected : [])
        }
        .padding(.vertical, 4)
    }
}

/// Wraps chips onto as many lines as needed.
struct FlowChips<Item: Hashable, Content: View>: View {
    let items: [Item]
    @ViewBuilder let content: (Item) -> Content

    var body: some View {
        FlowLayout(spacing: 6) {
            ForEach(items, id: \.self) { content($0) }
        }
    }
}

struct FlowLayout: Layout {
    var spacing: CGFloat

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        rows(proposal: proposal, subviews: subviews).size
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let layout = rows(proposal: ProposedViewSize(width: bounds.width, height: nil), subviews: subviews)
        for (index, origin) in layout.origins.enumerated() {
            // Placed at the size it was measured with, so a subview never gets a narrower proposal than its row.
            subviews[index].place(at: CGPoint(x: bounds.minX + origin.x, y: bounds.minY + origin.y),
                                  proposal: ProposedViewSize(layout.sizes[index]))
        }
    }

    private func rows(proposal: ProposedViewSize, subviews: Subviews) -> (size: CGSize, origins: [CGPoint], sizes: [CGSize]) {
        let width = proposal.width ?? .infinity
        var origins: [CGPoint] = [], sizes: [CGSize] = []
        var x: CGFloat = 0, y: CGFloat = 0, rowHeight: CGFloat = 0, maxX: CGFloat = 0
        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x > 0 && x + size.width > width {
                x = 0
                y += rowHeight + spacing
                rowHeight = 0
            }
            origins.append(CGPoint(x: x, y: y))
            sizes.append(size)
            x += size.width + spacing
            maxX = max(maxX, x - spacing)
            rowHeight = max(rowHeight, size.height)
        }
        return (CGSize(width: maxX, height: y + rowHeight), origins, sizes)
    }
}

/// Add, edit and delete the team's weekly trainings.
struct TrainingScheduleView: View {
    @Environment(AppModel.self) private var model
    @State private var editing: TeamSession?
    @State private var adding = false

    var body: some View {
        let schedule = model.settings.schedule
        List {
            if schedule.sessions.isEmpty {
                Text("No team trainings yet. Add when your team trains: the week plan, the warm-up reminder and the watch prompt use it.")
                    .foregroundStyle(Theme.secondary)
            } else {
                Section {
                    ForEach(schedule.ordered) { session in
                        Button {
                            editing = session
                        } label: {
                            TrailingRow {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(ScheduleText.weekday(session.weekday)).font(.headline)
                                    if let name = session.name, !name.isEmpty {
                                        Text(name).font(.footnote).foregroundStyle(Theme.secondary)
                                    }
                                }
                            } trailing: {
                                if let time = session.timeText() {
                                    Text("\(time) · \(session.durationMinutes) min").foregroundStyle(Theme.secondary)
                                } else {
                                    Text("Time not set").foregroundStyle(Theme.secondary)
                                }
                            }
                        }
                        .buttonStyle(.plain)
                    }
                    .onDelete { offsets in
                        let ordered = schedule.ordered
                        let removed = Set(offsets.map { ordered[$0].id })
                        model.updateSchedule(WeeklySchedule(sessions: schedule.sessions.filter { !removed.contains($0.id) }))
                    }
                } footer: {
                    Text("When a training starts, your watch asks whether to start recording.")
                }
            }
        }
        .scrollContentBackground(.hidden)
        .background(Theme.background)
        .navigationTitle("Training schedule")
        .toolbar {
            Button {
                adding = true
            } label: {
                Label("Add training", systemImage: "plus")
            }
        }
        .sheet(item: $editing) { session in
            TeamSessionEditor(session: session)
        }
        .sheet(isPresented: $adding) {
            TeamSessionEditor(session: nil)
        }
    }
}

struct TeamSessionEditor: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    let session: TeamSession?
    @State private var weekday = 3
    @State private var start = Calendar.current.date(bySettingHour: 18, minute: 0, second: 0, of: Date()) ?? Date()
    @State private var duration = TeamSession.defaultDuration
    @State private var name = ""

    private let order = [2, 3, 4, 5, 6, 7, 1]

    var body: some View {
        NavigationStack {
            Form {
                Section("Day") {
                    HStack(spacing: 6) {
                        ForEach(order, id: \.self) { day in
                            let on = weekday == day
                            Button {
                                weekday = day
                            } label: {
                                Text(ScheduleText.weekday(day, short: true))
                                    .font(.footnote.weight(.bold))
                                    .frame(maxWidth: .infinity, minHeight: 40)
                                    .background(on ? Theme.accentFill : Theme.raised, in: RoundedRectangle(cornerRadius: 10))
                                    .foregroundStyle(on ? Theme.onAccent : Theme.text)
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel(ScheduleText.weekday(day))
                            .accessibilityAddTraits(on ? .isSelected : [])
                        }
                    }
                    .padding(.vertical, 4)
                }
                Section {
                    DatePicker("Start", selection: $start, displayedComponents: .hourAndMinute)
                    Stepper(value: $duration, in: 30...180, step: 15) {
                        LabeledContent("Duration", value: String(localized: "\(duration) min"))
                    }
                    TextField("Name (optional)", text: $name)
                }
                if let session {
                    Section {
                        Button("Delete training", role: .destructive) {
                            model.updateSchedule(WeeklySchedule(sessions: model.settings.schedule.sessions.filter { $0.id != session.id }))
                            dismiss()
                        }
                    }
                }
            }
            .navigationTitle(session == nil ? Text("New training") : Text("Edit training"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", action: save).bold()
                }
            }
            .onAppear(perform: load)
        }
    }

    private func load() {
        guard let session else { return }
        weekday = session.weekday
        duration = session.durationMinutes
        name = session.name ?? ""
        if let minutes = session.startMinutes,
           let date = Calendar.current.date(bySettingHour: minutes / 60, minute: minutes % 60, second: 0, of: Date()) {
            start = date
        }
    }

    private func save() {
        let parts = Calendar.current.dateComponents([.hour, .minute], from: start)
        let edited = TeamSession(id: session?.id ?? UUID(), weekday: weekday,
                                 startMinutes: (parts.hour ?? 18) * 60 + (parts.minute ?? 0), durationMinutes: duration,
                                 name: name.trimmingCharacters(in: .whitespaces).isEmpty ? nil : name)
        var sessions = model.settings.schedule.sessions.filter { $0.id != edited.id }
        sessions.append(edited)
        model.updateSchedule(WeeklySchedule(sessions: sessions))
        dismiss()
    }
}

/// Seven days: matches, team trainings and the opt-in extras with their reasons.
struct WeekPlanView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        List {
            Section {
                PlanLinkRow()
                NavigationLink(value: Route.addTraining) {
                    Label(L10n.workouts.addTraining, systemImage: "plus.circle")
                }
            }
            if !model.settings.suggestExtraActivities || model.settings.extraActivities.isEmpty {
                Section {
                    Text("Extra activities are off. Turn them on in Settings and pick what you like to get suggestions.")
                        .font(.footnote)
                        .foregroundStyle(Theme.secondary)
                }
            }
            ForEach(model.weekPlan) { day in
                Section {
                    if day.isMatchDay {
                        Label(day.matchLabel ?? L10n.schedule().noteMatchDay, systemImage: "soccerball")
                            .font(.headline)
                    }
                    ForEach(day.teamSessions) { session in
                        Label(session.name ?? L10n.schedule().teamTraining(session.timeText()), systemImage: "person.3")
                    }
                    ForEach(day.suggestions) { suggestion in
                        SuggestionRow(suggestion: suggestion)
                    }
                    ForEach(day.logged, id: \.self) { entry in
                        TrailingRow {
                            Label(entry.workout?.title() ?? entry.kind.title(), systemImage: entry.done ? "checkmark.circle.fill" : "xmark.circle")
                                .foregroundStyle(entry.done ? Theme.accent : Theme.secondary)
                        } trailing: {
                            if entry.awaitsEffort {
                                Button("Add effort") { model.guidedEffort = GuidedEffortTarget(entry: entry) }
                                    .font(.footnote)
                                    .buttonStyle(.borderless)
                            }
                            // Borderless: two buttons in one List row would otherwise both fire on a tap of the row.
                            Button("Undo") { model.undoActivity(entry) }
                                .font(.footnote)
                                .buttonStyle(.borderless)
                        }
                    }
                    if let note = day.note, !day.isMatchDay {
                        Text(note).font(.footnote).foregroundStyle(Theme.secondary)
                    }
                } header: {
                    HStack {
                        Text(day.day.formatted(.dateTime.weekday(.wide).day().month(.abbreviated)))
                        Spacer()
                        if let code = day.matchDayCode { Text(code).monospacedDigit() }
                    }
                }
            }
        }
        .scrollContentBackground(.hidden)
        .background(Theme.background)
        .navigationTitle("Week plan")
    }
}

struct SuggestionRow: View {
    @Environment(AppModel.self) private var model
    let suggestion: ActivitySuggestion

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            TrailingRow {
                Label(suggestion.workout?.title() ?? suggestion.kind.title(), systemImage: suggestion.kind.symbol).font(.headline)
            } trailing: {
                Text(L10n.schedule().minutes(suggestion.minutes)).foregroundStyle(Theme.secondary)
            }
            Text(suggestion.reason).font(.subheadline)
            if let timing = suggestion.timing {
                Text(timing).font(.footnote).foregroundStyle(Theme.secondary)
            }
            if suggestion.workout == nil {
                Text(suggestion.kind.howTo()).font(.footnote).foregroundStyle(Theme.secondary)
            }
            FittingStack(spacing: 10, stackedSpacing: 8) {
                Button("Done") { model.markActivity(suggestion, done: true) }
                    .buttonStyle(.borderedProminent)
                    .tint(Theme.accentFill)
                    .foregroundStyle(Theme.onAccent)
                Button("Dismiss") { model.markActivity(suggestion, done: false) }
                    .buttonStyle(.bordered)
            }
            .font(.footnote.weight(.semibold))
        }
        .padding(.vertical, 4)
    }
}

/// On Today: today's team training and the extra activity, if any, linking to the week plan.
struct TeamWeekCard: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        let today = model.weekPlan.first
        let session = today?.teamSessions.first
        let suggestion = today?.suggestions.first
        if session != nil || suggestion != nil {
            NavigationLink(value: Route.week) {
                Card {
                    HStack {
                        Text("This week").font(.headline)
                        Spacer()
                        Image(systemName: "chevron.right").font(.footnote.weight(.semibold)).foregroundStyle(Theme.secondary).accessibilityHidden(true)
                    }
                    if let session {
                        Label(session.name ?? L10n.schedule().teamTraining(session.timeText()), systemImage: "person.3")
                            .font(.subheadline.weight(.semibold))
                    }
                    if let suggestion {
                        Label("\(suggestion.workout?.title() ?? suggestion.kind.title()) · \(L10n.schedule().minutes(suggestion.minutes))",
                              systemImage: suggestion.kind.symbol)
                            .font(.subheadline.weight(.semibold))
                        Text(suggestion.reason).font(.footnote).foregroundStyle(Theme.secondary)
                    }
                }
            }
            .buttonStyle(.plain)
        }
    }
}

/// In onboarding's club step: open the schedule editor.
struct OnboardingScheduleRow: View {
    @Environment(AppModel.self) private var model
    @State private var editing = false

    var body: some View {
        Section {
            Button {
                editing = true
            } label: {
                LabeledContent("When does your team train?", value: model.settings.schedule.sessions.isEmpty
                               ? String(localized: "Add training times") : ScheduleText.summary(model.settings.schedule))
            }
        }
        .sheet(isPresented: $editing) {
            NavigationStack {
                TrainingScheduleView()
                    .toolbar {
                        ToolbarItem(placement: .confirmationAction) {
                            Button("Done") { editing = false }
                        }
                    }
            }
        }
    }
}
