import DetentCore
import Foundation
import Testing
@testable import Detent

struct LocalizationTests {
    /// A missing catalog entry shows up as the key itself.
    @Test(arguments: MoodPreset.allCases)
    func everyMoodHasALocalizedName(mood: MoodPreset) {
        let name = String(localized: mood.name)

        #expect(!name.isEmpty)
        #expect(!name.hasPrefix("mood."))
    }

    @Test func emptySheetHintIsLocalized() {
        #expect(String(localized: "sheet.empty.hint") != "sheet.empty.hint")
    }
}
