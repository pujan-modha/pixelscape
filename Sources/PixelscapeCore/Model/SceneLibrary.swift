import Foundation

struct SceneLibrary {
    private let textureSizes: [String: TextureSize]

    init(textureSizes: [String: TextureSize]) {
        self.textureSizes = textureSizes
    }

    func makeScene(_ kind: SceneKind) -> Scene {
        switch kind {
        case .nightStars: makeNightStars()
        case .day: makeDay()
        case .ocean: makeOcean()
        }
    }

    private func sprite(
        _ frameNames: [String],
        frameDuration: Double = 0,
        configure: (Sprite) -> Void = { _ in }
    ) -> Sprite {
        let size = textureSizes[frameNames[0]] ?? TextureSize(width: 1, height: 1)
        let sprite = Sprite(frameNames: frameNames, frameDuration: frameDuration, size: size)
        configure(sprite)
        return sprite
    }

    private func frames(_ prefix: String, _ range: ClosedRange<Int>) -> [String] {
        range.map { "\(prefix)\($0)" }
    }

    private func makeNightStars() -> Scene {
        Scene(kind: .nightStars, sprites: [
            sprite(frames("stars_frame", 1...4), frameDuration: 0.2) {
                $0.parallax = 0.05
            },
            sprite(["parallax_layer1"]) {
                $0.parallax = 0.1
            },
            sprite(["parallax_layer2"]) {
                $0.parallax = 0.2
                $0.opacity = 0.99
            },
            sprite(frames("smoke_frame", 1...4), frameDuration: 0.3) {
                $0.parallax = 0.2
                $0.x = 291
                $0.top = 96
                $0.spacing = 381
            },
            sprite(["parallax_layer3"]) {
                $0.parallax = 0.3
            },
        ])
    }

    private func makeDay() -> Scene {
        let windmill = sprite(["windmill"]) {
            $0.parallax = 0.2
            $0.x = 144
            $0.top = 123
            $0.spacing = 317
            $0.pivotX = -$0.width / 2
            $0.pivotY = -$0.height / 2
            $0.offsetX = $0.pivotX
            $0.offsetY = $0.pivotY
        }
        return Scene(
            kind: .day,
            sprites: [
                sprite(["bgb"], frameDuration: 0.2) {
                    $0.parallax = 0.1
                },
                sprite(["clouds"]) {
                    $0.parallax = 0.1
                    $0.top = 47
                },
                sprite(frames("birds_", 1...3), frameDuration: 0.2) {
                    $0.parallax = 0.1
                    $0.velocity = 0.6
                    $0.x = -50
                    $0.top = 30
                    $0.spacing = 2000
                },
                sprite(["parallax_layer2b"]) {
                    $0.parallax = 0.2
                },
                windmill,
                sprite(frames("boat_", 1...2), frameDuration: 0.5) {
                    $0.parallax = 0.2
                    $0.velocity = 0.1
                    $0.x = 100
                    $0.top = 187
                    $0.spacing = 500
                },
            ],
            rotatingSprites: [(windmill, 40)]
        )
    }

    private func makeOcean() -> Scene {
        func eel(x: Double, top: Double, frameIndex: Int = 0) -> Sprite {
            sprite(frames("eel", 1...22), frameDuration: 0.05) {
                $0.parallax = 0.2
                $0.velocity = -0.14
                $0.x = x
                $0.top = top
                $0.spacing = 2000
                $0.frameIndex = frameIndex
            }
        }
        func fish(x: Double, top: Double, direction: Double, frameIndex: Int = 0) -> Sprite {
            sprite(frames("fish", 1...4), frameDuration: 0.2) {
                $0.parallax = 0.2
                $0.scaleX = direction
                $0.velocity = -direction * 0.4
                $0.x = x
                $0.top = top
                $0.spacing = 1300
                $0.frameIndex = frameIndex
            }
        }
        func weirdFish(x: Double, top: Double, direction: Double, frameIndex: Int = 0) -> Sprite {
            sprite(frames("weird_fish", 0...3), frameDuration: 0.1) {
                $0.parallax = 0.2
                $0.scaleX = direction
                $0.velocity = -direction * 0.46
                $0.x = x
                $0.top = top
                $0.spacing = 1250
                $0.frameIndex = frameIndex
            }
        }
        func shark(x: Double, top: Double, direction: Double, frameIndex: Int = 0) -> Sprite {
            sprite(frames("shark", 1...12), frameDuration: 0.2) {
                $0.parallax = 0.2
                $0.scaleX = direction
                $0.velocity = direction * 0.6
                $0.x = x
                $0.top = top
                $0.spacing = 1100
                $0.frameIndex = frameIndex
            }
        }

        return Scene(kind: .ocean, sprites: [
            sprite(["bgc"], frameDuration: 0.2) {
                $0.parallax = 0.1
            },
            sprite(["klouds"]) {
                $0.parallax = 0.1
            },
            sprite(frames("whale", 0...8), frameDuration: 0.2) {
                $0.parallax = 0.12
                $0.velocity = 0.2
                $0.x = 1250
                $0.top = 176
                $0.spacing = 2500
            },
            sprite(["parallax_layer2c"]) {
                $0.parallax = 0.2
            },
            eel(x: 100, top: 170),
            eel(x: 900, top: 165, frameIndex: 1),
            eel(x: 1400, top: 210, frameIndex: 9),
            fish(x: 300, top: 170, direction: 1),
            fish(x: 750, top: 148, direction: 1, frameIndex: 1),
            weirdFish(x: 900, top: 160, direction: 1, frameIndex: 2),
            fish(x: 800, top: 210, direction: -1, frameIndex: 3),
            weirdFish(x: 450, top: 198, direction: -1, frameIndex: 2),
            shark(x: -50, top: 194, direction: 1),
            shark(x: 500, top: 218, direction: -1, frameIndex: 3),
            shark(x: 900, top: 170, direction: 1, frameIndex: 6),
            sprite(["water"]) {
                $0.parallax = 0.2
            },
            sprite(frames("ocean_lights_", 1...23), frameDuration: 0.1) {
                $0.parallax = 0.12
                $0.x = -2
                $0.top = 143
                $0.spacing = 568
                $0.opacity = 0.478
            },
        ])
    }
}
