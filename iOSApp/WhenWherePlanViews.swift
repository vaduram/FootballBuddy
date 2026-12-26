import AppCore
import SwiftUI

/// The words of a plan, shared by the card and the quiet reminder (P52).
enum PlanText {
    static func day(_ weekday: Int) -> String {
        let symbols = Calendar.current.weekdaySymbols
        let name = symbols[((weekday - 1) % 7 + 7) % 7]
        return name.prefix(1).uppercased() + name.dropFirst()
    }

    static func summary(_ plan: WhenWherePlan, _ strings: ReminderPlanStrings) -> String {
        strings.planSummary(strings.itemName(plan.item), day(plan.weekday), strings.partName(plan.part), strings.placeName(plan.place))
    }

    static func fallback(_ plan: WhenWherePlan, _ strings: ReminderPlanStrings) -> String {
        strings.planFallbackLine(day(plan.fallbackWeekday), strings.partName(plan.fallbackPart))
    }

    /// Monday first, as the week of the weekly review runs.
    static let weekdays = [2, 3, 4, 5, 6, 7, 1]
}

extension AppModel {
    func setWhenWherePlan(_ plan: WhenWherePlan?) {
        updateWithoutReindex { $0.whenWherePlan = plan }
        rescheduleWhenWherePlan()
    }

    /// The one quiet reminder a week; opening the app tops it up.
    func rescheduleWhenWherePlan() {
        guard !demo else { return }
        Reminders.schedulePlan(settings.whenWherePlan, matchDays: phoneDay.scheduledMatchDays)
    }
}

/// "A plan for one thing" in the weekly review: one extra the player tends to forget, when and where, one fallback.
struct WhenWherePlanCard: View {
    @Environment(AppModel.self) private var model
    @State private var editing = false

    var body: some View {
        let s = ReminderPlanStrings.current
        Card {
            Text(verbatim: s.planTitle).font(.headline)
            if let plan = model.settings.whenWherePlan, !model.isDeleting("plan", "whenWhere") {
                Text(verbatim: PlanText.summary(plan, s)).font(.subheadline.weight(.semibold))
                Text(verbatim: PlanText.fallback(plan, s)).font(.subheadline).foregroundStyle(Theme.secondary)
                HStack {
                    Button(s.planChange) { editing = true }
                    Spacer()
                    Button(s.planRemove, role: .destructive) { model.removeWhenWherePlanWithUndo() }
                }
                .font(.subheadline)
            } else {
                Text(verbatim: s.planIntro).font(.subheadline).foregroundStyle(Theme.secondary)
                Button(s.planMake) { editing = true }
                    .font(.subheadline.weight(.semibold))
            }
            Text(verbatim: s.planNote).font(.footnote).foregroundStyle(Theme.secondary)
        }
        .sheet(isPresented: $editing) {
            WhenWherePlanSheet(existing: model.settings.whenWherePlan)
        }
    }
}

struct WhenWherePlanSheet: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @State private var item: WhenWherePlan.Item
    @State private var weekday: Int
    @State private var part: WhenWherePlan.Part
    @State private var place: WhenWherePlan.Place
    @State private var fallbackWeekday: Int
    @State private var fallbackPart: WhenWherePlan.Part

    init(existing: WhenWherePlan?) {
        _item = State(initialValue: existing?.item ?? .copenhagen)
        _weekday = State(initialValue: existing?.weekday ?? 3)
        _part = State(initialValue: existing?.part ?? .evening)
        _place = State(initialValue: existing?.place ?? .home)
        _fallbackWeekday = State(initialValue: existing?.fallbackWeekday ?? 5)
        _fallbackPart = State(initialValue: existing?.fallbackPart ?? .evening)
    }

    private var plan: WhenWherePlan {
        WhenWherePlan(item: item, weekday: weekday, part: part, place: place, fallbackWeekday: fallbackWeekday, fallbackPart: fallbackPart)
    }

    var body: some View {
        let s = ReminderPlanStrings.current
        NavigationStack {
            Form {
                Section {
                    Picker(s.planWhat, selection: $item) {
                        ForEach(WhenWherePlan.Item.allCases, id: \.self) { Text(verbatim: s.itemName($0)).tag($0) }
                    }
                }
                Section {
                    Picker(s.planWhen, selection: $weekday) {
                        ForEach(PlanText.weekdays, id: \.self) { Text(verbatim: PlanText.day($0)).tag($0) }
                    }
                    Picker(s.planWhen, selection: $part) {
                        ForEach(WhenWherePlan.Part.allCases, id: \.self) { Text(verbatim: s.partName($0)).tag($0) }
                    }
                    Picker(s.planWhere, selection: $place) {
                        ForEach(WhenWherePlan.Place.allCases, id: \.self) { Text(verbatim: s.placeName($0)).tag($0) }
                    }
                }
                Section {
                    Picker(s.planFallback, selection: $fallbackWeekday) {
                        ForEach(PlanText.weekdays, id: \.self) { Text(verbatim: PlanText.day($0)).tag($0) }
                    }
                    Picker(s.planFallback, selection: $fallbackPart) {
                        ForEach(WhenWherePlan.Part.allCases, id: \.self) { Text(verbatim: s.partName($0)).tag($0) }
                    }
                } footer: {
                    Text(verbatim: s.planIntro)
                }
            }
            .navigationTitle(s.planTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    ReasonButton(Text(s.planSave), reason: plan.isValid ? nil : FeedbackStrings.current.sameTimeTwice) {
                        model.setWhenWherePlan(plan)
                        model.doneNotice = DoneNotice(text: FeedbackStrings.current.saved)
                        dismiss()
                    }
                }
            }
        }
    }
}
