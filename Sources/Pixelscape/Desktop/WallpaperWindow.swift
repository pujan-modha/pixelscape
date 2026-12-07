import AppKit
import MetalKit
import PixelscapeCore

@MainActor
final class WallpaperWindow: NSObject {
    let displayID: CGDirectDisplayID
    var onFrame: (() -> Void)?
    var onVisibilityChange: (() -> Void)?

    private let window: NSWindow
    private let view: MTKView
    private let renderer: Renderer
    private let engine: WallpaperEngine
    private let maximumFramesPerSecond: Int
    private let fullResolution: CGSize
    private let restingResolution: CGSize
    private var isRunning = false
    private var occlusionObserver: NSObjectProtocol?

    init(
        screen: NSScreen,
        isOnFullscreenSpace: Bool,
        framesPerSecond: Int,
        renderer: Renderer,
        engine: WallpaperEngine
    ) {
        displayID = screen.displayID
        self.renderer = renderer
        self.engine = engine
        maximumFramesPerSecond = screen.maximumFramesPerSecond
        let pixelSize = screen.pixelSize
        fullResolution = CGSize(width: pixelSize.width, height: pixelSize.height)
        restingResolution = CGSize(
            width: (Renderer.worldHeight * Double(pixelSize.width) / Double(pixelSize.height)).rounded(),
            height: Renderer.worldHeight
        )

        window = NSWindow(contentRect: screen.frame, styleMask: .borderless, backing: .buffered, defer: false)
        window.level = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.desktopWindow)) + 10)
        window.collectionBehavior = Self.collectionBehavior(isOnFullscreenSpace: isOnFullscreenSpace)
        window.ignoresMouseEvents = true
        window.hasShadow = false
        window.isOpaque = true
        window.backgroundColor = .black
        window.isReleasedWhenClosed = false
        window.animationBehavior = .none

        view = MTKView(frame: NSRect(origin: .zero, size: screen.frame.size), device: renderer.device)
        view.colorPixelFormat = Renderer.pixelFormat
        view.clearColor = Renderer.clearColor
        view.framebufferOnly = true
        view.autoResizeDrawable = false
        view.drawableSize = fullResolution
        view.preferredFramesPerSecond = min(framesPerSecond, maximumFramesPerSecond)
        view.isPaused = true
        view.enableSetNeedsDisplay = true
        if let layer = view.layer as? CAMetalLayer {
            layer.colorspace = CGColorSpace(name: CGColorSpace.sRGB)
            layer.isOpaque = true
            layer.maximumDrawableCount = 2
            layer.magnificationFilter = .nearest
        }

        super.init()
        view.delegate = self
        window.contentView = view
        occlusionObserver = NotificationCenter.default.addObserver(
            forName: NSWindow.didChangeOcclusionStateNotification,
            object: window,
            queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.onVisibilityChange?() }
        }
        window.orderFrontRegardless()
        view.draw()
    }

    var isOnActiveSpace: Bool { window.isOnActiveSpace }
    var isVisible: Bool { window.occlusionState.contains(.visible) }

    func setFramesPerSecond(_ framesPerSecond: Int) {
        view.preferredFramesPerSecond = min(framesPerSecond, maximumFramesPerSecond)
    }

    func setRunning(_ running: Bool) {
        let resolution = isVisible ? fullResolution : restingResolution
        if view.drawableSize != resolution {
            view.drawableSize = resolution
            if !running { view.draw() }
        }
        guard running != isRunning else { return }
        isRunning = running
        view.isPaused = !running
        view.enableSetNeedsDisplay = !running
        if running { view.draw() }
    }

    func redraw() {
        guard !isRunning, isVisible else { return }
        view.needsDisplay = true
    }

    func close() {
        if let occlusionObserver {
            NotificationCenter.default.removeObserver(occlusionObserver)
        }
        setRunning(false)
        view.delegate = nil
        window.orderOut(nil)
        window.close()
    }

    private static func collectionBehavior(isOnFullscreenSpace: Bool) -> NSWindow.CollectionBehavior {
        guard SpaceTopology.isAvailable else {
            return [.canJoinAllSpaces, .stationary, .ignoresCycle, .fullScreenAuxiliary]
        }
        return isOnFullscreenSpace ? [.fullScreenAuxiliary, .stationary, .ignoresCycle] : [.stationary, .ignoresCycle]
    }
}

extension WallpaperWindow: MTKViewDelegate {
    func mtkView(_ view: MTKView, drawableSizeWillChange size: CGSize) {}

    func draw(in view: MTKView) {
        if isRunning { onFrame?() }
        let size = view.drawableSize
        guard size.width > 0, size.height > 0,
              let pass = view.currentRenderPassDescriptor,
              let drawable = view.currentDrawable,
              let commandBuffer = renderer.commandQueue.makeCommandBuffer(),
              let encoder = commandBuffer.makeRenderCommandEncoder(descriptor: pass)
        else { return }
        renderer.draw(engine, aspectRatio: size.width / size.height, with: encoder)
        encoder.endEncoding()
        commandBuffer.present(drawable)
        commandBuffer.commit()
    }
}
