import DetentCore
import Testing

struct MoodPresetTests {
    @Test func dialOrderAndCodes() {
        #expect(MoodPreset.allCases == [.clean, .warm, .rain, .eightMM, .noir])
        #expect(MoodPreset.allCases.map(\.dialCode) == ["01", "02", "03", "04", "05"])
    }

    @Test func persistedRawValuesNeverChange() {
        #expect(MoodPreset.allCases.map(\.rawValue) == ["clean", "warm", "rain", "8mm", "noir"])
    }

    @Test func onlyCleanAndWarmAreFree() {
        #expect(MoodPreset.allCases.filter { !$0.requiresPro } == [.clean, .warm])
    }

    @Test func onlyEightMillimetreChangesSpeed() {
        #expect(MoodPreset.allCases.map(\.playbackRate) == [1.0, 1.0, 1.0, 0.85, 1.0])
    }

    @Test func slowedClipsPlayLonger() {
        #expect(MoodPreset.clean.outputDuration(forSourceDuration: 2) == 2)
        #expect(abs(MoodPreset.eightMM.outputDuration(forSourceDuration: 2) - 2.352_941) < 0.000_001)
    }

    @Test func clipLengthsAreOneTwoAndThreeSeconds() {
        #expect(ClipLength.allCases.map(\.seconds) == [1, 2, 3])
    }
}
