import AppCore
import SwiftUI

/// "Weather and pitch lookup" (S1): what leaves the iPhone, to whom, and the player's choice. Nothing goes to Open-Meteo,
/// OpenStreetMap or Apple's geocoder before an answer. The two equal buttons stay below the scrolling text at every size.
struct LookupConsentContent: View {
    let answer: (Bool) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    (AppBuild.isStore ? Text("Weather lookup") : Text("Weather and pitch lookup"))
                        .font(.largeTitle.bold()).accessibilityAddTraits(.isHeader)
                    (AppBuild.isStore
                     ? Text("After a session with GPS, Football Buddy can fill in the weather. To do that, it sends part of the session's location to this service:")
                     : Text("After a session with GPS, Football Buddy can fill in the weather and find the pitch. To do that, it sends part of the session's location to these services:"))
                        .foregroundStyle(Theme.secondary)
                    LookupServiceRow(symbol: "cloud.sun.fill", title: "Weather: Open-Meteo",
                                     detail: "The session's position rounded to about 1 km, and its time. Open-Meteo keeps its server logs for up to 90 days.")
                    if !AppBuild.isStore {
                        LookupServiceRow(symbol: "map.fill", title: "Pitch: OpenStreetMap",
                                         detail: "The exact area within about 300 m of the session, sent to OpenStreetMap's Overpass server.")
                        LookupServiceRow(symbol: "mappin.and.ellipse", title: "Pitch name: Apple",
                                         detail: "The centre of a new pitch, to name it after its street (Apple Maps).")
                    }
                    (AppBuild.isStore
                     ? Text("No name or account goes with it, but the service sees your iPhone's IP address, and a place with a time can show where you train. Nothing is sent until you allow it. You can change this any time in Settings.")
                     : Text("No name or account goes with it, but the services see your iPhone's IP address, and a place with a time can show where you train. Nothing is sent until you allow it. You can change this any time in Settings."))
                        .font(.footnote)
                        .foregroundStyle(Theme.secondary)
                }
            }
            Button { answer(true) } label: {
                Text("Allow")
            }
            .buttonStyle(.action(.primary, wide: true))
            Button { answer(false) } label: {
                Text("Don't allow")
            }
            .buttonStyle(.action(.tinted(Theme.text), wide: true))
        }
    }
}

/// The same question once, in place of the tabs, for a player who set the app up before it existed (or restored a backup
/// made before it). `RootView` shows it until it is answered.
struct LookupConsentScreen: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        LookupConsentContent { model.answerLookups(allow: $0) }
            .padding(.horizontal, 24)
            .padding(.vertical, 24)
            .readableWidth(640)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .background(Theme.background)
    }
}

private struct LookupServiceRow: View {
    let symbol: String
    let title: LocalizedStringKey
    let detail: LocalizedStringKey

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: symbol).font(.title3).foregroundStyle(Theme.accent).frame(width: 28)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 4) {
                Text(title).font(.headline)
                Text(detail).font(.subheadline).foregroundStyle(Theme.secondary)
            }
            Spacer(minLength: 0)
        }
        .padding(16)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: Corner.row))
        .accessibilityElement(children: .combine)
    }
}
