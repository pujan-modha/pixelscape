import PixelscapeCore
import SwiftUI

struct SettingsView: View {
    @Bindable var settings: WallpaperSettings
    @Bindable var launchAtLogin: LaunchAtLogin
    let previews: ScenePreviews

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 14, alignment: .top), count: SceneKind.allCases.count)

    var body: some View {
        Form {
            Section {
                LazyVGrid(columns: columns, spacing: 14) {
                    ForEach(SceneKind.allCases) { kind in
                        SceneTile(
                            kind: kind,
                            image: previews.images[kind],
                            aspectRatio: previews.aspectRatio,
                            isSelected: settings.sceneKind == kind
                        ) {
                            settings.select(kind)
                        }
                    }
                }
                .padding(.vertical, 4)
                Toggle(isOn: $settings.followsTimeOfDay) {
                    Text("Switch scenes by time of day")
                    Text("Ocean from 5 AM, Day from 1 PM, Night Stars from 9 PM.")
                }
            }

            Section("Motion") {
                Toggle(isOn: $settings.movesRightToLeft) {
                    Text("Move right to left")
                    Text("Scenes move left to right by default, as in the original wallpaper.")
                }
                Picker(selection: $settings.framesPerSecond) {
                    ForEach(frameRates, id: \.self) { rate in
                        Text("\(rate) fps").tag(rate)
                    }
                } label: {
                    Text("Frame rate")
                    Text("Lower frame rates use less energy.")
                }
                ForEach(SceneKind.allCases) { kind in
                    LabeledContent("\(kind.displayName) speed") {
                        HStack {
                            Slider(value: speed(for: kind), in: WallpaperSettings.speedRange)
                            Text(settings.speed(for: kind), format: .number.precision(.fractionLength(1)))
                                .monospacedDigit()
                                .frame(width: 28, alignment: .trailing)
                        }
                    }
                }
            }

            Section {
                Toggle("Pause animation", isOn: $settings.isPaused)
                Toggle(isOn: $settings.showsMenuBarIcon) {
                    Text("Show in menu bar")
                    Text("When hidden, open Pixelscape again to show it.")
                }
                Toggle("Launch at login", isOn: Binding(
                    get: { launchAtLogin.isEnabled },
                    set: { launchAtLogin.setEnabled($0) }
                ))
            }
        }
        .formStyle(.grouped)
        .frame(width: 560)
        .fixedSize(horizontal: false, vertical: true)
    }

    private var frameRates: [Int] {
        let maximum = NSScreen.screens.map(\.maximumFramesPerSecond).max() ?? 60
        return WallpaperSettings.frameRates.filter { $0 <= maximum || $0 == settings.framesPerSecond }
    }

    private func speed(for kind: SceneKind) -> Binding<Double> {
        Binding(
            get: { settings.speed(for: kind) },
            set: { settings.setSpeed($0, for: kind) }
        )
    }
}

private struct SceneTile: View {
    let kind: SceneKind
    let image: NSImage?
    let aspectRatio: Double
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 8) {
                thumbnail
                    .aspectRatio(aspectRatio, contentMode: .fit)
                    .clipShape(.rect(cornerRadius: 10))
                    .padding(3)
                    .overlay {
                        RoundedRectangle(cornerRadius: 13)
                            .strokeBorder(isSelected ? Color.accentColor : .clear, lineWidth: 3)
                    }
                Text(kind.displayName)
                    .font(.callout)
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(kind.displayName)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    @ViewBuilder
    private var thumbnail: some View {
        if let image {
            Image(nsImage: image)
                .resizable()
        } else {
            Rectangle()
                .fill(.quaternary)
        }
    }
}
