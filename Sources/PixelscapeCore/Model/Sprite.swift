import Foundation

struct TextureSize: Sendable {
    let width: Double
    let height: Double
}

final class Sprite {
    let frameNames: [String]
    let frameDuration: Double
    let width: Double
    let height: Double
    var frameIndex = 0
    var frameElapsed = 0.0
    var x = 0.0
    var top = 0.0
    var pivotX = 0.0
    var pivotY = 0.0
    var offsetX = 0.0
    var offsetY = 0.0
    var scaleX = 1.0
    var velocity = 0.0
    var rotation = 0.0
    var spacing = 0.0
    var opacity = 1.0
    var parallax = 0.0

    init(frameNames: [String], frameDuration: Double, size: TextureSize) {
        self.frameNames = frameNames
        self.frameDuration = frameDuration
        width = size.width
        height = size.height
    }

    var currentFrameName: String { frameNames[frameIndex] }
    var period: Double { width + spacing }

    func advanceAnimation(by elapsed: Double) {
        guard frameDuration > 0 else { return }
        frameElapsed += elapsed
        if frameElapsed > frameDuration {
            frameElapsed = 0
            frameIndex = (frameIndex + 1) % frameNames.count
        }
    }
}
