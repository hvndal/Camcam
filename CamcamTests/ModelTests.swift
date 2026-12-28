import CamcamCore
import Foundation
import SwiftData
import Testing
@testable import Camcam

@MainActor
struct ModelTests {
    private let container: ModelContainer
    private let context: ModelContext

    init() throws {
        container = try CamcamSchema.makeContainer(inMemory: true)
        context = ModelContext(container)
    }

    private func makeProject() -> ReelProject {
        let project = ReelProject(title: "2026")
        context.insert(project)
        return project
    }

    private func makeClip(day: Int, file: String, mood: MoodPreset = .clean) throws -> DayClip {
        DayClip(
            day: try #require(DayKey(rawValue: day)),
            capturedAt: Date(timeIntervalSince1970: 1_800_000_000),
            mediaFileName: file,
            source: .camera,
            sourceDurationSeconds: 3,
            mood: mood
        )
    }

    private func savedClips() throws -> [DayClip] {
        try context.save()
        return try context.fetch(FetchDescriptor<DayClip>(sortBy: [SortDescriptor(\.dayKey)]))
    }

    @Test func addedClipIsSavedUnderItsReel() throws {
        let project = makeProject()

        try project.add(makeClip(day: 2026_12_28, file: "a.mov", mood: .noir), in: context)

        let clips = try savedClips()
        #expect(clips.map(\.mediaFileName) == ["a.mov"])
        #expect(clips.first?.project?.id == project.id)
        #expect(clips.first?.mood == .noir)
    }

    @Test func aFilledDayIsNotOverwrittenSilently() throws {
        let project = makeProject()
        try project.add(makeClip(day: 2026_12_28, file: "a.mov"), in: context)
        let day = try #require(DayKey(rawValue: 2026_12_28))

        #expect(throws: ReelProject.Failure.dayOccupied(day)) {
            try project.add(makeClip(day: 2026_12_28, file: "b.mov"), in: context)
        }
        #expect(try savedClips().map(\.mediaFileName) == ["a.mov"])
    }

    @Test func replacingIsExplicitAndRemovesTheOldRecord() throws {
        let project = makeProject()
        try project.add(makeClip(day: 2026_12_28, file: "a.mov"), in: context)
        try context.save()

        try project.add(makeClip(day: 2026_12_28, file: "b.mov"), in: context, replacingExisting: true)

        #expect(try savedClips().map(\.mediaFileName) == ["b.mov"])
        #expect(project.clips.map(\.mediaFileName) == ["b.mov"])
    }

    @Test(arguments: [false, true])
    func filingTheSameClipAgainKeepsIt(replacingExisting: Bool) throws {
        let project = makeProject()
        let clip = try makeClip(day: 2026_12_28, file: "a.mov")
        try project.add(clip, in: context)
        try context.save()

        try project.add(clip, in: context, replacingExisting: replacingExisting)

        #expect(try savedClips().map(\.mediaFileName) == ["a.mov"])
        #expect(project.clips.count == 1)
    }

    @Test func deletingAReelDeletesItsClips() throws {
        let project = makeProject()
        try project.add(makeClip(day: 2026_12_27, file: "a.mov"), in: context)
        try project.add(makeClip(day: 2026_12_28, file: "b.mov"), in: context)
        try context.save()

        context.delete(project)

        #expect(try savedClips().isEmpty)
    }

    @Test func referencedMediaNamesCoverEveryReel() throws {
        try makeProject().add(makeClip(day: 2026_12_27, file: "a.mov"), in: context)
        try makeProject().add(makeClip(day: 2026_12_28, file: "b.mov"), in: context)
        try context.save()

        #expect(try DayClip.referencedMediaFileNames(in: context) == ["a.mov", "b.mov"])
    }

    @Test func clipsCanBeFetchedByDayRange() throws {
        let project = makeProject()
        try project.add(makeClip(day: 2026_11_30, file: "nov.mov"), in: context)
        try project.add(makeClip(day: 2026_12_01, file: "dec.mov"), in: context)
        try context.save()

        let first = 2026_12_01, last = 2026_12_31
        let december = try context.fetch(
            FetchDescriptor<DayClip>(predicate: #Predicate { $0.dayKey >= first && $0.dayKey <= last })
        )

        #expect(december.map(\.mediaFileName) == ["dec.mov"])
    }

    @Test func weatherStampRoundTripsAndClears() throws {
        let clip = try makeClip(day: 2026_12_28, file: "a.mov")
        #expect(clip.weather == nil)
        let stamp = WeatherStamp(
            conditionCode: "rain",
            temperatureCelsius: 14,
            observedAt: Date(timeIntervalSince1970: 1_800_000_000)
        )

        clip.weather = stamp
        context.insert(clip)
        #expect(try savedClips().first?.weather == stamp)

        clip.weather = nil
        #expect(clip.weather == nil)
    }

    @Test func unknownStoredValuesFallBackSafely() throws {
        let clip = try makeClip(day: 2026_12_28, file: "a.mov")

        clip.moodRaw = "aurora"
        clip.lengthSeconds = 9

        #expect(clip.mood == .clean)
        #expect(clip.length == .one)
    }
}
