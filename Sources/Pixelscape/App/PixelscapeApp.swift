import PixelscapeCore
import SwiftUI

@main
struct PixelscapeApp: App {
    @NSApplicationDelegateAdaptor private var appDelegate: AppDelegate

    var body: some Scene {
        MenuBarExtra(isInserted: menuBarIconBinding) {
            MenuBarContent(settings: appDelegate.settings)
        } label: {
            MenuBarIcon()
        }

        Settings {
            SettingsView(
                settings: appDelegate.settings,
                launchAtLogin: appDelegate.launchAtLogin,
                previews: appDelegate.previews
            )
        }
    }
}

extension PixelscapeApp {
    private var menuBarIconBinding: Binding<Bool> {
        Binding(
            get: { appDelegate.settings.showsMenuBarIcon },
            set: { appDelegate.settings.showsMenuBarIcon = $0 }
        )
    }
}

private struct MenuBarIcon: View {
    var body: some View {
        if let url = BundledResources.menuBarIconURL, let image = NSImage(contentsOf: url) {
            Image(nsImage: image.resized(to: NSSize(width: 18, height: 18)))
        } else {
            Image(systemName: "photo")
        }
    }
}

private extension NSImage {
    func resized(to size: NSSize) -> NSImage {
        let image = copy() as? NSImage ?? self
        image.size = size
        return image
    }
}
