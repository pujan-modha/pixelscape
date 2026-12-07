import Foundation

public final class WallpaperEngine {
    static let baseSpeed = 58.82535
    static let maximumStep = 0.1
    static let scheduleCheckInterval = 60.0

    public private(set) var sceneKind: SceneKind
    public var speeds: [SceneKind: Double] = [:]
    public var followsTimeOfDay = false {
        didSet { nextScheduleCheck = .distantPast }
    }
    public var movesRightToLeft = false
    var scroll = 0.0

    private let library: SceneLibrary
    private var scenes: [SceneKind: Scene] = [:]
    private let calendar = Calendar.current
    private var nextScheduleCheck = Date.distantPast

    init(textureSizes: [String: TextureSize], sceneKind: SceneKind) {
        library = SceneLibrary(textureSizes: textureSizes)
        self.sceneKind = sceneKind
    }

    var scene: Scene { scene(for: sceneKind) }

    func scene(for kind: SceneKind) -> Scene {
        if let scene = scenes[kind] { return scene }
        let scene = library.makeScene(kind)
        scenes[kind] = scene
        return scene
    }

    var direction: Double {
        movesRightToLeft ? -1 : 1
    }

    public func speed(for kind: SceneKind) -> Double {
        speeds[kind] ?? 1
    }

    public func select(_ kind: SceneKind) {
        sceneKind = kind
    }

    public func advance(by elapsed: Double) -> Bool {
        let step = min(max(elapsed, 0), Self.maximumStep)
        scroll -= direction * speed(for: sceneKind) * Self.baseSpeed * step
        var sceneChanged = false
        let now = Date.now
        if followsTimeOfDay, now >= nextScheduleCheck {
            nextScheduleCheck = now.addingTimeInterval(Self.scheduleCheckInterval)
            let scheduled = SceneKind.forHour(calendar.component(.hour, from: now))
            if scheduled != sceneKind {
                sceneKind = scheduled
                sceneChanged = true
            }
        }
        scene.advance(by: step, direction: direction)
        return sceneChanged
    }
}
