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

    @Test func formattedKeysResolve() {
        #expect(String(localized: "length.seconds \(2)") == "2s")
        #expect(String(localized: "tile.empty \("May 1")") == "May 1, empty. Add a clip")
    }

    /// Without these the system terminates the app at the permission prompt.
    @Test(arguments: [
        "NSCameraUsageDescription", "NSMicrophoneUsageDescription", "NSPhotoLibraryUsageDescription",
    ])
    func permissionReasonsArePresent(key: String) throws {
        let reason = try #require(Bundle.main.object(forInfoDictionaryKey: key) as? String)

        #expect(!reason.isEmpty)
    }
}
