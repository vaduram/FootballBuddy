import AppCore
import SwiftUI

/// "Use calendar X for your matches?" at the top of Club & fixtures and the onboarding club step,
/// when a calendar on the iPhone looks like the player's match schedule.
struct CalendarSuggestionSection: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        if let suggestion = model.calendarSuggestion {
            Section {
                HStack(alignment: .top, spacing: 12) {
                    Image(systemName: "calendar.badge.checkmark")
                        .font(.title2)
                        .foregroundStyle(Theme.accent)
                        .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Use “\(suggestion.calendarTitle)” for your matches?")
                            .font(.headline)
                        Text(detail(suggestion))
                            .font(.subheadline)
                            .foregroundStyle(Theme.secondary)
                    }
                }
                .padding(.vertical, 4)
                .accessibilityElement(children: .combine)
                Button("Use this calendar") { model.useSuggestedCalendar(suggestion) }
                    .bold()
                Button("Not now") { model.dismissCalendarSuggestion() }
                    .foregroundStyle(Theme.secondary)
            } header: {
                Text("Found your matches")
            } footer: {
                Text("Found among the calendars on this iPhone. Only titles and times are read. Match details also go to your Apple Watch.")
            }
        }
    }

    private func detail(_ suggestion: FixtureCalendarSuggestion) -> String {
        [String(localized: "Matches found: \(suggestion.matchCount)"), suggestion.club.map { String(localized: "Club: \($0)") }]
            .compactMap { $0 }
            .joined(separator: " · ")
    }
}
