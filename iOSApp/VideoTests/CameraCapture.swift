import AppCore
import AVFoundation
import Observation
import SwiftUI
import UIKit

/// Slow-motion capture for the camera tests: a back camera at the highest frame rate it offers up
/// to 240 fps, 1080p or less, no audio (so no microphone permission). The jump uses the wide camera;
/// the sprint prefers the camera with the widest view that still films 120 fps or more, so the phone
/// can stand closer to the lane. The movie goes to a temporary file the test deletes after the analysis.
@Observable
final class HighSpeedCamera: NSObject, AVCaptureFileOutputRecordingDelegate {
    enum Status: Equatable {
        case idle, denied, unavailable, ready, recording
    }

    static let maxFPS = 240.0

    private(set) var status: Status = .idle
    private(set) var fps = 0.0
    /// Horizontal field of view of the chosen format, degrees; the sprint setup turns it into a distance.
    private(set) var fieldOfView = 0.0
    /// The phone's clock when the movie's first second started (to within the callback delay).
    private(set) var recordingStart: Date?

    @ObservationIgnored let session = AVCaptureSession()
    @ObservationIgnored private let output = AVCaptureMovieFileOutput()
    @ObservationIgnored private var device: AVCaptureDevice?
    @ObservationIgnored private let queue = DispatchQueue(label: "com.martin.footballbuddy.camera")
    @ObservationIgnored private var rotation: AVCaptureDevice.RotationCoordinator?
    @ObservationIgnored private var rotationObservation: NSKeyValueObservation?
    @ObservationIgnored private var finished: ((URL?) -> Void)?
    /// The screen was closed: a movie still being written is deleted, and no recording starts any more.
    @ObservationIgnored private var closed = false

    @MainActor
    func prepare(widestView: Bool) async {
        guard status == .idle else { return }
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            break
        case .notDetermined:
            guard await AVCaptureDevice.requestAccess(for: .video) else {
                status = .denied
                return
            }
        default:
            status = .denied
            return
        }
        guard let chosen = Self.camera(widestView: widestView) else {
            status = .unavailable
            return
        }
        let device = chosen.device, format = chosen.format, rate = chosen.rate
        do {
            session.beginConfiguration()
            session.sessionPreset = .inputPriority
            let input = try AVCaptureDeviceInput(device: device)
            if session.canAddInput(input) { session.addInput(input) }
            if session.canAddOutput(output) { session.addOutput(output) }
            session.commitConfiguration()
            try device.lockForConfiguration()
            device.activeFormat = format
            let duration = Self.frameDuration(format, rate: rate)
            device.activeVideoMinFrameDuration = duration
            device.activeVideoMaxFrameDuration = duration
            device.unlockForConfiguration()
        } catch {
            status = .unavailable
            return
        }
        self.device = device
        fps = rate
        fieldOfView = Double(format.videoFieldOfView)
        let session = session
        queue.async { session.startRunning() }
        status = .ready
    }

    static func camera(widestView: Bool) -> (device: AVCaptureDevice, format: AVCaptureDevice.Format, rate: Double)? {
        let types: [AVCaptureDevice.DeviceType] = widestView ? [.builtInUltraWideCamera, .builtInWideAngleCamera] : [.builtInWideAngleCamera]
        let options = types.compactMap { type -> (device: AVCaptureDevice, format: AVCaptureDevice.Format, rate: Double)? in
            guard let device = AVCaptureDevice.default(type, for: .video, position: .back), let best = fastestFormat(device) else { return nil }
            return (device, best.0, best.1)
        }
        if widestView, let wide = options.filter({ $0.rate >= 120 }).max(by: { $0.format.videoFieldOfView < $1.format.videoFieldOfView }) {
            return wide
        }
        return options.max { $0.rate < $1.rate }
    }

    /// The format with the highest frame rate up to 240 fps, then the most pixels up to 1080p.
    static func fastestFormat(_ device: AVCaptureDevice) -> (AVCaptureDevice.Format, Double)? {
        var best: (format: AVCaptureDevice.Format, rate: Double, pixels: Int)?
        for format in device.formats {
            let size = CMVideoFormatDescriptionGetDimensions(format.formatDescription)
            guard size.width <= 1920, size.height <= 1080 else { continue }
            let rate = min(maxFPS, format.videoSupportedFrameRateRanges.map(\.maxFrameRate).max() ?? 0)
            let pixels = Int(size.width) * Int(size.height)
            if let current = best, rate < current.rate || (rate == current.rate && pixels <= current.pixels) { continue }
            best = (format, rate, pixels)
        }
        guard let best, best.rate > 0 else { return nil }
        return (best.format, best.rate)
    }

    private static func frameDuration(_ format: AVCaptureDevice.Format, rate: Double) -> CMTime {
        guard let range = format.videoSupportedFrameRateRanges.max(by: { $0.maxFrameRate < $1.maxFrameRate }) else {
            return CMTime(value: 1, timescale: 30)
        }
        return range.maxFrameRate > rate ? CMTime(value: 1, timescale: CMTimeScale(rate.rounded())) : range.minFrameDuration
    }

    /// Keeps the preview level whichever way the phone is held (the app's UI stays portrait).
    func attach(_ layer: AVCaptureVideoPreviewLayer) {
        guard let device else { return }
        let coordinator = AVCaptureDevice.RotationCoordinator(device: device, previewLayer: layer)
        rotation = coordinator
        rotationObservation = coordinator.observe(\.videoRotationAngleForHorizonLevelPreview, options: [.initial, .new]) { [weak layer] coordinator, _ in
            let angle = coordinator.videoRotationAngleForHorizonLevelPreview
            DispatchQueue.main.async {
                guard let connection = layer?.connection, connection.isVideoRotationAngleSupported(angle) else { return }
                connection.videoRotationAngle = angle
            }
        }
    }

    func startRecording(maxSeconds: Double, completion: @escaping (URL?) -> Void) {
        guard status == .ready, !closed else { return }
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("\(TemporaryExports.cameraClipPrefix)\(UUID().uuidString).mov")
        if let connection = output.connection(with: .video), let angle = rotation?.videoRotationAngleForHorizonLevelCapture,
           connection.isVideoRotationAngleSupported(angle) {
            connection.videoRotationAngle = angle
        }
        output.maxRecordedDuration = CMTime(seconds: maxSeconds, preferredTimescale: 600)
        finished = completion
        recordingStart = nil
        status = .recording
        let output = output
        queue.async { output.startRecording(to: url, recordingDelegate: self) }
    }

    func stopRecording() {
        let output = output
        queue.async { output.stopRecording() }
    }

    func shutDown() {
        closed = true
        finished = nil
        let session = session, output = output
        queue.async {
            if output.isRecording { output.stopRecording() }
            session.stopRunning()
        }
        rotationObservation = nil
    }

    func fileOutput(_ output: AVCaptureFileOutput, didStartRecordingTo fileURL: URL, from connections: [AVCaptureConnection]) {
        let now = Date()
        DispatchQueue.main.async { self.recordingStart = now }
    }

    func fileOutput(_ output: AVCaptureFileOutput, didFinishRecordingTo outputFileURL: URL, from connections: [AVCaptureConnection],
                    error: Error?) {
        // Reaching the maximum duration reports an error although the movie is complete.
        var complete = error == nil
        if let error = error as NSError?, let flag = error.userInfo[AVErrorRecordingSuccessfullyFinishedKey] as? Bool {
            complete = flag
        }
        DispatchQueue.main.async {
            self.status = .ready
            if self.recordingStart == nil { self.recordingStart = Date() }
            let callback = self.finished
            self.finished = nil
            if !complete || self.closed { try? FileManager.default.removeItem(at: outputFileURL) }
            callback?(complete ? outputFileURL : nil)
        }
    }
}

/// The live camera picture.
struct CameraPreview: UIViewRepresentable {
    let camera: HighSpeedCamera

    func makeUIView(context: Context) -> PreviewView {
        let view = PreviewView()
        view.previewLayer.session = camera.session
        view.previewLayer.videoGravity = .resizeAspect
        camera.attach(view.previewLayer)
        return view
    }

    func updateUIView(_ uiView: PreviewView, context: Context) {}

    final class PreviewView: UIView {
        override class var layerClass: AnyClass { AVCaptureVideoPreviewLayer.self }
        var previewLayer: AVCaptureVideoPreviewLayer { layer as! AVCaptureVideoPreviewLayer }
    }
}

/// Shown instead of the camera when it cannot run: no permission, no camera (simulator), or demo mode.
struct CameraUnavailableView: View {
    let denied: Bool

    var body: some View {
        let s = L10n.video
        VStack(spacing: 14) {
            Image(systemName: denied ? "video.slash" : "video")
                .font(.largeTitle)
                .foregroundStyle(Theme.secondary)
                .accessibilityHidden(true)
            Text(verbatim: denied ? s.cameraDenied : s.cameraUnavailable)
                .multilineTextAlignment(.center)
            if denied, let url = URL(string: UIApplication.openSettingsURLString) {
                Link(destination: url) { Text(verbatim: s.openSettings).bold() }
            }
        }
        .padding(24)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
