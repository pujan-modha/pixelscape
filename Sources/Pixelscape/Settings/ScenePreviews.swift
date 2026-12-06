import AppKit
import OSLog
import PixelscapeCore

@MainActor
@Observable
final class ScenePreviews {
    private static let pixelsPerWorldUnit = 2.0

    private(set) var images: [SceneKind: NSImage] = [:]
    private(set) var aspectRatio = 16.0 / 10.0

    func render(with renderer: Renderer, aspectRatio: Double) {
        self.aspectRatio = aspectRatio
        let height = Int(Renderer.worldHeight * Self.pixelsPerWorldUnit)
        let width = Int((Double(height) * aspectRatio).rounded())
        for kind in SceneKind.allCases {
            do {
                let image = try renderer.snapshot(of: renderer.makeEngine(sceneKind: kind), width: width, height: height)
                images[kind] = NSImage(cgImage: image, size: NSSize(width: width, height: height))
            } catch {
                Logger.settings.error("Rendering the \(kind.displayName) preview failed: \(error.localizedDescription)")
            }
        }
    }
}
