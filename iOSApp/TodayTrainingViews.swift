import AppCore
import SwiftUI

extension AppModel {
    /// Pushes a screen on the stack of the tab that is showing.
    func show(_ route: Route) {
        switch tab {
        case .today: todayPath.append(route)
        case .sessions: sessionsPath.append(route)
        case .training: trainingPath.append(route)
        case .form: formPath.append(route)
        case .me: mePath.append(route)
        }
    }

    var todayDone: [TodayDone] {
        TodayTraining.done(log: activityLog, runs: guidedRuns, gym: gymLog, on: Date())
    }

    /// Finished work that closes the day for another extra (PLANNING.md L21): the suggestion cards say so instead of offering
    /// the same thing. A match day keeps its own advice.
    var closingToday: [TodayDone] {
        advice.type == .matchDay ? [] : TodayTraining.closing(todayDone, log: activityLog)
    }
}

extension ActivityLogEntry {
    /// In the week's lists: done, broken off, or turned down.
    var logSymbol: String {
        isAbortedAttempt ? "circle.dotted" : done ? "checkmark.circle.fill" : "xmark.circle"
    }
}

extension ActivityLogEntry {
    /// A run from Apple Health is a plain run, not an easy one.
    var trainingTitle: String {
        if let home { return HomeStrength.title(home.areas) }
        return healthRun != nil && workout == nil ? String(localized: "Run") : workout?.title() ?? mobility?.set.title() ?? kind.title()
    }
}

extension ActivityStart {
    var route: Route {
        switch self {
        case .workout(let id): .workout(id)
        case .gym: .gym
        case .mobility: .mobilitySets
        }
    }
}

extension TodayDone {
    var route: Route? {
        switch self {
        case .run(let run): return .summary(run.id)
        case .gym(let session): return .gymSummary(session.id)
        case .entry(let entry):
            if entry.workout == .homeRoutine { return .homeStrength }
            if let workout = entry.workout { return workout == .ownRun ? nil : .workout(workout) }
            if let mobility = entry.mobility { return .mobilitySet(mobility.set) }
            if entry.gym != nil { return .gymHistory }
            return nil
        }
    }

    var symbol: (name: String, tint: Color) {
        switch self {
        case .run: ("figure.run", Theme.activity(.run))
        case .gym: ("dumbbell.fill", Theme.activity(.gym))
        case .entry(let entry): (entry.kind.symbol, entry.kind.tint)
        }
    }

    var title: String {
        switch self {
        case .run(let run): run.title
        case .gym(let session): session.request.partsTitle()
        case .entry(let entry): entry.trainingTitle
        }
    }

    /// The one number: distance, minutes.
    var keyNumber: String? {
        switch self {
        case .run(let run): run.meters.map { String(localized: "\(Fmt.km($0)) km") } ?? Format.duration(run.seconds)
        case .gym(let session): session.minutes.map { String(localized: "\($0) min") }
        case .entry(let entry): entry.minutes.map { String(localized: "\($0) min") }
        }
    }

    var isCutShort: Bool {
        if case .entry(let entry) = self { entry.partial == true } else { false }
    }

    /// Broken off and never rated: shown as unfinished, with Start.
    var isAborted: Bool {
        if case .entry(let entry) = self { entry.isAbortedAttempt } else { false }
    }

    func isAttempt(at suggestion: ActivitySuggestion) -> Bool {
        if case .entry(let entry) = self { entry.isAbortedAttempt && TodayTraining.covers(entry, suggestion) } else { false }
    }
}

struct TodayMark: View {
    static let size: CGFloat = 40

    let symbol: String
    let tint: Color
    let done: Bool

    var body: some View {
        Image(systemName: done ? "checkmark" : symbol)
            .font(.footnote.weight(.semibold))
            .foregroundStyle(tint)
            .frame(width: Self.size, height: Self.size)
            .background(tint.opacity(0.2), in: Circle())
            // Opaque under the tint: the steps' line does not show through.
            .background(Theme.surface, in: Circle())
            .overlay(alignment: .bottomTrailing) {
                if done {
                    Image(systemName: symbol).font(.system(size: 10, weight: .bold)).foregroundStyle(tint)
                        .padding(2).background(Theme.surface, in: Circle()).offset(x: 4, y: 4)
                }
            }
            .accessibilityHidden(true)
    }
}

struct StartPill: View {
    var body: some View {
        Text("Start")
            .font(.footnote.weight(.bold))
            .padding(.horizontal, 14)
            .frame(minHeight: 32)
            .background(Theme.accentFill, in: RoundedRectangle(cornerRadius: Corner.button, style: .continuous))
            .foregroundStyle(Theme.onAccent)
    }
}

/// One training of the day, finished or broken off: its mark, name and key number; it opens the detail.
struct TodayDoneRow: View {
    let item: TodayDone
    /// An unfinished attempt no planned row stands for offers Start itself.
    var offersStart = false

    var body: some View {
        let content = HStack(spacing: 12) {
            TodayMark(symbol: item.symbol.name, tint: item.isAborted ? Theme.secondary : item.symbol.tint, done: !item.isAborted)
            VStack(alignment: .leading, spacing: 2) {
                Text(item.title).font(.subheadline.weight(.semibold))
                if item.isCutShort { Text("Cut short").font(.footnote).foregroundStyle(Theme.secondary) }
            }
            Spacer(minLength: 8)
            if let number = item.keyNumber {
                Text(number).font(.subheadline.weight(.semibold)).monospacedDigit()
                    .foregroundStyle(item.isAborted ? Theme.secondary : Theme.accent)
            }
            if offersStart {
                StartPill()
            } else if item.route != nil {
                Image(systemName: "chevron.right").font(.footnote.weight(.semibold)).foregroundStyle(Theme.secondary)
                    .accessibilityHidden(true)
            }
        }
        .frame(minHeight: 44)
        .contentShape(Rectangle())
        if let route = item.route {
            NavigationLink(value: route) { content }.buttonStyle(.press)
        } else {
            content
        }
    }
}
