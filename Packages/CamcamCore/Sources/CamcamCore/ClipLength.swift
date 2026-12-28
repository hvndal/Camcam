import Foundation

/// The clip lengths a user can choose.
public enum ClipLength: Int, CaseIterable, Codable, Sendable {
    case one = 1
    case two = 2
    case three = 3

    public var seconds: TimeInterval { TimeInterval(rawValue) }
}
