import CoreGraphics
import ImageIO
import Metal

struct TextureLibrary {
    private(set) var textures: [String: MTLTexture] = [:]
    private(set) var sizes: [String: TextureSize] = [:]

    init(device: MTLDevice, directory: URL) throws {
        let files = try FileManager.default.contentsOfDirectory(at: directory, includingPropertiesForKeys: nil)
            .filter { $0.pathExtension == "png" }
        guard !files.isEmpty else { throw RendererError.missingTextures }
        for file in files {
            let name = file.deletingPathExtension().lastPathComponent
            let texture = try Self.makeTexture(device: device, contentsOf: file)
            textures[name] = texture
            sizes[name] = TextureSize(width: Double(texture.width), height: Double(texture.height))
        }
    }

    private static func makeTexture(device: MTLDevice, contentsOf url: URL) throws -> MTLTexture {
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil),
              let image = CGImageSourceCreateImageAtIndex(source, 0, nil),
              let colorSpace = CGColorSpace(name: CGColorSpace.sRGB)
        else { throw RendererError.unreadableTexture(url.lastPathComponent) }

        let width = image.width
        let height = image.height
        let bytesPerRow = width * 4
        var pixels = [UInt8](repeating: 0, count: bytesPerRow * height)
        let drawn = pixels.withUnsafeMutableBytes { buffer -> Bool in
            guard let context = CGContext(
                data: buffer.baseAddress,
                width: width,
                height: height,
                bitsPerComponent: 8,
                bytesPerRow: bytesPerRow,
                space: colorSpace,
                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
            ) else { return false }
            context.interpolationQuality = .none
            context.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
            return true
        }

        let descriptor = MTLTextureDescriptor.texture2DDescriptor(
            pixelFormat: .rgba8Unorm,
            width: width,
            height: height,
            mipmapped: false
        )
        descriptor.usage = .shaderRead
        guard drawn, let texture = device.makeTexture(descriptor: descriptor) else {
            throw RendererError.unreadableTexture(url.lastPathComponent)
        }
        texture.replace(
            region: MTLRegionMake2D(0, 0, width, height),
            mipmapLevel: 0,
            withBytes: pixels,
            bytesPerRow: bytesPerRow
        )
        return texture
    }
}
