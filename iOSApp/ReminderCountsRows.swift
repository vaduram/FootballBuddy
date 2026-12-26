import AppCore
import SwiftUI

/// Settings → Reminders: one bar of how many reminders of the last four weeks the player acted on, and which kinds come
/// less often because they were left alone (P36). The counting and the rule are behind the ⓘ. Counted on this phone only.
struct ReminderCountsRows: View {
    private var store: ReminderEngagementStore { ReminderEngagementStore.shared }

    var body: some View {
        let s = ReminderPlanStrings.current
        let day = ReminderDayStrings.strings(.current)
        let counts = store.value.counts(now: Date())
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(verbatim: counts.sent == 0 ? day.noneSent : day.reacted(counts.acted, counts.sent))
                    .font(.subheadline.weight(.semibold))
                Spacer(minLength: 0)
                InfoTextButton(title: s.remindersTitle, lines: [s.remindersCounts(counts.sent, counts.acted), s.remindersActed,
                                                                s.remindersThinning, s.remindersOnDevice])
                    .padding(.vertical, -12)
            }
            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    Capsule().fill(Theme.divider)
                    Capsule().fill(Theme.accentFill)
                        .frame(width: geometry.size.width * CGFloat(counts.acted) / CGFloat(max(counts.sent, 1)))
                }
            }
            .frame(height: 10)
            .accessibilityHidden(true)
            if !store.value.thinnedKinds.isEmpty {
                Text(verbatim: s.remindersThinnedNow(store.value.thinnedKinds.map { s.kindName($0) }.joined(separator: ", ")))
                    .font(.footnote)
                    .foregroundStyle(Theme.secondary)
            }
        }
        .padding(.vertical, 4)
        .id("remindercounts")
    }
}
