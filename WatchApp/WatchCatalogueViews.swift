import AppCore
import SwiftUI

/// The catalogue the iPhone sent (`WatchCatalogue`, docs/AUTOMATION.md 3d), kept in a file.
enum WatchCatalogueStore {
    static let notification = Notification.Name("FootballBuddyCatalogue")
    private static let url = URL.applicationSupportDirectory.appending(path: "watch-catalogue.json")
    private static let lock = NSLock()
    /// The outer optional: not read yet.
    private nonisolated(unsafe) static var cached: WatchCatalogue??

    static func load() -> WatchCatalogue? {
        lock.withLock {
            if let known = cached { return known }
            let read = WatchCatalogue.decode(try? Data(contentsOf: url))
            // Not kept when unreadable: a locked watch reads nothing before the first unlock.
            if let read { cached = .some(read) }
            return read
        }
    }

    /// From the WatchConnectivity delegate queue. One this app cannot read leaves the last one.
    static func receive(_ file: Data) {
        guard let data = try? TransferCompression.decompress(file), let catalogue = WatchCatalogue.decode(data) else { return }
        lock.withLock {
            try? FileManager.default.createDirectory(at: .applicationSupportDirectory, withIntermediateDirectories: true)
            try? data.write(to: url, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
            cached = .some(catalogue)
        }
        NotificationCenter.default.post(name: notification, object: nil)
    }
}

/// What was finished on this watch today (`WatchDoneLog`).
enum WatchDoneStore {
    private static let key = "watchDoneToday"

    static func load(now: Date = Date()) -> WatchDoneLog {
        let stored = UserDefaults.standard.data(forKey: key).flatMap { try? JSONDecoder().decode(WatchDoneLog.self, from: $0) }
        return (stored ?? WatchDoneLog()).today(now: now, calendar: .current)
    }

    static func add(_ done: String, complete: Bool, now: Date = Date()) {
        var log = load(now: now)
        log.add(done, complete: complete, now: now, calendar: .current)
        UserDefaults.standard.set(try? JSONEncoder().encode(log), forKey: key)
    }
}

/// The first place of the start screen: what is on today.
struct WatchTodayView: View {
    @Environment(WorkoutController.self) private var controller
    @Environment(GuidedWorkoutController.self) private var guided
    @Environment(GymWatchController.self) private var gym
    let today: WatchToday
    /// `false` under the match-now tile, which is first.
    let highlightsFirst: Bool
    let now: Date

    var body: some View {
        let s = WatchStartStrings.current
        switch today {
        case .noData: line(s.openPhoneOnce)
        case .rest: line(s.restDay)
        case .done: line(s.doneToday)
        case .expired: EmptyView()
        case .entries(let entries):
            ForEach(Array(entries.enumerated()), id: \.offset) { index, entry in
                tile(entry, highlighted: highlightsFirst && index == 0)
            }
        }
    }

    private func line(_ text: String) -> some View {
        Text(verbatim: text)
            .font(.caption2)
            .foregroundStyle(Theme.secondary)
            .fixedSize(horizontal: false, vertical: true)
    }

    private func tile(_ entry: WatchCatalogue.Entry, highlighted: Bool) -> some View {
        let item = entry.workout.flatMap { guided.catalogue?.item($0) }
        var title = entry.title ?? ""
        var symbol = "figure.run"
        var color: ActivityColor?
        var minutes = entry.minutes
        var action: (() -> Void)?
        switch entry.kind {
        case .match:
            if title.isEmpty { title = WatchStartStrings.current.match }
            symbol = "soccerball"
            color = .match
            minutes = controller.halves * controller.halfMinutes
            action = { controller.choose(.match) }
        case .training:
            color = .training
            action = { controller.choose(.training) }
        case .workout:
            let workout = entry.workout?.workout
            title = workout?.title ?? ""
            symbol = workout?.activity.watchSymbol ?? symbol
            color = workout?.activity.activityColor
            if let item, let plan = guided.catalogue?.startPlan(item, now: now, calendar: .current) {
                minutes = plan.plannedMinutes
                action = { guided.openCatalogueItem(item, from: .start) }
            }
        case .gym:
            title = gym.strings.title
            symbol = "figure.strengthtraining.traditional"
            color = .gym
            if gym.offer != nil { action = { gym.openOffer() } }
        case .mobility:
            title = L10n.mobility.sectionTitle
            symbol = "figure.yoga"
            color = .stretching
            if guided.catalogue?.items.isEmpty == false { action = { guided.openCatalogue() } }
        }
        return Button {
            action?()
        } label: {
            HStack(spacing: 10) {
                Image(systemName: symbol)
                    .font(.title2)
                    .foregroundStyle(Theme.activity(color))
                    .frame(width: 32)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    if highlighted {
                        Text(verbatim: WatchStartStrings.current.today)
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(Theme.accent)
                    }
                    Text(verbatim: title).font(.headline).lineLimit(2)
                    if let minutes {
                        Text(verbatim: L10n.workouts.duration("\(minutes)")).font(.caption2).foregroundStyle(Theme.secondary)
                    }
                }
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .frame(maxWidth: .infinity, minHeight: 72, alignment: .leading)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 20))
            .overlay {
                if highlighted { RoundedRectangle(cornerRadius: 20).stroke(Theme.accent, lineWidth: 2) }
            }
        }
        .buttonStyle(.plain)
        .disabled(action == nil)
    }
}

/// Every workout and mobility set, grouped as the phone's library.
struct WatchAllWorkoutsView: View {
    @Environment(GuidedWorkoutController.self) private var guided

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 6) {
                Button {
                    guided.close()
                } label: {
                    Label { Text(verbatim: WatchStartStrings.current.allWorkouts) } icon: { Image(systemName: "chevron.left") }
                        .font(.headline)
                        .foregroundStyle(Theme.accent)
                }
                .buttonStyle(.plain)
                if let catalogue = guided.catalogue {
                    ForEach(WatchWorkoutGroup.allCases, id: \.self) { group in
                        let items = catalogue.items.filter { $0.group == group }
                        if !items.isEmpty {
                            Text(verbatim: group.title())
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(Theme.secondary)
                                .padding(.top, 6)
                            ForEach(items, id: \.id) { row($0, in: catalogue) }
                        }
                    }
                }
            }
        }
    }

    private func row(_ item: WatchCatalogue.Item, in catalogue: WatchCatalogue) -> some View {
        let now = Date()
        let plan = catalogue.startPlan(item, now: now, calendar: .current)
        let advice = catalogue.advice(for: item, now: now, calendar: .current)
        return Button {
            guided.openCatalogueItem(item, from: .catalogue)
        } label: {
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: item.mobility.map { MobilityFormat.title($0, minutes: plan?.plannedMinutes) } ?? item.workout.workout.title)
                    .font(.footnote.weight(.semibold))
                if let plan {
                    Text(verbatim: L10n.workouts.duration("\(plan.plannedMinutes)")).font(.caption2).foregroundStyle(Theme.secondary)
                }
                if let advice {
                    Text(verbatim: advice.reason).font(.caption2).foregroundStyle(Theme.warningFill).lineLimit(2)
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 12))
        }
        .buttonStyle(.plain)
    }
}
