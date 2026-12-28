import DetentCore
import Foundation
import Testing

struct SheetDateStyleTests {
    /// The grid is ruled in Gregorian days, so its titles must be too, whatever
    /// calendar the device uses.
    @Test(arguments: ["en_US", "en_US@calendar=persian", "en_US@calendar=hebrew", "en_US@calendar=buddhist"])
    func titlesStayGregorian(identifier: String) throws {
        let zone = try #require(TimeZone(identifier: "Europe/London"))
        let day = try #require(DayKey(rawValue: 2026_12_01))
        var style = Date.FormatStyle.sheet(locale: Locale(identifier: identifier))
        style.timeZone = zone

        // Fixed, not the device's self-updating calendar, which may be any of these.
        #expect(style.calendar == Calendar(identifier: .gregorian))
        #expect(day.date(in: zone).formatted(style.month(.wide).year()) == "December 2026")
    }
}
