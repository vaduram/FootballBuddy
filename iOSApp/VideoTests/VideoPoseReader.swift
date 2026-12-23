import AppCore
import AVFoundation
import CoreImage
import Photos
import UIKit
import Vision

/// One person's body joints in one frame, in pixels of the upright picture (y down).
struct BodyPoints {
    var joints: [VNHumanBodyPoseObservation.JointName: CGPoint]
    var confidence: [VNHumanBodyPoseObservation.JointName: Float] = [:]

    private static let poseJoints: [(VNHumanBodyPoseObservation.JointName, PoseJoint)] = [
        (.neck, .neck), (.root, .root), (.leftShoulder, .leftShoulder), (.rightShoulder, .rightShoulder),
        (.leftHip, .leftHip), (.rightHip, .rightHip), (.leftKnee, .leftKnee), (.rightKnee, .rightKnee),
        (.leftAnkle, .leftAnkle), (.rightAnkle, .rightAnkle),
    ]

    private func mid(_ a: VNHumanBodyPoseObservation.JointName, _ b: VNHumanBodyPoseObservation.JointName) -> CGPoint? {
        switch (joints[a], joints[b]) {
        case let (p?, q?): CGPoint(x: (p.x + q.x) / 2, y: (p.y + q.y) / 2)
        case let (p?, nil): p
        case let (nil, q?): q
        default: nil
        }
    }

    /// The hip centre: Vision's root joint, else the middle of the hips. The torso point gates use.
    var torso: CGPoint? { joints[.root] ?? mid(.leftHip, .rightHip) ?? joints[.neck] }
    var ankles: CGPoint? { mid(.leftAnkle, .rightAnkle) }
    var hips: CGPoint? { joints[.root] ?? mid(.leftHip, .rightHip) }

    var wristGap: Double? {
        guard let l = joints[.leftWrist], let r = joints[.rightWrist] else { return nil }
        return Double(hypot(l.x - r.x, l.y - r.y))
    }

    /// The joints the technique hints use; the hip centre falls back to the middle of the hips.
    func poseSample(time: Double) -> PoseSample {
        var out: [PoseJoint: PosePoint] = [:]
        for (name, joint) in Self.poseJoints {
            guard let p = joints[name] else { continue }
            out[joint] = PosePoint(x: Double(p.x), y: Double(p.y), confidence: Double(confidence[name] ?? 0))
        }
        if out[.root] == nil, let hips = mid(.leftHip, .rightHip) {
            let score = [confidence[.leftHip], confidence[.rightHip]].compactMap { $0 }.min() ?? 0
            out[.root] = PosePoint(x: Double(hips.x), y: Double(hips.y), confidence: Double(score))
        }
        return PoseSample(time: time, joints: out)
    }
}

struct PoseFrame {
    /// Seconds on the video's clock.
    var time: Double
    var people: [BodyPoints]
}

struct VideoInfo {
    var fps: Double
    /// The upright picture.
    var size: CGSize
    var duration: Double
    var orientation: CGImagePropertyOrientation
}

enum VideoPoseReaderError: Error {
    case noVideoTrack, unreadable
}

/// Reads a recorded test on the phone (Vision body pose, `VNDetectHumanBodyPoseRequest`); nothing leaves the device.
enum VideoPoseReader {
    static let minimumConfidence: Float = 0.3

    static func info(_ url: URL) async throws -> VideoInfo {
        let asset = AVURLAsset(url: url)
        guard let track = try await asset.loadTracks(withMediaType: .video).first else { throw VideoPoseReaderError.noVideoTrack }
        let (rate, natural, transform) = try await track.load(.nominalFrameRate, .naturalSize, .preferredTransform)
        let duration = try await asset.load(.duration)
        let (orientation, swapped) = orientation(of: transform)
        let size = swapped ? CGSize(width: natural.height, height: natural.width) : natural
        return VideoInfo(fps: Double(rate), size: size, duration: duration.seconds, orientation: orientation)
    }

    static func orientation(of t: CGAffineTransform) -> (CGImagePropertyOrientation, Bool) {
        let angle = atan2(Double(t.b), Double(t.a))
        if abs(angle - .pi / 2) < 0.1 { return (.right, true) }
        if abs(angle + .pi / 2) < 0.1 { return (.left, true) }
        if abs(abs(angle) - .pi) < 0.1 { return (.down, false) }
        return (.up, false)
    }

    /// Changed pixels per column of the lane band about 15 times a second, each frame compared with
    /// the one about 0.1 s before (`LaneMotion`).
    static func laneMotion(_ url: URL, info: VideoInfo, band: LaneBand) async throws -> [LaneMotion.Sample] {
        let asset = AVURLAsset(url: url)
        guard let track = try await asset.loadTracks(withMediaType: .video).first else { throw VideoPoseReaderError.noVideoTrack }
        return try await Task.detached(priority: .userInitiated) {
            let reader = try AVAssetReader(asset: asset)
            let output = AVAssetReaderTrackOutput(track: track, outputSettings: [
                kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_420YpCbCr8BiPlanarFullRange,
            ])
            output.alwaysCopiesSampleData = false
            guard reader.canAdd(output) else { throw VideoPoseReaderError.unreadable }
            reader.add(output)
            guard reader.startReading() else { throw VideoPoseReaderError.unreadable }
            let rotation: FrameRotation = switch info.orientation {
            case .right: .clockwise
            case .left: .counterClockwise
            case .down: .half
            default: .none
            }
            let every = max(1, Int((info.fps / 15).rounded()))
            let gap = max(1, Int((info.fps * 0.1).rounded()))
            var earlier: [Int: (time: Double, band: [UInt8])] = [:]
            var samples: [LaneMotion.Sample] = []
            var index = 0
            var reading = true
            while reading {
                autoreleasepool {
                    guard let sample = output.copyNextSampleBuffer() else {
                        reading = false
                        return
                    }
                    defer { index += 1 }
                    if Task.isCancelled {
                        reader.cancelReading()
                        reading = false
                        return
                    }
                    let isCurrent = index % every == 0 && index >= gap
                    let isEarlier = (index + gap) % every == 0
                    guard isCurrent || isEarlier, let pixels = CMSampleBufferGetImageBuffer(sample),
                          CVPixelBufferLockBaseAddress(pixels, .readOnly) == kCVReturnSuccess else { return }
                    defer { CVPixelBufferUnlockBaseAddress(pixels, .readOnly) }
                    guard let base = CVPixelBufferGetBaseAddressOfPlane(pixels, 0) else { return }
                    let gray = band.sample(luma: base.assumingMemoryBound(to: UInt8.self),
                                           width: CVPixelBufferGetWidthOfPlane(pixels, 0),
                                           height: CVPixelBufferGetHeightOfPlane(pixels, 0),
                                           bytesPerRow: CVPixelBufferGetBytesPerRowOfPlane(pixels, 0), rotation: rotation)
                    let time = CMSampleBufferGetPresentationTimeStamp(sample).seconds
                    if isCurrent, let before = earlier.removeValue(forKey: index - gap) {
                        samples.append(LaneMotion.Sample(time: (time + before.time) / 2,
                                                         columns: LaneBand.changedColumns(gray, before.band, columns: band.columns)))
                    }
                    if isEarlier { earlier[index] = (time, gray) }
                }
            }
            return samples
        }.value
    }

    /// When the clip was filmed, from its metadata.
    static func recordingDate(_ url: URL) async -> Date? {
        guard let item = try? await AVURLAsset(url: url).load(.creationDate) else { return nil }
        return try? await item.load(.dateValue)
    }

    /// Body poses of every `stride`-th frame in `range` (the whole movie without one). With `follow`,
    /// each frame is searched in a square of `cropSide` pixels around the person last found nearest to
    /// the previous point (starting at `follow`): a runner 20–30 m away is only about 100 px tall in
    /// 1080p, too small for a full-frame search. A frame where the crop finds nobody is searched whole.
    /// With `focus` the square is instead around the point it gives for the frame's time.
    static func poses(_ url: URL, info: VideoInfo, range: ClosedRange<Double>? = nil, stride: Int = 1,
                      follow: CGPoint? = nil, focus: (@Sendable (Double) -> CGPoint)? = nil, cropSide: CGFloat = 0,
                      progress: @escaping @Sendable (Double) -> Void = { _ in }) async throws -> [PoseFrame] {
        let asset = AVURLAsset(url: url)
        guard let track = try await asset.loadTracks(withMediaType: .video).first else { throw VideoPoseReaderError.noVideoTrack }
        return try await Task.detached(priority: .userInitiated) {
            let reader = try AVAssetReader(asset: asset)
            let output = AVAssetReaderTrackOutput(track: track, outputSettings: [
                kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA,
            ])
            output.alwaysCopiesSampleData = false
            guard reader.canAdd(output) else { throw VideoPoseReaderError.unreadable }
            reader.add(output)
            if let range {
                let start = max(0, range.lowerBound)
                reader.timeRange = CMTimeRange(start: CMTime(seconds: start, preferredTimescale: 600),
                                               duration: CMTime(seconds: max(0.1, range.upperBound - start), preferredTimescale: 600))
            }
            guard reader.startReading() else { throw VideoPoseReaderError.unreadable }
            let span = max(0.1, (range.map { $0.upperBound - max(0, $0.lowerBound) } ?? info.duration))
            let first = range.map { max(0, $0.lowerBound) } ?? 0
            var frames: [PoseFrame] = []
            var index = 0
            var last = follow
            let context = CIContext()
            var reading = true
            while reading {
                // A pool per frame: without it the autoreleased objects of the decoder and Vision stay
                // alive until the whole clip is read, and a jump is 960 frames of 1080p.
                autoreleasepool {
                    guard let sample = output.copyNextSampleBuffer() else {
                        reading = false
                        return
                    }
                    defer { index += 1 }
                    if Task.isCancelled {
                        reader.cancelReading()
                        reading = false
                        return
                    }
                    guard index % max(1, stride) == 0, let pixels = CMSampleBufferGetImageBuffer(sample) else { return }
                    let time = CMSampleBufferGetPresentationTimeStamp(sample).seconds
                    var found: [BodyPoints] = []
                    if let point = focus?(time) ?? last, cropSide > 0 {
                        found = people(in: pixels, info: info, crop: square(around: point, side: cropSide, in: info.size), context: context)
                    }
                    if found.isEmpty { found = people(in: pixels, info: info) }
                    if let point = last ?? found.first?.torso,
                       let nearest = found.compactMap(\.torso).min(by: { distance($0, point) < distance($1, point) }) {
                        last = nearest
                    }
                    frames.append(PoseFrame(time: time, people: found))
                    if index % 30 == 0 { progress(min(1, (time - first) / span)) }
                }
            }
            return frames
        }.value
    }

    private static func people(in pixels: CVPixelBuffer, info: VideoInfo) -> [BodyPoints] {
        let handler = VNImageRequestHandler(cvPixelBuffer: pixels, orientation: info.orientation, options: [:])
        return detect(handler, frame: CGRect(origin: .zero, size: info.size))
    }

    /// `crop` in upright pixels (y down); the image is turned upright and cut before Vision sees it.
    private static func people(in pixels: CVPixelBuffer, info: VideoInfo, crop: CGRect, context: CIContext) -> [BodyPoints] {
        let upright = CIImage(cvPixelBuffer: pixels).oriented(info.orientation)
        let origin = upright.extent.origin
        // Core Image counts y from the bottom.
        let rect = CGRect(x: origin.x + crop.minX, y: origin.y + info.size.height - crop.maxY, width: crop.width, height: crop.height)
        let cut = upright.cropped(to: rect).transformed(by: CGAffineTransform(translationX: -rect.minX, y: -rect.minY))
        let handler = VNImageRequestHandler(ciImage: cut, orientation: .up, options: [.ciContext: context])
        return detect(handler, frame: crop)
    }

    /// Runs the body-pose request; points come back in upright full-picture pixels, `frame` being
    /// where the analysed picture sits in it.
    private static func detect(_ handler: VNImageRequestHandler, frame: CGRect) -> [BodyPoints] {
        let request = VNDetectHumanBodyPoseRequest()
        guard (try? handler.perform([request])) != nil, let observations = request.results else { return [] }
        return observations.compactMap { observation in
            guard let points = try? observation.recognizedPoints(.all) else { return nil }
            var joints: [VNHumanBodyPoseObservation.JointName: CGPoint] = [:]
            var confidence: [VNHumanBodyPoseObservation.JointName: Float] = [:]
            for (name, point) in points where point.confidence >= minimumConfidence {
                // Vision: normalised, origin bottom left.
                joints[name] = CGPoint(x: frame.minX + point.location.x * frame.width,
                                       y: frame.minY + (1 - point.location.y) * frame.height)
                confidence[name] = point.confidence
            }
            return joints.isEmpty ? nil : BodyPoints(joints: joints, confidence: confidence)
        }
    }

    private static func square(around point: CGPoint, side: CGFloat, in size: CGSize) -> CGRect {
        let width = min(side, size.width), height = min(side, size.height)
        let x = min(max(0, point.x - width / 2), size.width - width)
        let y = min(max(0, point.y - height / 2), size.height - height)
        return CGRect(x: x, y: y, width: width, height: height).integral
    }

    private static func distance(_ a: CGPoint, _ b: CGPoint) -> CGFloat {
        hypot(a.x - b.x, a.y - b.y)
    }

    /// One upright frame for the scrubber or the marker taps.
    static func image(_ url: URL, at seconds: Double, maxSide: CGFloat = 1280) async -> UIImage? {
        let generator = AVAssetImageGenerator(asset: AVURLAsset(url: url))
        generator.appliesPreferredTrackTransform = true
        generator.requestedTimeToleranceBefore = .zero
        generator.requestedTimeToleranceAfter = .zero
        generator.maximumSize = CGSize(width: maxSide, height: maxSide)
        guard let result = try? await generator.image(at: CMTime(seconds: max(0, seconds), preferredTimescale: 600)) else { return nil }
        return UIImage(cgImage: result.image)
    }

    /// Only when the player asks: copies the movie into Photos (add-only access).
    static func saveToPhotos(_ url: URL) async -> Bool {
        copies.begin(url)
        defer { if copies.end(url) { try? FileManager.default.removeItem(at: url) } }
        let status = await PHPhotoLibrary.requestAuthorization(for: .addOnly)
        guard status == .authorized || status == .limited else { return false }
        do {
            try await PHPhotoLibrary.shared().performChanges {
                _ = PHAssetChangeRequest.creationRequestForAssetFromVideo(atFileURL: url)
            }
            return true
        } catch {
            return false
        }
    }

    /// A delete that arrives while Photos still copies the movie waits until the copy ends.
    static func delete(_ url: URL?) {
        guard let url, !copies.deferDelete(url) else { return }
        try? FileManager.default.removeItem(at: url)
    }

    private static let copies = PhotoCopies()
}

private final class PhotoCopies: @unchecked Sendable {
    private let lock = NSLock()
    private var copying: Set<URL> = []
    private var deleteAfter: Set<URL> = []

    func begin(_ url: URL) {
        lock.lock(); defer { lock.unlock() }
        copying.insert(url)
    }

    /// True when a delete was asked for while the copy ran.
    func end(_ url: URL) -> Bool {
        lock.lock(); defer { lock.unlock() }
        copying.remove(url)
        return deleteAfter.remove(url) != nil
    }

    func deferDelete(_ url: URL) -> Bool {
        lock.lock(); defer { lock.unlock() }
        guard copying.contains(url) else { return false }
        deleteAfter.insert(url)
        return true
    }
}
