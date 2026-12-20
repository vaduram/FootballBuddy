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
                Text(verbatim: s.aboutData)
            }
            Section(s.noticesHeader) {
                NavigationLink(s.refereeLink, value: Route.aboutReferee)
                NavigationLink(s.wearLink) {
                    WatchNoticeView(title: s.wearTitle, text: s.goalkeeperWear)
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

/// One notice in full, from the screen above.
struct WatchNoticeView: View {
    let title: String
    let text: String

    var body: some View {
        ScrollView {
            Text(verbatim: text)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding()
        }
        .readableWidth()
        .background(Theme.background)
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
    }
}
