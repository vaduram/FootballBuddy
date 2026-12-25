import AppCore
import Charts
import MapKit
import SwiftUI

extension SessionListItem {
    /// Runs open through `.summary` too: `RouteView` shows the run where the id belongs to one.
    var route: Route? {
        switch self {
        case .summary(let summary): .summary(summary.id)
        case .run(let run): .summary(run.id)
        case .gym(let session): .gymSummary(session.id)
        case .other(let activity):
            // An own run has no page in the library.
            if activity.entry.workout == .homeRoutine {
                .homeStrength
            } else if let workout = activity.entry.workout {
                workout == .ownRun ? nil : .workout(workout)
            } else if let set = activity.entry.mobility {
                .mobilitySet(set.set)
            } else {
                nil
            }
        }
    }
}

extension SessionFilter {
    var chipTitle: LocalizedStringKey {
        switch self {
        case .all: "All"
        case .match: "Matches"
        case .training: "Training"
        case .run: "Run"
        case .gym: "Gym"
        case .other: "Other"
        }
    }
}

/// A guided run in the Sessions list, in the same card as a session.
struct RunRow: View {
    let run: GuidedRunRecord
    var isSelected = false

    var body: some View {
        SessionRowCard(date: run.start, name: run.title, line: line, spokenLine: spokenLine, isSelected: isSelected,
                       edge: Theme.heart, symbol: ("figure.run", Theme.heart))
    }

    private var line: String {
        var parts: [String] = []
        if let meters = run.meters { parts.append(String(localized: "\(Fmt.km(meters)) km")) }
        if let pace = run.averagePaceSeconds { parts.append(RunFormat.pace(secondsPerKilometer: pace) + " /km") }
        if let hr = run.averageHeartRate { parts.append(String(localized: "\(Int(hr.rounded())) bpm")) }
        return parts.isEmpty ? Format.duration(run.seconds) : parts.joined(separator: " · ")
    }

    private var spokenLine: String {
        var parts = [run.start.formatted(.dateTime.weekday(.wide).day().month(.wide)), Spoken.duration(run.seconds)]
        if let meters = run.meters { parts.append(Spoken.km(meters)) }
        if let hr = run.averageHeartRate { parts.append(Spoken.bpm(hr)) }
        return parts.joined(separator: ", ")
    }
}

/// Another logged activity in the Sessions list (a library workout, a mobility set, swimming, cycling): the entry's own numbers.
struct OtherActivityRow: View {
    let activity: OtherActivity
    var isSelected = false

    private var line: String {
        let entry = activity.entry
        var parts: [String] = []
        if let minutes = entry.minutes { parts.append(String(localized: "\(minutes) min")) }
        if let effort = entry.effort {
            if let load = activity.load {
                parts.append(entry.effortEstimated == true
                             ? String(localized: "Effort about \(effort) · load \(Int(load.rounded()))")
                             : String(localized: "Effort \(effort) · load \(Int(load.rounded()))"))
            } else {
                parts.append(String(localized: "Effort \(effort)"))
            }
        }
        return parts.joined(separator: " · ")
    }

    var body: some View {
        let day = activity.entry.day
        SessionRowCard(date: day, name: activity.title, line: line,
                       spokenLine: day.formatted(.dateTime.weekday(.wide).day().month(.wide)) + (line.isEmpty ? "" : ", " + line),
                       isSelected: isSelected, edge: Theme.secondary, symbol: (activity.family.symbol, Theme.secondary))
    }
}

/// A gym session of the diary in the Sessions list; it opens the gym summary.
struct GymSessionRow: View {
    let session: GymSessionLog
    var isSelected = false

    var body: some View {
        let name = session.request.partsTitle() + " · " + session.request.variant.title()
        let line = session.minutes.map { String(localized: "\($0) min") } ?? ""
        SessionRowCard(date: session.date, name: name, line: line,
                       spokenLine: session.date.formatted(.dateTime.weekday(.wide).day().month(.wide)) + (line.isEmpty ? "" : ", " + line),
                       isSelected: isSelected, edge: Theme.sleepDeep, symbol: ("dumbbell.fill", Theme.sleepDeep))
    }
}

struct RunDetailView: View {
    let id: UUID
    @Environment(AppModel.self) private var model
    @Environment(\.horizontalSizeClass) private var sizeClass
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var confirmDelete = false
    @ScaledMetric(relativeTo: .caption) private var heartRateChartHeight: CGFloat = 140

    var body: some View {
        Group {
            if let run = model.guidedRun(id) {
                content(run)
            } else {
                ContentUnavailableView("Run not found", systemImage: "exclamationmark.triangle")
            }
        }
        .toolbar {
            Button(role: .destructive) {
                confirmDelete = true
            } label: {
                Label("Delete run", systemImage: "trash")
            }
            .accessibilityIdentifier("run.delete")
        }
        .confirmationDialog("Delete this run?", isPresented: $confirmDelete, titleVisibility: .visible) {
            Button("Delete run", role: .destructive) { model.deleteGuidedRun(id) }
        } message: {
            if model.guidedRun(id)?.isFromHealth == true {
                Text("It leaves this list and your training load and is not read again. The workout stays in Apple Health.")
            } else {
                Text("Its numbers and route leave this iPhone. The effort stays in your training load.")
            }
        }
    }

    private func content(_ run: GuidedRunRecord) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 6) {
                    Text(Fmt.day(run.start) + " · " + Format.duration(run.seconds)).font(.footnote).foregroundStyle(Theme.secondary)
                    Text(run.title).font(.largeTitle.bold())
                    if let source = run.healthSource {
                        HStack(spacing: 4) {
                            Image(systemName: "heart.text.square").accessibilityHidden(true)
                            Text("From Apple Health") + Text(verbatim: source.isEmpty ? "" : " · " + source)
                        }
                        .font(.footnote).foregroundStyle(Theme.secondary)
                    }
                    if let effort = model.effort(of: run) {
                        let load = Int((Double(effort) * run.seconds / 60).rounded())
                        Text(verbatim: model.effortIsEstimate(of: run) ? String(localized: "Effort about \(effort) · load \(load)")
                             : String(localized: "Effort \(effort) · load \(load)"))
                            .font(.subheadline).foregroundStyle(Theme.secondary)
                    }
                    if let entry = model.healthRunEntry(run.id), entry.awaitsRating {
                        if entry.effort == nil {
                            Text("Not in the load until you add the effort.").font(.footnote).foregroundStyle(Theme.secondary)
                        }
                        Button("Add effort") { model.guidedEffort = GuidedEffortTarget(entry: entry) }
                            .font(.subheadline.weight(.semibold))
                            .buttonStyle(.action(.secondary))
                    }
                }

                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10),
                                         count: sizeClass == .regular ? 4 : typeSize.isAccessibilitySize ? 1 : 2), spacing: 10) {
                    StatTile(label: "Distance", value: run.meters.map(Fmt.km) ?? "--", unit: "km",
                             spoken: run.meters.map { Spoken.km($0) })
                    StatTile(label: "Avg speed", value: run.averageSpeedKmh.map { Fmt.number($0, digits: 1) } ?? "--", unit: "km/h",
                             spoken: run.averageSpeedKmh.map { Spoken.kmh($0 / 3.6) })
                    StatTile(label: "Avg pace", value: run.averagePaceSeconds.map { RunFormat.pace(secondsPerKilometer: $0) } ?? "--",
                             unit: "min/km")
                    StatTile(label: "Top speed", value: run.topSpeedKmh.map { Fmt.number($0, digits: 1) } ?? "--", unit: "km/h",
                             spoken: run.topSpeedKmh.map { Spoken.kmh($0 / 3.6) })
                    if let fastest = run.fastestKilometerSeconds {
                        StatTile(label: "Fastest 1 km", value: RunFormat.pace(secondsPerKilometer: fastest), unit: "min/km")
                    }
                    StatTile(label: "Avg heart rate", value: run.averageHeartRate.map { "\(Int($0.rounded()))" } ?? "--", unit: "bpm",
                             spoken: run.averageHeartRate.map { Spoken.bpm($0) })
                    StatTile(label: "Max heart rate", value: run.maxHeartRate.map { "\(Int($0.rounded()))" } ?? "--", unit: "bpm",
                             spoken: run.maxHeartRate.map { Spoken.bpm($0) })
                    if let cadence = run.averageCadence {
                        StatTile(label: "Avg cadence", value: "\(Int(cadence.rounded()))", unit: "spm")
                    }
                }

                if let own = run.own { OwnRunCard(run: own, splits: run.splits ?? []) }
                RunRecoveryCard(run: run)
                if !run.reps.isEmpty { repsCard(run) }
                if let zones = run.speedZones { speedZonesCard(zones) }
                if run.maxHeartRate != nil { heartRateCard(run) }
                if run.route.count >= 2 {
                    Card {
                        CardHeader(title: "Route")
                        RunRouteMap(route: run.route)
                    }
                }
                if run.isFromHealth, run.workout == nil, model.healthRunEntry(run.id) == nil {
                    Text("This run has no entry of its own in your training load.")
                        .font(.footnote).foregroundStyle(Theme.secondary)
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 32)
        }
        .background(Theme.background)
        .navigationBarTitleDisplayMode(.inline)
    }

    private func repsCard(_ run: GuidedRunRecord) -> some View {
        let judged = run.reps.filter { $0.targetMet != nil }
        let met = judged.filter { $0.targetMet == true }.count
        let onTarget: LocalizedStringKey? = judged.isEmpty ? nil : "\(met) of \(judged.count) on target"
        return Card {
            CardHeader(title: "Reps", trailing: onTarget)
            if run.workoutIDs.count > 1 {
                ForEach(Array(run.workoutIDs.enumerated()), id: \.offset) { part, workout in
                    let reps = run.reps.filter { $0.segment == part }
                    if !reps.isEmpty {
                        Text(verbatim: workout.title()).font(.subheadline.weight(.bold)).foregroundStyle(Theme.accent)
                        repRows(reps)
                    }
                }
            } else {
                repRows(run.reps)
            }
            if !judged.isEmpty {
                Text("On target: the rep kept the pace, distance or heart rate band the plan asked for, with the watch's allowance for GPS and sensor error.")
                    .font(.footnote)
                    .foregroundStyle(Theme.secondary)
            }
        }
    }

    /// The reps of one workout, numbered from 1.
    @ViewBuilder
    private func repRows(_ reps: [GuidedRunRep]) -> some View {
        if typeSize.isAccessibilitySize {
            ForEach(Array(reps.enumerated()), id: \.offset) { index, rep in
                VStack(alignment: .leading, spacing: 2) {
                    HStack {
                        Text("Rep \(index + 1)").font(.headline)
                        targetMark(rep.targetMet)
                    }
                    Text(repSummary(rep)).font(.subheadline).foregroundStyle(Theme.secondary)
                }
                .accessibilityElement(children: .combine)
            }
        } else {
            Grid(alignment: .trailing, horizontalSpacing: 10, verticalSpacing: 8) {
                GridRow {
                    Text(verbatim: "#")
                    Text("Time")
                    Text("Distance")
                    Text(verbatim: "km/h")
                    Text(verbatim: "bpm")
                    Color.clear.frame(width: 20, height: 1)
                }
                .font(.footnote)
                .foregroundStyle(Theme.secondary)
                ForEach(Array(reps.enumerated()), id: \.offset) { index, rep in
                    GridRow {
                        Text(verbatim: "\(index + 1)")
                        Text(verbatim: Format.duration(rep.seconds))
                        Text(verbatim: rep.meters.map(Self.distance) ?? "--")
                        Text(verbatim: rep.averageSpeedKmh.map { Fmt.number($0, digits: 1) } ?? "--")
                        Text(verbatim: rep.averageHeartRate.map { "\(Int($0.rounded()))" } ?? "--")
                        targetMark(rep.targetMet)
                    }
                }
            }
            .font(.subheadline)
            .monospacedDigit()
        }
    }

    @ViewBuilder
    private func targetMark(_ met: Bool?) -> some View {
        switch met {
        case true?:
            Image(systemName: "checkmark.circle.fill").foregroundStyle(Theme.accent).accessibilityLabel(Text("On target"))
        case false?:
            Image(systemName: "minus.circle").foregroundStyle(Theme.secondary).accessibilityLabel(Text("Off target"))
        case nil:
            Color.clear.frame(width: 20, height: 1)
        }
    }

    private func repSummary(_ rep: GuidedRunRep) -> String {
        var parts = [Spoken.duration(rep.seconds)]
        if let meters = rep.meters { parts.append(Self.distance(meters)) }
        if let speed = rep.averageSpeedKmh { parts.append(Fmt.number(speed, digits: 1) + " km/h") }
        if let hr = rep.averageHeartRate { parts.append(Spoken.bpm(hr)) }
        switch rep.targetMet {
        case true?: parts.append(String(localized: "On target"))
        case false?: parts.append(String(localized: "Off target"))
        case nil: break
        }
        return parts.joined(separator: ", ")
    }

    private static func distance(_ meters: Double) -> String {
        meters < 1000 ? "\(Int(meters.rounded())) m" : Fmt.km(meters) + " km"
    }

    /// Seconds and metres per football speed zone, drawn like a session's.
    private func speedZonesCard(_ zones: RunSpeedZones) -> some View {
        let totals = zones.totals
        let bands = totals.map(\.band)
        return Card {
            CardHeader(title: "Speed zones", trailing: "distance · time")
            StackedBar(segments: totals.enumerated().map { ($1.meters, Theme.speedZones[$0 % 5]) })
            VStack(spacing: 4) {
                ForEach(Array(totals.enumerated()), id: \.offset) { index, zone in
                    LegendRow(color: Theme.speedZones[index % 5], title: zone.band.title,
                              detail: Fmt.range(bands, index: index) + (index == 0 ? " km/h" : ""),
                              value: "\(Fmt.km(zone.meters)) km", secondary: Format.duration(zone.seconds),
                              spoken: [Fmt.spokenRange(bands, index: index, unit: Spoken.kmhUnit), Spoken.km(zone.meters),
                                       Spoken.duration(zone.seconds)].joined(separator: ", "))
                }
            }
        }
    }

    private func heartRateCard(_ run: GuidedRunRecord) -> some View {
        let bands = run.zoneBounds.enumerated().map { ZoneBand(id: "z\($0)", title: L10n.s.heartRateZone($0 + 1), lowerBound: $1) }
        return Card {
            CardHeader(title: "Heart rate", trailing: run.averageHeartRate.map {
                "avg \(Int($0.rounded())) · max \(Int((run.maxHeartRate ?? $0).rounded())) bpm"
            }, spokenTrailing: run.averageHeartRate.map { average in
                String(localized: "average \(Int(average.rounded())), maximum \(Spoken.bpm(run.maxHeartRate ?? average))")
            })
            Chart(run.heartLine, id: \.time) { sample in
                LineMark(x: .value("Minute", sample.time / 60), y: .value("bpm", sample.bpm))
                    .foregroundStyle(Theme.heart)
                    .interpolationMethod(.monotone)
            }
            .chartYScale(domain: HeartRateAnalyzer.chartDomain(run.heartLine.map(\.bpm)))
            .chartXAxisLabel("minute")
            .frame(height: heartRateChartHeight)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text("Heart rate over the session"))
            StackedBar(segments: run.zoneSeconds.enumerated().map { ($1, Theme.heartZones[$0 % 5]) })
            VStack(spacing: 4) {
                ForEach(Array(bands.enumerated()), id: \.offset) { index, band in
                    LegendRow(color: Theme.heartZones[index % 5], title: band.title,
                              detail: Fmt.range(bands, index: index, digits: 0),
                              secondary: Format.duration(run.zoneSeconds[safe: index] ?? 0),
                              spoken: Fmt.spokenRange(bands, index: index, digits: 0, unit: String(localized: "beats per minute"))
                                  + ", " + Spoken.duration(run.zoneSeconds[safe: index] ?? 0))
                }
            }
        }
    }
}

private extension Array {
    subscript(safe index: Int) -> Element? { indices.contains(index) ? self[index] : nil }
}

/// The route as a line on the map, framed to fit; not interactive, the list scrolls over it.
private struct RunRouteMap: View {
    let route: [GeoCoordinate]

    var body: some View {
        let points = route.map { CLLocationCoordinate2D(latitude: $0.latitude, longitude: $0.longitude) }
        Map(initialPosition: .region(Self.region(points)), interactionModes: []) {
            MapPolyline(coordinates: points).stroke(Theme.accent, lineWidth: 4)
        }
        .frame(height: 220)
        .clipShape(RoundedRectangle(cornerRadius: Corner.button, style: .continuous))
        .accessibilityLabel(Text("Route"))
    }

    private static func region(_ points: [CLLocationCoordinate2D]) -> MKCoordinateRegion {
        let latitudes = points.map(\.latitude), longitudes = points.map(\.longitude)
        let low = CLLocationCoordinate2D(latitude: latitudes.min() ?? 0, longitude: longitudes.min() ?? 0)
        let high = CLLocationCoordinate2D(latitude: latitudes.max() ?? 0, longitude: longitudes.max() ?? 0)
        return MKCoordinateRegion(
            center: CLLocationCoordinate2D(latitude: (low.latitude + high.latitude) / 2, longitude: (low.longitude + high.longitude) / 2),
            span: MKCoordinateSpan(latitudeDelta: max(0.002, (high.latitude - low.latitude) * 1.4),
                                   longitudeDelta: max(0.002, (high.longitude - low.longitude) * 1.4)))
    }
}
