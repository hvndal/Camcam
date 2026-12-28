import Foundation

/// Weather captured once for a clip and then cached.
public struct WeatherStamp: Hashable, Codable, Sendable {
    /// WeatherKit's `WeatherCondition` raw value, e.g. `rain`.
    public var conditionCode: String
    /// Always Celsius on disk; converted to the user's unit at display time.
    public var temperatureCelsius: Double
    public var observedAt: Date

    public init(conditionCode: String, temperatureCelsius: Double, observedAt: Date) {
        self.conditionCode = conditionCode
        self.temperatureCelsius = temperatureCelsius
        self.observedAt = observedAt
    }
}
