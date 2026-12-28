import CamcamCore
import Foundation
import Testing

struct DayKeyTests {
    private func instant(_ iso: String) throws -> Date {
        try #require(ISO8601DateFormatter().date(from: iso))
    }

    @Test func sameInstantFallsOnTheLocalDayOfTheGivenTimeZone() throws {
        let date = try instant("2026-12-28T15:30:00Z")
        let tokyo = try #require(TimeZone(identifier: "Asia/Tokyo"))
        let london = try #require(TimeZone(identifier: "Europe/London"))

        #expect(DayKey(date: date, timeZone: tokyo).rawValue == 2026_12_29)
        #expect(DayKey(date: date, timeZone: london).rawValue == 2026_12_28)
    }

    @Test func rawValueRoundTripsIntoComponents() throws {
        let key = try #require(DayKey(rawValue: 2026_03_07))

        #expect(key.year == 2026)
        #expect(key.month == 3)
        #expect(key.day == 7)
    }

    @Test(arguments: [0, -20261228, 2026_13_01, 2026_00_10, 2026_02_29, 2026_04_31])
    func impossibleDatesAreRejected(rawValue: Int) {
        #expect(DayKey(rawValue: rawValue) == nil)
    }

    @Test func leapDayIsAccepted() {
        #expect(DayKey(rawValue: 2028_02_29) != nil)
    }

    @Test func keysSortChronologically() throws {
        let earlier = try #require(DayKey(rawValue: 2026_12_31))
        let later = try #require(DayKey(rawValue: 2027_01_01))

        #expect(earlier < later)
    }
}
