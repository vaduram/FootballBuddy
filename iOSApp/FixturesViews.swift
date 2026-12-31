import AppCore
import SwiftUI

enum Countries {
    static let all: [(code: String, name: String)] = Locale.Region.isoRegions
        .map(\.identifier)
        .filter { $0.count == 2 && $0.allSatisfy(\.isLetter) }
        .compactMap { code in Locale.current.localizedString(forRegionCode: code).map { (code, $0) } }
        .sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }

    static func name(_ code: String?) -> String? {
        code.flatMap { Locale.current.localizedString(forRegionCode: $0) }
    }
}

/// Country, competition, club and where the fixtures come from; used in onboarding and Settings.
struct ClubForm: View {
    @Environment(AppModel.self) private var model
    @State private var calendars = FixtureSync.calendars()
    @State private var calendarDenied = FixtureSync.isCalendarDenied
    @Environment(\.openURL) private var openURL
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        CalendarSuggestionSection()
        Section {
            Picker("Country", selection: Binding(
                get: { model.settings.country },
                set: { value in model.updateClub { $0.country = value } }
            )) {
                Text("Not set").tag(String?.none)
                ForEach(Countries.all, id: \.code) { Text($0.name).tag(String?.some($0.code)) }
            }
            .pickerStyle(.navigationLink)
            TextField("Competition, e.g. I. A třída", text: text(\.competition))
            TextField("Your club, as the fixtures write it", text: text(\.club))
                .textInputAutocapitalization(.words)
        } header: {
            Text("Where you play")
        } footer: {
            Text("The club name tells which side is yours in titles like \"Home - Away\".")
        }

        CompetitionLevelSection()

        Section {
            Picker("Fixtures from", selection: Binding(
                get: { model.settings.fixtureSource },
                set: { value in model.updateClub { $0.fixtureSource = value } }
            )) {
                Text("Not now").tag(FixtureSource?.none)
                ForEach(FixtureSource.allCases, id: \.self) { Text($0.title).tag(FixtureSource?.some($0)) }
            }
            switch model.settings.fixtureSource {
            case .calendarLink?:
                TextField("https:// or webcal:// link", text: text(\.fixtureCalendarURL))
                    .keyboardType(.URL)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
            case .deviceCalendar?:
                if calendars.isEmpty {
                    let allow: LocalizedStringKey = calendarDenied ? "Allow calendar access in the Settings app" : "Allow calendar access"
                    Button(allow) {
                        if calendarDenied {
                            if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
                        } else {
                            Task {
                                _ = await FixtureSync.requestCalendarAccess()
                                calendarDenied = FixtureSync.isCalendarDenied
                                calendars = FixtureSync.calendars()
                                await model.findFixtureCalendar(force: true)
                            }
                        }
                    }
                    .onChange(of: scenePhase) {
                        calendarDenied = FixtureSync.isCalendarDenied
                        calendars = FixtureSync.calendars()
                    }
                } else {
                    Picker("Calendar", selection: Binding(
                        get: { model.settings.fixtureCalendarID },
                        set: { value in model.updateClub { $0.fixtureCalendarID = value } }
                    )) {
                        Text("Choose").tag(String?.none)
                        ForEach(calendars) { Text($0.title).tag(String?.some($0.id)) }
                    }
                }
            case .manual?:
                Text("Add matches on the Fixtures screen. A match can repeat every week.")
                    .font(.footnote)
                    .foregroundStyle(Theme.secondary)
            case nil:
                EmptyView()
            }
        } header: {
            Text("Fixtures")
        } footer: {
            if model.settings.fixtureSource != .manual {
                Text(FixtureSourceHint.hint(country: model.settings.country))
            }
        }
    }

    private func text(_ key: WritableKeyPath<AppSettings, String?>) -> Binding<String> {
        Binding(
            get: { model.settings[keyPath: key] ?? "" },
            set: { value in model.updateClub { $0[keyPath: key] = value.isEmpty ? nil : value } }
        )
    }
}

struct ClubSettingsView: View {
    @Environment(AppModel.self) private var model
    @State private var refreshing = false

    var body: some View {
        List {
            ClubForm()
            Section {
                Button {
                    Task {
                        refreshing = true
                        await model.refreshFixtures(force: true)
                        refreshing = false
                    }
                } label: {
                    HStack {
                        Text("Load fixtures now")
                        Spacer()
                        if refreshing { ProgressView() }
                    }
                }
                .disabled(model.settings.fixtureSource == nil || model.settings.fixtureSource == .manual)
                NavigationLink(value: Route.fixtures) {
                    LabeledContent("Fixtures", value: String(localized: "\(MatchSchedule.upcoming(model.fixtures, now: Date()).count) upcoming"))
                }
            } header: {
                SettingsHeader(String(localized: "Fixtures"), [
                    String(localized: "Matches plan your week: recovery after a match, the hardest session three to four days before the next one, a short activation the day before."),
                ])
            } footer: {
                if let message = model.fixtureMessage {
                    Text(message).foregroundStyle(Theme.heart)
                }
            }
            FixtureTeamSection()
        }
        .scrollContentBackground(.hidden)
        .readableWidth()
        .background(Theme.background)
        .navigationTitle("Club & fixtures")
    }
}

/// L22: the club's teams found in the calendar loaded last; the player picks theirs ("All teams" = no choice). In Club &
/// fixtures while there is a choice or a chosen team; on the Fixtures screen only until a team is chosen.
struct FixtureTeamSection: View {
    @Environment(AppModel.self) private var model
    var onlyUntilChosen = false

    var body: some View {
        if shown {
            Section {
                Picker("Your team", selection: Binding(
                    get: { model.settings.fixtureTeam },
                    set: { model.chooseFixtureTeam($0) }
                )) {
                    Text("All teams").tag(String?.none)
                    ForEach(options, id: \.self) { Text(verbatim: $0).tag(String?.some($0)) }
                }
                .pickerStyle(.inline)
                .labelsHidden()
            } header: {
                Text("Your team")
            } footer: {
                Text("The calendar has matches of several teams of your club. Choose yours, and only its matches plan your week.")
            }
        }
    }

    private var shown: Bool {
        let offers = ClubTeams.offersChoice(model.fixtureTeams)
        let chosen = model.settings.fixtureTeam != nil
        return onlyUntilChosen ? offers && !chosen : offers || chosen
    }

    /// The teams of the calendar loaded last, plus the chosen one while this launch has not loaded the calendar yet.
    private var options: [String] {
        let names = model.fixtureTeams.map(\.name)
        guard let chosen = model.settings.fixtureTeam, !names.contains(chosen) else { return names }
        return names + [chosen]
    }
}

struct FixturesView: View {
    @Environment(AppModel.self) private var model
    @State private var editing: Fixture?
    @State private var departureFor: Fixture?
    @State private var adding = false

    var body: some View {
        let now = Date()
        let fixtures = model.fixtures.filter { !model.isDeleting("fixture", $0.id) }
        let upcoming = MatchSchedule.upcoming(fixtures, now: now)
        let played = Array(MatchSchedule.past(fixtures, now: now).prefix(20))
        List {
            if let message = model.fixtureMessage {
                Section {
                    Label(message, systemImage: "exclamationmark.triangle").foregroundStyle(Theme.heart)
                }
            }
            FixtureTeamSection(onlyUntilChosen: true)
            if fixtures.isEmpty {
                Section {
                    Text("No fixtures yet. Load your club's calendar in Club & fixtures, or add a match with +.")
                        .foregroundStyle(Theme.secondary)
                }
            }
            if !upcoming.isEmpty {
                Section("Upcoming") {
                    ForEach(upcoming) { row($0) }
                }
            }
            if !played.isEmpty {
                Section("Played") {
                    ForEach(played) { row($0) }
                }
            }
        }
        .scrollContentBackground(.hidden)
        .readableWidth()
        .background(Theme.background)
        .navigationTitle("Fixtures")
        .undoBar()
        .refreshable { await model.refreshFixtures(force: true) }
        .toolbar {
            Button {
                adding = true
            } label: {
                Label("Add match", systemImage: "plus")
            }
        }
        .sheet(isPresented: $adding) { FixtureEditor(fixture: nil) }
        .sheet(item: $editing) { FixtureEditor(fixture: $0) }
        .sheet(item: $departureFor) { DepartureSheet(fixture: $0) }
    }

    @ViewBuilder
    private func row(_ fixture: Fixture) -> some View {
        if fixture.source == .manual {
            Button {
                editing = fixture
            } label: {
                FixtureRow(fixture: fixture)
            }
            .buttonStyle(.press)
            .swipeActions {
                Button(role: .destructive) {
                    model.deleteWithUndo(fixture: fixture.id)
                } label: {
                    Label("Delete", systemImage: "trash")
                }
            }
        } else if fixture.isHome != true && fixture.kickoff > Date() {
            // A calendar match is not edited here, but an away match can get a departure time for the sleep plan.
            Button {
                departureFor = fixture
            } label: {
                FixtureRow(fixture: fixture)
            }
            .buttonStyle(.press)
        } else {
            FixtureRow(fixture: fixture)
        }
    }
}

struct FixtureRow: View {
    let fixture: Fixture
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        HStack(spacing: 12) {
            if typeSize.isAccessibilitySize {
                // The date column and the badge beside the name would break words apart: stack them.
                VStack(alignment: .leading, spacing: 3) {
                    Text(Format.day(fixture.kickoff(in: .current)))
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(Theme.secondary)
                    Text(fixture.opponent).font(.headline)
                    SideBadge(isHome: fixture.isHome)
                    Text(FixtureRow.detail(fixture)).font(.footnote).foregroundStyle(Theme.secondary)
                }
            } else {
                DateTile(date: fixture.kickoff(in: .current))
                .fixedSize()
                .frame(minWidth: 40)
                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 8) {
                        Text(fixture.opponent).font(.headline).lineLimit(2)
                        SideBadge(isHome: fixture.isHome)
                    }
                    Text(FixtureRow.detail(fixture)).font(.footnote).foregroundStyle(Theme.secondary)
                }
            }
            Spacer(minLength: 0)
        }
        .padding(.vertical, 4)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }

    static func detail(_ fixture: Fixture) -> String {
        var parts = [fixture.hasKickoffTime
            ? fixture.kickoff(in: .current).formatted(.dateTime.weekday(.abbreviated).hour().minute())
            : fixture.kickoff(in: .current).formatted(.dateTime.weekday(.wide))]
        if let competition = fixture.competition { parts.append(competition) }
        if let venue = fixture.venue { parts.append(venue) }
        return parts.joined(separator: " · ")
    }
}

struct SideBadge: View {
    let isHome: Bool?

    var body: some View {
        if let isHome {
            (isHome ? Text("HOME") : Text("AWAY"))
                .font(.caption2.weight(.bold))
                .kerning(0.8)
                .padding(.horizontal, 6)
                .padding(.vertical, 2)
                .background(isHome ? Theme.accentFill : Theme.raised, in: RoundedRectangle(cornerRadius: 5))
                .foregroundStyle(isHome ? Theme.onAccent : Theme.text)
        }
    }
}

struct FixtureEditor: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    let fixture: Fixture?
    @State private var kickoff = FixtureEditor.nextSaturdayAfternoon()
    @State private var opponent = ""
    @State private var side = 0
    @State private var repeats = false
    @State private var weeks = 10
    @State private var departs = false
    @State private var departure = DepartureFields.date(minutes: nil)

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Opponent", text: $opponent)
                    Picker("Where", selection: $side) {
                        Text("Home").tag(0)
                        Text("Away").tag(1)
                        Text("Not sure").tag(2)
                    }
                    .pickerStyle(.segmented)
                    DatePicker("Kickoff", selection: $kickoff)
                }
                if side != 0 && !repeats {
                    Section {
                        DepartureFields(departs: $departs, departure: $departure)
                    } footer: {
                        Text(verbatim: L10n.sleepProfile.departureNote)
                    }
                }
                if let fixture {
                    Section {
                        Button("Delete match", role: .destructive) {
                            model.deleteWithUndo(fixture: fixture.id)
                            dismiss()
                        }
                    }
                } else {
                    Section {
                        Toggle("Repeats every week", isOn: $repeats)
                        if repeats {
                            Stepper("For \(weeks) weeks", value: $weeks, in: 2...40)
                        }
                    } footer: {
                        Text("For a fixed match day, e.g. every Saturday at 3 pm. Each week can be changed or deleted later.")
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .readableWidth()
            .background(Theme.background)
            .navigationTitle(fixture == nil ? Text("Add match") : Text("Edit match"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    ReasonButton(Text("Save").bold(), reason: opponent.trimmingCharacters(in: .whitespaces).isEmpty && !repeats
                                 ? FeedbackStrings.current.needsOpponent : nil) {
                        save()
                        model.doneNotice = DoneNotice(text: FeedbackStrings.current.saved)
                    }
                }
            }
            .onAppear {
                guard let fixture else { return }
                kickoff = fixture.kickoff
                opponent = fixture.opponent
                side = fixture.isHome.map { $0 ? 0 : 1 } ?? 2
                if let minutes = model.settings.sleepProfile.departureMinutes[fixture.id] {
                    departs = true
                    departure = DepartureFields.date(minutes: minutes)
                }
            }
        }
    }

    private func save() {
        let name = opponent.trimmingCharacters(in: .whitespaces)
        let isHome: Bool? = side == 2 ? nil : side == 0
        let departureMinutes = side != 0 && departs ? DepartureFields.minutes(departure) : nil
        if var existing = fixture {
            existing.kickoff = kickoff
            existing.hasKickoffTime = true
            existing.opponent = name
            existing.isHome = isHome
            model.saveFixture(existing)
            model.updateSleepProfile { $0.setDeparture(minutes: departureMinutes, fixture: existing.id) }
        } else if repeats {
            model.addFixtures(Fixtures.weekly(first: kickoff, weeks: weeks, opponent: name.isEmpty ? String(localized: "Match") : name,
                                              isHome: isHome, competition: model.settings.competition))
        } else {
            let added = Fixture(kickoff: kickoff, opponent: name, isHome: isHome, competition: model.settings.competition)
            model.saveFixture(added)
            if let departureMinutes { model.updateSleepProfile { $0.setDeparture(minutes: departureMinutes, fixture: added.id) } }
        }
        dismiss()
    }

    private static func nextSaturdayAfternoon() -> Date {
        let calendar = Calendar.current
        let saturday = calendar.nextDate(after: Date(), matching: DateComponents(hour: 15, minute: 0, weekday: 7),
                                         matchingPolicy: .nextTime)
        return saturday ?? Date()
    }
}
