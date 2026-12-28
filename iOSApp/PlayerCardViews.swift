import AppCore
import CoreImage
import ImageIO
import PhotosUI
import SwiftUI
import Vision

/// What the player card draws, read from the model before rendering, so the card also works
/// inside `ImageRenderer` without an environment.
struct PlayerCardData {
    var summary: SeasonSummary
    var rating: PlayerRating
    var position: PlayingPosition?
    /// False with "I play for fun": the card then shows the numbers without any comparison.
    var comparing = true
    var club: String?
    /// The competition from Club & fixtures, printed under the club; empty when unknown.
    var competition: String?
    var name: String?
    var photo: CardPhoto?
}

/// The player's photo ready to draw: a cut-out (transparent around the person) or the whole photo.
typealias CardPhoto = (image: UIImage, isCutout: Bool)

extension PlayerPhoto {
    var cardPhoto: CardPhoto? {
        UIImage(data: image).map { (image: $0, isCutout: isCutout) }
    }
}

/// The player's own rating card: overall number and position on the left, their photo (or a
/// silhouette) on the right over mown-pitch stripes, six numbers from the watch below. Fixed dark
/// colours, so it looks the same in both appearances and in shared images.
struct PlayerCard: View {
    let data: PlayerCardData

    static let size = CGSize(width: 300, height: 460)
    private static let shape = RoundedRectangle(cornerRadius: 28, style: .continuous)
    private static let rows: [[CardAttribute]] = [[.speed, .sprints, .fastRunning], [.bursts, .stamina, .regularity]]

    var body: some View {
        let strings = PlayerCardStrings.current
        let honest = CardHonestStrings.current
        VStack(alignment: .leading, spacing: 0) {
            ZStack(alignment: .topLeading) {
                portrait
                    .frame(width: 210, height: 196)
                    .frame(maxWidth: .infinity, alignment: .trailing)
                VStack(alignment: .leading, spacing: 4) {
                    Text(data.rating.overall.map(String.init) ?? "—")
                        .font(.system(size: 58, weight: .heavy, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(Theme.accentFill)
                        .accessibilityLabel(Text("Overall"))
                        .accessibilityValue(Text(verbatim: data.rating.overall.map(String.init) ?? "—"))
                    Text(data.position.map(Self.short) ?? "—")
                        .font(.system(size: 20, weight: .heavy))
                        .accessibilityLabel(Text(verbatim: data.position?.title ?? "—"))
                    Rectangle().fill(Theme.accentFill).frame(width: 34, height: 2).padding(.vertical, 4)
                        .accessibilityHidden(true)
                    Text(data.summary.season.label).font(.caption.weight(.semibold)).opacity(0.75)
                }
                .padding(.top, 4)
            }
            .frame(height: 196)

            VStack(alignment: .leading, spacing: 2) {
                if let name = data.name, !name.isEmpty {
                    Text(name)
                        .font(.system(size: 22, weight: .heavy))
                        .textCase(.uppercase)
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                }
                if let club = data.club, !club.isEmpty {
                    Text(club)
                        .font(.caption2.weight(.semibold))
                        .textCase(.uppercase)
                        .kerning(0.8)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                        .opacity(0.7)
                }
                if let competition = data.competition?.trimmingCharacters(in: .whitespaces), !competition.isEmpty {
                    Text(competition)
                        .font(.caption2.weight(.medium))
                        .kerning(0.4)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                        .opacity(0.55)
                }
            }
            .padding(.top, 4)

            Spacer(minLength: 6)
            Rectangle().fill(Theme.accentFill.opacity(0.45)).frame(height: 1)
            Grid(alignment: .leading, horizontalSpacing: 8, verticalSpacing: 10) {
                ForEach(0..<Self.rows.count, id: \.self) { row in
                    GridRow {
                        ForEach(Self.rows[row], id: \.self) { attribute in
                            stat(strings.cardText(data.rating, attribute), strings.name(attribute),
                                 band: data.rating.score(attribute)?.rangeBand.map { honest.bandShort($0) })
                                .accessibilityElement(children: .ignore)
                                .accessibilityLabel(Text(verbatim: strings.name(attribute)))
                                .accessibilityValue(Text(verbatim: spokenStat(attribute)))
                        }
                    }
                }
            }
            .padding(.vertical, 8)
            Rectangle().fill(Theme.accentFill.opacity(0.45)).frame(height: 1)
            HStack {
                Text("Matches \(data.summary.matches) · \(Int(data.summary.matchMinutes.rounded())) min")
                    .font(.caption.weight(.semibold))
                    .opacity(0.75)
                Spacer()
                if data.rating.isProvisional {
                    (Text("Provisional") + Text(verbatim: " · \(MatchRecordStrings.current.matchesCount(data.rating.matches))"))
                        .font(.caption2.weight(.heavy))
                        .textCase(.uppercase)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .overlay(Capsule().strokeBorder(Theme.accentFill.opacity(0.7)))
                }
            }
            .padding(.top, 6)
        }
        .padding(18)
        .frame(width: Self.size.width, height: Self.size.height, alignment: .topLeading)
        .background(background)
        .clipShape(Self.shape)
        .overlay(Self.shape.strokeBorder(Theme.accentFill.opacity(0.7), lineWidth: 1.5))
        .foregroundStyle(Theme.onPitch)
        .environment(\.colorScheme, .dark)
        // A fixed 300 × 460 design that is also shared as an image: larger text would not fit in it.
        .dynamicTypeSize(...DynamicTypeSize.large)
        .accessibilityElement(children: .combine)
    }

    private func spokenStat(_ attribute: CardAttribute) -> String {
        Self.spokenStat(data.rating, attribute)
    }

    /// "23 per 90 minutes" for "23/90", the scored 1–99 number as it is, a banded number with its band in words.
    static func spokenStat(_ rating: PlayerRating, _ attribute: CardAttribute) -> String {
        if let card = rating.value(attribute) { return "\(card)" }
        guard let score = rating.score(attribute) else { return "—" }
        if let spoken = CardHonestStrings.current.spoken(score) { return spoken }
        switch attribute {
        case .regularity: return String(localized: "\(Fmt.number(score.value, digits: 1)) per week")
        case .bursts: return String(localized: "\(Fmt.number(score.value, digits: 0)) per 90 minutes")
        default: return PlayerCardStrings.current.cardText(rating, attribute) ?? "—"
        }
    }

    @ViewBuilder
    private var portrait: some View {
        if let photo = data.photo {
            // Narrower than the silhouette's frame, so a wide cut-out stops short of the overall number.
            CardPortrait(photo: photo, wholePhotoSize: CGSize(width: 156, height: 186))
                .frame(width: 184)
                .frame(maxWidth: .infinity, alignment: .trailing)
        } else {
            Image(systemName: "figure.soccer")
                .resizable()
                .scaledToFit()
                .padding(.vertical, 18)
                .padding(.leading, 40)
                .foregroundStyle(Theme.heat.opacity(0.85))
                .accessibilityHidden(true)
        }
    }

    /// Mown stripes and a centre-circle arc: the pitch the card comes from.
    private var background: some View {
        ZStack {
            LinearGradient(colors: [Color(hex: 0x2A4A2F), Theme.pitch, Color(hex: 0x0B0E0C)],
                           startPoint: .topLeading, endPoint: .bottomTrailing)
            Canvas { context, size in
                let stripe = size.width / 7
                for i in stride(from: -4, to: 12, by: 2) {
                    var path = Path()
                    let x = CGFloat(i) * stripe
                    path.move(to: CGPoint(x: x, y: 0))
                    path.addLine(to: CGPoint(x: x + stripe, y: 0))
                    path.addLine(to: CGPoint(x: x + stripe + size.height * 0.36, y: size.height))
                    path.addLine(to: CGPoint(x: x + size.height * 0.36, y: size.height))
                    path.closeSubpath()
                    context.fill(path, with: .color(.white.opacity(0.035)))
                }
                let circle = Path(ellipseIn: CGRect(x: size.width * 0.38, y: -size.width * 0.1, width: size.width * 0.8, height: size.width * 0.8))
                context.stroke(circle, with: .color(.white.opacity(0.08)), lineWidth: 1.5)
            }
            LinearGradient(colors: [.clear, .black.opacity(0.55)], startPoint: .center, endPoint: .bottom)
        }
    }

    /// A scored attribute prints its 1–99 number; a banded one its metres with the band in words; an unscored one its
    /// value with a unit ("23/90").
    private func stat(_ value: String?, _ label: String, band: String? = nil) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(value ?? "—")
                .font(.system(size: (value?.count ?? 0) > 3 ? 18 : 24, weight: .heavy, design: .rounded))
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .frame(height: 29, alignment: .bottomLeading)
            // One long word ("Przyspieszenia", "Beschleunigungen") was hyphenated mid-word over two lines; it
            // shrinks on one line instead. Two words still take two lines.
            let oneWord = !label.contains(" ")
            Text(label)
                .font(.caption2.weight(.semibold))
                .textCase(.uppercase)
                .lineLimit(oneWord ? 1 : 2)
                .minimumScaleFactor(oneWord ? 0.6 : 0.85)
                .fixedSize(horizontal: false, vertical: true)
                .opacity(0.7)
            if let band {
                Text(band)
                    .font(.caption2.weight(.heavy))
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    .foregroundStyle(Theme.accentFill)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    static func short(_ position: PlayingPosition) -> String {
        switch position {
        case .goalkeeper: String(localized: "GK")
        case .defender: String(localized: "DEF")
        case .midfielder: String(localized: "MID")
        case .forward: String(localized: "FWD")
        }
    }
}

/// The player's photo the way the cards draw it: a cut-out stands on the bottom edge with a shadow,
/// a photo kept whole sits in a rounded frame that fades out at the bottom.
struct CardPortrait: View {
    let photo: CardPhoto
    /// The frame of a whole photo; a cut-out fits into all the space it is given.
    let wholePhotoSize: CGSize

    var body: some View {
        Group {
            if photo.isCutout {
                Image(uiImage: photo.image)
                    .resizable()
                    .scaledToFit()
                    .shadow(color: .black.opacity(0.45), radius: 10, y: 6)
            } else {
                Image(uiImage: photo.image)
                    .resizable()
                    .scaledToFill()
                    .frame(width: wholePhotoSize.width, height: wholePhotoSize.height)
                    .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(Theme.accentFill.opacity(0.5)))
                    .mask(LinearGradient(colors: [.black, .black, .black.opacity(0)], startPoint: .top, endPoint: .bottom))
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
        .accessibilityHidden(true)
    }
}

/// "Cutting out the background…" while `PlayerPhotoProcessor` works on a picked photo.
struct PhotoProcessingRow: View {
    var body: some View {
        HStack(spacing: 10) {
            ProgressView()
            Text("Cutting out the background…").foregroundStyle(Theme.secondary)
        }
    }
}

extension View {
    /// Loads the photo picked into `item`, cuts the player out (`PlayerPhotoProcessor`) and hands the
    /// result to `perform`; `processing` is true meanwhile and `item` is cleared afterwards.
    func loadsPlayerPhoto(_ item: Binding<PhotosPickerItem?>, processing: Binding<Bool>,
                          perform: @escaping @MainActor (PlayerPhoto) -> Void) -> some View {
        onChange(of: item.wrappedValue) { _, picked in
            guard let picked else { return }
            Task { @MainActor in
                processing.wrappedValue = true
                defer {
                    processing.wrappedValue = false
                    item.wrappedValue = nil
                }
                guard let data = try? await picked.loadTransferable(type: Data.self),
                      let photo = await PlayerPhotoProcessor.process(data) else { return }
                perform(photo)
            }
        }
    }
}

/// Photo, name and an explanation of every number.
struct PlayerCardEditor: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @State private var pickedItem: PhotosPickerItem?
    @State private var processing = false
    @State private var noPersonFound = false
    @State private var name = ""

    var body: some View {
        let card = model.currentPlayerCard
        let strings = PlayerCardStrings.current
        let honest = CardHonestStrings.current
        NavigationStack {
            List {
                Section {
                    PlayerCard(data: card)
                        .frame(maxWidth: .infinity)
                        .listRowBackground(Color.clear)
                }
                if model.allows(.season) {
                    Section {
                        RunningTrendsContent()
                    } header: {
                        Text(honest.developmentTitle)
                    }
                }
                Section {
                    PhotosPicker(selection: $pickedItem, matching: .images) {
                        Label(model.playerPhoto == nil ? LocalizedStringKey("Choose photo") : LocalizedStringKey("Change photo"),
                              systemImage: "person.crop.square")
                    }
                    if processing {
                        PhotoProcessingRow()
                    }
                    if model.playerPhoto != nil {
                        Button("Remove photo", role: .destructive) {
                            noPersonFound = false
                            model.removePlayerPhotoWithUndo()
                        }
                    }
                } header: {
                    Text("Photo")
                } footer: {
                    VStack(alignment: .leading, spacing: 6) {
                        if noPersonFound { Text(strings.photoNoPerson) }
                        Text(strings.photoPrivacy)
                    }
                }
                Section {
                    NavigationLink {
                        LevelsView()
                    } label: {
                        Label(LevelStrings.current.openLevels, systemImage: "chart.bar.xaxis")
                    }
                }
                Section {
                    TextField("Name on card", text: $name)
                        .textInputAutocapitalization(.words)
                        .onSubmit(saveName)
                } header: {
                    Text("Name on card")
                }
                Section {
                    ForEach(CardAttribute.allCases, id: \.self) { attribute in
                        HStack(alignment: .firstTextBaseline, spacing: 12) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(strings.name(attribute)).font(.subheadline.weight(.semibold))
                                if let t = card.rating.score(attribute)?.tScore {
                                    Text(strings.tScore(Int(t.rounded()))).font(.footnote.weight(.semibold)).foregroundStyle(Theme.secondary)
                                }
                                if let score = card.rating.score(attribute), let band = score.rangeBand {
                                    Text(honest.bandPhrase(band)).font(.footnote.weight(.semibold)).foregroundStyle(Theme.secondary)
                                }
                                if let score = card.rating.score(attribute), score.z != nil,
                                   let range = score.range ?? CardReferences.range(attribute, position: card.position) {
                                    Text(honest.rangeText(attribute, range)).font(.footnote).foregroundStyle(Theme.secondary)
                                }
                            }
                            Spacer()
                            Text(strings.cardText(card.rating, attribute) ?? "—")
                                .font(.title3.weight(.heavy))
                                .monospacedDigit()
                                .accessibilityLabel(Text(verbatim: PlayerCard.spokenStat(card.rating, attribute)))
                        }
                        .accessibilityElement(children: .combine)
                    }
                } header: {
                    SettingsHeader(String(localized: "How the numbers work"), numberNotes(card))
                } footer: {
                    VStack(alignment: .leading, spacing: 6) {
                        if !card.comparing {
                            Text(honest.funNote)
                        } else if card.position == .goalkeeper {
                            Text(strings.goalkeeperNote)
                        } else if card.rating.comparison == .noWomensReference {
                            Text(ValuesStrings.current.noReference)
                        } else if card.rating.comparison == .noComparableMatches {
                            Text(honest.noComparableNote)
                        } else {
                            Text(strings.reference(for: card.position))
                        }
                        if card.rating.scores.keys.allSatisfy({ $0 == .regularity }) {
                            Text(strings.notEnoughData)
                        } else if let note = card.rating.provisionalNote(strings) {
                            Text(note)
                        }
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(Theme.background)
            .navigationTitle("Player card")
            .navigationBarTitleDisplayMode(.inline)
            .undoBar()
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") {
                        saveName()
                        dismiss()
                    }
                }
            }
            .onAppear { name = model.settings.cardName ?? "" }
            .onDisappear(perform: saveName)
            .loadsPlayerPhoto($pickedItem, processing: $processing) { photo in
                noPersonFound = !photo.isCutout
                model.setPlayerPhoto(photo)
            }
        }
    }

    private func numberNotes(_ card: PlayerCardData) -> [String] {
        let strings = PlayerCardStrings.current
        var lines: [String] = []
        for attribute in CardAttribute.allCases {
            lines.append(strings.name(attribute) + ". " + strings.explanation(attribute, values: model.settings.referenceValues))
        }
        if card.comparing && card.position != .goalkeeper && card.rating.comparison == .compared {
            lines += [strings.scaleNote, strings.overallNote, CardHonestStrings.current.whyBands]
        }
        return lines
    }

    private func saveName() {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let value: String? = trimmed.isEmpty ? nil : String(trimmed.prefix(24))
        if value != model.settings.cardName {
            model.updateWithoutReindex { $0.cardName = value }
        }
    }
}

/// Cuts the player out of the picked photo with Vision's subject lifting
/// (`VNGenerateForegroundInstanceMaskRequest`, iOS 17), or keeps the photo as it is when nothing
/// stands out (also in the Simulator, which may not run the model).
enum PlayerPhotoProcessor {
    static let maxSide: CGFloat = 1200

    static func process(_ data: Data) async -> PlayerPhoto? {
        await Task.detached(priority: .userInitiated) { processNow(data) }.value
    }

    static func processNow(_ data: Data) -> PlayerPhoto? {
        guard let cg = downscaled(data) else { return nil }
        if let cutout = cutOut(cg) {
            return PlayerPhoto(image: cutout, isCutout: true)
        }
        return UIImage(cgImage: cg).jpegData(compressionQuality: 0.85).map { PlayerPhoto(image: $0, isCutout: false) }
    }

    /// PNG of the foreground instances cropped to their extent, transparent elsewhere.
    static func cutOut(_ image: CGImage) -> Data? {
        let request = VNGenerateForegroundInstanceMaskRequest()
        let handler = VNImageRequestHandler(cgImage: image, options: [:])
        do {
            try handler.perform([request])
            guard let result = request.results?.first, !result.allInstances.isEmpty else { return nil }
            let buffer = try result.generateMaskedImage(ofInstances: result.allInstances, from: handler,
                                                        croppedToInstancesExtent: true)
            let masked = CIImage(cvPixelBuffer: buffer)
            guard let output = CIContext().createCGImage(masked, from: masked.extent) else { return nil }
            return UIImage(cgImage: output).pngData()
        } catch {
            return nil
        }
    }

    /// Upright (its EXIF orientation applied) and at most `maxSide` pixels on the long side; keeps the file
    /// and the mask small. Decoded straight at that size, so a 48 MP photo or a panorama never needs its
    /// full-size bitmap (about 190 MB) in memory.
    static func downscaled(_ data: Data) -> CGImage? {
        guard let source = CGImageSourceCreateWithData(data as CFData, [kCGImageSourceShouldCache: false] as CFDictionary) else {
            return nil
        }
        let options = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceShouldCacheImmediately: true,
            kCGImageSourceThumbnailMaxPixelSize: maxSide,
        ] as CFDictionary
        return CGImageSourceCreateThumbnailAtIndex(source, 0, options)
    }
}

/// The card photo as one file in Application Support; part of backups, never synced or shared.
enum PlayerPhotoStore {
    static var url: URL {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("PlayerCard", isDirectory: true)
            .appendingPathComponent("photo.bin")
    }

    static func load() -> PlayerPhoto? {
        (try? Data(contentsOf: url)).flatMap(PlayerPhoto.decode)
    }

    static func save(_ photo: PlayerPhoto?) {
        guard let photo else {
            try? FileManager.default.removeItem(at: url)
            return
        }
        try? FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try? photo.encoded().write(to: url, options: [.atomic, .completeFileProtection])
    }
}
