import AppCore
import SwiftUI

/// Under the sleep card: Health access when the player has not been asked, then once how much sleep they need.
struct SleepCardQuestion: View {
    @Environment(AppModel.self) private var model
    @State private var healthAsked = HealthAccess.asked

    var body: some View {
        // A demo run never reaches Health.
        switch SleepCardAsk.pending(healthAsked: healthAsked || model.demo, profile: model.settings.sleepProfile) {
        case .health?: health
        case .sleepNeed?: need
        case nil: EmptyView()
        }
    }

    private var health: some View {
        card {
            Text(verbatim: OnboardingStrings.current.sleepCardHealth).font(.subheadline.weight(.semibold))
            Text("Football Buddy keeps your data on your devices.").font(.footnote)
            Text("Everything in one go, for the watch too: workouts, heart rate, HRV, sleep, date of birth and body measurements. Turn it all on in the sheet and you won't be asked again.")
                .font(.footnote)
                .foregroundStyle(Theme.secondary)
            Button {
                Task {
                    await model.requestHealthAccess()
                    healthAsked = true
                    await model.refreshHealth()
                }
            } label: {
                Text("Allow")
            }
            .buttonStyle(.action(.primary))
        }
    }

    private var need: some View {
        let t = L10n.sleepProfile
        return card {
            HStack {
                Text(verbatim: t.needQuestion)
                    .font(.subheadline.weight(.semibold))
                    .frame(maxWidth: .infinity, alignment: .leading)
                InfoTextButton(title: t.sleepSettingsTitle, lines: [t.needQuestionNote])
                    .padding(.vertical, -6)
            }
            Menu {
                Button(t.needNotSure) { answer(nil) }
                ForEach(SleepProfile.answerChoices, id: \.self) { hours in
                    Button(L10n.strings(.current).hours(Int(hours * 60))) { answer(hours) }
                }
            } label: {
                Label {
                    Text(verbatim: OnboardingStrings.current.choose)
                } icon: {
                    Image(systemName: "chevron.up.chevron.down")
                }
                .font(.subheadline.weight(.semibold))
                .frame(minHeight: 44)
            }
        }
    }

    private func answer(_ hours: Double?) {
        model.updateSleepProfile {
            $0.needAnswerHours = hours
            $0.needAsked = true
        }
    }

    private func card(@ViewBuilder content: () -> some View) -> some View {
        let inside = content()
        return VStack(alignment: .leading, spacing: 8) {
            inside
        }
        .fixedSize(horizontal: false, vertical: true)
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.sleepTint, in: RoundedRectangle(cornerRadius: Corner.card, style: .continuous))
    }
}
