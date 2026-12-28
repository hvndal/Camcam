import Foundation

public extension Date.FormatStyle {
    /// The user's language and region, in the Gregorian calendar the contact
    /// sheet is ruled in.
    static func sheet(locale: Locale = .autoupdatingCurrent) -> Date.FormatStyle {
        Date.FormatStyle(locale: locale, calendar: Calendar(identifier: .gregorian))
    }
}
