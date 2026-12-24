import AppCore
import SwiftUI

struct OnboardingView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var step = 0
    @State private var healthAsked = false
    @State private var birthYear = ""
    @State private var birthYearFromHealth = false
    @State private var editingBirthYear = false

    private static let steps = 4

    /// The club step's Country and Competition pickers push their lists: outside a navigation stack
    /// such a picker is greyed out and can't be opened.
    var body: some View {
        NavigationStack {
            content
                .toolbar(.hidden, for: .navigationBar)
        }
        .onAppear(perform: prepare)
    }

    private var content: some View {
        VStack(alignment: .leading, spacing: 20) {
            if step > 0 {
                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 6) {
                        ForEach(1...Self.steps, id: \.self) { index in
                            Capsule().fill(index <= step ? Theme.accent : Theme.divider).frame(height: 4)
                        }
                    }
                    Text("Step \(step) of \(Self.steps)").font(.footnote).foregroundStyle(Theme.secondary)
                }
            }
            switch step {
            case 0: welcome
            case 1: permissions
            case 2: club
            case 3: lookups
            default: watch
            }
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 24)
        .readableWidth(640)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(Theme.background)
    }

    /// The country defaults to the one the phone is set to. The demo `access` screen shows the
    /// state after Health was allowed.
    private func prepare() {
        step = max(step, model.onboardingStartStep)
        if model.settings.country == nil,
           let country = AppSettings.defaultCountry(regionIdentifier: Locale.current.region?.identifier) {
            model.updateClub { $0.country = country }
        }
        if model.demoScreen == "access" {
            healthAsked = true
            birthYear = "1992"
            birthYearFromHealth = true
        }
    }

    private func primary(_ title: LocalizedStringKey, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.headline)
                .frame(maxWidth: .infinity, minHeight: 56)
                .background(Theme.accentFill, in: RoundedRectangle(cornerRadius: Corner.row))
                .foregroundStyle(Theme.onAccent)
        }
        .buttonStyle(.press)
    }

    /// Scrolls when the text does not fit one screen: a small phone or a large text size.
    private var welcome: some View {
        ViewThatFits(in: .vertical) {
            welcomeContent
            ScrollView { welcomeContent }
        }
    }

    private var welcomeContent: some View {
        VStack(alignment: .leading, spacing: 20) {
            PitchCanvas(heatmap: nil, arrows: [PitchArrow(from: (0.2, 0.25), to: (0.78, 0.7))], orientation: .vertical)
                .frame(minHeight: 110, idealHeight: 110, maxHeight: 220)
                .frame(maxWidth: .infinity)
                // A picture of the idea, not the player's data: its sprint summary would mislead here.
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 6) {
                Text("Football Buddy").font(.headline).foregroundStyle(Theme.accent)
                Text("Be ready for match day.").scaledFont(size: 32, weight: .heavy).accessibilityAddTraits(.isHeader)
                    .fixedSize(horizontal: false, vertical: true)
            }
            VStack(alignment: .leading, spacing: 16) {
                WelcomePoint(symbol: "bolt.fill", title: "In the morning: how ready you are",
                             detail: "Readiness from your sleep, resting heart rate and how you feel.")
                WelcomePoint(symbol: "soccerball", title: "On the pitch: your watch measures",
                             detail: "Sprints, distance, heart rate and a map of where you played.")
                WelcomePoint(symbol: "chart.line.uptrend.xyaxis", title: "Afterwards: what comes next",
                             detail: "What to train, when to ease off and how you are improving.")
            }
            Spacer(minLength: 0)
            primary("Get started") { step = 1 }
            RestoreOnWelcome()
            Text("Works with Apple Watch Series 4 or newer")
                .font(.footnote)
                .foregroundStyle(Theme.secondary)
                .frame(maxWidth: .infinity)
        }
    }

    private var permissions: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("Allow access").font(.largeTitle.bold()).accessibilityAddTraits(.isHeader)
                Text("Football Buddy keeps your data on your devices.").foregroundStyle(Theme.secondary)
                PermissionRow(symbol: "heart.fill", color: Theme.heart, title: "Health",
                              detail: "Everything in one go, for the watch too: workouts, heart rate, HRV, sleep, date of birth and body measurements. Turn it all on in the sheet and you won't be asked again.",
                              done: healthAsked) {
                    Task {
                        await model.requestHealthAccess()
                        healthAsked = true
                        if let year = model.fillBirthYearFromHealth() {
                            birthYear = String(year)
                            birthYearFromHealth = true
                        } else if let known = model.settings.birthYear {
                            birthYear = String(known)
                        }
                    }
                }
                if healthAsked {
                    birthYearRow
                }
                PermissionRow(symbol: "location.fill", color: Theme.accent, title: "Location",
                              detail: "GPS on the watch for distance, speed, sprints and the heatmap. The watch asks when you start a session.",
                              done: false, action: nil)
                SleepNeedRow()
                Text("Heart rate zones start from an estimate for your age and move up by themselves when a session measures a higher maximum. Position and stronger foot are optional, in Settings.")
                    .font(.footnote)
                    .foregroundStyle(Theme.secondary)
                primary("Continue") {
                    saveBirthYear()
                    step = 2
                }
            }
        }
    }

    @ViewBuilder
    private var birthYearRow: some View {
        if birthYearFromHealth && !editingBirthYear {
            TrailingRow {
                VStack(alignment: .leading, spacing: 3) {
                    Text("Year of birth \(birthYear)").font(.headline)
                    Text("From Apple Health").font(.subheadline).foregroundStyle(Theme.secondary)
                }
            } trailing: {
                Button("Change") { editingBirthYear = true }.font(.subheadline.weight(.semibold))
            }
            .padding(16)
            .background(Theme.surface, in: RoundedRectangle(cornerRadius: Corner.row))
        } else {
            VStack(alignment: .leading, spacing: 8) {
                Text("Year of birth").font(.subheadline.weight(.semibold))
                TextField("1995", text: $birthYear)
                    .keyboardType(.numberPad)
                    .padding(.horizontal, 14)
                    .frame(minHeight: 48)
                    .background(Theme.surface, in: RoundedRectangle(cornerRadius: Corner.button))
                if !birthYearFromHealth && model.settings.birthYear == nil {
                    Text("Not in Apple Health. Optional: it fits the heart rate zones to your age.")
                        .font(.footnote).foregroundStyle(Theme.secondary)
                }
            }
        }
    }

    private func saveBirthYear() {
        let currentYear = Calendar.current.gregorian.component(.year, from: Date())
        guard let year = AppSettings.birthYear(fromHealthYear: Int(birthYear), currentYear: currentYear) else { return }
        model.update { $0.birthYear = year }
    }

    /// At accessibility text sizes the intro scrolls with the list, so the list keeps room and the intro is not cut off.
    private var club: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Where do you play?").font(.largeTitle.bold()).accessibilityAddTraits(.isHeader)
            if !typeSize.isAccessibilitySize {
                clubIntro
            }
            List {
                if typeSize.isAccessibilitySize {
                    clubIntro
                        .listRowBackground(Color.clear)
                        .listRowInsets(EdgeInsets())
                }
                ClubForm()
                OnboardingScheduleRow()
            }
            .scrollContentBackground(.hidden)
            .listStyle(.insetGrouped)
            .padding(.horizontal, -20)
            primary("Continue") {
                step = 3
                Task { await model.refreshFixtures(force: true) }
            }
            Button("Skip for now") { step = 3 }
                .font(.subheadline)
                .foregroundStyle(Theme.secondary)
                .frame(maxWidth: .infinity, minHeight: 44)
        }
    }

    private var clubIntro: some View {
        Text("Your club's matches plan the week: recovery after a match, the hardest session a few days before the next one.")
            .foregroundStyle(Theme.secondary)
    }

    /// S1: answered before anything goes to Open-Meteo, OpenStreetMap or Apple's geocoder.
    private var lookups: some View {
        LookupConsentContent { allow in
            model.answerLookups(allow: allow)
            step = 4
        }
    }

    private var watch: some View {
        let status = model.watchStatus
        return VStack(alignment: .leading, spacing: 16) {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text("Your watch").font(.largeTitle.bold()).accessibilityAddTraits(.isHeader)
                    HStack(spacing: 14) {
                        Image(systemName: "applewatch").font(.system(size: 36)).foregroundStyle(Theme.accent)
                            .accessibilityHidden(true)
                        VStack(alignment: .leading, spacing: 3) {
                            (status.paired ? Text("Apple Watch paired") : Text("No Apple Watch paired")).font(.headline)
                            (status.installed ? Text("Football Buddy installed") : Text("Install Football Buddy from the Watch app"))
                                .font(.subheadline).foregroundStyle(Theme.secondary)
                        }
                    }
                    .padding(16)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Theme.surface, in: RoundedRectangle(cornerRadius: Corner.row))
                    Text("Leave your iPhone in the locker room. The watch records on its own and sends the session when the phone is near again.")
                        .foregroundStyle(Theme.secondary)
                    WearAdviceNote()
                }
            }
            primary("Done") {
                let showTour = !model.settings.tourSeen
                model.update { $0.onboardingDone = true }
                model.showTour = showTour
            }
        }
    }
}

/// How to wear the watch for a good GPS track, with the reason and how sure it is.
private struct WearAdviceNote: View {
    var body: some View {
        let strings = GPSQualityStrings.current
        VStack(alignment: .leading, spacing: 6) {
            Label {
                Text(verbatim: strings.wearAdvice)
            } icon: {
                Image(systemName: "applewatch").accessibilityHidden(true)
            }
            .font(.subheadline.weight(.semibold))
            Text(verbatim: "\(strings.whyTitle) \(strings.wearWhy)")
                .font(.footnote)
                .foregroundStyle(Theme.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct WelcomePoint: View {
    let symbol: String
    let title: LocalizedStringKey
    let detail: LocalizedStringKey

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: symbol).font(.title3).foregroundStyle(Theme.accent).frame(width: 28)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.headline)
                Text(detail).font(.subheadline).foregroundStyle(Theme.secondary)
            }
            .fixedSize(horizontal: false, vertical: true)
        }
        .accessibilityElement(children: .combine)
    }
}

private struct PermissionRow: View {
    let symbol: String
    let color: Color
    let title: LocalizedStringKey
    let detail: LocalizedStringKey
    let done: Bool
    let action: (() -> Void)?
    @Environment(\.dynamicTypeSize) private var typeSize

    /// At accessibility text sizes the status goes under the description, which would otherwise be squeezed.
    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: symbol).font(.title3).foregroundStyle(color).frame(width: 28)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 4) {
                Text(title).font(.headline)
                Text(detail).font(.subheadline).foregroundStyle(Theme.secondary)
                if typeSize.isAccessibilitySize {
                    status.padding(.top, 6)
                }
            }
            Spacer(minLength: 8)
            if !typeSize.isAccessibilitySize {
                status
            }
        }
        .padding(16)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: Corner.row))
    }

    @ViewBuilder
    private var status: some View {
        if done {
            Label("Done", systemImage: "checkmark").font(.subheadline.weight(.semibold)).foregroundStyle(Theme.accent)
        } else if let action {
            Button("Allow", action: action)
                .font(.subheadline.weight(.bold))
                .padding(.horizontal, 14)
                .frame(minHeight: 36)
                .background(Theme.accentFill, in: Capsule())
                .foregroundStyle(Theme.onAccent)
                .buttonStyle(.press)
        }
    }
}
