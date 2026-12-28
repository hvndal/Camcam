import Foundation

/// A calendar day with no time and no time zone, stored as `yyyyMMdd`.
///
/// A diary entry belongs to the day it was lived. Persisting the day itself,
/// not an instant, keeps entries in place when the user travels. The value is
/// always Gregorian, whatever calendar the device displays.
public struct DayKey: RawRepresentable, Hashable, Comparable, Codable, Sendable {
    public let rawValue: Int

    public var year: Int { rawValue / 10_000 }
    public var month: Int { rawValue / 100 % 100 }
    public var day: Int { rawValue % 100 }

    public init?(rawValue: Int) {
        guard rawValue >= 1_01_01 else { return nil }
        let components = DateComponents(
            calendar: Self.gregorian(in: .gmt),
            year: rawValue / 10_000,
            month: rawValue / 100 % 100,
            day: rawValue % 100
        )
        guard components.isValidDate else { return nil }
        self.rawValue = rawValue
    }

    /// The day on which `date` falls for someone in `timeZone`.
    public init(date: Date, timeZone: TimeZone = .current) {
        let parts = Self.gregorian(in: timeZone).dateComponents([.year, .month, .day], from: date)
        rawValue = (parts.year ?? 1) * 10_000 + (parts.month ?? 1) * 100 + (parts.day ?? 1)
    }

    /// Local noon on this day: an instant that formats back to the same date,
    /// even where a daylight saving change skips midnight.
    public func date(in timeZone: TimeZone = .current) -> Date {
        let components = DateComponents(year: year, month: month, day: day, hour: 12)
        return Self.gregorian(in: timeZone).date(from: components) ?? .distantPast
    }

    public static func < (lhs: DayKey, rhs: DayKey) -> Bool {
        lhs.rawValue < rhs.rawValue
    }

    static func gregorian(in timeZone: TimeZone) -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        return calendar
    }
}
