import AppKit
import PixelscapeCore

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    let settings = WallpaperSettings()
    let launchAtLogin = LaunchAtLogin()
    let previews = ScenePreviews()
    private var wallpaperController: WallpaperController?

    func applicationDidFinishLaunching(_ notification: Notification) {
        let renderer: Renderer
        do {
            renderer = try Renderer()
        } catch {
            presentLaunchFailure(error)
            return
        }

        if let screen = NSScreen.main {
            previews.render(with: renderer, aspectRatio: screen.frame.width / screen.frame.height)
        }

        let wallpaperController = WallpaperController(renderer: renderer, settings: settings)
        settings.onChange = { [weak wallpaperController] change in
            wallpaperController?.settingsDidChange(change)
        }
        wallpaperController.start()
        self.wallpaperController = wallpaperController
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows: Bool) -> Bool {
        settings.showsMenuBarIcon = true
        return true
    }

    func applicationWillTerminate(_ notification: Notification) {
        wallpaperController?.stop()
    }

    private func presentLaunchFailure(_ error: Error) {
        let alert = NSAlert(error: error)
        alert.messageText = "Pixelscape couldn’t start"
        alert.informativeText = "Metal is unavailable or the wallpaper assets are missing."
        alert.runModal()
        NSApp.terminate(nil)
    }
}
