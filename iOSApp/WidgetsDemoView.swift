import AppCore
import SwiftUI
import WidgetKit

/// Demo screen `widgets`: the faces of the widgets with the demo player's data, at the sizes of a small iPhone, for the
/// screenshots. Not reachable in the app.
struct WidgetsDemoView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        let now = Date()
        let readiness = model.readinessSnapshot
        let data = model.playerWidgetData
        ScrollView {
            VStack(spacing: 10) {
                HStack(spacing: 10) {
                    tile(148) { MatchWidgetView(snapshot: readiness, now: now, family: .systemSmall) }
                    tile(148) { WeekWidgetView(data: data, now: now, family: .systemSmall) }
                }
                tile(321) { WeekWidgetView(data: data, now: now, family: .systemMedium) }
                tile(321) { MatchWidgetView(snapshot: readiness, now: now, family: .systemMedium) }
                tile(321) { LastSessionWidgetView(data: data, family: .systemMedium) }
                HStack(spacing: 10) {
                    tile(148) { LastSessionWidgetView(data: data, family: .systemSmall) }
                    VStack(spacing: 10) {
                        // The lock screen gives these their height; here it has to be said.
                        MatchWidgetView(snapshot: readiness, now: now, family: .accessoryRectangular).frame(height: 60)
                        WeekWidgetView(data: data, now: now, family: .accessoryRectangular)
                        LastSessionWidgetView(data: data, family: .accessoryRectangular)
                        MatchWidgetView(snapshot: readiness, now: now, family: .accessoryCircular).frame(width: 60, height: 60)
                    }
                    .frame(width: 148)
                }
            }
            .frame(maxWidth: .infinity)
        }
        .background(Theme.background)
    }

    private func tile(_ width: CGFloat, @ViewBuilder _ content: () -> some View) -> some View {
        content()
            .padding(14)
            .frame(width: width, height: 148)
            .background(Theme.surface, in: RoundedRectangle(cornerRadius: 20))
    }
}
