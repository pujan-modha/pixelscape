import Foundation

public enum BundledResources {
    private static let bundle: Bundle = {
        if let url = Bundle.main.url(forResource: "Pixelscape_PixelscapeCore", withExtension: "bundle"),
           let bundle = Bundle(url: url) {
            return bundle
        }
        return Bundle.module
    }()

    static var spritesDirectory: URL? {
        bundle.url(forResource: "Sprites", withExtension: nil)
    }

    public static var menuBarIconURL: URL? {
        bundle.url(forResource: "MenuBarIcon", withExtension: "png")
    }
}
