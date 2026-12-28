import DetentCore
import Testing

struct TrimWindowTests {
    @Test func windowStaysInsideTheSource() {
        let window = TrimWindow(requestedStart: 9.5, length: .two, sourceDuration: 10)

        #expect(window.start == 8)
        #expect(window.duration == 2)
    }

    @Test func negativeStartSnapsToTheBeginning() {
        #expect(TrimWindow(requestedStart: -3, length: .one, sourceDuration: 10).start == 0)
    }

    @Test func aShortSourceIsUsedWhole() {
        let window = TrimWindow(requestedStart: 0.4, length: .one, sourceDuration: 0.7)

        #expect(window.start == 0)
        #expect(window.duration == 0.7)
    }

    @Test(arguments: [Double.nan, .infinity, -1])
    func unusableDurationsGiveAnEmptyWindow(duration: Double) {
        let window = TrimWindow(requestedStart: 1, length: .one, sourceDuration: duration)

        #expect(window.start == 0)
        #expect(window.duration == 0)
    }

    @Test func offeredLengthsFitTheSource() {
        #expect(ClipLength.options(forSourceDuration: 10) == [.one, .two, .three])
        #expect(ClipLength.options(forSourceDuration: 2.4) == [.one, .two])
        // Live Photos run a few hundredths short of a round number.
        #expect(ClipLength.options(forSourceDuration: 2.95) == [.one, .two, .three])
        #expect(ClipLength.options(forSourceDuration: 0.5) == [.one])
    }
}

struct RecordedTakeTests {
    @Test func aTakeThatRanItsLengthIsAccepted() {
        #expect(ClipLength.one.accepts(recordedDuration: 0.97))
        #expect(ClipLength.three.accepts(recordedDuration: 3.02))
    }

    /// A phone call can end a recording early and still report success.
    @Test func aTakeCutShortIsRejected() {
        #expect(!ClipLength.one.accepts(recordedDuration: 0.4))
        #expect(!ClipLength.three.accepts(recordedDuration: 2.5))
        #expect(!ClipLength.one.accepts(recordedDuration: .nan))
    }
}
