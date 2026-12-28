/// What one tile of the contact sheet shows.
public struct SheetDay: Hashable, Identifiable, Sendable {
    public enum Content: Hashable, Sendable {
        case filled
        /// `hasFootage`: the photo library holds video that Auto-Fill could use.
        case empty(hasFootage: Bool)
        /// Not lived yet, so it cannot be filled.
        case future
    }

    public let day: DayKey
    public let isToday: Bool
    public let content: Content

    public var id: DayKey { day }

    public static func month(
        _ month: MonthRef,
        today: DayKey,
        filled: Set<DayKey>,
        footage: Set<DayKey>
    ) -> [SheetDay] {
        month.days.map { day in
            let content: Content = if filled.contains(day) {
                .filled
            } else if day > today {
                .future
            } else {
                .empty(hasFootage: footage.contains(day))
            }
            return SheetDay(day: day, isToday: day == today, content: content)
        }
    }
}
