import AppCore
import BackgroundTasks
import UIKit

/// Makes the model at launch, also when iOS launches the app in the background and no scene is built: only a model that
/// exists has activated WatchConnectivity and takes what the watch sent.
@MainActor
final class AppDelegate: NSObject, UIApplicationDelegate {
    let model = AppModel()

    /// A quick action that launched the app: its screen waits until the first scene is active.
    func application(_ application: UIApplication, configurationForConnecting session: UISceneSession,
                     options: UIScene.ConnectionOptions) -> UISceneConfiguration {
        model.launchAction = options.shortcutItem.flatMap { QuickAction(rawValue: $0.type) }
        let configuration = UISceneConfiguration(name: nil, sessionRole: session.role)
        configuration.delegateClass = SceneDelegate.self
        return configuration
    }

    /// "Taken" on a supplement reminder can start the app without showing it, so its handler is set here, not in a view.
    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        NotificationRouter.shared.onSupplementsTaken = { [model] supplements, day in
            model.setSupplementsTaken(supplements, true, day: day)
        }
        return true
    }
}

/// Keeps iOS from suspending the app until the work is done; taken on the WatchConnectivity queue, before the delegate call
/// that delivered the data returns.
final class BackgroundHold: Sendable {
    private let done = DispatchSemaphore(value: 0)

    init(_ reason: String) {
        ProcessInfo.processInfo.performExpiringActivity(withReason: reason) { [done] expired in
            if expired { done.signal() } else { _ = done.wait(timeout: .now() + 60) }
        }
    }

    func end() { done.signal() }

    static func run(_ reason: String, _ work: @escaping @MainActor () async -> Void) {
        let hold = BackgroundHold(reason)
        Task { @MainActor in
            await work()
            hold.end()
        }
    }
}

/// The second way in, for a watch that finished while the iPhone was out of reach: iOS runs the app now and then, at a time it
/// chooses and only with Background App Refresh on.
enum BackgroundRefresh {
    static let identifier = "com.martin.footballbuddy.refresh"

    static func schedule() {
        let request = BGAppRefreshTaskRequest(identifier: identifier)
        request.earliestBeginDate = Date().addingTimeInterval(30 * 60)
        try? BGTaskScheduler.shared.submit(request)
    }
}

extension AppModel {
    /// Woken by the watch or by the refresh: stays awake while the files behind the message arrive (each then holds the app
    /// itself) and writes what waits for the kick folder.
    func waitForWatch(seconds: Double) async {
        guard !demo else { return }
        sendKickFolder()
        let until = Date().addingTimeInterval(seconds)
        let running = watchWaitEnds != nil
        watchWaitEnds = max(watchWaitEnds ?? until, until)
        guard !running else { return }
        while let end = watchWaitEnds, end > Date(), !Task.isCancelled {
            try? await Task.sleep(for: .milliseconds(500))
        }
        watchWaitEnds = nil
        await kickFolderTask?.value
    }

    static func refreshInBackground() async {
        BackgroundRefresh.schedule()
        await current?.waitForWatch(seconds: PhoneWake.refreshSeconds)
    }
}
