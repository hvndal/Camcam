import Foundation

/// The part of a source video that becomes a clip.
public struct TrimWindow: Hashable, Sendable {
    public let start: TimeInterval
    public let duration: TimeInterval

    public init(requestedStart: TimeInterval, length: ClipLength, sourceDuration: TimeInterval) {
        let available = sourceDuration.isFinite ? max(sourceDuration, 0) : 0
        let taken = min(length.seconds, available)
        let requested = requestedStart.isFinite ? requestedStart : 0
        start = min(max(requested, 0), available - taken)
        duration = taken
    }
}

public extension ClipLength {
    /// Whether a camera take ran long enough to count as this length. An
    /// interrupted recording can end early and still report success.
    func accepts(recordedDuration: TimeInterval) -> Bool {
        recordedDuration >= seconds - 0.25
    }

    /// The lengths worth offering for a source. There is always at least one.
    static func options(forSourceDuration duration: TimeInterval) -> [ClipLength] {
        // Live Photos and camera takes can run a few frames short.
        let fitting = allCases.filter { duration >= $0.seconds - 0.1 }
        return fitting.isEmpty ? [.one] : fitting
    }
}
