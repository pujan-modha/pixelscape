import Foundation

public enum SceneKind: String, CaseIterable, Identifiable, Sendable {
    case nightStars
    case day
    case ocean

    public var id: Self { self }

    public var displayName: String {
        switch self {
        case .nightStars: "Night Stars"
        case .day: "Day"
        case .ocean: "Ocean"
        }
    }

    public static func forHour(_ hour: Int) -> SceneKind {
        schedule.last { $0.startHour <= hour }?.scene ?? .nightStars
    }

    private static let schedule: [(scene: SceneKind, startHour: Int)] = [
        (.nightStars, 0),
        (.ocean, 5),
        (.day, 13),
        (.nightStars, 21),
    ]
}
