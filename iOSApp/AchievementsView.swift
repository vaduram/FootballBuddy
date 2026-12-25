import AppCore
import SwiftUI

extension AchievementKind {
    var symbol: String {
        switch self {
        case .checkIn7: "checklist"
        case .checkIn4Weeks: "calendar.badge.checkmark"
        case .warmUp4: "figure.cooldown"
        case .activeWeeks4: "calendar"
        case .activeWeeks12: "calendar.badge.clock"
        case .sleep7: "bed.double"
        case .firstMatch: "soccerball"
        case .firstCheckIn: "checkmark.circle"
        case .firstWarmUp: "flame"
        case .firstPitch: "sportscourt"
        case .firstHRV: "waveform.path.ecg"
        case .wholePitch: "square.grid.3x3"
        case .fullMonth: "star.circle"
        case .returns: "arrow.uturn.backward"
        case .communityJoined: "person.3"
        case .firstFriend: "hand.wave"
        case .competitionComparison: "list.number"
        case .topSpeed: "bolt"
        case .longestSprint: "hare"
        }
    }
}

extension LadderKind {
    var symbol: String {
        switch self {
        case .sessions: "figure.run"
        case .matches: "soccerball"
        case .distance: "point.topleft.down.to.point.bottomright.curvepath"
        case .activeWeeks: "calendar"
        case .seasons: "calendar.badge.clock"
        case .pitches: "sportscourt"
        case .checkIns: "checklist"
        case .warmUps: "figure.cooldown"
        case .ratedSessions: "gauge.with.dots.needle.33percent"
        case .matchNotes: "book.closed"
        case .hrvMornings: "waveform.path.ecg"
        case .challenges: "flag.checkered"
        case .goodNights: "bed.double"
        case .mobility: "figure.flexibility"
        case .recoveryAfterMatches: "arrow.counterclockwise.heart"
        case .guidedWeeks: "applewatch"
        case .fitnessTests: "stopwatch"
        case .friends: "person.2"
        }
    }
}

extension ChallengeKind {
    var symbol: String {
        switch self {
        case .checkIns: "checklist"
        case .hrvMornings: "waveform.path.ecg"
        case .goodNights: "bed.double"
        case .mobility: "figure.flexibility"
        case .recoveryAfterMatches: "arrow.counterclockwise.heart"
        case .restWeeks: "sofa"
        case .warmUpWeeks: "figure.cooldown"
        case .ratedSessions: "gauge.with.dots.needle.33percent"
        case .matchNotes: "book.closed"
        }
    }
}

/// "November 2026" in the app's language, the month name in the form that stands alone. `year` and `month` are Gregorian
/// (the challenges' months); the phone shows them in its own calendar.
enum MonthTitle {
    static func text(_ year: Int, _ month: Int) -> String {
        let date = Calendar.current.gregorian.date(from: DateComponents(year: year, month: month, day: 15)) ?? Date()
        let formatter = DateFormatter()
        formatter.setLocalizedDateFormatFromTemplate("LLLLy")
        let text = formatter.string(from: date)
        return text.prefix(1).uppercased() + text.dropFirst()
    }
}

/// This month's challenges on top, closest to done first, then the shelf of badges, then the endless levels.
struct AchievementsView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dynamicTypeSize) private var typeSize

    /// One tile per row at accessibility text sizes.
    private var columns: [GridItem] {
        [GridItem(.adaptive(minimum: typeSize.isAccessibilitySize ? 300 : 155), spacing: 10, alignment: .top)]
    }

    /// What a tap on a badge or a level opens: its full tile with the rule.
    private enum Detail: Identifiable {
        case badge(Achievement)
        case level(LadderProgress)

        var id: String {
            switch self {
            case .badge(let achievement): "badge-" + achievement.id
            case .level(let ladder): "level-" + ladder.id
            }
        }
    }

    @State private var detail: Detail?

    private var shelfColumns: [GridItem] {
        [GridItem(.adaptive(minimum: typeSize.isAccessibilitySize ? 200 : 92), spacing: 10, alignment: .top)]
    }

    var body: some View {
        let strings = L10n.motivation
        ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    if let report = model.achievementReport {
                        TrailingRow {
                            Text(verbatim: strings.earnedTotal(report.earned)).font(.title2.bold())
                                .accessibilityAddTraits(.isHeader)
                        } trailing: {
                            InfoSheetButton(title: strings.earnedTotal(report.earned), lines: [strings.principle])
                        }
                        if !report.challenges.challenges.isEmpty {
                            ChallengesCard(month: report.challenges)
                        }
                        badges(report.achievements)
                        levels(report.ladders)
                            .id("levels")
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 24)
            }
            .background(Theme.background)
            .navigationTitle("Achievements")
            .sheet(item: $detail) { detail in
                NavigationStack {
                    ScrollView {
                        Group {
                            switch detail {
                            case .badge(let achievement): AchievementTile(achievement: achievement)
                            case .level(let ladder): LevelTile(ladder: ladder)
                            }
                        }
                        .padding(20)
                    }
                    .background(Theme.background)
                    .toolbar {
                        ToolbarItem(placement: .confirmationAction) {
                            Button("Done") { self.detail = nil }
                        }
                    }
                }
                .presentationDetents([.medium, .large])
            }
            .task {
                // Friends and the comparison change outside the app's own events.
                model.refreshAchievements()
                if let badge = model.scrollToBadge {
                    model.scrollToBadge = nil
                    try? await Task.sleep(for: .milliseconds(400))
                    withAnimation { proxy.scrollTo("badge-\(badge)", anchor: .center) }
                    return
                }
                guard model.scrollToLevels else { return }
                model.scrollToLevels = false
                try? await Task.sleep(for: .milliseconds(400))
                withAnimation { proxy.scrollTo("levels", anchor: .top) }
            }
        }
    }

    private func levels(_ ladders: [LadderProgress]) -> some View {
        let strings = L10n.motivation
        return VStack(alignment: .leading, spacing: 14) {
            TrailingRow {
                Text(verbatim: strings.levelsHeading).font(.title3.bold()).accessibilityAddTraits(.isHeader)
            } trailing: {
                InfoSheetButton(title: strings.levelsHeading, lines: [strings.levelsNote])
            }
            ForEach(LadderGroup.allCases, id: \.self) { group in
                let items = ladders.filter { $0.kind.group == group }
                if !items.isEmpty {
                    VStack(alignment: .leading, spacing: 10) {
                        AchievementSectionLabel(text: strings.ladderGroup(group))
                        LazyVGrid(columns: columns, spacing: 10) {
                            ForEach(items) { ladder in
                                Button { detail = .level(ladder) } label: { LevelSummaryTile(ladder: ladder) }
                                    .buttonStyle(.press)
                                    .accessibilityLabel(Text(verbatim: ladder.title(strings)))
                                    .accessibilityValue(Text(verbatim: LevelSummaryTile.spoken(ladder)))
                            }
                        }
                    }
                }
            }
        }
    }

    private func badges(_ achievements: [Achievement]) -> some View {
        let strings = L10n.motivation
        return ForEach(AchievementCategory.allCases, id: \.self) { category in
            let items = achievements.filter { $0.kind.category == category }
            if !items.isEmpty {
                VStack(alignment: .leading, spacing: 10) {
                    TrailingRow {
                        AchievementSectionLabel(text: strings.category(category))
                    } trailing: {
                        if category == .streak {
                            InfoSheetButton(title: strings.category(category), lines: [strings.streakPauseNote])
                        }
                    }
                    LazyVGrid(columns: shelfColumns, spacing: 12) {
                        ForEach(items) { achievement in
                            Button { detail = .badge(achievement) } label: { ShelfBadge(achievement: achievement) }
                                .buttonStyle(.press)
                                .accessibilityLabel(Text(verbatim: achievement.title(strings)))
                                .accessibilityValue(Text(verbatim: ShelfBadge.spoken(achievement)))
                                .id("badge-\(achievement.id)")
                        }
                    }
                }
            }
        }
    }
}

private struct AchievementSectionLabel: View {
    let text: String

    var body: some View {
        Text(verbatim: text)
            .textCase(.uppercase)
            .font(.footnote.weight(.semibold))
            .kerning(0.8)
            .foregroundStyle(Theme.secondary)
            .accessibilityAddTraits(.isHeader)
    }
}

/// The month's two or three challenges, the closest to done first, and the way to past months.
struct ChallengesCard: View {
    let month: ChallengeMonthReport

    var body: some View {
        let strings = L10n.motivation
        VStack(alignment: .leading, spacing: 10) {
            AdaptiveStack(verticalAlignment: .firstTextBaseline, spacing: 8) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: strings.challengesHeading).font(.headline).accessibilityAddTraits(.isHeader)
                    Text(verbatim: "\(MonthTitle.text(month.year, month.monthOfYear)) · \(strings.daysLeft(month.daysLeft))")
                        .font(.footnote)
                        .foregroundStyle(Theme.secondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                Text(verbatim: strings.monthResult(month.completed, month.challenges.count))
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Theme.accent)
            }
            ForEach(month.closestFirst) { ChallengeRow(challenge: $0) }
            NavigationLink(value: Route.challengeHistory) {
                HStack {
                    Text(verbatim: strings.pastMonths)
                    Spacer()
                    Image(systemName: "chevron.right").font(.footnote.bold()).foregroundStyle(Theme.secondary).accessibilityHidden(true)
                }
                .font(.subheadline.weight(.semibold))
                .padding(.horizontal, 16)
                .frame(minHeight: 44)
                .background(Theme.surface, in: RoundedRectangle(cornerRadius: Corner.row, style: .continuous))
                .contentShape(Rectangle())
            }
            .buttonStyle(.press)
        }
    }
}

/// A challenge as a title, a count and one segment per thing to do; the rule, the reason and the swap after a tap.
struct ChallengeRow: View {
    @Environment(AppModel.self) private var model
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var open = false
    @State private var confirmingSwap = false
    let challenge: ChallengeStatus

    var body: some View {
        let strings = L10n.motivation
        VStack(alignment: .leading, spacing: 8) {
            Button {
                withAnimation(reduceMotion ? nil : .snappy) { open.toggle() }
            } label: {
                summary(strings)
            }
            .buttonStyle(.press)
            .accessibilityLabel(Text(verbatim: challenge.title(strings)))
            .accessibilityValue(Text(verbatim: spoken(strings)))
            .accessibilityIdentifier("challenge.card")
            if open {
                ForEach(details(strings), id: \.self) { line in
                    Text(verbatim: line)
                        .font(.footnote)
                        .foregroundStyle(Theme.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                swap
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: Corner.row, style: .continuous))
    }

    private func count(_ strings: MotivationStrings) -> String {
        challenge.isDone ? strings.challengeDone : challenge.progressLine(strings)
    }

    private func details(_ strings: MotivationStrings) -> [String] {
        [challenge.rule(strings), challenge.pauseLine(strings), challenge.whyLine()].compactMap { $0 }
    }

    /// Closed, VoiceOver still says everything; open, the lines are read on their own.
    private func spoken(_ strings: MotivationStrings) -> String {
        ([count(strings)] + (open ? [] : details(strings))).joined(separator: ". ")
    }

    private func summary(_ strings: MotivationStrings) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            TrailingRow(spacing: 10) {
                Image(systemName: challenge.isDone ? "checkmark.circle.fill" : challenge.kind.symbol)
                    .foregroundStyle(Theme.accent)
                    .frame(width: 24)
                Text(verbatim: challenge.title(strings)).font(.subheadline.weight(.semibold))
                    .fixedSize(horizontal: false, vertical: true)
            } trailing: {
                Text(verbatim: count(strings))
                    .font(.footnote.weight(.bold))
                    .monospacedDigit()
                    .foregroundStyle(challenge.isDone ? Theme.accent : Theme.text)
                Image(systemName: open ? "chevron.up" : "chevron.down")
                    .font(.footnote.bold())
                    .foregroundStyle(Theme.secondary)
            }
            SegmentMeter(filled: challenge.progress, total: challenge.target)
        }
        .contentShape(Rectangle())
    }

    /// One swap a month; offered only while `ChallengeStatus.swapTo` names a replacement.
    @ViewBuilder private var swap: some View {
        if let replacement = challenge.swapTo {
            let s = ReturnStrings.current
            Button {
                confirmingSwap = true
            } label: {
                Label(s.swapAction, systemImage: "arrow.triangle.2.circlepath")
                    .font(.footnote.weight(.semibold))
                    .frame(minHeight: 44, alignment: .leading)
            }
            .confirmationDialog(s.swapConfirmTitle(L10n.motivation.challengeTitle(replacement)), isPresented: $confirmingSwap,
                                titleVisibility: .visible) {
                Button(s.swapConfirm) { model.swapChallenge(challenge.kind) }
            } message: {
                Text(verbatim: s.swapConfirmMessage)
            }
        }
    }
}

/// One box per thing to do, the done ones filled. The count beside it says the same in words.
private struct SegmentMeter: View {
    let filled: Int
    let total: Int

    var body: some View {
        HStack(spacing: total > 15 ? 2 : 4) {
            ForEach(0..<max(1, total), id: \.self) { index in
                RoundedRectangle(cornerRadius: 3, style: .continuous)
                    .fill(index < filled ? Theme.accent : Theme.raised)
            }
        }
        .frame(height: 18)
        .accessibilityHidden(true)
    }
}

struct ProgressRing: View {
    let fraction: Double
    let done: Bool
    let symbol: String
    var size: CGFloat = 44

    var body: some View {
        ZStack {
            Circle().stroke(Theme.raised, lineWidth: size / 9)
            Circle()
                .trim(from: 0, to: max(0.001, fraction))
                .stroke(Theme.accent, style: StrokeStyle(lineWidth: size / 9, lineCap: .round))
                .rotationEffect(.degrees(-90))
            Image(systemName: done ? "checkmark" : symbol)
                .font(.system(size: size * 0.36, weight: .semibold))
                .foregroundStyle(done ? Theme.accent : Theme.secondary)
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

/// Past months, newest first.
struct ChallengeHistoryView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        let strings = L10n.motivation
        let months = model.achievementReport?.challengeHistory ?? []
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                if months.isEmpty {
                    Text(verbatim: strings.noPastMonths)
                        .font(.subheadline)
                        .foregroundStyle(Theme.secondary)
                }
                ForEach(months, id: \.month) { month in
                    VStack(alignment: .leading, spacing: 12) {
                        AdaptiveStack(verticalAlignment: .firstTextBaseline, spacing: 8) {
                            Text(verbatim: MonthTitle.text(month.year, month.monthOfYear))
                                .font(.headline)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .accessibilityAddTraits(.isHeader)
                            Text(verbatim: strings.monthResult(month.completed, month.challenges.count))
                                .font(.footnote.weight(.semibold))
                                .foregroundStyle(month.completed == month.challenges.count ? Theme.accent : Theme.secondary)
                        }
                        ForEach(month.challenges) { challenge in
                            HStack(spacing: 12) {
                                ProgressRing(fraction: challenge.fraction, done: challenge.isDone, symbol: challenge.kind.symbol, size: 34)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(verbatim: challenge.title(strings)).font(.subheadline.weight(.semibold))
                                    Text(verbatim: challenge.isDone ? strings.challengeDone : challenge.progressLine(strings))
                                        .font(.footnote)
                                        .foregroundStyle(Theme.secondary)
                                }
                                Spacer(minLength: 0)
                            }
                            .accessibilityElement(children: .combine)
                        }
                    }
                    .padding(16)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Theme.surface, in: RoundedRectangle(cornerRadius: Corner.row, style: .continuous))
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 24)
        }
        .background(Theme.background)
        .navigationTitle(Text(verbatim: strings.pastMonths))
    }
}

/// A medal in the level's colour: bronze, silver, gold, platinum, then the accent with the level number.
struct LevelMedal: View {
    let symbol: String
    let level: Int
    var size: CGFloat = 40

    static func color(_ level: Int) -> Color {
        switch level {
        case 1: Color(hex: 0xC98A55)
        case 2: Color(hex: 0xC2CAD3)
        case 3: Color(hex: 0xE8BE48)
        case 4: Color(hex: 0xA8E0E6)
        default: Theme.accentFill
        }
    }

    var body: some View {
        Image(systemName: symbol)
            .font(.system(size: size * 0.42, weight: .semibold))
            .foregroundStyle(level > 0 ? Theme.onAccent : Theme.secondary)
            .frame(width: size, height: size)
            .background(level > 0 ? Self.color(level) : Theme.raised, in: Circle())
            .overlay(alignment: .bottomTrailing) {
                if level >= 5 {
                    Text(verbatim: "\(level)")
                        .font(.caption2.bold())
                        .monospacedDigit()
                        .padding(.horizontal, 5)
                        .padding(.vertical, 1)
                        .foregroundStyle(Theme.background)
                        .background(Theme.text, in: Capsule())
                        .offset(x: 6, y: 4)
                }
            }
            .accessibilityHidden(true)
    }
}

private struct Hexagon: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.midX, y: rect.minY))
        for (x, y) in [(1.0, 0.25), (1.0, 0.75), (0.5, 1.0), (0.0, 0.75), (0.0, 0.25)] {
            path.addLine(to: CGPoint(x: rect.minX + rect.width * x, y: rect.minY + rect.height * y))
        }
        path.closeSubpath()
        return path
    }
}

/// A badge on the shelf: filled when earned, a dashed outline with the count while it is not.
private struct ShelfBadge: View {
    let achievement: Achievement

    var body: some View {
        let strings = L10n.motivation
        let earned = achievement.isEarned
        VStack(spacing: 6) {
            Image(systemName: achievement.kind.symbol)
                .font(.system(size: 24, weight: .semibold))
                .foregroundStyle(earned ? Theme.onAccent : Theme.secondary)
                .frame(width: 62, height: 70)
                .background {
                    if earned {
                        Hexagon().fill(Theme.accentFill)
                    } else {
                        Hexagon().stroke(Theme.secondary, style: StrokeStyle(lineWidth: 1.5, dash: [4, 3]))
                    }
                }
            Text(verbatim: achievement.title(strings))
                .font(.caption.weight(.semibold))
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
            if !earned, let status = achievement.status(strings) {
                Text(verbatim: status)
                    .font(.caption2)
                    .foregroundStyle(Theme.secondary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity)
        .contentShape(Rectangle())
    }

    /// Everything the full tile says, for VoiceOver.
    static func spoken(_ achievement: Achievement) -> String {
        let strings = L10n.motivation
        return [achievement.earnedOn.map { String(localized: "Earned \(Fmt.day($0))") },
                achievement.status(strings), achievement.rule(strings)].compactMap { $0 }.joined(separator: ". ")
    }
}

/// A level on the page: the medal, the name and how far the next one is; the rest after a tap (`LevelTile`).
private struct LevelSummaryTile: View {
    let ladder: LadderProgress

    var body: some View {
        let strings = L10n.motivation
        VStack(alignment: .leading, spacing: 8) {
            LevelMedal(symbol: ladder.kind.symbol, level: ladder.level)
            Text(verbatim: ladder.title(strings))
                .font(.subheadline.weight(.semibold))
                .fixedSize(horizontal: false, vertical: true)
            ProgressView(value: ladder.fraction).tint(Theme.accent)
            Text(verbatim: ladder.progressLine(strings)).font(.footnote).foregroundStyle(Theme.secondary)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .topLeading)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: Corner.row, style: .continuous))
        .contentShape(Rectangle())
    }

    /// Everything the full tile says, for VoiceOver.
    static func spoken(_ ladder: LadderProgress) -> String {
        let strings = L10n.motivation
        return [ladder.levelLine(strings), ladder.progressLine(strings), ladder.nextLine(strings), ladder.rule(strings)]
            .compactMap { $0 }.joined(separator: ". ")
    }
}

struct LevelTile: View {
    let ladder: LadderProgress

    var body: some View {
        let strings = L10n.motivation
        VStack(alignment: .leading, spacing: 8) {
            LevelMedal(symbol: ladder.kind.symbol, level: ladder.level)
            Text(verbatim: ladder.title(strings))
                .font(.subheadline.weight(.semibold))
                .fixedSize(horizontal: false, vertical: true)
            if let line = ladder.levelLine(strings) {
                Text(verbatim: line).font(.footnote.weight(.semibold)).foregroundStyle(Theme.accent)
            }
            ProgressView(value: ladder.fraction).tint(Theme.accent)
            Text(verbatim: ladder.progressLine(strings)).font(.footnote).foregroundStyle(Theme.secondary)
            Text(verbatim: ladder.nextLine(strings)).font(.caption.weight(.semibold)).foregroundStyle(Theme.secondary)
            Text(verbatim: ladder.rule(strings))
                .font(.caption)
                .foregroundStyle(Theme.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(14)
        .frame(maxWidth: .infinity, minHeight: 190, alignment: .topLeading)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: Corner.row, style: .continuous))
        .accessibilityElement(children: .combine)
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
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: Corner.row, style: .continuous))
        .opacity(achievement.isEarned ? 1 : 0.85)
        .accessibilityElement(children: .combine)
    }
}

/// A short note at the top of Today for a badge, a new level or a completed challenge; tapping it opens the achievements.
struct AchievementToast: View {
    let celebration: Celebration
    let open: () -> Void

    var body: some View {
        let strings = L10n.motivation
        Button(action: open) {
            HStack(spacing: 12) {
                switch celebration {
                case .badge(let achievement):
                    AchievementBadge(kind: achievement.kind, earned: true, size: 36)
                case .level(let unlock):
                    LevelMedal(symbol: unlock.kind.symbol, level: unlock.level, size: 36)
                case .challenge(let challenge):
                    ProgressRing(fraction: 1, done: true, symbol: challenge.kind.symbol, size: 36)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: celebration.heading(strings))
                        .font(.caption.weight(.bold))
                        .foregroundStyle(Theme.secondary)
                    Text(verbatim: celebration.title(strings)).font(.subheadline.weight(.semibold))
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.right").font(.footnote.bold()).foregroundStyle(Theme.secondary).accessibilityHidden(true)
            }
            .padding(12)
            .background(Theme.surface, in: RoundedRectangle(cornerRadius: Corner.row, style: .continuous))
            .shadow(color: .black.opacity(0.18), radius: 12, y: 4)
        }
        .buttonStyle(.press)
        .accessibilityElement(children: .combine)
        // It slides in and leaves after a few seconds, away from VoiceOver's focus: say it once.
        .onAppear {
            AccessibilityNotification.Announcement(celebration.heading(strings) + ", " + celebration.title(strings)).post()
        }
    }
}
