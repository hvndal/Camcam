import DetentCore
import Foundation
import Testing

struct MonthRefTests {
    private func month(_ year: Int, _ number: Int) throws -> MonthRef {
        try #require(MonthRef(year: year, month: number))
    }

    @Test(arguments: [(2026, 12, 31), (2026, 4, 30), (2026, 2, 28), (2028, 2, 29)])
    func listsEveryDayInOrder(year: Int, number: Int, count: Int) throws {
        let days = try month(year, number).days

        #expect(days.count == count)
        #expect(days.map(\.day) == Array(1...count))
        #expect(days.allSatisfy { $0.year == year && $0.month == number })
    }

    @Test(arguments: [0, 13])
    func impossibleMonthsAreRejected(number: Int) {
        #expect(MonthRef(year: 2026, month: number) == nil)
    }

    @Test func steppingCrossesYearBoundaries() throws {
        #expect(try month(2026, 12).next == month(2027, 1))
        #expect(try month(2027, 1).previous == month(2026, 12))
        #expect(try month(2026, 6).next == month(2026, 7))
    }

    @Test func monthOfADay() throws {
        let day = try #require(DayKey(rawValue: 2026_03_07))

        #expect(try MonthRef(containing: day) == month(2026, 3))
        #expect(try month(2026, 3) < month(2027, 1))
    }

    @Test func intervalSpansLocalMidnightToLocalMidnight() throws {
        let zone = try #require(TimeZone(identifier: "Asia/Tokyo"))

        let interval = try month(2026, 12).dateInterval(in: zone)

        #expect(DayKey(date: interval.start, timeZone: zone).rawValue == 2026_12_01)
        #expect(DayKey(date: interval.start.addingTimeInterval(-1), timeZone: zone).rawValue == 2026_11_30)
        #expect(DayKey(date: interval.end, timeZone: zone).rawValue == 2027_01_01)
        #expect(DayKey(date: interval.end.addingTimeInterval(-1), timeZone: zone).rawValue == 2026_12_31)
    }

    /// Noon keeps the date on the same day when formatted, across DST shifts.
    @Test func dayDateIsLocalNoon() throws {
        let zone = try #require(TimeZone(identifier: "America/Santiago"))
        let day = try #require(DayKey(rawValue: 2026_09_06))

        #expect(DayKey(date: day.date(in: zone), timeZone: zone) == day)
    }
}
