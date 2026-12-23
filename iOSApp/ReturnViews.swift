import AppCore
import SwiftUI

// The "Welcome back" card on Today and the season goal (package D4a, docs/research/ACHIEVEMENTS.md "Returns"). The rules live in
// AppCore (`Returns`, `SeasonGoals`); these views only read their result. The goal stays on this iPhone and in the player's own backup.

extension AppModel {
    /// The day number of the return the "Welcome back" card is about; `nil` when it has nothing to show.
    var welcomeBackReturn: Int? {
        Returns.welcomeBack(sessions: summaries.map(\.startDate), today: Date(), closed: settings.welcomeBackClosed, calendar: .current)
    }

    func closeWelcomeBack(_ day: Int) {
        updateWithoutReindex { $0.welcomeBackClosed = day }
    }

    /// The first month of the half-season we are in.
    var currentHalf: Int {
        SeasonGoals.half(containing: Date(), calendar: .current)
    }

    var currentSeasonGoal: String? {
        SeasonGoals.text(settings.seasonGoals, half: currentHalf)
    }

    func setSeasonGoal(half: Int, text: String) {
        updateWithoutReindex { SeasonGoals.set(&$0.seasonGoals, half: half, text: text) }
    }

    /// "Delete all data": the player's own goals go, and the closed card is forgotten with the sessions.
    func clearSeasonGoals() {
        updateWithoutReindex {
            $0.clearSeasonGoals()
            $0.clearWelcomeBack()
            $0.fitnessInviteClosed = []
        }
    }
}

/// On Today, below the advice: one warm card for the day of the first session after 14 or more days and the next day, until the
/// player closes it. Nothing at all otherwise, so it takes no row and no spacing in the column.
struct WelcomeBackCard: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        if let day = model.welcomeBackReturn {
            let s = ReturnStrings.current
            Card {
                HStack(alignment: .center) {
                    Label {
                        Text(verbatim: s.welcomeTitle)
                    } icon: {
                        Image(systemName: "hand.wave")
                    }
                    .font(.headline)
                    .accessibilityAddTraits(.isHeader)
                    Spacer(minLength: 8)
                    Button {
                        model.closeWelcomeBack(day)
                    } label: {
                        Image(systemName: "xmark")
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(Theme.secondary)
                            .frame(minWidth: 44, minHeight: 44)
                            .contentShape(Rectangle())
                    }
                    .accessibilityLabel(Text(verbatim: s.welcomeClose))
                }
                Text(verbatim: s.welcomeBody)
                    .font(.subheadline)
                    .foregroundStyle(Theme.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

private struct EarlierGoal: Identifiable {
    let half: Int
    let text: String
    var id: Int { half }
}

/// The Season screen's line for the half-season: free text, a hint, nothing that judges it. For a past season only what was written.
/// Closed, the card is the title with the saved line or one button; the field, the hint and the privacy line show while editing.
struct SeasonGoalCard: View {
    @Environment(AppModel.self) private var model
    let season: Season
    @State private var draft = ""
    @State private var editing = false

    var body: some View {
        let s = ReturnStrings.current
        let halves = SeasonGoals.halves(of: season, calendar: .current)
        let current = model.currentHalf
        let isCurrent = halves.contains(current)
        let earlier = halves.filter { $0 != current && (!isCurrent || $0 < current) }
            .compactMap { half in SeasonGoals.text(model.settings.seasonGoals, half: half).map { EarlierGoal(half: half, text: $0) } }
        if isCurrent || !earlier.isEmpty {
            Card {
                if isCurrent {
                    Text(verbatim: s.goalTitle).font(.headline).accessibilityAddTraits(.isHeader)
                    if editing {
                        editor(s, half: current)
                    } else if let goal = model.currentSeasonGoal {
                        Text(verbatim: goal)
                            .font(.body)
                            .fixedSize(horizontal: false, vertical: true)
                        Button(s.goalEdit) {
                            draft = goal
                            editing = true
                        }
                        .frame(minHeight: 44, alignment: .leading)
                    } else {
                        Button(s.goalOffer) {
                            draft = ""
                            editing = true
                        }
                        .frame(minHeight: 44, alignment: .leading)
                    }
                }
                if !earlier.isEmpty {
                    Text(verbatim: isCurrent ? s.goalEarlier : s.goalTitle)
                        .font(isCurrent ? Font.subheadline.weight(.semibold) : Font.headline)
                        .accessibilityAddTraits(.isHeader)
                    ForEach(earlier) { item in
                        VStack(alignment: .leading, spacing: 2) {
                            Text(verbatim: s.goalHalf(item.half == halves[0] ? 1 : 2, season.label))
                                .font(.footnote)
                                .foregroundStyle(Theme.secondary)
                            Text(verbatim: item.text).font(.subheadline)
                        }
                        .accessibilityElement(children: .combine)
                    }
                }
            }
            .onAppear {
                // The `seasongoaledit` demo screen opens the editor.
                if model.demoScreen == "seasongoaledit" {
                    draft = model.currentSeasonGoal ?? ""
                    editing = true
                }
            }
        }
    }

    @ViewBuilder private func editor(_ s: ReturnStrings, half: Int) -> some View {
        TextField(s.goalPlaceholder, text: $draft)
            .textFieldStyle(.roundedBorder)
            .submitLabel(.done)
            .onSubmit { save(half) }
            .onChange(of: draft) { draft = MatchDaySettings.clipped(draft, limit: SeasonGoals.limit) }
        Button(s.goalSave) { save(half) }
            .frame(minHeight: 44, alignment: .leading)
        Text(verbatim: s.goalHint)
            .font(.footnote)
            .foregroundStyle(Theme.secondary)
            .fixedSize(horizontal: false, vertical: true)
        Text(verbatim: s.goalPrivacy)
            .font(.caption)
            .foregroundStyle(Theme.secondary)
            .fixedSize(horizontal: false, vertical: true)
    }

    /// An empty line removes the goal (`SeasonGoals.set`).
    private func save(_ half: Int) {
        model.setSeasonGoal(half: half, text: draft)
        editing = false
    }
}

/// The demo screens of this package: a return after 24 days without a session, the Returns badge with a count, the challenge swap
/// and a season goal. Every other demo screen keeps its own history (`DemoData.library` has no gap of 14 days).
enum ReturnDemo {
    static let todayScreens: Set<String> = ["welcomeback"]
    static let screens: Set<String> = ["welcomeback", "returnsbadge", "challengeswap", "seasongoal", "seasongoaledit"]

    static func library(_ screen: String?, now: Date) -> [SessionRecord] {
        let records = DemoData.library(now: now)
        guard let screen, ["welcomeback", "returnsbadge"].contains(screen) else { return records }
        return DemoData.returnsLibrary(records, now: now)
    }

    static func ledger(_ ledger: AchievementLedger, screen: String?, now: Date) -> AchievementLedger {
        screen == "returnsbadge" ? DemoData.returnsLedger(ledger, now: now) : ledger
    }

    /// An earlier half-season's goal and this one's.
    static func goals(_ screen: String?) -> [SeasonGoal] {
        guard let screen, ["seasongoal", "seasongoaledit"].contains(screen) else { return [] }
        let now = Date()
        let current = SeasonGoals.half(containing: now, calendar: .current)
        return [SeasonGoal(half: current - 6, text: "Warm up before every match"),
                SeasonGoal(half: current, text: "Two trainings a week")]
    }
}
