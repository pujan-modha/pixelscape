import PixelscapeCore
import SwiftUI

struct MenuBarContent: View {
    @Bindable var settings: WallpaperSettings
    @Environment(\.openSettings) private var openSettings

    var body: some View {
        Picker("Scene", selection: sceneSelection) {
            ForEach(SceneKind.allCases) { kind in
                Text(kind.displayName).tag(kind)
            }
        }
        .pickerStyle(.inline)
        .labelsHidden()

        Divider()

        Toggle("Switch Scenes by Time of Day", isOn: $settings.followsTimeOfDay)
        Toggle("Pause Animation", isOn: $settings.isPaused)

        Divider()

        Button("Settings…") {
            NSApp.activate()
            openSettings()
        }
        .keyboardShortcut(",")

        Divider()

        Button("Quit Pixelscape") {
            NSApp.terminate(nil)
        }
        .keyboardShortcut("q")
    }

    private var sceneSelection: Binding<SceneKind> {
        Binding(
            get: { settings.sceneKind },
            set: { settings.select($0) }
        )
    }
}
