import Foundation
import Observation
import PixelscapeCore

@MainActor
@Observable
final class WallpaperSettings {
    enum Change {
        case scene
        case playback
    }

    static let speedRange = 0.0...3.0
    static let frameRates = [15, 24, 30, 60, 120]

    private enum Key {
        static let scene = "Scene"
        static let followsTimeOfDay = "FollowsTimeOfDay"
        static let movesRightToLeft = "MovesRightToLeft"
        static let showsMenuBarIcon = "ShowsMenuBarIcon"
        static let framesPerSecond = "FramesPerSecond"

        static func speed(for kind: SceneKind) -> String {
            "Speed.\(kind.rawValue)"
        }
    }

    @ObservationIgnored var onChange: ((Change) -> Void)?
    @ObservationIgnored private let defaults: UserDefaults

    var sceneKind: SceneKind {
        didSet {
            guard sceneKind != oldValue else { return }
            defaults.set(sceneKind.rawValue, forKey: Key.scene)
            onChange?(.scene)
        }
    }

    var followsTimeOfDay: Bool {
        didSet {
            defaults.set(followsTimeOfDay, forKey: Key.followsTimeOfDay)
            onChange?(.playback)
        }
    }

    var movesRightToLeft: Bool {
        didSet {
            defaults.set(movesRightToLeft, forKey: Key.movesRightToLeft)
            onChange?(.playback)
        }
    }

    var framesPerSecond: Int {
        didSet {
            defaults.set(framesPerSecond, forKey: Key.framesPerSecond)
            onChange?(.playback)
        }
    }

    var showsMenuBarIcon: Bool {
        didSet { defaults.set(showsMenuBarIcon, forKey: Key.showsMenuBarIcon) }
    }

    var isPaused = false {
        didSet { onChange?(.playback) }
    }

    private var speeds: [SceneKind: Double] {
        didSet {
            for (kind, speed) in speeds {
                defaults.set(speed, forKey: Key.speed(for: kind))
            }
            onChange?(.playback)
        }
    }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        sceneKind = defaults.string(forKey: Key.scene).flatMap(SceneKind.init(rawValue:)) ?? .nightStars
        followsTimeOfDay = defaults.bool(forKey: Key.followsTimeOfDay)
        movesRightToLeft = defaults.bool(forKey: Key.movesRightToLeft)
        showsMenuBarIcon = defaults.object(forKey: Key.showsMenuBarIcon) as? Bool ?? true
        framesPerSecond = defaults.object(forKey: Key.framesPerSecond) as? Int ?? 30
        speeds = Dictionary(uniqueKeysWithValues: SceneKind.allCases.map { kind in
            (kind, defaults.object(forKey: Key.speed(for: kind)) as? Double ?? 1)
        })
    }

    func speed(for kind: SceneKind) -> Double {
        speeds[kind] ?? 1
    }

    func setSpeed(_ speed: Double, for kind: SceneKind) {
        let clamped = min(max(speed, Self.speedRange.lowerBound), Self.speedRange.upperBound)
        speeds[kind] = (clamped * 10).rounded() / 10
    }

    func select(_ kind: SceneKind) {
        followsTimeOfDay = false
        sceneKind = kind
    }
}
