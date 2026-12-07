import AppKit
import OSLog
import PixelscapeCore

@MainActor
final class WallpaperController {
    private let renderer: Renderer
    private let settings: WallpaperSettings
    private let engine: WallpaperEngine
    private let desktopPicture = DesktopPictureSynchronizer()
    private var windows: [WallpaperWindow] = []
    private var lastFrameTime = CACurrentMediaTime()
    private var observers: [(center: NotificationCenter, token: NSObjectProtocol)] = []
    private var publishTask: Task<Void, Never>?

    init(renderer: Renderer, settings: WallpaperSettings) {
        self.renderer = renderer
        self.settings = settings
        engine = renderer.makeEngine(sceneKind: settings.sceneKind)
        applyPlaybackSettings()
    }

    func start() {
        observe(NSApplication.didChangeScreenParametersNotification, in: .default) { controller in
            controller.rebuildWindows()
        }
        observe(NSWorkspace.activeSpaceDidChangeNotification, in: NSWorkspace.shared.notificationCenter) { controller in
            controller.synchronizeWindows()
            controller.desktopPicture.adoptCurrentSpaces()
        }
        synchronizeWindows()
        publishDesktopPicture()
    }

    func stop() {
        for (center, token) in observers {
            center.removeObserver(token)
        }
        observers.removeAll()
        publishTask?.cancel()
        windows.forEach { $0.close() }
        windows.removeAll()
    }

    func settingsDidChange(_ change: WallpaperSettings.Change) {
        switch change {
        case .scene:
            guard engine.sceneKind != settings.sceneKind else { return }
            engine.select(settings.sceneKind)
            windows.forEach { $0.redraw() }
            publishDesktopPicture()
        case .playback:
            applyPlaybackSettings()
            windows.forEach { $0.setFramesPerSecond(settings.framesPerSecond) }
            updateRunningWindows()
        }
    }

    private func observe(
        _ name: Notification.Name,
        in center: NotificationCenter,
        handler: @escaping @MainActor (WallpaperController) -> Void
    ) {
        let token = center.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self else { return }
                handler(self)
            }
        }
        observers.append((center, token))
    }

    private func applyPlaybackSettings() {
        engine.followsTimeOfDay = settings.followsTimeOfDay
        engine.movesRightToLeft = settings.movesRightToLeft
        for kind in SceneKind.allCases {
            engine.speeds[kind] = settings.speed(for: kind)
        }
    }

    private func synchronizeWindows() {
        for screen in NSScreen.screens where !windows.contains(where: { $0.displayID == screen.displayID && $0.isOnActiveSpace }) {
            let isOnFullscreenSpace = SpaceTopology.isDesktopActive(on: screen) == false
            let window = WallpaperWindow(
                screen: screen,
                isOnFullscreenSpace: isOnFullscreenSpace,
                framesPerSecond: settings.framesPerSecond,
                renderer: renderer,
                engine: engine
            )
            window.onFrame = { [weak self] in self?.advanceFrame() }
            window.onVisibilityChange = { [weak self] in self?.updateRunningWindows() }
            windows.append(window)
            Logger.wallpaper.info(
                "Added \(isOnFullscreenSpace ? "fullscreen" : "desktop") window on \(screen.localizedName)"
            )
        }
        updateRunningWindows()
    }

    private func rebuildWindows() {
        windows.forEach { $0.close() }
        windows.removeAll()
        synchronizeWindows()
        publishDesktopPicture()
    }

    private func updateRunningWindows() {
        let shouldRun = { (window: WallpaperWindow) in !self.settings.isPaused && window.isVisible }
        if !windows.contains(where: shouldRun) {
            lastFrameTime = CACurrentMediaTime()
        }
        for window in windows {
            window.setRunning(shouldRun(window))
        }
    }

    private func advanceFrame() {
        let now = CACurrentMediaTime()
        let elapsed = now - lastFrameTime
        lastFrameTime = now
        guard elapsed > 0, engine.advance(by: elapsed) else { return }
        settings.sceneKind = engine.sceneKind
        publishDesktopPicture()
    }

    private func publishDesktopPicture() {
        let snapshots = NSScreen.screens.compactMap { screen -> (screen: NSScreen, image: CGImage)? in
            let size = screen.pixelSize
            do {
                return (screen, try renderer.snapshot(of: engine, width: size.width, height: size.height))
            } catch {
                Logger.desktopPicture.error("Snapshot failed: \(error.localizedDescription)")
                return nil
            }
        }
        publishTask?.cancel()
        publishTask = Task { [desktopPicture] in
            await desktopPicture.publish(snapshots)
        }
    }
}
