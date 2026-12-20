import AppCore
import SwiftUI

/// Settings → Reminders: how many reminders came and how many the player acted on in the last four weeks, and which kinds
/// come less often because they were left alone (P36). Counted on this phone only.
struct ReminderCountsRows: View {
    private var store: ReminderEngagementStore { ReminderEngagementStore.shared }

    var body: some View {
        let s = ReminderPlanStrings.current
        let counts = store.value.counts(now: Date())
        VStack(alignment: .leading, spacing: 4) {
            Text(verbatim: s.remindersCounts(counts.sent, counts.acted)).font(.subheadline)
            if !store.value.thinnedKinds.isEmpty {
                Text(verbatim: s.remindersThinnedNow(store.value.thinnedKinds.map { s.kindName($0) }.joined(separator: ", ")))
                    .font(.footnote.weight(.semibold))
            }
            Text(verbatim: s.remindersActed).font(.footnote).foregroundStyle(Theme.secondary)
            Text(verbatim: s.remindersThinning).font(.footnote).foregroundStyle(Theme.secondary)
            Text(verbatim: s.remindersOnDevice).font(.footnote).foregroundStyle(Theme.secondary)
        }
        .accessibilityElement(children: .combine)
        .id("remindercounts")
    }
}
