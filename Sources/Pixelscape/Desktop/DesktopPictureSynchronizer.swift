import AppKit
import ImageIO
import OSLog
import UniformTypeIdentifiers

@MainActor
final class DesktopPictureSynchronizer {
    private static let agentBundleIdentifier = "com.apple.wallpaper.agent"
    private static let agentRelaunchDelay = Duration.milliseconds(1500)

    private let directory: URL

    init() {
        let applicationSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        directory = applicationSupport.appendingPathComponent("Pixelscape", isDirectory: true)
    }

    func adoptCurrentSpaces() {
        for screen in NSScreen.screens {
            let url = pictureURL(for: screen)
            guard FileManager.default.fileExists(atPath: url.path),
                  NSWorkspace.shared.desktopImageURL(for: screen)?.standardizedFileURL != url.standardizedFileURL
            else { continue }
            do {
                try NSWorkspace.shared.setDesktopImageURL(url, for: screen, options: [.allowClipping: true])
            } catch {
                Logger.desktopPicture.error("Setting desktop picture failed: \(error.localizedDescription)")
            }
        }
    }

    func publish(_ snapshots: [(screen: NSScreen, image: CGImage)]) async {
        let files = snapshots.map { (url: pictureURL(for: $0.screen), image: $0.image) }
        let directory = directory
        do {
            try await Task.detached(priority: .utility) {
                try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
                for (url, image) in files {
                    let temporaryURL = directory.appendingPathComponent(".\(url.lastPathComponent)")
                    try Self.writePNG(image, to: temporaryURL)
                    _ = try FileManager.default.replaceItemAt(url, withItemAt: temporaryURL)
                }
            }.value
        } catch {
            Logger.desktopPicture.error("Writing desktop picture failed: \(error.localizedDescription)")
            return
        }
        reloadWallpaperAgent()
        try? await Task.sleep(for: Self.agentRelaunchDelay)
        adoptCurrentSpaces()
    }

    private nonisolated static func writePNG(_ image: CGImage, to url: URL) throws {
        guard let destination = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil) else {
            throw CocoaError(.fileWriteUnknown)
        }
        CGImageDestinationAddImage(destination, image, nil)
        guard CGImageDestinationFinalize(destination) else { throw CocoaError(.fileWriteUnknown) }
    }

    private func pictureURL(for screen: NSScreen) -> URL {
        directory.appendingPathComponent("Wallpaper-\(screen.displayID).png")
    }

    private func reloadWallpaperAgent() {
        let agents = NSRunningApplication.runningApplications(withBundleIdentifier: Self.agentBundleIdentifier)
        for agent in agents {
            kill(agent.processIdentifier, SIGTERM)
        }
    }
}
