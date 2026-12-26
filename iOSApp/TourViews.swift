import AppCore
import SwiftUI

/// The tabs as the mini tab bar draws them: the names and symbols of `RootView`'s tab bar.
private enum TourTab: CaseIterable {
    case today, sessions, training, form, me

    var title: LocalizedStringKey {
        switch self {
        case .today: "Today"
        case .sessions: "Sessions"
        case .training: "Training"
        case .form: "Form"
        case .me: "Me"
        }
    }

    var name: String {
        switch self {
        case .today: String(localized: "Today")
        case .sessions: String(localized: "Sessions")
        case .training: String(localized: "Training")
        case .form: String(localized: "Form")
        case .me: String(localized: "Me")
        }
    }

    var symbol: String {
        switch self {
        case .today: "sun.max"
        case .sessions: "list.bullet.rectangle"
        case .training: "figure.run"
        case .form: "chart.line.uptrend.xyaxis"
        case .me: "person.crop.circle"
        }
    }
}

private extension TourPageID {
    var tab: TourTab? {
        switch self {
        case .today: .today
        case .sessions: .sessions
        case .training: .training
        case .form: .form
        case .me: .me
        case .watch, .numbers, .start: nil
        }
    }
}

/// The walk through the app: once after the onboarding, and from Settings at any time.
struct TourView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var page = TourPageID.today
    @State private var now = Date()

    private var strings: TourStrings { TourStrings.current }
    private var pages: [TourPageID] { TourPageID.allCases }
    private var index: Int { pages.firstIndex(of: page) ?? 0 }

    var body: some View {
        // The pictures hold the app's own links, which are greyed out outside a navigation stack.
        NavigationStack {
            VStack(spacing: 0) {
                HStack {
                    Spacer()
                    Button(strings.skip) { dismiss() }
                        .font(.body.weight(.semibold))
                        .frame(minWidth: 44, minHeight: 44)
                }
                .padding(.horizontal, 20)
                TabView(selection: $page) {
                    ForEach(pages, id: \.self) { id in
                        ScrollView {
                            content(id)
                                .padding(.horizontal, 24)
                                .padding(.bottom, 16)
                                .readableWidth(560)
                        }
                        .tag(id)
                    }
                }
                .tabViewStyle(.page(indexDisplayMode: .never))
                footer
            }
            .background(Theme.background)
            .toolbar(.hidden, for: .navigationBar)
        }
        .onAppear {
            if model.demoScreen == "tournumbers" { page = .numbers }
            if model.demoScreen == "tourstart" { page = .start }
            if !model.settings.tourSeen {
                model.updateWithoutReindex { $0.tourSeen = true }
            }
        }
    }

    private var footer: some View {
        VStack(spacing: 12) {
            if let tab = page.tab {
                MiniTabBar(selected: tab, label: strings.inTab(tab.name))
            }
            HStack(spacing: 6) {
                ForEach(pages, id: \.self) { id in
                    Capsule()
                        .fill(id == page ? Theme.accent : Theme.divider)
                        .frame(width: id == page ? 18 : 7, height: 7)
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(verbatim: strings.pageOf(index + 1, pages.count)))
            HStack(spacing: 12) {
                if index > 0 {
                    Button { show(index - 1) } label: {
                        Text(verbatim: strings.back)
                            .font(.headline)
                            .padding(.horizontal, 20)
                            .frame(minHeight: 52)
                            .background(Theme.surface, in: RoundedRectangle(cornerRadius: Corner.row))
                    }
                    .buttonStyle(.press)
                }
                Button {
                    if index == pages.count - 1 { dismiss() } else { show(index + 1) }
                } label: {
                    Text(verbatim: index == pages.count - 1 ? strings.finish : strings.next)
                        .font(.headline)
                        .frame(maxWidth: .infinity, minHeight: 52)
                        .background(Theme.accentFill, in: RoundedRectangle(cornerRadius: Corner.row))
                        .foregroundStyle(Theme.onAccent)
                }
                .buttonStyle(.press)
            }
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 12)
        .readableWidth(560)
    }

    private func show(_ target: Int) {
        withAnimation(reduceMotion ? nil : .default) { page = pages[target] }
    }

    private func content(_ id: TourPageID) -> some View {
        let text = strings.page(id)
        return VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 4) {
                if let tab = id.tab {
                    Label(tab.title, systemImage: tab.symbol)
                        .font(.headline)
                        .foregroundStyle(Theme.accent)
                }
                Text(verbatim: text.title).font(.title.bold())
            }
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isHeader)
            if id.tab != nil {
                example(id)
            }
            switch id {
            case .watch:
                Image(systemName: "applewatch")
                    .font(.system(size: 72))
                    .foregroundStyle(Theme.accent)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .accessibilityHidden(true)
                points(text.points)
            case .numbers:
                ForEach(strings.terms, id: \.name) { term in
                    VStack(alignment: .leading, spacing: 2) {
                        Text(verbatim: term.name).font(.headline)
                        Text(verbatim: term.meaning).font(.subheadline).foregroundStyle(Theme.secondary)
                    }
                    .accessibilityElement(children: .combine)
                }
                Text(verbatim: strings.numbersNote).font(.footnote).foregroundStyle(Theme.secondary)
            default:
                points(text.points, numbered: id == .start)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func points(_ points: [String], numbered: Bool = false) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            ForEach(points.indices, id: \.self) { index in
                HStack(alignment: .firstTextBaseline, spacing: 10) {
                    Image(systemName: numbered ? "\(index + 1).circle.fill" : "circle.fill")
                        .font(numbered ? .title3 : .system(size: 7))
                        .foregroundStyle(Theme.accent)
                        .accessibilityHidden(true)
                    Text(verbatim: points[index])
                }
                .accessibilityElement(children: .combine)
            }
        }
    }

    /// A still picture made of the app's own views with sample values.
    private func example(_ id: TourPageID) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(verbatim: strings.example.uppercased())
                .font(.caption2.weight(.bold))
                .kerning(0.8)
                .foregroundStyle(Theme.secondary)
            picture(id)
                .allowsHitTesting(false)
        }
        .padding(10)
        .overlay(RoundedRectangle(cornerRadius: Corner.card, style: .continuous).stroke(Theme.divider, lineWidth: 1))
        // Swipes that start on the picture still turn and scroll the page.
        .contentShape(Rectangle())
        .dynamicTypeSize(...DynamicTypeSize.large)
        .accessibilityHidden(true)
    }

    @ViewBuilder
    private func picture(_ id: TourPageID) -> some View {
        let calendar = Calendar.current
        switch id {
        case .today:
            let recovery = TourSample.recovery(now: now, calendar: calendar)
            Card {
                HStack(spacing: 16) {
                    ScoreRing(score: TourSample.score())
                    BandGauge(series: recovery.restingHeartRate)
                }
                BandGauge(series: recovery.sleep)
            }
        case .sessions:
            VStack(spacing: 8) {
                sessionRow(daysAgo: 1, kind: .match, score: "3 : 1", meters: 8400, sprints: 18)
                sessionRow(daysAgo: 3, kind: .training, score: nil, meters: 5200, sprints: 9)
            }
        case .training:
            Card { WeekDaysRow(days: TourSample.week(now: now, calendar: calendar).map(WeekDayMark.planned), today: now) }
            LinkRowLabel(symbol: "stopwatch", title: "Fitness test", subtitle: nil)
        case .form:
            Card { EightWeekLoad(weeks: TourSample.weeks(now: now, calendar: Trends.weekCalendar()), usual: TourSample.usualWeek) }
            RecordsTilesLink(records: TourSample.records(now: now))
        case .me:
            VStack(spacing: 8) {
                ForEach([SettingsGroup.profile, .data, .about]) { group in
                    LinkRowLabel(symbol: group.symbol, title: LocalizedStringKey(group.title), subtitle: nil)
                }
            }
        case .watch, .numbers, .start:
            EmptyView()
        }
    }

    private func sessionRow(daysAgo: Int, kind: SessionKind, score: String?, meters: Double, sprints: Int) -> some View {
        let date = Calendar.current.date(byAdding: .day, value: -daysAgo, to: now) ?? now
        let line = [String(localized: "\(Fmt.km(meters)) km"), String(localized: "\(sprints) sprints")].joined(separator: " · ")
        return SessionRowCard(date: date, name: kind == .match ? "FK Dubina" : kind.title, isMatch: kind == .match, score: score,
                              line: line, spokenLine: line,
                              edge: kind == .match ? Theme.seriesB : Theme.seriesA)
    }
}

/// The app's tab bar in small, with the tab the page is about lit up.
private struct MiniTabBar: View {
    let selected: TourTab
    let label: String

    var body: some View {
        HStack(spacing: 0) {
            ForEach(TourTab.allCases, id: \.self) { tab in
                VStack(spacing: 3) {
                    Image(systemName: tab.symbol).font(.body)
                    Text(tab.title).font(.caption2).lineLimit(1).minimumScaleFactor(0.6)
                }
                .foregroundStyle(tab == selected ? Theme.accent : Theme.secondary)
                .frame(maxWidth: .infinity, minHeight: 44)
                .background(tab == selected ? Theme.accent.opacity(0.16) : Color.clear,
                            in: RoundedRectangle(cornerRadius: Corner.button))
            }
        }
        .padding(4)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: Corner.row))
        // Like the system's tab bar, it does not grow with the text size.
        .dynamicTypeSize(...DynamicTypeSize.xLarge)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: label))
    }
}
