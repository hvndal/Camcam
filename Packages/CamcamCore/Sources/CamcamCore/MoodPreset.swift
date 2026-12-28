import Foundation

/// The five detents of the Mood Dial, in dial order.
///
/// Raw values are persisted. Add cases if needed, but never rename these.
public enum MoodPreset: String, CaseIterable, Codable, Sendable {
    case clean
    case warm
    case rain
    case eightMM = "8mm"
    case noir

    /// The two-digit number printed on the dial.
    public var dialCode: String {
        switch self {
        case .clean: "01"
        case .warm: "02"
        case .rain: "03"
        case .eightMM: "04"
        case .noir: "05"
        }
    }

    public var requiresPro: Bool {
        switch self {
        case .clean, .warm: false
        case .rain, .eightMM, .noir: true
        }
    }

    public var playbackRate: Double {
        self == .eightMM ? 0.85 : 1.0
    }

    /// How long a clip lasts on screen once this mood's speed is applied.
    public func outputDuration(forSourceDuration sourceDuration: TimeInterval) -> TimeInterval {
        sourceDuration / playbackRate
    }
}
