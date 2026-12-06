import CoreGraphics
import Metal
import simd

public enum RendererError: Error {
    case metalUnavailable
    case missingTextures
    case unreadableTexture(String)
    case snapshotFailed
}

@MainActor
public final class Renderer {
    public static let pixelFormat = MTLPixelFormat.bgra8Unorm
    public static let clearColor = MTLClearColor(red: 1, green: 0.4, blue: 0.2, alpha: 1)
    public static let worldHeight = 255.0

    public let device: MTLDevice
    public let commandQueue: MTLCommandQueue
    private let pipeline: MTLRenderPipelineState
    private let textures: TextureLibrary

    private struct Uniforms {
        var transform: simd_float4x4
        var opacity: Float
    }

    public init() throws {
        guard let device = MTLCreateSystemDefaultDevice(),
              let commandQueue = device.makeCommandQueue(),
              let spritesDirectory = BundledResources.spritesDirectory
        else { throw RendererError.metalUnavailable }
        self.device = device
        self.commandQueue = commandQueue
        textures = try TextureLibrary(device: device, directory: spritesDirectory)
        pipeline = try Self.makePipeline(device: device)
    }

    public func makeEngine(sceneKind: SceneKind) -> WallpaperEngine {
        WallpaperEngine(textureSizes: textures.sizes, sceneKind: sceneKind)
    }

    public func draw(_ engine: WallpaperEngine, aspectRatio: Double, with encoder: MTLRenderCommandEncoder) {
        let worldWidth = Self.worldHeight * aspectRatio
        let projection = simd_float4x4(orthographicWidth: worldWidth, height: Self.worldHeight)
        encoder.setRenderPipelineState(pipeline)

        for sprite in engine.scene.sprites {
            guard let texture = textures.textures[sprite.currentFrameName], sprite.period > 0 else { continue }
            encoder.setFragmentTexture(texture, index: 0)

            let facing = engine.movesRightToLeft && sprite.velocity != 0 ? -sprite.scaleX : sprite.scaleX
            let model = simd_float4x4(translationX: -sprite.pivotX, y: -sprite.pivotY)
                * simd_float4x4(rotationDegrees: sprite.rotation)
                * simd_float4x4(translationX: sprite.pivotX, y: sprite.pivotY)
                * simd_float4x4(scaleX: sprite.width * facing, y: sprite.height)
            let bottom = Self.worldHeight - sprite.height - sprite.top - sprite.offsetY

            let lowerBound = -2 * sprite.width
            let upperBound = worldWidth + 2 * sprite.width
            let phase = (sprite.x - engine.scroll * sprite.parallax - lowerBound)
                .truncatingRemainder(dividingBy: sprite.period)
            var left = lowerBound + phase - (phase > 0 ? sprite.period : 0)

            while left < upperBound {
                let placement = simd_float4x4(translationX: left + sprite.offsetX, y: bottom)
                var uniforms = Uniforms(transform: projection * placement * model, opacity: Float(sprite.opacity))
                encoder.setVertexBytes(&uniforms, length: MemoryLayout<Uniforms>.stride, index: 0)
                encoder.setFragmentBytes(&uniforms, length: MemoryLayout<Uniforms>.stride, index: 0)
                encoder.drawPrimitives(type: .triangle, vertexStart: 0, vertexCount: 6)
                left += sprite.period
            }
        }
    }

    public func render(_ engine: WallpaperEngine, to target: MTLTexture, with commandBuffer: MTLCommandBuffer) {
        let pass = MTLRenderPassDescriptor()
        pass.colorAttachments[0].texture = target
        pass.colorAttachments[0].loadAction = .clear
        pass.colorAttachments[0].storeAction = .store
        pass.colorAttachments[0].clearColor = Self.clearColor
        guard let encoder = commandBuffer.makeRenderCommandEncoder(descriptor: pass) else { return }
        draw(engine, aspectRatio: Double(target.width) / Double(target.height), with: encoder)
        encoder.endEncoding()
    }

    public func snapshot(of engine: WallpaperEngine, width: Int, height: Int) throws -> CGImage {
        let descriptor = MTLTextureDescriptor.texture2DDescriptor(
            pixelFormat: Self.pixelFormat,
            width: width,
            height: height,
            mipmapped: false
        )
        descriptor.usage = .renderTarget
        descriptor.storageMode = .managed
        guard width > 0, height > 0,
              let target = device.makeTexture(descriptor: descriptor),
              let commandBuffer = commandQueue.makeCommandBuffer(),
              let colorSpace = CGColorSpace(name: CGColorSpace.sRGB)
        else { throw RendererError.snapshotFailed }

        render(engine, to: target, with: commandBuffer)
        if let blit = commandBuffer.makeBlitCommandEncoder() {
            blit.synchronize(resource: target)
            blit.endEncoding()
        }
        commandBuffer.commit()
        commandBuffer.waitUntilCompleted()

        let bytesPerRow = width * 4
        var pixels = Data(count: bytesPerRow * height)
        pixels.withUnsafeMutableBytes { buffer in
            guard let baseAddress = buffer.baseAddress else { return }
            target.getBytes(baseAddress, bytesPerRow: bytesPerRow, from: MTLRegionMake2D(0, 0, width, height), mipmapLevel: 0)
        }
        let bitmapInfo = CGBitmapInfo(rawValue: CGBitmapInfo.byteOrder32Little.rawValue | CGImageAlphaInfo.premultipliedFirst.rawValue)
        guard let provider = CGDataProvider(data: pixels as CFData),
              let image = CGImage(
                  width: width,
                  height: height,
                  bitsPerComponent: 8,
                  bitsPerPixel: 32,
                  bytesPerRow: bytesPerRow,
                  space: colorSpace,
                  bitmapInfo: bitmapInfo,
                  provider: provider,
                  decode: nil,
                  shouldInterpolate: false,
                  intent: .defaultIntent
              )
        else { throw RendererError.snapshotFailed }
        return image
    }

    private static func makePipeline(device: MTLDevice) throws -> MTLRenderPipelineState {
        let library = try device.makeLibrary(source: SpriteShader.source, options: nil)
        let descriptor = MTLRenderPipelineDescriptor()
        descriptor.vertexFunction = library.makeFunction(name: SpriteShader.vertexFunction)
        descriptor.fragmentFunction = library.makeFunction(name: SpriteShader.fragmentFunction)
        if let attachment = descriptor.colorAttachments[0] {
            attachment.pixelFormat = pixelFormat
            attachment.isBlendingEnabled = true
            attachment.sourceRGBBlendFactor = .one
            attachment.sourceAlphaBlendFactor = .one
            attachment.destinationRGBBlendFactor = .oneMinusSourceAlpha
            attachment.destinationAlphaBlendFactor = .oneMinusSourceAlpha
        }
        return try device.makeRenderPipelineState(descriptor: descriptor)
    }
}
