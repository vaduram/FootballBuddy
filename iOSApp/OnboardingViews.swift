import AppCore
import SwiftUI

struct OnboardingView: View {
    @Environment(AppModel.self) private var model
    @State private var step = 0
    @State private var healthAsked = false
    @State private var birthYear = ""
    @State private var knowsMax = false
    @State private var maxHeartRate = ""
    @State private var position: PlayingPosition?
    @State private var foot: Foot?

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            if step > 0 {
                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 6) {
                        ForEach(1...4, id: \.self) { index in
                            Capsule().fill(index <= step ? Theme.accent : Theme.divider).frame(height: 4)
                        }
                    }
                    Text("Step \(step) of 4").font(.footnote).foregroundStyle(Theme.secondary)
                }
            }
            switch step {
            case 0: welcome
            case 1: permissions
            case 2: profile
            case 3: club
            default: watch
            }
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 24)
        .readableWidth(640)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(Theme.background)
        .onAppear { step = max(step, model.onboardingStartStep) }
    }

    private func primary(_ title: LocalizedStringKey, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.headline)
                .frame(maxWidth: .infinity, minHeight: 56)
                .background(Theme.accentFill, in: RoundedRectangle(cornerRadius: 18))
                .foregroundStyle(Theme.onAccent)
        }
        .buttonStyle(.plain)
    }

    private var welcome: some View {
        VStack(alignment: .leading, spacing: 24) {
            PitchCanvas(heatmap: nil, arrows: [PitchArrow(from: (0.2, 0.25), to: (0.78, 0.7))], orientation: .vertical)
                .frame(maxHeight: 320)
                .frame(maxWidth: .infinity)
            Text("Football Buddy").font(.system(size: 36, weight: .heavy))
            Text("Record training and matches on your Apple Watch. See how far and how fast you ran, your sprints, heart rate and where you played.")
                .font(.body)
                .foregroundStyle(Theme.secondary)
            Spacer()
            primary("Get started") { step = 1 }
            RestoreOnWelcome()
            Text("Works with Apple Watch Series 4 or newer")
                .font(.footnote)
                .foregroundStyle(Theme.secondary)
                .frame(maxWidth: .infinity)
        }
    }

    private var permissions: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Allow access").font(.largeTitle.bold())
            Text("Football Buddy keeps your data on your devices.").foregroundStyle(Theme.secondary)
            PermissionRow(symbol: "heart.fill", color: Theme.heart, title: "Health",
                          detail: "Heart rate, resting heart rate, HRV and sleep for recovery insights.",
                          done: healthAsked) {
                Task {
                    await model.requestHealthAccess()
                    healthAsked = true
                }
            }
            PermissionRow(symbol: "location.fill", color: Theme.accent, title: "Location",
                          detail: "GPS on the watch for distance, speed, sprints and the heatmap. The watch asks when you start a session.",
                          done: false, action: nil)
            Spacer()
            primary("Continue") { step = 2 }
        }
    }

    private var profile: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                Text("About you").font(.largeTitle.bold())
                Text("Used for heart rate zones and to compare you with yourself.").foregroundStyle(Theme.secondary)
                VStack(alignment: .leading, spacing: 8) {
                    Text("Year of birth").font(.subheadline.weight(.semibold))
                    TextField("1995", text: $birthYear)
                        .keyboardType(.numberPad)
                        .padding(.horizontal, 14)
                        .frame(minHeight: 48)
                        .background(Theme.surface, in: RoundedRectangle(cornerRadius: 14))
                }
                VStack(alignment: .leading, spacing: 8) {
                    Text("Maximum heart rate").font(.subheadline.weight(.semibold))
                    Picker("Maximum heart rate", selection: $knowsMax) {
                        Text("Estimate").tag(false)
                        Text("I know it").tag(true)
                    }
                    .pickerStyle(.segmented)
                    if knowsMax {
                        TextField("bpm", text: $maxHeartRate)
                            .keyboardType(.numberPad)
                            .padding(.horizontal, 14)
                            .frame(minHeight: 48)
                            .background(Theme.surface, in: RoundedRectangle(cornerRadius: 14))
                    } else {
                        Text("208 − 0.7 × age, updated from your hardest sessions if you choose so later.")
                            .font(.footnote).foregroundStyle(Theme.secondary)
                    }
                }
                ChipPicker(title: "Position", options: PlayingPosition.allCases, selection: $position) { $0.title }
                ChipPicker(title: "Stronger foot", options: Foot.allCases, selection: $foot) { $0.title }
                primary("Continue") { step = 3 }
            }
        }
    }

    private var club: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Where do you play?").font(.largeTitle.bold())
            Text("Your club's matches plan the week: recovery after a match, the hardest session a few days before the next one.")
                .foregroundStyle(Theme.secondary)
            List {
                ClubForm()
                OnboardingScheduleRow()
            }
            .scrollContentBackground(.hidden)
            .listStyle(.insetGrouped)
            .padding(.horizontal, -20)
            primary("Continue") {
                step = 4
                Task { await model.refreshFixtures(force: true) }
            }
            Button("Skip for now") { step = 4 }
                .font(.subheadline)
                .foregroundStyle(Theme.secondary)
                .frame(maxWidth: .infinity, minHeight: 44)
        }
    }

    private var watch: some View {
        let status = model.watchStatus
        return VStack(alignment: .leading, spacing: 16) {
            Text("Your watch").font(.largeTitle.bold())
            HStack(spacing: 14) {
                Image(systemName: "applewatch").font(.system(size: 36)).foregroundStyle(Theme.accent)
                VStack(alignment: .leading, spacing: 3) {
                    (status.paired ? Text("Apple Watch paired") : Text("No Apple Watch paired")).font(.headline)
                    (status.installed ? Text("Football Buddy installed") : Text("Install Football Buddy from the Watch app"))
                        .font(.subheadline).foregroundStyle(Theme.secondary)
                }
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.surface, in: RoundedRectangle(cornerRadius: 20))
            Text("Leave your iPhone in the locker room. The watch records on its own and sends the session when the phone is near again.")
                .foregroundStyle(Theme.secondary)
            Spacer()
            primary("Done", action: finish)
        }
    }

    private func finish() {
        model.update { settings in
            settings.birthYear = Int(birthYear)
            if knowsMax, let value = Double(maxHeartRate), (120...230).contains(value) {
                settings.maxHeartRateSource = .custom(value)
            }
            settings.position = position
            settings.foot = foot
            settings.onboardingDone = true
        }
    }
}

private struct PermissionRow: View {
    let symbol: String
    let color: Color
    let title: LocalizedStringKey
    let detail: LocalizedStringKey
    let done: Bool
    let action: (() -> Void)?

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: symbol).font(.title3).foregroundStyle(color).frame(width: 28)
            VStack(alignment: .leading, spacing: 4) {
                Text(title).font(.headline)
                Text(detail).font(.subheadline).foregroundStyle(Theme.secondary)
            }
            Spacer(minLength: 8)
            if done {
                Label("Done", systemImage: "checkmark").font(.subheadline.weight(.semibold)).foregroundStyle(Theme.accent)
            } else if let action {
                Button("Allow", action: action)
                    .font(.subheadline.weight(.bold))
                    .padding(.horizontal, 14)
                    .frame(minHeight: 36)
                    .background(Theme.accentFill, in: Capsule())
                    .foregroundStyle(Theme.onAccent)
                    .buttonStyle(.plain)
            }
        }
        .padding(16)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: 20))
    }
}

private struct ChipPicker<Option: Hashable>: View {
    let title: LocalizedStringKey
    let options: [Option]
    @Binding var selection: Option?
    let label: (Option) -> String

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title).font(.subheadline.weight(.semibold))
            HStack(spacing: 8) {
                ForEach(options, id: \.self) { option in
                    Button(label(option)) { selection = option }
                        .font(.subheadline.weight(.semibold))
                        .padding(.horizontal, 12)
                        .frame(minHeight: 38)
                        .background(selection == option ? Theme.text : Theme.surface, in: Capsule())
                        .foregroundStyle(selection == option ? Theme.background : Theme.text)
                        .buttonStyle(.plain)
                        .accessibilityAddTraits(selection == option ? .isSelected : [])
                }
            }
        }
    }
}
