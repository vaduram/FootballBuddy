import AppCore
import Metal
import simd
import UIKit

/// The body with its muscles, drawn with Metal; one instance for the whole app. The shape comes from MakeHuman's free (CC0)
/// base mesh, the muscles are our own (`tools/figure`).
final class FigureRenderer: @unchecked Sendable {
    enum SetupError: Error {
        case noMetal, badBody
    }

    static let samples = 4
    static let colourFormat = MTLPixelFormat.bgra8Unorm
    static let depthFormat = MTLPixelFormat.depth32Float

    let device: MTLDevice
    let motions: FigureMotions
    private let queue: MTLCommandQueue
    private let body: MTLRenderPipelineState
    private let bodyDepthOnly: MTLRenderPipelineState
    private let kit: MTLRenderPipelineState
    private let shade: MTLRenderPipelineState
    private let writesDepth: MTLDepthStencilState
    private let readsDepth: MTLDepthStencilState
    private let vertexBuffers: [MTLBuffer]
    private let indices: MTLBuffer
    private let indexCount: Int
    private let map: MTLTexture
    private let muscles: [String]
    private let tendons: Set<String>
    private let meshes: [FigureShape: (buffer: MTLBuffer, count: Int)]
    private var pictures: [String: UIImage] = [:]

    private struct Header: Decodable {
        var vertices: Int
        var triangles: Int
        var texture: Int
        var muscles: [String]
        var tendons: [String]
    }

    /// As `Frame` in the shaders.
    private struct Frame {
        var camera: simd_float4x4
        var eye: SIMD4<Float>
        var key: SIMD4<Float>
        var grip: SIMD4<Float>
    }

    init(motions motionsFile: URL, body bodyFile: URL) throws {
        guard let device = MTLCreateSystemDefaultDevice(), let queue = device.makeCommandQueue() else { throw SetupError.noMetal }
        self.device = device
        self.queue = queue
        motions = try FigureMotions(Data(contentsOf: motionsFile))

        let file = try (Data(contentsOf: bodyFile) as NSData).decompressed(using: .zlib) as Data
        guard file.count > 8, file.prefix(4) == Data("FBB1".utf8) else { throw SetupError.badBody }
        let headerLength = file[4..<8].enumerated().reduce(0) { $0 | Int($1.element) << (8 * $1.offset) }
        guard file.count > 8 + headerLength else { throw SetupError.badBody }
        let header = try JSONDecoder().decode(Header.self, from: file.subdata(in: 8..<(8 + headerLength)))
        muscles = header.muscles
        tendons = Set(header.tendons)
        // open and closed hand: places and normals; bones, weights, map
        let sizes = [8, 8, 4, 4, 4, 4, 4].map { $0 * header.vertices }
        let textureSize = header.texture * header.texture * 4
        guard file.count == 8 + headerLength + sizes.reduce(0, +) + header.triangles * 12 + textureSize else { throw SetupError.badBody }
        var at = 8 + headerLength
        func take(_ count: Int) throws -> MTLBuffer {
            let part = file.subdata(in: at..<(at + count))
            at += count
            guard let buffer = part.withUnsafeBytes({ device.makeBuffer(bytes: $0.baseAddress!, length: count, options: .storageModeShared) })
            else { throw SetupError.noMetal }
            return buffer
        }
        vertexBuffers = try sizes.map(take)
        indices = try take(header.triangles * 12)
        indexCount = header.triangles * 3

        let shape = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: .rgba8Unorm, width: header.texture, height: header.texture, mipmapped: true)
        shape.usage = .shaderRead
        guard let map = device.makeTexture(descriptor: shape) else { throw SetupError.noMetal }
        file.subdata(in: at..<(at + textureSize)).withUnsafeBytes {
            map.replace(region: MTLRegionMake2D(0, 0, header.texture, header.texture), mipmapLevel: 0, withBytes: $0.baseAddress!,
                        bytesPerRow: header.texture * 4)
        }
        self.map = map
        if let commands = queue.makeCommandBuffer(), let blit = commands.makeBlitCommandEncoder() {
            blit.generateMipmaps(for: map)
            blit.endEncoding()
            commands.commit()
        }

        let library = try device.makeLibrary(source: FigureShaders.source, options: nil)
        func pipeline(_ vertex: String, _ fragment: String, writesColour: Bool = true) throws -> MTLRenderPipelineState {
            let d = MTLRenderPipelineDescriptor()
            d.vertexFunction = library.makeFunction(name: vertex)
            d.fragmentFunction = library.makeFunction(name: fragment)
            d.rasterSampleCount = Self.samples
            d.depthAttachmentPixelFormat = Self.depthFormat
            let colour = d.colorAttachments[0]!
            colour.pixelFormat = Self.colourFormat
            colour.writeMask = writesColour ? .all : []
            // premultiplied colours
            colour.isBlendingEnabled = true
            colour.sourceRGBBlendFactor = .one
            colour.sourceAlphaBlendFactor = .one
            colour.destinationRGBBlendFactor = .oneMinusSourceAlpha
            colour.destinationAlphaBlendFactor = .oneMinusSourceAlpha
            return try device.makeRenderPipelineState(descriptor: d)
        }
        body = try pipeline("bodyVertex", "bodyFragment")
        bodyDepthOnly = try pipeline("bodyVertex", "bodyFragment", writesColour: false)
        kit = try pipeline("kitVertex", "kitFragment")
        shade = try pipeline("shadeVertex", "shadeFragment")
        func depth(write: Bool) throws -> MTLDepthStencilState {
            let d = MTLDepthStencilDescriptor()
            d.depthCompareFunction = .lessEqual
            d.isDepthWriteEnabled = write
            guard let state = device.makeDepthStencilState(descriptor: d) else { throw SetupError.noMetal }
            return state
        }
        writesDepth = try depth(write: true)
        readsDepth = try depth(write: false)

        var meshes: [FigureShape: (buffer: MTLBuffer, count: Int)] = [:]
        for (shape, points) in [(FigureShape.cylinder, Self.cylinder()), (.ball, Self.ball()), (.box, Self.cube())] {
            guard let buffer = device.makeBuffer(bytes: points, length: points.count * MemoryLayout<SIMD4<Float>>.stride, options: .storageModeShared)
            else { throw SetupError.noMetal }
            meshes[shape] = (buffer, points.count / 2)
        }
        self.meshes = meshes
    }

    func motion(_ name: String) -> FigureMotions.Exercise? {
        ExerciseAnimationID(rawValue: name).flatMap(motions.exercise) ?? (name == "standing" ? motions.standing : nil)
    }

    func camera(_ scene: FigureScene, motion: FigureMotions.Exercise, aspect: Float) -> FigureCamera {
        FigureCamera(box: scene.box ?? motion.box, azimuth: motion.azimuth + scene.turn, aspect: aspect)
    }

    // MARK: Drawing

    func draw(_ scene: FigureScene, pass: MTLRenderPassDescriptor, aspect: Float, commands: MTLCommandBuffer) {
        guard let motion = self.motion(scene.exercise), let encoder = commands.makeRenderCommandEncoder(descriptor: pass) else { return }
        let camera = self.camera(scene, motion: motion, aspect: aspect), moment = motions.moment(motion, at: scene.time)
        var frame = Frame(camera: camera.matrix, eye: SIMD4(camera.eye, 0), key: SIMD4(camera.key, 0),
                          grip: SIMD4(motion.grip[0], motion.grip[1], scene.mirrored ? -1 : 1, 1))
        func setFrame() {
            encoder.setVertexBytes(&frame, length: MemoryLayout<Frame>.stride, index: 8)
            encoder.setFragmentBytes(&frame, length: MemoryLayout<Frame>.stride, index: 1)
        }
        setFrame()
        encoder.setCullMode(.none)
        encoder.setDepthStencilState(writesDepth)

        // A weight plate between the camera and the body would hide it.
        let seen = sin(motion.azimuth + scene.turn) * (scene.mirrored ? -1 : 1)
        let faint = moment.items.filter { Float($0.side) * seen > 0.35 }
        encoder.setRenderPipelineState(kit)
        for item in moment.items where !faint.contains(item) { draw(item, opacity: 1, encoder) }

        encoder.setRenderPipelineState(body)
        drawBody(moment.bones, scene, encoder)

        encoder.setDepthStencilState(readsDepth)
        encoder.setRenderPipelineState(shade)
        let pelvis = motions.path(motion, of: .pelvis, from: scene.time, to: scene.time, steps: 1).first ?? .zero
        var spot = SIMD4<Float>(pelvis.x, pelvis.z, 4.5, motion.view == .side ? 6 : 4.5)
        encoder.setVertexBytes(&spot, length: MemoryLayout<SIMD4<Float>>.stride, index: 0)
        encoder.drawPrimitives(type: .triangleStrip, vertexStart: 0, vertexCount: 4)

        encoder.setRenderPipelineState(kit)
        for item in faint { draw(item, opacity: 0.2, encoder) }

        if let ghostTime = scene.ghostTime {
            // First only how far each point is, so that the far side of the faint body does not shine through.
            let bones = motions.moment(motion, at: ghostTime).bones
            frame.grip.w = 0.28
            setFrame()
            encoder.setDepthStencilState(writesDepth)
            for state in [bodyDepthOnly, body] {
                encoder.setRenderPipelineState(state)
                drawBody(bones, scene, encoder)
            }
        }
        encoder.endEncoding()
    }

    private func drawBody(_ bones: [Float], _ scene: FigureScene, _ encoder: MTLRenderCommandEncoder) {
        for (index, buffer) in vertexBuffers.enumerated() { encoder.setVertexBuffer(buffer, offset: 0, index: index) }
        encoder.setVertexBytes(bones, length: bones.count * MemoryLayout<Float>.stride, index: 7)
        var palette = (0..<33).map { index -> SIMD4<Float> in
            guard index < muscles.count, !tendons.contains(muscles[index]) else { return Self.bone }
            return scene.main.contains(muscles[index]) ? Self.working : scene.second.contains(muscles[index]) ? Self.helping : Self.resting
        }
        encoder.setFragmentBytes(&palette, length: palette.count * MemoryLayout<SIMD4<Float>>.stride, index: 0)
        encoder.setFragmentTexture(map, index: 0)
        encoder.drawIndexedPrimitives(type: .triangle, indexCount: indexCount, indexType: .uint32, indexBuffer: indices, indexBufferOffset: 0)
    }

    private func draw(_ item: FigureItem, opacity: Float, _ encoder: MTLRenderCommandEncoder) {
        guard let mesh = meshes[item.shape] else { return }
        let v = item.values
        func point(_ i: Int) -> SIMD3<Float> { SIMD3(v[i], v[i + 1], v[i + 2]) }
        var x: SIMD3<Float>, y: SIMD3<Float>, z: SIMD3<Float>, centre: SIMD3<Float>
        switch item.shape {
        case .ball:
            (x, y, z, centre) = (SIMD3(item.size[0], 0, 0), SIMD3(0, item.size[0], 0), SIMD3(0, 0, item.size[0]), point(0))
        case .cylinder:
            let along = point(3) - point(0), length = max(simd_length(along), 0.001), up = along / length
            let side = normalize(cross(up, abs(up.x) < 0.9 ? SIMD3<Float>(1, 0, 0) : SIMD3<Float>(0, 1, 0)))
            (x, y, z, centre) = (side * item.size[0], up * length, cross(side, up) * item.size[0], (point(0) + point(3)) / 2)
        case .box:
            let up = normalize(point(3)), depth = normalize(point(6))
            (x, y, z, centre) = (cross(up, depth) * item.size[0], up * item.size[1], depth * item.size[2], point(0))
        }
        var model = simd_float4x4(SIMD4(x, 0), SIMD4(y, 0), SIMD4(z, 0), SIMD4(centre, 1))
        var colour = Self.colour(item.material)
        colour.w = opacity
        encoder.setVertexBuffer(mesh.buffer, offset: 0, index: 0)
        encoder.setVertexBytes(&model, length: MemoryLayout<simd_float4x4>.stride, index: 1)
        encoder.setFragmentBytes(&colour, length: MemoryLayout<SIMD4<Float>>.stride, index: 0)
        encoder.drawPrimitives(type: .triangle, vertexStart: 0, vertexCount: mesh.count)
    }

    func present(_ scene: FigureScene, pass: MTLRenderPassDescriptor, drawable: MTLDrawable, aspect: Float) {
        guard let commands = queue.makeCommandBuffer() else { return }
        draw(scene, pass: pass, aspect: aspect, commands: commands)
        commands.present(drawable)
        commands.commit()
    }

    /// A still picture on a clear background; the same one is drawn once.
    @MainActor
    func picture(_ scene: FigureScene, size: CGSize, scale: CGFloat) -> UIImage? {
        let width = Int(size.width * scale), height = Int(size.height * scale)
        guard width > 0, height > 0, width <= 4096, height <= 4096 else { return nil }
        let key = "\(scene) \(width) \(height)"
        if let known = pictures[key] { return known }

        func texture(_ format: MTLPixelFormat, samples: Int) -> MTLTexture? {
            let d = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: format, width: width, height: height, mipmapped: false)
            d.usage = .renderTarget
            d.storageMode = samples > 1 ? .private : .shared
            if samples > 1 {
                d.textureType = .type2DMultisample
                d.sampleCount = samples
            }
            return device.makeTexture(descriptor: d)
        }
        guard let drawn = texture(Self.colourFormat, samples: Self.samples), let depth = texture(Self.depthFormat, samples: Self.samples),
              let result = texture(Self.colourFormat, samples: 1), let commands = queue.makeCommandBuffer() else { return nil }
        let pass = MTLRenderPassDescriptor()
        pass.colorAttachments[0].texture = drawn
        pass.colorAttachments[0].resolveTexture = result
        pass.colorAttachments[0].loadAction = .clear
        pass.colorAttachments[0].storeAction = .multisampleResolve
        pass.colorAttachments[0].clearColor = MTLClearColorMake(0, 0, 0, 0)
        pass.depthAttachment.texture = depth
        pass.depthAttachment.loadAction = .clear
        pass.depthAttachment.storeAction = .dontCare
        pass.depthAttachment.clearDepth = 1
        draw(scene, pass: pass, aspect: Float(width) / Float(height), commands: commands)
        commands.commit()
        commands.waitUntilCompleted()

        var pixels = [UInt8](repeating: 0, count: width * height * 4)
        result.getBytes(&pixels, bytesPerRow: width * 4, from: MTLRegionMake2D(0, 0, width, height), mipmapLevel: 0)
        let layout = CGBitmapInfo.byteOrder32Little.union(CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedFirst.rawValue))
        guard let provider = CGDataProvider(data: Data(pixels) as CFData),
              let image = CGImage(width: width, height: height, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: width * 4,
                                  space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: layout, provider: provider, decode: nil,
                                  shouldInterpolate: true, intent: .defaultIntent) else { return nil }
        let picture = UIImage(cgImage: image, scale: scale, orientation: .up)
        if pictures.count > 160 { pictures.removeAll() }
        pictures[key] = picture
        return picture
    }

    // MARK: Colours, as light (linear)

    private static func light(_ hex: UInt32) -> SIMD4<Float> {
        func part(_ shift: UInt32) -> Float {
            let c = Float((hex >> shift) & 0xFF) / 255
            return c <= 0.04045 ? c / 12.92 : pow((c + 0.055) / 1.055, 2.4)
        }
        return SIMD4(part(16), part(8), part(0), 1)
    }

    static let workingHex: UInt32 = 0xF2542D
    static let helpingHex: UInt32 = 0xF6A96B
    private static let working = light(workingHex), helping = light(helpingHex), resting = light(0xA9786A), bone = light(0xE9E4DA)

    private static func colour(_ material: FigureMaterial) -> SIMD4<Float> {
        switch material {
        case .steel: light(0x8B918C)
        case .dark: light(0x3D4D44)
        case .lime: light(0xC6EC45)
        case .pad: light(0x33443B)
        case .band: light(0xE2553D)
        case .mat: light(0xAEBFA6)
        case .wood: light(0xC79A62)
        }
    }

    // MARK: Shapes of the equipment: place and normal of every corner, one after another

    private static func cylinder(_ sides: Int = 28) -> [SIMD4<Float>] {
        (0..<sides).flatMap { i -> [SIMD4<Float>] in
            let a = Float(i) / Float(sides) * 2 * .pi, b = Float(i + 1) / Float(sides) * 2 * .pi
            let p = SIMD4<Float>(cos(a), 0, sin(a), 0), q = SIMD4<Float>(cos(b), 0, sin(b), 0)
            let up = SIMD4<Float>(0, 1, 0, 0), top = SIMD4<Float>(0, 0.5, 0, 1), bottom = SIMD4<Float>(0, -0.5, 0, 1)
            return [bottom + p, p, top + p, p, top + q, q, bottom + p, p, top + q, q, bottom + q, q,
                    top, up, top + p, up, top + q, up, bottom, -up, bottom + p, -up, bottom + q, -up]
        }
    }

    private static func ball(_ rows: Int = 20, _ sides: Int = 32) -> [SIMD4<Float>] {
        func point(_ row: Int, _ side: Int) -> SIMD4<Float> {
            let a = Float(row) / Float(rows) * .pi, b = Float(side) / Float(sides) * 2 * .pi
            return SIMD4(sin(a) * cos(b), cos(a), sin(a) * sin(b), 0)
        }
        let one = SIMD4<Float>(0, 0, 0, 1)
        return (0..<rows).flatMap { r in
            (0..<sides).flatMap { s -> [SIMD4<Float>] in
                [point(r, s), point(r + 1, s), point(r + 1, s + 1), point(r, s), point(r + 1, s + 1), point(r, s + 1)].flatMap { [$0 + one, $0] }
            }
        }
    }

    private static func cube() -> [SIMD4<Float>] {
        let axes = [SIMD4<Float>(1, 0, 0, 0), SIMD4<Float>(0, 1, 0, 0), SIMD4<Float>(0, 0, 1, 0)], one = SIMD4<Float>(0, 0, 0, 1)
        return (0..<3).flatMap { i in
            [Float(1), -1].flatMap { sign -> [SIMD4<Float>] in
                let n = axes[i] * sign, u = axes[(i + 1) % 3] / 2, v = axes[(i + 2) % 3] / 2, c = n / 2 + one
                return [c - u - v, c + u - v, c + u + v, c - u - v, c + u + v, c - u + v].flatMap { [$0, n] }
            }
        }
    }
}
