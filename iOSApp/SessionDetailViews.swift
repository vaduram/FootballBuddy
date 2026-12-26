import AppCore
import SwiftUI

struct SprintsView: View {
    let id: UUID
    @Environment(AppModel.self) private var model
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        if let session = model.session(id) {
            let sprints = session.analysis.sprints
            let movement = session.analysis.report.movement
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    let longest = sprints.map(\.meters).max() ?? 0, total = sprints.reduce(0) { $0 + $1.meters }
                    let topUsual = usual(session.record, digits: 1) { $0.robustTopSpeed * 3.6 }
                    let longestUsual = usual(session.record, digits: 0) { $0.longestSprintMeters }
                    let totalUsual = usual(session.record, digits: 0) { $0.sprintMeters }
                    let tiles = typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(spacing: 8))
                        : AnyLayout(HStackLayout(alignment: .top, spacing: 8))
                    tiles {
                        StatTile(label: "Top speed", value: Fmt.kmh(movement.sustainedTopSpeed), unit: "km/h", compact: true,
                                 spoken: Spoken.kmh(movement.sustainedTopSpeed), usual: topUsual)
                        StatTile(label: "Longest", value: "\(Int(longest.rounded()))", unit: "m", compact: true,
                                 spoken: Spoken.meters(longest), usual: longestUsual)
                        StatTile(label: "Total", value: "\(Int(total.rounded()))", unit: "m", compact: true,
                                 spoken: Spoken.meters(total), usual: totalUsual)
                    }
                    .fixedSize(horizontal: false, vertical: true)
                    if topUsual != nil || longestUsual != nil || totalUsual != nil { UsualBandLegend() }
                    SprintAxisCard(sprints: sprints, record: session.record,
                                   rule: String(localized: "\(sprints.count) runs over \(Fmt.number(session.analysis.thresholds.sprintKmh, digits: 1)) km/h for at least \(Fmt.number(model.settings.sprintMinDuration, digits: 1)) s"))
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 24)
            }
            .background(Theme.background)
            .navigationTitle("Sprints")
            .toolbar {
                NavigationLink("On pitch", value: Route.pitch(id))
            }
        }
    }

    /// This match's value against the player's usual one, as on the summary: none for a training, with "I play for fun"
    /// and while there are too few matches.
    private func usual(_ record: SessionRecord, digits: Int,
                       _ value: (SessionSummary) -> Double?) -> (value: Double, range: UsualRange, digits: Int)? {
        guard record.kind == .match, !model.settings.playForFun, let summary = model.summary(id), summary.meters > 0,
              let now = value(summary), let range = UsualRange.matches(before: summary, in: model.summaries, value) else { return nil }
        return (now, range, digits)
    }
}

/// The sprints where they happened in the session, height for speed; a tap shows one sprint's numbers.
private struct SprintAxisCard: View {
    let sprints: [SprintDetail]
    let record: SessionRecord
    /// What counts as a sprint, behind the info button.
    let rule: String
    @State private var selected: Int?
    @ScaledMetric(relativeTo: .caption) private var labelHeight: CGFloat = 18
    private let barsHeight: CGFloat = 96

    var body: some View {
        let timeline = SprintTimeline(sprints: sprints, intervals: record.intervals, activeSeconds: record.activeSeconds)
        Card {
            HStack {
                Text("\(sprints.count) sprints").font(.headline)
                Spacer()
                InfoTextButton(title: String(localized: "Sprints"), lines: [rule])
            }
            chart(timeline)
            if timeline.periods.count > 1 {
                periodNames(timeline)
            }
            if !sprints.isEmpty {
                line(timeline)
            }
        }
    }

    private func chart(_ timeline: SprintTimeline) -> some View {
        GeometryReader { proxy in
            let width = proxy.size.width
            let bottom = labelHeight + barsHeight
            ZStack(alignment: .topLeading) {
                ForEach(timeline.periods, id: \.index) { period in
                    Rectangle().fill(Theme.secondary)
                        .frame(width: width * (period.end - period.start), height: 1)
                        .offset(x: width * period.start, y: bottom)
                        .accessibilityHidden(true)
                }
                ForEach(timeline.marks) { mark in
                    let height = max(8, barsHeight * mark.height)
                    let left = min(width - 7, width * mark.position)
                    RoundedRectangle(cornerRadius: 3)
                        .fill(mark.id == timeline.fastest ? Color(hex: 0xD9A514) : Theme.speedZones[3])
                        .frame(width: 7, height: height)
                        .overlay {
                            if mark.id == selected {
                                RoundedRectangle(cornerRadius: 3).stroke(Theme.text, lineWidth: 2)
                            }
                        }
                        .accessibilityElement()
                        .accessibilityLabel(Text("Minute \(mark.sprint.minute)"))
                        .accessibilityValue(Text(verbatim: "\(Spoken.meters(mark.sprint.meters)), \(Spoken.kmh(mark.sprint.topSpeed))"))
                        .accessibilityAddTraits(mark.id == selected ? [.isButton, .isSelected] : .isButton)
                        .accessibilityAction { selected = mark.id }
                        .offset(x: left, y: bottom - height)
                    if mark.id == timeline.fastest {
                        Text(verbatim: Fmt.kmh(mark.sprint.topSpeed))
                            .font(.caption.weight(.semibold)).monospacedDigit().fixedSize()
                            .position(x: min(max(left + 3.5, 20), width - 20), y: bottom - height - labelHeight / 2)
                            .accessibilityHidden(true)
                    }
                }
            }
            .frame(width: width, height: proxy.size.height, alignment: .topLeading)
            .contentShape(Rectangle())
            .onTapGesture(coordinateSpace: .local) { point in
                selected = timeline.nearest(to: point.x / max(width, 1))
            }
        }
        .frame(height: labelHeight + barsHeight + 1)
        // Time runs from the left in any layout direction.
        .environment(\.layoutDirection, .leftToRight)
    }

    private func periodNames(_ timeline: SprintTimeline) -> some View {
        GeometryReader { proxy in
            ForEach(timeline.periods, id: \.index) { period in
                Text(verbatim: PeriodName.title(period.index, of: timeline.periods.count, isMatch: record.kind == .match))
                    .font(.caption).foregroundStyle(Theme.secondary)
                    .lineLimit(1).minimumScaleFactor(0.6)
                    .frame(width: proxy.size.width * (period.end - period.start), alignment: .leading)
                    .offset(x: proxy.size.width * period.start)
            }
        }
        .frame(height: labelHeight)
        .environment(\.layoutDirection, .leftToRight)
    }

    @ViewBuilder
    private func line(_ timeline: SprintTimeline) -> some View {
        if let mark = timeline.marks.first(where: { $0.id == selected }) {
            Text(verbatim: "\(mark.sprint.minute)′ · \(Int(mark.sprint.meters.rounded())) m · \(Fmt.kmh(mark.sprint.topSpeed)) km/h")
                .font(.subheadline.weight(.semibold)).monospacedDigit()
                .accessibilityIdentifier("sprints.selected")
        } else {
            Text(verbatim: SessionViewStrings.current.tapSprint)
                .font(.footnote).foregroundStyle(Theme.secondary)
        }
    }
}

struct DetailsView: View {
    let id: UUID
    @Environment(AppModel.self) private var model
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.dismiss) private var dismiss
    @State private var draft: SessionDetails?
    /// The session's details when the sheet opened, to tell which fields the player changed.
    @State private var original: SessionDetails?
    /// The kind picked in the sheet; saving another kind moves the session (decision Z16).
    @State private var kind: SessionKind?
    @State private var confirmDelete = false

    var body: some View {
        Group {
            if let session = model.session(id) {
                form(record: session.record)
            }
        }
        .background(Theme.background)
        .navigationTitle("Details")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Save") {
                    if let draft, let original {
                        model.saveDetailsEdit(id, original: original, edited: draft, kind: kind)
                        model.doneNotice = DoneNotice(text: FeedbackStrings.current.saved)
                    }
                    dismiss()
                }
                .bold()
            }
        }
        .onAppear {
            if draft == nil {
                let record = model.session(id)?.record
                draft = record?.details
                original = draft
                kind = record?.kind
            }
        }
    }

    @ViewBuilder
    private func form(record: SessionRecord) -> some View {
        let details = Binding(get: { draft ?? record.details }, set: { draft = $0 })
        let effort = details.wrappedValue.effort
        // Marked, not selected: saving an edit of something else must not turn the estimate into a rating.
        let estimate = effort == nil ? model.effortEstimate(record.id) : nil
        let shownKind = kind ?? record.kind
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                // A fitness test is a training by definition; its result is read from the test record.
                if record.fitnessTest == nil {
                    field("Kind") {
                        Picker("Kind", selection: Binding(get: { shownKind }, set: { kind = $0 })) {
                            Text("Match").tag(SessionKind.match)
                            Text("Training").tag(SessionKind.training)
                        }
                        .pickerStyle(.segmented)
                    }
                }
                field("Name") {
                    TextField("Name", text: details.name)
                }
                if shownKind == .match {
                    field("Opponent") {
                        TextField("Team name", text: Binding(
                            get: { details.wrappedValue.opponent ?? "" },
                            set: { details.wrappedValue.opponent = $0.isEmpty ? nil : $0 }
                        ))
                    }
                    if let link = details.wrappedValue.fixture {
                        Label(Self.fixtureCaption(link), systemImage: "calendar")
                            .font(.footnote)
                            .foregroundStyle(Theme.secondary)
                            .padding(.top, -10)
                    }
                    AdaptiveStack {
                        Text("Score").font(.subheadline.weight(.semibold))
                            .frame(maxWidth: .infinity, alignment: .leading)
                        ScoreSteppers(details: details)
                    }
                }

                Card {
                    TrailingRow {
                        Text("How hard was it?").font(.headline)
                    } trailing: {
                        Text(effort.map { "\($0) · \(Self.effortLabel($0))" } ?? String(localized: "Not set"))
                            .font(.subheadline).foregroundStyle(Theme.secondary)
                    }
                    .accessibilityElement(children: .combine)
                    if effort != nil, effort == record.details.effort, record.ratedLate {
                        Text(verbatim: L10n.srpe.lateMark)
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(Theme.secondary)
                        Text(verbatim: L10n.srpe.lateWhy).font(.caption).foregroundStyle(Theme.secondary)
                    }
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 4), count: typeSize.isAccessibilitySize ? 5 : 10),
                              spacing: 4) {
                        ForEach(1...10, id: \.self) { value in
                            Button {
                                details.wrappedValue.effort = value
                            } label: {
                                Text("\(value)")
                                    .font(.subheadline.bold())
                                    .frame(maxWidth: .infinity, minHeight: 40)
                                    .background(value == effort ? Theme.accentFill : Theme.raised, in: RoundedRectangle(cornerRadius: Corner.chip))
                                    .foregroundStyle(value == effort ? Theme.onAccent : Theme.text)
                                    .overlay {
                                        if value == estimate {
                                            RoundedRectangle(cornerRadius: Corner.chip).strokeBorder(Theme.accent, lineWidth: 2)
                                        }
                                    }
                            }
                            .buttonStyle(.press)
                            .accessibilityLabel("Effort \(value), \(Self.effortLabel(value))")
                            .accessibilityAddTraits(value == effort ? .isSelected : [])
                        }
                    }
                    HStack {
                        Text("Very easy")
                        Spacer()
                        Text("Maximal")
                    }
                    .font(.caption)
                    .foregroundStyle(Theme.secondary)
                    if let estimate {
                        Text("Estimate from your data: about \(estimate)").font(.footnote).foregroundStyle(Theme.secondary)
                    }
                    Divider().overlay(Theme.divider)
                    TrailingRow {
                        Text("Training load · effort × minutes").font(.subheadline).foregroundStyle(Theme.secondary)
                    } trailing: {
                        Text(effort.map { "\(Int((Double($0) * record.recordedSeconds / 60).rounded()))" } ?? "--")
                            .font(.title3.bold()).monospacedDigit()
                    }
                    .accessibilityElement(children: .combine)
                    ForEach(model.sessionLoadLines(record.id), id: \.self) { line in
                        Text(line).font(.footnote).foregroundStyle(Theme.secondary)
                    }
                    if record.addedByHand == true {
                        Text(verbatim: L10n.srpe.byHand).font(.footnote).foregroundStyle(Theme.secondary)
                    }
                }

                Card {
                    Toggle(isOn: Binding(
                        get: { model.settings.isHardDayOutside(record.startDate) },
                        set: { model.setHardDayOutside(record.startDate, $0) }
                    )) {
                        Text(verbatim: L10n.srpe.hardDayOutside).font(.subheadline.weight(.semibold))
                    }
                    Text(verbatim: L10n.srpe.hardDayOutsideNote).font(.footnote).foregroundStyle(Theme.secondary)
                }

                field("Notes") {
                    TextField("How did it go?", text: details.notes, axis: .vertical).lineLimit(3...6)
                }

                if model.settings.body.enabled {
                    drankField(details)
                }

                field("Pitch") {
                    // Picking a pitch here replaces this session's own outline from the map.
                    // A merged or deleted pitch shows as the pitch it went into, or as the guess.
                    Picker("Pitch", selection: Binding(
                        get: { model.settings.pitch(details.wrappedValue.pitchID)?.id },
                        set: {
                            details.wrappedValue.pitchID = $0
                            details.wrappedValue.pitchOverride = nil
                            details.wrappedValue.pitchChoice = .player
                        }
                    )) {
                        Text("Guess from track").tag(UUID?.none)
                        ForEach(model.settings.pitches) { pitch in
                            Text(pitch.name).tag(UUID?.some(pitch.id))
                        }
                    }
                    .pickerStyle(.menu)
                    if details.wrappedValue.pitchOverride != nil {
                        Text("This match uses its own outline from the map.")
                            .font(.footnote)
                            .foregroundStyle(Theme.secondary)
                    }
                }

                Button(role: .destructive) {
                    confirmDelete = true
                } label: {
                    Text("Delete session")
                        .frame(maxWidth: .infinity, minHeight: 48)
                        .background(Theme.surface, in: RoundedRectangle(cornerRadius: Corner.row))
                }
                .tint(Theme.heart)
                .confirmationDialog("Delete this session?", isPresented: $confirmDelete, titleVisibility: .visible) {
                    Button("Delete", role: .destructive) { model.delete(id) }
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
        }
    }

    /// With body measurements on: litres drunk during the session, for the sweat estimate around weigh-ins.
    private func drankField(_ details: Binding<SessionDetails>) -> some View {
        let s = L10n.body
        return VStack(alignment: .leading, spacing: 8) {
            Text(verbatim: s.drankTitle).font(.subheadline.weight(.semibold))
            Stepper(value: Binding(
                get: { details.wrappedValue.drankLitres ?? 0 },
                set: { details.wrappedValue.drankLitres = $0 > 0.05 ? ($0 * 10).rounded() / 10 : nil }
            ), in: 0...3, step: 0.1) {
                Text(verbatim: details.wrappedValue.drankLitres.map { s.litre($0) } ?? s.drankNotEntered)
            }
            .padding(.horizontal, 14)
            .frame(minHeight: 48)
            .background(Theme.surface, in: RoundedRectangle(cornerRadius: Corner.button))
            Text(verbatim: s.drankFooter)
                .font(.footnote)
                .foregroundStyle(Theme.secondary)
        }
    }

    private func field<Content: View>(_ title: LocalizedStringKey, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title).font(.subheadline.weight(.semibold))
            content()
                .padding(.horizontal, 14)
                .frame(minHeight: 48)
                .background(Theme.surface, in: RoundedRectangle(cornerRadius: Corner.button))
        }
    }

    /// Words of the CR-10 scale used for session RPE.
    /// "From your fixtures: Home · I. A třída".
    static func fixtureCaption(_ link: FixtureLink) -> String {
        let side: String? = switch link.isHome {
        case true?: String(localized: "Home")
        case false?: String(localized: "Away")
        case nil: nil
        }
        let parts = [side, link.competition].compactMap { $0 }
        return parts.isEmpty ? String(localized: "From your fixtures")
            : String(localized: "From your fixtures: \(parts.joined(separator: " · "))")
    }

    static func effortLabel(_ value: Int) -> String {
        switch value {
        case 1: String(localized: "Very easy")
        case 2: String(localized: "Easy")
        case 3: String(localized: "Moderate")
        case 4: String(localized: "Somewhat hard")
        case 5, 6: String(localized: "Hard")
        case 7, 8, 9: String(localized: "Very hard")
        default: String(localized: "Maximal")
        }
    }
}

struct CompareView: View {
    let id: UUID
    @Environment(AppModel.self) private var model
    @State private var otherID: UUID?

    var body: some View {
        let current = model.summary(id)
        let other = (otherID.flatMap { model.summary($0) }) ?? model.comparable(to: id)
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                if let current, let other {
                    AdaptiveStack(spacing: 8) {
                        header(title: "This session", summary: current)
                        Menu {
                            ForEach(model.summaries.filter { $0.id != id }) { summary in
                                Button("\(Fmt.day(summary.startDate)) · \(summary.name)") { otherID = summary.id }
                            }
                        } label: {
                            header(title: "Compared with", summary: other, action: "Change")
                        }
                        .buttonStyle(.press)
                    }
                    Card {
                        ForEach(Trends.compare(current, other)) { row in
                            VStack(alignment: .leading, spacing: 4) {
                                FittingStack(alignment: .firstTextBaseline, spacing: 8, stackedSpacing: 2) {
                                    Text(verbatim: row.title).font(.footnote).foregroundStyle(Theme.secondary)
                                    Spacer(minLength: 0)
                                    Text(verbatim: value(row)).font(.subheadline.weight(.semibold)).monospacedDigit()
                                    Text(delta(row)).font(.subheadline.weight(.semibold)).monospacedDigit()
                                        .foregroundStyle(row.differenceShare > 0 ? Theme.accent : Theme.secondary)
                                }
                                DifferenceBar(share: row.differenceShare)
                            }
                            .accessibilityElement(children: .ignore)
                            .accessibilityLabel(Text(verbatim: row.title))
                            .accessibilityValue(Text(verbatim: spokenRow(row)))
                        }
                    }
                } else {
                    Text("Record one more session to compare.").foregroundStyle(Theme.secondary)
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 24)
        }
        .background(Theme.background)
        .navigationTitle("Compare")
    }

    private func header(title: LocalizedStringKey, summary: SessionSummary, action: LocalizedStringKey? = nil) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).font(.caption).foregroundStyle(Theme.secondary)
            Text(Fmt.day(summary.startDate)).font(.subheadline.bold())
            Group {
                if let action { Text(action) } else { Text(summary.name) }
            }
            .font(.footnote).foregroundStyle(action == nil ? Theme.secondary : Theme.accent)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: Corner.row))
        .accessibilityElement(children: .combine)
    }

    /// "This session 4.2 kilometres, Compared with 3.9 kilometres, difference: plus 0.3 kilometres".
    private func spokenRow(_ row: ComparisonRow) -> String {
        let say: (Double) -> String = { Spoken.value($0, unit: row.unit, digits: row.digits) }
        let d = row.delta
        let difference = row.isSame ? String(localized: "same")
            : d > 0 ? String(localized: "difference: plus \(say(abs(d)))") : String(localized: "difference: minus \(say(abs(d)))")
        return "\(String(localized: "This session")) \(say(row.a)), \(String(localized: "Compared with")) \(say(row.b)), \(difference)"
    }

    private func value(_ row: ComparisonRow) -> String {
        Fmt.number(row.a, digits: row.digits) + (row.unit.isEmpty ? "" : " " + Fmt.unit(row.unit))
    }

    private func delta(_ row: ComparisonRow) -> String {
        guard !row.isSame else { return String(localized: "same") }
        return (row.delta > 0 ? "+" : "−") + Fmt.number(abs(row.delta), digits: row.digits)
    }
}

/// Only the difference, from a centre line: to the right for more, to the left for less.
private struct DifferenceBar: View {
    let share: Double

    var body: some View {
        GeometryReader { proxy in
            let half = proxy.size.width / 2
            let width = share == 0 ? 0 : max(4, half * abs(share))
            ZStack(alignment: .topLeading) {
                RoundedRectangle(cornerRadius: 4)
                    .fill(share > 0 ? Theme.seriesA : Theme.seriesB)
                    .frame(width: width, height: 10)
                    .offset(x: share > 0 ? half : half - width, y: 2)
                Rectangle().fill(Theme.secondary).frame(width: 2, height: 14).offset(x: half - 1)
            }
        }
        .frame(height: 14)
        // Screen coordinates: more stays on the right in any layout direction.
        .environment(\.layoutDirection, .leftToRight)
        .accessibilityHidden(true)
    }
}
