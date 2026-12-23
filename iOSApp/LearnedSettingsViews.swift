import AppCore
import SwiftUI

/// Today card: the team week the player's own trainings suggest, accepted with one tap.
struct ScheduleSuggestionCard: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        if let suggestion = model.scheduleSuggestion {
            Card {
                Label("Your training week", systemImage: "calendar.badge.clock")
                    .font(.headline)
                Text("Looks like you train \(ScheduleText.summary(suggestion)). Use this as your team's schedule?")
                    .font(.subheadline)
                    .foregroundStyle(Theme.secondary)
                Text("From your sessions in the last six weeks. The day advice and the FIFA 11+ reminder use it.")
                    .font(.footnote)
                    .foregroundStyle(Theme.secondary)
                HStack(spacing: 10) {
                    Button {
                        model.acceptScheduleSuggestion()
                    } label: {
                        Text("Use this")
                            .font(.subheadline.weight(.bold))
                            .frame(maxWidth: .infinity, minHeight: 44)
                            .background(Theme.accentFill, in: RoundedRectangle(cornerRadius: Corner.button))
                            .foregroundStyle(Theme.onAccent)
                    }
                    .buttonStyle(.press)
                    Button {
                        model.dismissScheduleSuggestion()
                    } label: {
                        Text("Not now")
                            .font(.subheadline.weight(.semibold))
                            .frame(maxWidth: .infinity, minHeight: 44)
                            .background(Theme.raised, in: RoundedRectangle(cornerRadius: Corner.button))
                            .foregroundStyle(Theme.text)
                    }
                    .buttonStyle(.press)
                }
            }
        }
    }
}

/// Explicit consent before full recordings leave the phone: heart rate is health data
/// (GDPR art. 9), so the player is told exactly what the files hold and who gets them.
struct RecordingConsentSheet: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    let files: [URL]

    private var shareLabel: some View {
        let ready = agreed && !files.isEmpty
        return Text("Share")
            .font(.headline)
            .frame(maxWidth: .infinity, minHeight: 52)
            .background(ready ? Theme.accentFill : Theme.raised, in: RoundedRectangle(cornerRadius: Corner.button))
            .foregroundStyle(ready ? Theme.onAccent : Theme.secondary)
    }

    var body: some View {
        let agreed = model.settings.recordingSharingConsent != nil
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    Text("Heart rate is health data, so sharing your recordings needs your explicit consent.")
                        .foregroundStyle(Theme.secondary)
                        .lineLimit(nil)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .fixedSize(horizontal: false, vertical: true)
                    Card {
                        Text("What the files contain").font(.headline)
                        ConsentItem(symbol: "calendar", text: "Date, time and type of each session, with halves and breaks")
                        ConsentItem(symbol: "location.fill", text: "The GPS track, a position every second: it shows where you played")
                        ConsentItem(symbol: "heart.fill", text: "Your heart rate during the session")
                        ConsentItem(symbol: "pencil", text: "What you entered: name, opponent, score, effort, notes, the pitch outline and the fixture it matched (home or away, competition)")
                        ConsentItem(symbol: "soccerball", text: "Your match diary: minutes played, position, goals, assists, your own rating and home or away")
                        ConsentItem(symbol: "thermometer.medium", text: "Weather and temperature, the litres you drank and the result of a fitness test, if they were saved with the session")
                        ConsentItem(symbol: "applewatch", text: "Which sensors your watch has, and wrist-motion bursts if kick data collection is on")
                        ConsentItem(symbol: "dumbbell", text: "The wrist motion of counted strength sets and your rep numbers, if Help improve rep counting is on")
                    }
                    Card {
                        Text("Not included").font(.headline)
                        Text("Check-ins, sleep, resting heart rate, morning HRV, your year of birth, your name and Apple ID.")
                            .font(.subheadline)
                            .foregroundStyle(Theme.secondary)
                    }
                    Card {
                        Text("Who gets them and why").font(.headline)
                        Text("Only the person or app you pick in the share sheet, to help test and improve the analysis. Football Buddy sends nothing by itself and has no server.")
                            .font(.subheadline)
                            .foregroundStyle(Theme.secondary)
                        Text("You can withdraw consent in Settings at any time. Files you already sent stay with the recipient: ask them to delete them. Delete all data in the app with Settings → Delete all data.")
                            .font(.subheadline)
                            .foregroundStyle(Theme.secondary)
                    }
                    Button {
                        model.setRecordingSharingConsent(!agreed)
                    } label: {
                        HStack(alignment: .top, spacing: 12) {
                            Image(systemName: agreed ? "checkmark.square.fill" : "square")
                                .font(.title2)
                                .foregroundStyle(agreed ? Theme.accent : Theme.secondary)
                                .accessibilityHidden(true)
                            Text("I agree to share these recordings, including my heart rate and GPS track, with the person I choose.")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(Theme.text)
                                .multilineTextAlignment(.leading)
                        }
                    }
                    .buttonStyle(.press)
                    .accessibilityAddTraits(agreed ? .isSelected : [])
                    if agreed, !files.isEmpty {
                        ShareLink(items: files) { shareLabel }.buttonStyle(.press)
                    } else {
                        ReasonButton(reason: agreed ? FeedbackStrings.current.nothingRecorded : FeedbackStrings.current.needsAgreement) {
                        } label: {
                            shareLabel
                        }
                        .buttonStyle(.press)
                    }
                }
                .padding(20)
            }
            .background(Theme.background)
            .navigationTitle("Share recordings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                }
            }
        }
    }
}

private struct ConsentItem: View {
    let symbol: String
    let text: LocalizedStringKey

    var body: some View {
        Label {
            Text(text).font(.subheadline)
        } icon: {
            Image(systemName: symbol).foregroundStyle(Theme.accent)
        }
    }
}

/// Settings row: when consent was given, with a way to withdraw it.
struct RecordingConsentRow: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        if let date = model.settings.recordingSharingConsent {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Consent to share recordings")
                    Text("Given on \(date.formatted(date: .abbreviated, time: .omitted))")
                        .font(.footnote)
                        .foregroundStyle(Theme.secondary)
                }
                Spacer()
                Button("Withdraw consent", role: .destructive) { model.setRecordingSharingConsent(false) }
                    .buttonStyle(.borderless)
            }
        }
    }
}

/// The per-session "Full recording for analysis" entry: straight to the share sheet once the
/// player has consented, otherwise through the consent sheet.
struct RecordingShareEntry: View {
    @Environment(AppModel.self) private var model
    let file: URL
    @Binding var askConsent: Bool

    var body: some View {
        if model.settings.recordingSharingConsent != nil {
            ShareLink("Full recording for analysis", item: file)
        } else {
            Button("Full recording for analysis") { askConsent = true }
        }
    }
}
