import AppCore
import AudioToolbox
import SwiftUI

/// Frame-by-frame view of a recorded clip, for checking or moving a detected moment (as in My Jump).
struct FrameScrubber: View {
    let url: URL
    let fps: Double
    /// Video seconds of frame 0.
    let firstTime: Double
    let frameCount: Int
    /// The frames' own video times; with them the picture is the frame the detection found even after a dropped frame.
    var times: [Double]?
    @Binding var frame: Int
    @State private var image: UIImage?

    var body: some View {
        VStack(spacing: 8) {
            ZStack {
                Color.black
                if let image {
                    Image(uiImage: image).resizable().scaledToFit()
                } else {
                    ProgressView().tint(.white)
                }
            }
            .frame(height: 300)
            .clipShape(RoundedRectangle(cornerRadius: Corner.button, style: .continuous))
            HStack(spacing: 12) {
                Button { frame = max(0, frame - 1) } label: { Image(systemName: "chevron.left").frame(width: 36, height: 36) }
                    .buttonStyle(.bordered)
                    .accessibilityLabel(Text("Previous frame"))
                Slider(value: Binding(get: { Double(frame) }, set: { frame = Int($0.rounded()) }),
                       in: 0...Double(max(1, frameCount - 1)))
                    .accessibilityLabel(Text("Frame"))
                    .accessibilityValue(Text("Frame \(frame + 1) of \(frameCount)"))
                Button { frame = min(frameCount - 1, frame + 1) } label: { Image(systemName: "chevron.right").frame(width: 36, height: 36) }
                    .buttonStyle(.bordered)
                    .accessibilityLabel(Text("Next frame"))
            }
            Text(verbatim: "\(frame + 1) / \(frameCount)").font(.caption.monospacedDigit()).foregroundStyle(Theme.secondary)
                .accessibilityHidden(true)
        }
        .task(id: frame) {
            // Asked for the middle of the frame: at its exact start, rounding the time to the image
            // generator's 1/600 s can land in the frame before (a 240 fps frame is 2.5/600 s).
            let start = times.flatMap { $0.indices.contains(frame) ? $0[frame] : nil } ?? firstTime + Double(frame) / max(1, fps)
            image = await VideoPoseReader.image(url, at: start + 0.5 / max(1, fps))
        }
    }
}

/// The phone is a few metres away: a beep each second of the countdown and when recording starts.
enum TestBeep {
    static func tick() { AudioServicesPlaySystemSound(1057) }
    static func go() { AudioServicesPlaySystemSound(1113) }
}

/// "Save video to Photos" on a review screen; the clip is copied only when the player taps it.
/// `busy` keeps the screen from deleting the clip while Photos still copies it.
struct SaveClipButton: View {
    let url: URL
    @Binding var busy: Bool
    @State private var saved = false

    var body: some View {
        let s = L10n.video
        Button {
            busy = true
            Task {
                saved = await VideoPoseReader.saveToPhotos(url)
                busy = false
            }
        } label: {
            Label { Text(verbatim: saved ? s.savedToPhotos : s.saveToPhotos) } icon: {
                Image(systemName: saved ? "checkmark.circle.fill" : "square.and.arrow.down")
            }
            .font(.footnote.weight(.semibold))
        }
        .disabled(saved || busy)
    }
}
