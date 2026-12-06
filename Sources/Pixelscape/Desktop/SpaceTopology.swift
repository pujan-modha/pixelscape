import AppKit

enum SpaceTopology {
    private typealias MainConnectionFunction = @convention(c) () -> Int32
    private typealias CopyManagedDisplaySpacesFunction = @convention(c) (Int32) -> Unmanaged<CFArray>?

    private static let userDesktopSpaceType = 0

    private static let mainConnection: MainConnectionFunction? = symbol("CGSMainConnectionID")
    private static let copyManagedDisplaySpaces: CopyManagedDisplaySpacesFunction? = symbol("CGSCopyManagedDisplaySpaces")

    static var isAvailable: Bool {
        mainConnection != nil && copyManagedDisplaySpaces != nil
    }

    static func isDesktopActive(on screen: NSScreen) -> Bool? {
        guard let mainConnection, let copyManagedDisplaySpaces,
              let displays = copyManagedDisplaySpaces(mainConnection())?.takeRetainedValue() as? [[String: Any]]
        else { return nil }
        let identifier = screen.displayUUID
        let display = displays.first { ($0["Display Identifier"] as? String)?.caseInsensitiveCompare(identifier ?? "") == .orderedSame }
            ?? (displays.count == 1 ? displays.first : nil)
        guard let currentSpace = display?["Current Space"] as? [String: Any],
              let type = currentSpace["type"] as? Int
        else { return nil }
        return type == userDesktopSpaceType
    }

    private static func symbol<Function>(_ name: String) -> Function? {
        guard let address = dlsym(UnsafeMutableRawPointer(bitPattern: -2), name) else { return nil }
        return unsafeBitCast(address, to: Function.self)
    }
}

extension NSScreen {
    var displayID: CGDirectDisplayID {
        (deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber)?.uint32Value ?? 0
    }

    var displayUUID: String? {
        guard let uuid = CGDisplayCreateUUIDFromDisplayID(displayID)?.takeRetainedValue() else { return nil }
        return CFUUIDCreateString(nil, uuid) as String?
    }

    var pixelSize: (width: Int, height: Int) {
        (Int((frame.width * backingScaleFactor).rounded()), Int((frame.height * backingScaleFactor).rounded()))
    }
}
