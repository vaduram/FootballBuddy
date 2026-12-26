import AppCore
import PhotosUI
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
    /// The pitch's proportions and lines; without lines when the outline was guessed from the track.
    var pitchDrawing = PitchDrawing.fullSize
    var meters: Double
    var topSpeed: Double
    var sprints: Int
    var minutes: Int
    var averageHeartRate: Double?
    var maxHeartRate: Double?
    var diary: MatchDiary?
}

/// Renders a session or a season as a story (9:16) or square image and shares it. Heart rate
/// stays off unless the player switches it on; the player-card photo is in when there is one.
/// A photo picked here is for this image only: it stays in memory and is never saved.
struct ShareCardSheet: View {
    let target: ShareCardTarget
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var format: ShareCardFormat = .story
    @State private var includeHeartRate = false
    @State private var includePhoto = true
    @State private var sharePhoto: PlayerPhoto?
    @State private var pickedItem: PhotosPickerItem?
    @State private var processing = false
    @State private var image: Image?

    private struct RenderKey: Hashable {
        let format: ShareCardFormat
        let includeHeartRate: Bool
        let includePhoto: Bool
        let sharePhoto: PlayerPhoto?
    }

    var body: some View {
        NavigationStack {
            Group {
                // At accessibility text sizes the controls need the room: the preview keeps a fixed
                // height and the sheet scrolls.
                if typeSize.isAccessibilitySize {
                    ScrollView { content(previewHeight: 380) }
                } else {
                    content(previewHeight: nil)
                }
            }
            .background(Theme.background)
            .navigationTitle("Share card")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                }
            }
            .task(id: RenderKey(format: format, includeHeartRate: includeHeartRate, includePhoto: includePhoto,
                                sharePhoto: sharePhoto)) {
                render()
            }
            .loadsPlayerPhoto($pickedItem, processing: $processing) { photo in
                sharePhoto = photo
                includePhoto = true
            }
            .onAppear {
                if model.demoScreen == "sharesquare" { format = .square }
            }
        }
    }

    private func content(previewHeight: CGFloat?) -> some View {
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
            .frame(height: previewHeight)

            photoControls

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
    }

    /// The photo the card shows: one picked for this image, else the player-card photo.
    private var photo: PlayerPhoto? { sharePhoto ?? model.playerPhoto }

    private var shownPhoto: CardPhoto? { includePhoto ? photo?.cardPhoto : nil }

    @ViewBuilder
    private var photoControls: some View {
        if photo != nil {
            Toggle("Include my photo", isOn: $includePhoto)
                .font(.subheadline.weight(.semibold))
        }
        if photo == nil || includePhoto {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 16) {
                    photoButtons
                    Spacer(minLength: 0)
                }
                VStack(alignment: .leading, spacing: 10) {
                    photoButtons
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .font(.subheadline.weight(.semibold))
            .disabled(processing)
        }
        if processing {
            PhotoProcessingRow()
                .font(.subheadline)
                .frame(maxWidth: .infinity, alignment: .leading)
        } else if includePhoto, let sharePhoto {
            VStack(alignment: .leading, spacing: 4) {
                if !sharePhoto.isCutout { Text(PlayerCardStrings.current.photoNoPerson) }
                Text("This photo is used for this image only and is not saved.")
            }
            .font(.footnote)
            .foregroundStyle(Theme.secondary)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    @ViewBuilder
    private var photoButtons: some View {
        PhotosPicker(selection: $pickedItem, matching: .images) {
            Label(photo == nil ? LocalizedStringKey("Add my photo") : LocalizedStringKey("Use another photo"),
                  systemImage: "person.crop.square")
        }
        if sharePhoto != nil, model.playerPhoto != nil {
            Button("Back to card photo") { sharePhoto = nil }
        }
    }

    /// Shared images have a fixed size and look the same whatever text size the phone uses.
    private var card: some View {
        Group {
            switch target {
            case .session:
                if let data = sessionData {
                    SessionShareCard(data: data, format: format, includeHeartRate: includeHeartRate, photo: shownPhoto)
                }
            case .season(let season):
                SeasonShareCard(card: seasonCard(season), format: format)
            }
        }
        .dynamicTypeSize(.large)
    }

    private func seasonCard(_ season: Season) -> PlayerCardData {
        var card = model.playerCard(for: season)
        card.photo = shownPhoto
        return card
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
            pitchDrawing: session?.analysis.pitchDrawing ?? .fullSize,
            meters: summary.meters,
            topSpeed: summary.robustTopSpeed,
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
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: "Football Buddy"))
    }
}

enum ShareStyle {
    static var background: LinearGradient {
        LinearGradient(colors: [Color(hex: 0x1C3322), Theme.pitch, Color(hex: 0x0B0E0C)], startPoint: .top, endPoint: .bottom)
    }
}

/// With a photo the player stands beside the heatmap in a story; a square has no room for both, so
/// there the photo takes the heatmap's place. The numbers stay clear of the photo.
struct SessionShareCard: View {
    let data: SessionShareData
    let format: ShareCardFormat
    let includeHeartRate: Bool
    var photo: CardPhoto?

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
                    // The card stays dark in both appearances.
                    .background(Color(hex: data.kind.activityColor.darkHex), in: RoundedRectangle(cornerRadius: 5))
                    .foregroundStyle(Theme.onAccent)
                    .accessibilityLabel(Text(verbatim: data.kind.title))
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
                        .accessibilityLabel(Text(verbatim: diaryLine(diary, spoken: true)))
                }
            }

            if story {
                if let photo {
                    HStack(alignment: .bottom, spacing: 8) {
                        PitchCanvas(heatmap: data.heatmap, orientation: .vertical, drawing: data.pitchDrawing)
                            .frame(width: 164, height: 254)
                        CardPortrait(photo: photo, wholePhotoSize: CGSize(width: 136, height: 210))
                    }
                    .frame(height: 290)
                } else {
                    PitchCanvas(heatmap: data.heatmap, orientation: .vertical, drawing: data.pitchDrawing)
                        .frame(height: 290)
                        .frame(maxWidth: .infinity)
                }
                numbers(columns: 3)
            } else {
                HStack(alignment: .top, spacing: 14) {
                    if let photo {
                        numbers(columns: 2)
                        // Takes the height left under the title, so the player stands on the bottom margin.
                        CardPortrait(photo: photo, wholePhotoSize: CGSize(width: 118, height: 170))
                            .frame(width: 124)
                    } else {
                        PitchCanvas(heatmap: data.heatmap, orientation: .vertical, drawing: data.pitchDrawing).frame(height: 170)
                        numbers(columns: 2)
                    }
                }
            }
            if story || photo == nil {
                Spacer(minLength: 0)
            }
        }
        .padding(24)
        .frame(width: format.size.width, height: format.size.height, alignment: .topLeading)
        .background(ShareStyle.background)
        .foregroundStyle(Theme.onPitch)
        .environment(\.colorScheme, .dark)
    }

    /// `spoken`: VoiceOver reads "7/10" as a fraction or a date, so it gets "Rating 7 out of 10".
    private func diaryLine(_ diary: MatchDiary, spoken: Bool = false) -> String {
        var parts = [String(localized: "Goals \(diary.goals)"), String(localized: "Assists \(diary.assists)")]
        if let rating = diary.rating {
            parts.append(spoken ? String(localized: "Rating \(rating) out of 10") : String(localized: "Rating \(rating)/10"))
        }
        return parts.joined(separator: " · ")
    }

    private func numbers(columns: Int) -> some View {
        // `name` and `spoken` are what VoiceOver says in the preview: "Top speed, 29.1 kilometres per hour".
        var items: [(value: String, label: LocalizedStringKey, name: LocalizedStringKey, spoken: String)] = [
            (value: Fmt.km(data.meters), label: "km", name: "Distance", spoken: Spoken.km(data.meters)),
            (value: Fmt.kmh(data.topSpeed), label: "top km/h", name: "Top speed", spoken: Spoken.kmh(data.topSpeed)),
            (value: "\(data.sprints)", label: "Sprints", name: "Sprints", spoken: "\(data.sprints)"),
            (value: "\(data.minutes)", label: "min", name: "Duration", spoken: Spoken.minutes(Double(data.minutes))),
        ]
        if includeHeartRate, let average = data.averageHeartRate {
            items.append((value: "\(Int(average.rounded()))", label: "avg bpm", name: "Avg heart rate", spoken: Spoken.bpm(average)))
            if let highest = data.maxHeartRate {
                items.append((value: "\(Int(highest.rounded()))", label: "max bpm", name: "Maximum heart rate",
                              spoken: Spoken.bpm(highest)))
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
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Text(item.name))
                .accessibilityValue(Text(verbatim: item.spoken))
            }
        }
    }
}

struct SeasonShareCard: View {
    let card: PlayerCardData
    let format: ShareCardFormat

    var body: some View {
        let summary = card.summary
        Group {
            if format == .story {
                VStack(spacing: 12) {
                    ShareWordmark()
                    Text("Season \(summary.season.label)").font(.system(size: 24, weight: .heavy))
                    PlayerCard(data: card)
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
                    PlayerCard(data: card)
                        .scaleEffect(0.64)
                        .frame(width: PlayerCard.size.width * 0.64, height: PlayerCard.size.height * 0.64)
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
