import Foundation

/// A Gregorian calendar month: one page of the contact sheet.
public struct MonthRef: Hashable, Comparable, Sendable {
    public let year: Int
    public let month: Int

    public init?(year: Int, month: Int) {
        guard year >= 1, (1...12).contains(month) else { return nil }
        self.year = year
        self.month = month
    }

    public init(containing day: DayKey) {
        year = day.year
        month = day.month
    }

    /// Every day of the month, in order.
    public var days: [DayKey] {
        (1...31).compactMap { DayKey(rawValue: year * 10_000 + month * 100 + $0) }
    }

    public var previous: MonthRef {
        month == 1 ? MonthRef(uncheckedYear: year - 1, month: 12) : MonthRef(uncheckedYear: year, month: month - 1)
    }

    public var next: MonthRef {
        month == 12 ? MonthRef(uncheckedYear: year + 1, month: 1) : MonthRef(uncheckedYear: year, month: month + 1)
    }

    /// From the first local instant of the month to the first of the next.
    public func dateInterval(in timeZone: TimeZone = .current) -> DateInterval {
        let calendar = DayKey.gregorian(in: timeZone)
        func start(of month: MonthRef) -> Date {
            let first = DayKey(rawValue: month.year * 10_000 + month.month * 100 + 1)
            return calendar.startOfDay(for: first?.date(in: timeZone) ?? .distantPast)
        }
        return DateInterval(start: start(of: self), end: start(of: next))
    }

    public static func < (lhs: MonthRef, rhs: MonthRef) -> Bool {
        (lhs.year, lhs.month) < (rhs.year, rhs.month)
    }

    private init(uncheckedYear: Int, month: Int) {
        year = uncheckedYear
        self.month = month
    }
}
