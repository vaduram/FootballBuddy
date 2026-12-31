import AppCore
import SwiftUI

/// Settings → What the app is and is not (package B8): what the app is for, where its numbers come from, and links to the
/// two notices about the watch.
struct AboutAppView: View {
    var body: some View {
        let s = WatchPlayStrings.current
        List {
            Section {
                Text(verbatim: s.aboutIs)
                Text(verbatim: s.aboutEstimates)
                Text(verbatim: s.aboutNotMedical)
                Text(verbatim: AppBuild.isStore ? s.aboutDataWithoutPitchLookup : s.aboutData)
                if CloudKitCommunityService.isEnabled { Text(verbatim: s.aboutCommunity) }
            }
            Section(s.noticesHeader) {
                NavigationLink(s.refereeLink, value: Route.aboutReferee)
                NavigationLink(s.wearLink) {
                    WearNoticeScreen()
                }
            }
        }
        .scrollContentBackground(.hidden)
        .readableWidth()
        .background(Theme.background)
        .navigationTitle(s.aboutTitle)
        .navigationBarTitleDisplayMode(.inline)
    }
}

/// One notice in full, from the screen above. `extra` is a paragraph under it.
struct WatchNoticeView: View {
    let title: String
    let text: String
    var extra: String?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text(verbatim: text)
                if let extra {
                    Text(verbatim: extra)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding()
        }
        .readableWidth()
        .background(Theme.background)
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
    }
}

/// Wearing the watch (from the screen above): the line for goalkeepers and, for a player whose position is goalkeeper, the note
/// with the reason under it.
struct WearNoticeScreen: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        let s = WatchPlayStrings.current
        WatchNoticeView(title: s.wearTitle, text: s.goalkeeperWear, extra: s.positionNote(for: model.settings.position))
    }
}

/// The watch in a league match (from Settings and from the match-day card): the notice about the referee and, for a goalkeeper,
/// the note about wearing the watch (`WatchPlayStrings.positionNote`).
struct RefereeNoticeScreen: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        let s = WatchPlayStrings.current
        WatchNoticeView(title: s.refereeTitle, text: s.referee, extra: s.positionNote(for: model.settings.position))
    }
}
