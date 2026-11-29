import AppCore
import SwiftUI

/// What the share sheet turns into an image; RootView shows it as a sheet.
enum ShareCardTarget: Identifiable, Hashable {
    case session(UUID)
    case season(Season)

    var id: String {
        switch self {
        case .session(let id): "session-\(id.uuidString)"
        case .season(let season): "season-\(season.label)"
        }
    }
}

enum ShareCardFormat: Hashable {
    case story, square

    /// Points; rendered at 3× to 1080 × 1920 and 1080 × 1080 pixels.
    var size: CGSize {
        switch self {
        case .story: CGSize(width: 360, height: 640)
        case .square: CGSize(width: 360, height: 360)
        }
    }
}

/// The numbers a session card shows, read from the model before rendering, so the card itself
/// needs no environment.
struct SessionShareData {
    var kind: SessionKind
    var date: Date
    var title: String
    var result: String?
    var heatmap: Heatmap?
    var meters: Double
    var topSpeed: Double
    var sprints: Int
    var minutes: Int
    var averageHeartRate: Double?
    var maxHeartRate: Double?
    var diary: MatchDiary?
}

/// Renders a session or a season as a story (9:16) or square image and shares it. Heart rate
/// stays off unless the player switches it on.
struct ShareCardSheet: View {
    let target: ShareCardTarget
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @State private var format: ShareCardFormat = .story
    @State private var includeHeartRate = false
    @State private var image: Image?

    private struct RenderKey: Hashable {
        let format: ShareCardFormat
        let includeHeartRate: Bool
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 14) {
                Picker("Format", selection: $format) {
                    Text("Story").tag(ShareCardFormat.story)
                    Text("Square").tag(ShareCardFormat.square)
                }
                .pickerStyle(.segmented)

                GeometryReader { proxy in
                    let size = format.size
                    let scale = min(proxy.size.width / size.width, proxy.size.height / size.height, 1)
                    card
                        .scaleEffect(scale)
                        .frame(width: size.width * scale, height: size.height * scale)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                }

                if sessionData?.averageHeartRate != nil {
                    Toggle("Include heart rate", isOn: $includeHeartRate)
                        .font(.subheadline.weight(.semibold))
                }

                if let image {
                    ShareLink(item: image, preview: SharePreview(Text(verbatim: "Football Buddy"), image: image)) {
                        Label("Share", systemImage: "square.and.arrow.up")
                            .font(.headline)
                            .frame(maxWidth: .infinity, minHeight: 50)
                            .background(Theme.accentFill, in: RoundedRectangle(cornerRadius: 14))
                            .foregroundStyle(Theme.onAccent)
                    }
                } else {
                    ProgressView().frame(minHeight: 50)
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 12)
            .background(Theme.background)
            .navigationTitle("Share card")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                }
            }
            .task(id: RenderKey(format: format, includeHeartRate: includeHeartRate)) {
                render()
            }
        }
    }

    @ViewBuilder
    private var card: some View {
        switch target {
        case .session:
            if let data = sessionData {
                SessionShareCard(data: data, format: format, includeHeartRate: includeHeartRate)
            }
        case .season(let season):
            SeasonShareCard(summary: model.seasonSummary(season), position: model.settings.position,
                            club: model.settings.club, format: format)
        }
    }

    private var sessionData: SessionShareData? {
        guard case .session(let id) = target, let summary = model.summary(id) else { return nil }
        let session = model.session(id)
        let details = session?.record.details
        var result: String?
        if summary.kind == .match, let goalsFor = details?.goalsFor, let goalsAgainst = details?.goalsAgainst {
            result = "\(goalsFor):\(goalsAgainst)"
        }
        let minutes = details?.diary?.minutesPlayed.map(Double.init) ?? summary.activeSeconds / 60
        return SessionShareData(
            kind: summary.kind,
            date: summary.startDate,
            title: details?.opponent.map { SeasonStrings.current.versus($0) } ?? summary.name,
            result: result,
            heatmap: session?.analysis.heatmap,
            meters: summary.meters,
            topSpeed: summary.topSpeed,
            sprints: summary.sprints,
            minutes: Int(minutes.rounded()),
            averageHeartRate: summary.averageHeartRate,
            maxHeartRate: summary.maxHeartRate,
            diary: summary.kind == .match ? details?.diary : nil
        )
    }

    private func render() {
        let size = format.size
        let renderer = ImageRenderer(content: card.frame(width: size.width, height: size.height))
        renderer.scale = 3
        if let rendered = renderer.uiImage {
            image = Image(uiImage: rendered)
        }
    }
}

/// The app's name on shared images.
struct ShareWordmark: View {
    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: "figure.soccer")
            Text(verbatim: "FOOTBALL BUDDY").kerning(1.6)
        }
        .font(.caption.weight(.heavy))
        .foregroundStyle(Theme.accentFill)
    }
}

enum ShareStyle {
    static var background: LinearGradient {
        LinearGradient(colors: [Color(hex: 0x1C3322), Theme.pitch, Color(hex: 0x0B0E0C)], startPoint: .top, endPoint: .bottom)
    }
}

struct SessionShareCard: View {
    let data: SessionShareData
    let format: ShareCardFormat
    let includeHeartRate: Bool

    var body: some View {
        let story = format == .story
        VStack(alignment: .leading, spacing: story ? 16 : 10) {
            HStack {
                ShareWordmark()
                Spacer()
                Text(data.kind.title.uppercased())
                    .font(.caption2.weight(.bold))
                    .kerning(0.8)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(data.kind == .match ? Theme.accentFill : Color(hex: 0x232A25), in: RoundedRectangle(cornerRadius: 5))
                    .foregroundStyle(data.kind == .match ? Theme.onAccent : Theme.onPitch)
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(Fmt.day(data.date)).font(.subheadline).foregroundStyle(Theme.onPitch.opacity(0.7))
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text(data.title)
                        .font(.system(size: story ? 30 : 24, weight: .heavy))
                        .lineLimit(2)
                        .minimumScaleFactor(0.6)
                    Spacer(minLength: 0)
                    if let result = data.result {
                        Text(verbatim: result)
                            .font(.system(size: story ? 44 : 32, weight: .heavy))
                            .monospacedDigit()
                            .foregroundStyle(Theme.accentFill)
                    }
                }
                if let diary = data.diary {
                    Text(diaryLine(diary)).font(.subheadline.weight(.semibold)).foregroundStyle(Theme.onPitch.opacity(0.85))
                }
            }

            if story {
                PitchCanvas(heatmap: data.heatmap, orientation: .vertical)
                    .frame(height: 290)
                    .frame(maxWidth: .infinity)
                numbers(columns: 3)
            } else {
                HStack(alignment: .top, spacing: 14) {
                    PitchCanvas(heatmap: data.heatmap, orientation: .vertical).frame(height: 170)
                    numbers(columns: 2)
                }
            }
            Spacer(minLength: 0)
        }
        .padding(24)
        .frame(width: format.size.width, height: format.size.height, alignment: .topLeading)
        .background(ShareStyle.background)
        .foregroundStyle(Theme.onPitch)
        .environment(\.colorScheme, .dark)
    }

    private func diaryLine(_ diary: MatchDiary) -> String {
        var parts = [String(localized: "Goals \(diary.goals)"), String(localized: "Assists \(diary.assists)")]
        if let rating = diary.rating {
            parts.append(String(localized: "Rating \(rating)/10"))
        }
        return parts.joined(separator: " · ")
    }

    private func numbers(columns: Int) -> some View {
        var items: [(value: String, label: LocalizedStringKey)] = [
            (value: Fmt.km(data.meters), label: "km"),
            (value: Fmt.kmh(data.topSpeed), label: "top km/h"),
            (value: "\(data.sprints)", label: "Sprints"),
            (value: "\(data.minutes)", label: "min"),
        ]
        if includeHeartRate, let average = data.averageHeartRate {
            items.append((value: "\(Int(average.rounded()))", label: "avg bpm"))
            if let highest = data.maxHeartRate {
                items.append((value: "\(Int(highest.rounded()))", label: "max bpm"))
            }
        }
        return LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10, alignment: .leading), count: columns),
                         alignment: .leading, spacing: 10) {
            ForEach(Array(items.enumerated()), id: \.offset) { _, item in
                VStack(alignment: .leading, spacing: 2) {
                    Text(item.value).font(.system(size: 26, weight: .heavy)).monospacedDigit().lineLimit(1).minimumScaleFactor(0.6)
                    Text(item.label).font(.caption2.weight(.semibold)).textCase(.uppercase)
                        .foregroundStyle(Theme.onPitch.opacity(0.7)).lineLimit(1)
                }
            }
        }
    }
}

struct SeasonShareCard: View {
    let summary: SeasonSummary
    let position: PlayingPosition?
    let club: String?
    let format: ShareCardFormat

    var body: some View {
        Group {
            if format == .story {
                VStack(spacing: 12) {
                    ShareWordmark()
                    Text("Season \(summary.season.label)").font(.system(size: 24, weight: .heavy))
                    PlayerCard(summary: summary, position: position, club: club)
                    if let trend = summary.trend {
                        Text(SeasonStrings.current.trend(trend))
                            .font(.footnote.weight(.semibold))
                            .multilineTextAlignment(.center)
                            .foregroundStyle(Theme.onPitch.opacity(0.8))
                    }
                    Spacer(minLength: 0)
                }
                .padding(.vertical, 24)
                .padding(.horizontal, 20)
            } else {
                VStack(spacing: 8) {
                    PlayerCard(summary: summary, position: position, club: club)
                        .scaleEffect(0.72)
                        .frame(width: PlayerCard.size.width * 0.72, height: PlayerCard.size.height * 0.72)
                    ShareWordmark()
                }
                .padding(16)
            }
        }
        .frame(width: format.size.width, height: format.size.height)
        .background(ShareStyle.background)
        .foregroundStyle(Theme.onPitch)
        .environment(\.colorScheme, .dark)
    }
}
