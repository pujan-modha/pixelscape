import Foundation

final class Scene {
    let kind: SceneKind
    let sprites: [Sprite]
    private let rotatingSprites: [(sprite: Sprite, degreesPerSecond: Double)]

    init(kind: SceneKind, sprites: [Sprite], rotatingSprites: [(sprite: Sprite, degreesPerSecond: Double)] = []) {
        self.kind = kind
        self.sprites = sprites
        self.rotatingSprites = rotatingSprites
    }

    func advance(by elapsed: Double, direction: Double) {
        for (sprite, degreesPerSecond) in rotatingSprites {
            sprite.rotation += direction * degreesPerSecond * elapsed
        }
        for sprite in sprites {
            sprite.advanceAnimation(by: elapsed)
            sprite.x += direction * WallpaperEngine.baseSpeed * elapsed * sprite.velocity
        }
    }
}
