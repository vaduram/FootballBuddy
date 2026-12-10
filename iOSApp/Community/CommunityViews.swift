import AppCore
import SwiftUI

/// The Community tab: the player's own card, comparison with their competition and friends.
struct CommunityTabView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        @Bindable var model = model
        let community = model.community
        NavigationStack(path: $model.communityPath) {
            CommunityHubView()
                .navigationDestination(for: Route.self) { RouteView(route: $0) }
        }
        // One alert for every screen of the tab, so a failed delete on the hub shows as a failed request does.
        .alert("Community", isPresented: Binding(get: { community.message != nil }, set: { if !$0 { community.message = nil } })) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(community.message ?? "")
        }
    }
}

/// The tab's root: the player's card, what they share, their handle and ID, and the way to stop.
struct CommunityHubView: View {
    @Environment(AppModel.self) private var model
    @State private var showConsent = false
    @State private var confirmDelete = false

    private var community: CommunityModel { model.community }

    var body: some View {
        List {
            Section {
                Button {
                    model.showCardEditor = true
                } label: {
                    PlayerCard(data: model.currentPlayerCard)
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.plain)
                .accessibilityHint(Text("Edit card"))
                .listRowBackground(Color.clear)
                NavigationLink(value: Route.levels) {
                    Label(LevelStrings.current.openLevels, systemImage: "chart.bar.xaxis")
                }
            } header: {
                Text("Your card")
            } footer: {
                Text("Tap the card to add your photo and name. The card stays on this iPhone; others see only what you share below.")
            }
            if let profile = community.profile, community.isSharing {
                Section {
                    LabeledContent("Handle", value: profile.handle)
                    LabeledContent("ID", value: profile.shortID)
                        .textSelection(.enabled)
                    if let competition = profile.competition {
                        LabeledContent("Competition", value: competition)
                    }
                    Button("Change what you share") { showConsent = true }
                } header: {
                    Text("Your profile")
                } footer: {
                    Text("Friends find you by your handle or ID. Others see your handle, country, club, competition, position and weekly totals (running, number of sessions and matches, match totals), never your heart rate, sleep, check-ins, location or notes.")
                }
                Section {
                    if profile.sharing.appearInCompetition {
                        NavigationLink(value: Route.league) {
                            Label("Compare in your competition", systemImage: "list.number")
                        }
                    }
                    NavigationLink(value: Route.friends) {
                        Label("Friends", systemImage: "person.2")
                    }
                }
                Section {
                    Button("Stop sharing and delete my shared data", role: .destructive) { confirmDelete = true }
                }
            } else {
                Section {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Compare yourself with players from your competition and follow friends.")
                            .font(.headline)
                        Text("Only if you want: nothing is shared until you agree, and you can delete it any time.")
                            .font(.subheadline)
                            .foregroundStyle(Theme.secondary)
                        Button {
                            showConsent = true
                        } label: {
                            Text("Set up sharing")
                                .font(.headline)
                                .frame(maxWidth: .infinity, minHeight: 48)
                                .background(Theme.accentFill, in: RoundedRectangle(cornerRadius: 14))
                                .foregroundStyle(Theme.onAccent)
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(.vertical, 6)
                }
                if community.hasEarlierSharing {
                    Section {
                        Button("Stop sharing and delete my shared data", role: .destructive) { confirmDelete = true }
                    }
                }
            }
            switch community.availability {
            case .notConfigured:
                Section {
                    Text("Sharing with other players starts once the app has iCloud, which needs the paid Apple developer account. Until then your choices stay on this iPhone.")
                        .font(.footnote)
                        .foregroundStyle(Theme.secondary)
                }
            case .notSignedIn:
                Section {
                    Text(verbatim: L10n.community.signInToICloud)
                        .font(.footnote)
                        .foregroundStyle(Theme.secondary)
                }
            case .ready:
                EmptyView()
            }
        }
        .scrollContentBackground(.hidden)
        .background(Theme.background)
        .navigationTitle("Community")
        .sheet(isPresented: $showConsent) {
            CommunityConsentView()
        }
        .confirmationDialog("Delete your shared data?", isPresented: $confirmDelete, titleVisibility: .visible) {
            Button("Delete", role: .destructive) { Task { await community.deleteMyData() } }
        } message: {
            Text("Your profile, weekly totals, follows and requests are removed for everyone. Your own sessions stay on this iPhone.")
        }
        .task { await community.refresh() }
    }
}

/// The explicit opt-in: exactly what is shared and what is not.
struct CommunityConsentView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @State private var handle = ""
    @State private var inCompetition = true
    @State private var followers = true

    private var normalized: String? { CommunityHandle.normalize(handle) }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    TextField("Handle, e.g. MartinV", text: $handle)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    if let normalized {
                        Text("Others see you as \(normalized)")
                            .font(.footnote)
                            .foregroundStyle(Theme.secondary)
                    }
                } header: {
                    Text("Your handle")
                } footer: {
                    Text("3 to 20 letters or digits. Use a nickname if you prefer.")
                }
                Section {
                    Toggle("Appear in my competition's comparison", isOn: $inCompetition)
                    Toggle("Let friends ask to follow me", isOn: $followers)
                }
                Section("Shared") {
                    Label("Handle, country, club, competition and position", systemImage: "checkmark.circle")
                    Label("Per week: minutes, distance, high-speed running, sprints, top speed, accelerations, and how many sessions and matches you played", systemImage: "checkmark.circle")
                    Label("Per week, from your matches alone: minutes, distance, high-speed running, sprints, accelerations and top speed", systemImage: "checkmark.circle")
                    Label(LevelStrings.current.consentMedians(LeagueLevels.minimumPlayers), systemImage: "checkmark.circle")
                }
                Section("Never shared") {
                    Label("Heart rate, HRV, sleep and check-ins", systemImage: "xmark.circle")
                    Label("Your location, tracks and pitches", systemImage: "xmark.circle")
                    Label("Session names, opponents and notes", systemImage: "xmark.circle")
                }
                Section {
                    Button {
                        Task {
                            await model.community.enable(handle: handle,
                                                         sharing: SharingOptions(appearInCompetition: inCompetition,
                                                                                 acceptFollowRequests: followers),
                                                         settings: model.settings, consented: Date())
                            await model.community.publishWeeks(from: model.summaries)
                            await model.community.refresh()
                            dismiss()
                        }
                    } label: {
                        Text("I agree, share it")
                            .font(.headline)
                            .frame(maxWidth: .infinity, minHeight: 48)
                    }
                    .disabled(normalized == nil || !(inCompetition || followers))
                } footer: {
                    Text("You can change this or delete everything you shared at any time in the Community tab.")
                }
            }
            .scrollContentBackground(.hidden)
            .background(Theme.background)
            .navigationTitle("Share with others")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Not now") { dismiss() }
                }
            }
            .onAppear {
                if let profile = model.community.profile {
                    handle = String(profile.handle.dropFirst())
                    inCompetition = profile.sharing.appearInCompetition || profile.consentedAt == nil
                    followers = profile.sharing.acceptFollowRequests || profile.consentedAt == nil
                }
            }
        }
    }
}

/// The competition table: one score per player, tap for the breakdown.
struct LeagueView: View {
    @Environment(AppModel.self) private var model

    private var community: CommunityModel { model.community }

    var body: some View {
        List {
            if let table = community.table {
                if table.tooFewRanked {
                    Section {
                        Text(L10n.community.tooFewRanked).foregroundStyle(Theme.secondary)
                    }
                }
                if let me = community.myStanding, me.score != nil {
                    Section {
                        MyScoreCard(standing: me, total: table.standings.filter { $0.rank != nil }.count,
                                    hint: community.improvement)
                    }
                }
                Section {
                    ForEach(table.standings.filter { $0.rank != nil }) { standing in
                        NavigationLink {
                            PlayerBreakdownView(standing: standing, isMe: standing.id == community.profile?.id,
                                                hint: standing.id == community.profile?.id ? community.improvement : nil)
                        } label: {
                            StandingRow(standing: standing, isMe: standing.id == community.profile?.id)
                        }
                    }
                } header: {
                    Text("Last \(table.periodWeeks) weeks")
                } footer: {
                    Text(L10n.community.scoreNote(table.periodWeeks))
                }
                let unranked = table.standings.filter { $0.rank == nil }
                if !unranked.isEmpty {
                    Section("Not ranked") {
                        ForEach(unranked) { standing in
                            VStack(alignment: .leading, spacing: 2) {
                                Text(standing.profile.handle).font(.subheadline.weight(.semibold))
                                Text(standing.scopeText()).font(.footnote).foregroundStyle(Theme.secondary)
                            }
                        }
                    }
                }
            } else {
                Text("Nobody from your competition shares yet. Set your competition in Club & fixtures and invite your teammates.")
                    .foregroundStyle(Theme.secondary)
            }
        }
        .scrollContentBackground(.hidden)
        .background(Theme.background)
        .navigationTitle(community.profile?.competition ?? String(localized: "Compare"))
        .navigationBarTitleDisplayMode(.inline)
        .refreshable { await community.refresh() }
        .task { await community.refresh() }
    }
}

private struct MyScoreCard: View {
    let standing: PlayerStanding
    let total: Int
    let hint: ImprovementHint?

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline) {
                Text("Your score").font(.headline)
                Spacer()
                Text("\(standing.score ?? 0)")
                    .scaledFont(size: 40, weight: .bold)
                    .monospacedDigit()
            }
            if let rank = standing.rank {
                (Text("Place \(rank) of \(total)") + Text(verbatim: standing.isLevel ? " · \(L10n.community.level)" : ""))
                    .font(.subheadline.weight(.semibold))
            }
            Text(standing.scopeText()).font(.footnote).foregroundStyle(Theme.secondary)
            if let hint {
                Text(hint.text()).font(.subheadline)
            } else if standing.rank == 1 {
                Text(L10n.community.youLead).font(.subheadline)
            }
        }
        .padding(.vertical, 6)
    }
}

private struct StandingRow: View {
    let standing: PlayerStanding
    let isMe: Bool

    var body: some View {
        HStack(spacing: 12) {
            Text(verbatim: standing.isLevel ? "\(standing.rank ?? 0)=" : "\(standing.rank ?? 0)")
                .font(.headline)
                .monospacedDigit()
                .frame(width: 30)
                .foregroundStyle(Theme.secondary)
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text(standing.profile.handle).font(.headline)
                    if isMe {
                        Text("You")
                            .font(.caption2.weight(.bold))
                            .padding(.horizontal, 6).padding(.vertical, 2)
                            .background(Theme.accentFill, in: Capsule())
                            .foregroundStyle(Theme.onAccent)
                    }
                }
                Text([standing.profile.club, standing.profile.position?.title].compactMap { $0 }.joined(separator: " · "))
                    .font(.footnote)
                    .foregroundStyle(Theme.secondary)
            }
            Spacer()
            Text("\(standing.score ?? 0)")
                .font(.title2.weight(.bold))
                .monospacedDigit()
        }
        .accessibilityElement(children: .combine)
    }
}

/// The metrics behind one score; for the player themselves also where they lose points.
struct PlayerBreakdownView: View {
    let standing: PlayerStanding
    let isMe: Bool
    let hint: ImprovementHint?

    var body: some View {
        List {
            Section {
                HStack(alignment: .firstTextBaseline) {
                    Text(standing.profile.handle).font(.title2.bold())
                    Spacer()
                    Text("\(standing.score ?? 0)").scaledFont(size: 40, weight: .bold).monospacedDigit()
                }
                Text(standing.scopeText()).font(.footnote).foregroundStyle(Theme.secondary)
            }
            Section("Metrics") {
                ForEach(standing.metrics, id: \.metric) { metric in
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text(metric.metric.title).font(.subheadline.weight(.semibold))
                            Spacer()
                            Text(metric.metric.formatted(metric.value)).font(.subheadline).monospacedDigit()
                        }
                        if let z = metric.z, let verdict = metric.verdict() {
                            ProgressView(value: min(100, max(0, 50 + 10 * z)), total: 100).tint(Theme.accent)
                            Text(verdict)
                                .font(.caption)
                                .foregroundStyle(Theme.secondary)
                        }
                    }
                    .padding(.vertical, 4)
                }
            }
            if isMe {
                Section("Where you lose points") {
                    ForEach(standing.weakest.prefix(2), id: \.metric) { metric in
                        LabeledContent(metric.metric.title, value: metric.verdict() ?? "")
                    }
                    if let hint {
                        Text(hint.text()).font(.subheadline)
                    }
                }
            }
        }
        .scrollContentBackground(.hidden)
        .background(Theme.background)
        .navigationTitle(standing.profile.handle)
        .navigationBarTitleDisplayMode(.inline)
    }
}

/// Search by #handle or ID, answer requests, see who you follow and who follows you.
struct FriendsView: View {
    @Environment(AppModel.self) private var model
    @State private var query = ""
    @State private var results: [PlayerShareProfile] = []

    private var community: CommunityModel { model.community }

    var body: some View {
        let me = community.profile?.id ?? UUID()
        let graph = community.graph
        List {
            if !results.isEmpty {
                Section("Search results") {
                    ForEach(results) { player in
                        TrailingRow {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(player.handle).font(.headline)
                                Text(player.club ?? player.shortID).font(.footnote).foregroundStyle(Theme.secondary)
                            }
                        } trailing: {
                            if graph.following(me).contains(player.id) {
                                Text("Following").font(.footnote).foregroundStyle(Theme.secondary)
                            } else if graph.outgoing(me).contains(where: { $0.to == player.id }) {
                                Text("Requested").font(.footnote).foregroundStyle(Theme.secondary)
                            } else {
                                Button("Ask to follow") { Task { await community.requestFollow(player) } }
                                    .buttonStyle(.borderless)
                            }
                        }
                    }
                }
            }
            let incoming = graph.incoming(me)
            if !incoming.isEmpty {
                Section("Requests") {
                    ForEach(incoming) { request in
                        AdaptiveStack {
                            Text(community.handle(request.from)).font(.headline)
                                .frame(maxWidth: .infinity, alignment: .leading)
                            FittingStack(spacing: 16, stackedSpacing: 10) {
                                Button("Decline") { Task { await community.respond(request, accept: false) } }
                                    .buttonStyle(.borderless)
                                    .foregroundStyle(Theme.secondary)
                                Button("Approve") { Task { await community.respond(request, accept: true) } }
                                    .buttonStyle(.borderless)
                            }
                        }
                    }
                }
            }
            let outgoing = graph.outgoing(me)
            if !outgoing.isEmpty {
                Section("Waiting for an answer") {
                    ForEach(outgoing) { request in
                        TrailingRow {
                            Text(community.handle(request.to))
                        } trailing: {
                            Button("Withdraw") { Task { await community.unfollow(request.to) } }
                                .buttonStyle(.borderless)
                                .foregroundStyle(Theme.secondary)
                        }
                    }
                }
            }
            Section {
                let following = graph.following(me)
                if following.isEmpty {
                    Text("Search for a friend's #handle or ID above.").foregroundStyle(Theme.secondary)
                }
                ForEach(following, id: \.self) { friend in
                    NavigationLink {
                        FriendDetailView(friend: friend)
                    } label: {
                        HStack {
                            Text(community.handle(friend)).font(.headline)
                            if graph.isMutual(me, friend) {
                                Text("Mutual").font(.caption).foregroundStyle(Theme.secondary)
                            }
                        }
                    }
                    .swipeActions {
                        Button("Unfollow", role: .destructive) { Task { await community.unfollow(friend) } }
                    }
                }
            } header: {
                Text("Following")
            } footer: {
                Text("You see a friend's weeks once they approve your request. They see yours only if they ask you too.")
            }
            Section("Followers") {
                ForEach(graph.followers(me), id: \.self) { follower in
                    TrailingRow {
                        Text(community.handle(follower))
                    } trailing: {
                        if graph.isMutual(me, follower) {
                            Text("Mutual").font(.caption).foregroundStyle(Theme.secondary)
                        }
                    }
                    .swipeActions {
                        Button("Block", role: .destructive) { Task { await community.block(follower) } }
                        Button("Remove") { Task { await community.removeFollower(follower) } }
                    }
                }
            }
        }
        .scrollContentBackground(.hidden)
        .background(Theme.background)
        .navigationTitle("Friends")
        .searchable(text: $query, prompt: Text("#handle or ID"))
        .onSubmit(of: .search) { Task { results = await community.search(query) } }
        .onChange(of: query) { _, newValue in
            if newValue.isEmpty { results = [] }
        }
        .task { await community.refresh() }
    }
}

/// A friend's last weeks, visible once they approved the request.
struct FriendDetailView: View {
    @Environment(AppModel.self) private var model
    let friend: UUID

    var body: some View {
        let community = model.community
        let weeks = community.weeks(of: friend).sorted { $0.weekStart > $1.weekStart }
        List {
            if let player = community.player(friend) {
                Section {
                    LabeledContent("Club", value: player.club ?? "–")
                    LabeledContent("Position", value: player.position?.title ?? "–")
                }
            }
            Section("Last weeks") {
                if weeks.isEmpty {
                    Text("Nothing to show yet.").foregroundStyle(Theme.secondary)
                }
                ForEach(weeks, id: \.weekStart) { week in
                    VStack(alignment: .leading, spacing: 4) {
                        Text(CommunityRecords.canonicalWeekStart(week.weekStart).formatted(Date.FormatStyle(timeZone: TimeZone(identifier: "UTC") ?? .gmt).day().month(.abbreviated)))
                            .font(.subheadline.weight(.semibold))
                        Text("\(Format.kilometers(week.distanceMeters)) · \(week.sprints) sprints · \(Format.speedKmh(week.topSpeed)) · \(Int(week.minutes.rounded())) min")
                            .font(.footnote)
                            .foregroundStyle(Theme.secondary)
                    }
                }
            }
        }
        .scrollContentBackground(.hidden)
        .background(Theme.background)
        .navigationTitle(community.handle(friend))
        .navigationBarTitleDisplayMode(.inline)
    }
}
