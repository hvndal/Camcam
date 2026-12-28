import DetentCore
import Testing

struct SheetDayTests {
    private func key(_ rawValue: Int) throws -> DayKey {
        try #require(DayKey(rawValue: rawValue))
    }

    private func sheet(today: Int, filled: [Int] = [], footage: [Int] = []) throws -> [SheetDay] {
        SheetDay.month(
            try #require(MonthRef(year: 2026, month: 12)),
            today: try key(today),
            filled: Set(try filled.map(key)),
            footage: Set(try footage.map(key))
        )
    }

    @Test func oneTilePerDayWithTodayMarked() throws {
        let days = try sheet(today: 2026_12_28)

        #expect(days.count == 31)
        #expect(days.filter(\.isToday).map(\.day.day) == [28])
    }

    @Test func daysAfterTodayAreLocked() throws {
        let days = try sheet(today: 2026_12_28)

        #expect(days[27].content == .empty(hasFootage: false))
        #expect(days[28].content == .future)
        #expect(days[30].content == .future)
    }

    @Test func footageHintsOnlyOnOpenPastDays() throws {
        let days = try sheet(today: 2026_12_28, filled: [2026_12_02], footage: [2026_12_01, 2026_12_02, 2026_12_30])

        #expect(days[0].content == .empty(hasFootage: true))
        #expect(days[1].content == .filled)
        #expect(days[29].content == .future)
    }

    /// Flying west can leave an entry dated "tomorrow". It must still show.
    @Test func aFilledDayShowsEvenIfItLooksLikeTheFuture() throws {
        let days = try sheet(today: 2026_12_28, filled: [2026_12_29])

        #expect(days[28].content == .filled)
    }
}
