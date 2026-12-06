import OSLog

extension Logger {
    private static let subsystem = Bundle.main.bundleIdentifier ?? "com.pujanmodha.pixelscape"

    static let wallpaper = Logger(subsystem: subsystem, category: "Wallpaper")
    static let desktopPicture = Logger(subsystem: subsystem, category: "DesktopPicture")
    static let settings = Logger(subsystem: subsystem, category: "Settings")
}
