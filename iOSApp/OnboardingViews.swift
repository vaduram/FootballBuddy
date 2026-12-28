import AppCore
import SwiftUI

struct OnboardingView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var step = OnboardingStep.welcome
    @State private var healthAsked = HealthAccess.asked
    @State private var birthYear = ""
    @State private var birthYearFromHealth = false
    @State private var editingBirthYear = false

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
            if step != .welcome {
                progress
            }
            switch step {
            case .welcome: welcome
            case .health: health
            case .birthYear: birth
            case .club: club
            case .lookups: lookups
            case .watch: watch
            }
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 24)
        .readableWidth(640)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(Theme.background)
    }

    private var progress: some View {
        HStack(spacing: 6) {
            ForEach(1...OnboardingStep.counted, id: \.self) { index in
                Capsule().fill(index <= step.rawValue ? Theme.accent : Theme.divider).frame(height: 6)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("Step \(step.rawValue) of \(OnboardingStep.counted)"))
    }

    private func advance() {
        step = step.next(lookupsAnswered: model.settings.lookupConsentAnswered != nil)
    }

    /// The country defaults to the one the phone is set to.
    private func prepare() {
        if step.rawValue < model.onboardingStartStep {
            step = OnboardingStep(rawValue: model.onboardingStartStep) ?? .welcome
        }
        if model.settings.country == nil,
           let country = AppSettings.defaultCountry(regionIdentifier: Locale.current.region?.identifier) {
            model.updateClub { $0.country = country }
        }
        if birthYear.isEmpty, let known = model.settings.birthYear {
            birthYear = String(known)
        }
        if model.demoScreen == "birthstep" {
            birthYearFromHealth = true
        }
    }

    private func primary(_ title: LocalizedStringKey, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
        }
        .buttonStyle(.action(.primary, wide: true))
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
                TrailingRow {
                    Text("Football Buddy").font(.headline).foregroundStyle(Theme.accent)
                } trailing: {
                    InfoTextButton(title: "Football Buddy", lines: [
                        String(localized: "Readiness from your sleep, resting heart rate and how you feel."),
                        String(localized: "Sprints, distance, heart rate and a map of where you played."),
                        String(localized: "What to train, when to ease off and how you are improving."),
                    ])
                }
                Text("Be ready for match day.").scaledFont(size: 32, weight: .heavy).accessibilityAddTraits(.isHeader)
                    .fixedSize(horizontal: false, vertical: true)
            }
            VStack(alignment: .leading, spacing: 16) {
                WelcomePoint(symbol: "bolt.fill", title: "In the morning: how ready you are")
                WelcomePoint(symbol: "soccerball", title: "On the pitch: your watch measures")
                WelcomePoint(symbol: "chart.line.uptrend.xyaxis", title: "Afterwards: what comes next")
            }
            Spacer(minLength: 0)
            primary("Get started", action: advance)
            RestoreOnWelcome()
            Text("Works with Apple Watch Series 4 or newer")
                .font(.footnote)
                .foregroundStyle(Theme.secondary)
                .frame(maxWidth: .infinity)
        }
    }

    /// A step: what scrolls above, the answer's buttons always in reach below.
    private func question(_ title: String, @ViewBuilder picture: () -> some View,
                          @ViewBuilder buttons: () -> some View) -> some View {
        let shown = picture()
        let answers = buttons()
        return VStack(spacing: 12) {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text(verbatim: title).font(.largeTitle.bold()).accessibilityAddTraits(.isHeader)
                    shown
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            answers
        }
    }

    private func skip(action: @escaping () -> Void) -> some View {
        Button("Skip for now", action: action)
            .font(.subheadline)
            .foregroundStyle(Theme.secondary)
            .frame(maxWidth: .infinity, minHeight: 44)
    }

    /// The one Health sheet (`HealthAccess`) opens from here, under a picture of what it is for.
    private var health: some View {
        let t = OnboardingStrings.current
        return question(t.healthTitle) {
            Text(verbatim: t.healthSee).foregroundStyle(Theme.secondary)
            SleepExamplePicture()
            Text("Football Buddy keeps your data on your devices.").font(.subheadline)
            Text("Everything in one go, for the watch too: workouts, heart rate, HRV, sleep, date of birth and body measurements. Turn it all on in the sheet and you won't be asked again.")
                .font(.footnote)
                .foregroundStyle(Theme.secondary)
            Label {
                Text(verbatim: t.changeLater)
            } icon: {
                Image(systemName: "checkmark").accessibilityHidden(true)
            }
            .font(.footnote)
            .foregroundStyle(Theme.secondary)
        } buttons: {
            if healthAsked {
                primary("Continue", action: advance)
            } else {
                primary("Allow") {
                    Task {
                        await model.requestHealthAccess()
                        healthAsked = true
                        if let year = model.fillBirthYearFromHealth() {
                            birthYear = String(year)
                            birthYearFromHealth = true
                        } else if let known = model.settings.birthYear {
                            birthYear = String(known)
                        }
                        advance()
                    }
                }
                skip(action: advance)
            }
        }
    }

    private var birth: some View {
        question(OnboardingStrings.current.birthTitle) {
            HeartZonesPicture()
            birthYearRow
            Text("Heart rate zones start from an estimate for your age and move up by themselves when a session measures a higher maximum. Position and stronger foot are optional, in Settings.")
                .font(.footnote)
                .foregroundStyle(Theme.secondary)
        } buttons: {
            primary("Continue") {
                saveBirthYear()
                advance()
            }
            skip(action: advance)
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
                if healthAsked && !birthYearFromHealth && model.settings.birthYear == nil {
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

    private var club: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Where do you play?").font(.largeTitle.bold()).accessibilityAddTraits(.isHeader)
            List {
                clubIntro
                    .listRowBackground(Color.clear)
                    .listRowInsets(EdgeInsets())
                ClubForm()
                OnboardingScheduleRow()
            }
            .scrollContentBackground(.hidden)
            .listStyle(.insetGrouped)
            .padding(.horizontal, -20)
            primary("Continue") {
                advance()
                Task { await model.refreshFixtures(force: true) }
            }
            skip(action: advance)
        }
    }

    private var clubIntro: some View {
        VStack(alignment: .leading, spacing: 10) {
            TrailingRow {
                Text(verbatim: OnboardingStrings.current.clubLine).foregroundStyle(Theme.secondary)
            } trailing: {
                InfoTextButton(title: String(localized: "Where do you play?"), lines: [
                    String(localized: "Your club's matches plan the week: recovery after a match, the hardest session a few days before the next one."),
                ])
            }
            if !typeSize.isAccessibilitySize {
                MatchWeekPicture()
            }
        }
    }

    /// S1: answered before anything goes to Apple Weather, OpenStreetMap or Apple's geocoder.
    private var lookups: some View {
        LookupConsentContent { allow in
            model.answerLookups(allow: allow)
            advance()
        }
    }

    private var watch: some View {
        let status = model.watchStatus
        return VStack(alignment: .leading, spacing: 16) {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    TrailingRow {
                        Text("Your watch").font(.largeTitle.bold()).accessibilityAddTraits(.isHeader)
                    } trailing: {
                        InfoTextButton(title: String(localized: "Your watch"), lines: [
                            String(localized: "Leave your iPhone in the locker room. The watch records on its own and sends the session when the phone is near again."),
                            "\(GPSQualityStrings.current.whyTitle) \(GPSQualityStrings.current.wearWhy)",
                        ])
                    }
                    PlayedPitchPicture()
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
                    Label {
                        Text("GPS on the watch for distance, speed, sprints and the heatmap. The watch asks when you start a session.")
                    } icon: {
                        Image(systemName: "location.fill").foregroundStyle(Theme.accent).accessibilityHidden(true)
                    }
                    .font(.subheadline)
                    Label {
                        Text(verbatim: GPSQualityStrings.current.wearAdvice)
                    } icon: {
                        Image(systemName: "applewatch").accessibilityHidden(true)
                    }
                    .font(.subheadline)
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

private struct WelcomePoint: View {
    let symbol: String
    let title: LocalizedStringKey

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: symbol).font(.title3).foregroundStyle(Theme.accent).frame(width: 28)
                .accessibilityHidden(true)
            Text(title).font(.headline)
            .fixedSize(horizontal: false, vertical: true)
        }
        .accessibilityElement(children: .combine)
    }
}
