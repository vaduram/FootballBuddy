import AppCore
import SwiftUI

extension AchievementKind {
    var symbol: String {
        switch self {
        case .checkIn7: "checklist"
        case .checkIn30: "calendar.badge.checkmark"
        case .warmUp4: "figure.cooldown"
        case .activeWeeks4: "calendar"
        case .activeWeeks12: "calendar.badge.clock"
        case .sleep7: "bed.double"
        case .firstMatch: "soccerball"
        case .sessions10: "figure.run"
        case .sessions50: "medal"
        case .sessions100: "trophy"
        case .distance100: "point.topleft.down.to.point.bottomright.curvepath"
        case .distance500: "map"
        case .firstPitch: "sportscourt"
        case .firstHRV: "waveform.path.ecg"
        case .topSpeed: "bolt"
        case .longestSprint: "hare"
        }
    }
}

/// Earned badges with their date, locked ones with how far along the player is.
struct AchievementsView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let strings = L10n.motivation
        let earned = model.achievements.filter(\.isEarned).count
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("\(earned) of \(model.achievements.count) earned").font(.title2.bold())
                    Text("Achievements reward doing the basics regularly. None of them asks you to train harder.")
                        .font(.subheadline)
                        .foregroundStyle(Theme.secondary)
                }
                ForEach(AchievementCategory.allCases, id: \.self) { category in
                    let items = model.achievements.filter { $0.kind.category == category }
                    if !items.isEmpty {
                        VStack(alignment: .leading, spacing: 10) {
                            Text(verbatim: strings.category(category))
                                .textCase(.uppercase)
                                .font(.footnote.weight(.semibold))
                                .kerning(0.8)
                                .foregroundStyle(Theme.secondary)
                            LazyVGrid(columns: [GridItem(.adaptive(minimum: typeSize.isAccessibilitySize ? 300 : 155), spacing: 10, alignment: .top)],
                                      spacing: 10) {
                                ForEach(items) { AchievementTile(achievement: $0) }
                            }
                        }
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 24)
        }
        .background(Theme.background)
        .navigationTitle("Achievements")
    }
}

struct AchievementBadge: View {
    let kind: AchievementKind
    let earned: Bool
    var size: CGFloat = 40

    var body: some View {
        Image(systemName: kind.symbol)
            .font(.system(size: size * 0.45, weight: .semibold))
            .foregroundStyle(earned ? Theme.onAccent : Theme.secondary)
            .frame(width: size, height: size)
            .background(earned ? Theme.accentFill : Theme.raised, in: Circle())
            .accessibilityHidden(true)
    }
}

struct AchievementTile: View {
    let achievement: Achievement

    var body: some View {
        let strings = L10n.motivation
        VStack(alignment: .leading, spacing: 8) {
            AchievementBadge(kind: achievement.kind, earned: achievement.isEarned)
            Text(verbatim: achievement.title(strings))
                .font(.subheadline.weight(.semibold))
                .fixedSize(horizontal: false, vertical: true)
            if let date = achievement.earnedOn {
                Text("Earned \(Fmt.day(date))").font(.footnote.weight(.semibold)).foregroundStyle(Theme.accent)
            }
            if let status = achievement.status(strings) {
                Text(verbatim: status).font(.footnote).foregroundStyle(Theme.secondary)
            }
            if !achievement.isEarned, achievement.kind.target > 1 {
                ProgressView(value: Double(achievement.progress), total: Double(achievement.kind.target))
                    .tint(Theme.accent)
            }
            Text(verbatim: achievement.rule(strings))
                .font(.caption)
                .foregroundStyle(Theme.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(14)
        .frame(maxWidth: .infinity, minHeight: 170, alignment: .topLeading)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .opacity(achievement.isEarned ? 1 : 0.85)
        .accessibilityElement(children: .combine)
    }
}

/// A short note at the top of Today; tapping it opens the achievements.
struct AchievementToast: View {
    let achievement: Achievement
    let open: () -> Void

    var body: some View {
        let strings = L10n.motivation
        Button(action: open) {
            HStack(spacing: 12) {
                AchievementBadge(kind: achievement.kind, earned: true, size: 36)
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: achievement.kind.category == .personalBest ? strings.newBest : strings.unlocked)
                        .font(.caption.weight(.bold))
                        .foregroundStyle(Theme.secondary)
                    Text(verbatim: achievement.title(strings)).font(.subheadline.weight(.semibold))
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.right").font(.footnote.bold()).foregroundStyle(Theme.secondary).accessibilityHidden(true)
            }
            .padding(12)
            .background(Theme.surface, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .shadow(color: .black.opacity(0.18), radius: 12, y: 4)
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
    }
}
