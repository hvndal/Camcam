import DetentCore
import Foundation
import SwiftData
import Testing
@testable import Detent

@MainActor
struct ClipSaverTests {
    private let store = ClipFileStore(
        root: URL.temporaryDirectory.appending(path: "ClipSaverTests-\(UUID().uuidString)", directoryHint: .isDirectory)
    )
    private let container: ModelContainer
    private let context: ModelContext
    private let saver: ClipSaver

    init() throws {
        container = try DetentSchema.makeContainer(inMemory: true)
        context = ModelContext(container)
        saver = ClipSaver(store: store, context: context)
    }

    private func movie(
        seconds: Double = 5,
        width: Int = 270,
        height: Int = 480,
        transform: CGAffineTransform = .identity
    ) async throws -> URL {
        let url = URL.temporaryDirectory.appending(path: "\(UUID().uuidString).mov")
        try await SyntheticMovie.write(
            to: url, seconds: seconds, colours: SyntheticMovie.filmColours,
            width: width, height: height, transform: transform
        )
        return url
    }

    private func request(_ rawValue: Int = 2026_12_05, replacing: Bool = false) throws -> ClipRequest {
        ClipRequest(day: try #require(DayKey(rawValue: rawValue)), replacing: replacing)
    }

    private func storedFiles() -> [String] {
        ((try? FileManager.default.contentsOfDirectory(atPath: store.directory.path)) ?? []).sorted()
    }

    private func clips() throws -> [DayClip] {
        try context.fetch(FetchDescriptor<DayClip>())
    }

    private func importTwoSeconds(of source: URL, request: ClipRequest) async throws {
        try await saver.importVideo(
            at: source,
            window: TrimWindow(requestedStart: 1, length: .two, sourceDuration: 5),
            length: .two,
            request: request,
            assetIdentifier: "asset-1"
        )
    }

    @Test func importCutsTheChosenWindowAndFilesIt() async throws {
        try await importTwoSeconds(of: movie(), request: request())

        let clip = try #require(try clips().first)
        #expect(clip.day.rawValue == 2026_12_05)
        #expect(clip.source == .photoLibrary)
        #expect(clip.sourceAssetIdentifier == "asset-1")
        #expect(clip.length == .two)
        #expect(abs(clip.sourceDurationSeconds - 2) < 0.1)
        #expect(storedFiles() == [clip.mediaFileName])
        let onDisk = try await MediaTools.duration(of: store.url(forFileName: clip.mediaFileName))
        #expect(abs(onDisk - 2) < 0.1)
    }

    @Test func portraitFootageStaysUpright() async throws {
        // Recorded as 480×270 with a quarter-turn, the way iPhone video is.
        let quarterTurn = CGAffineTransform(a: 0, b: 1, c: -1, d: 0, tx: 270, ty: 0)
        let source = try await movie(width: 480, height: 270, transform: quarterTurn)

        try await importTwoSeconds(of: source, request: request())

        let name = try #require(try clips().first?.mediaFileName)
        let frame = try await MediaTools.frame(of: store.url(forFileName: name), at: 0.5, maxPixels: 640)
        #expect(frame.height > frame.width)
    }

    @Test func anOccupiedDayKeepsItsClipAndLeavesNoStrayFile() async throws {
        try await importTwoSeconds(of: movie(), request: request())
        let before = storedFiles()

        await #expect(throws: ReelProject.Failure.self) {
            try await importTwoSeconds(of: movie(), request: request())
        }

        #expect(storedFiles() == before)
        #expect(try clips().map(\.mediaFileName) == before)
    }

    @Test func replacingRemovesTheOldFile() async throws {
        try await importTwoSeconds(of: movie(), request: request())
        let old = storedFiles()

        try await importTwoSeconds(of: movie(), request: request(replacing: true))

        #expect(storedFiles().count == 1)
        #expect(storedFiles() != old)
        #expect(try clips().map(\.mediaFileName) == storedFiles())
    }

    @Test func aCameraTakeIsMovedIntoTheStore() async throws {
        let take = try await movie(seconds: 1)

        try await saver.adoptRecording(at: take, length: .one, request: request())

        let clip = try #require(try clips().first)
        #expect(clip.source == .camera)
        #expect(!FileManager.default.fileExists(atPath: take.path))
        #expect(storedFiles() == [clip.mediaFileName])
    }

    @Test func aTakeThatCannotBeFiledIsKept() async throws {
        try await saver.adoptRecording(at: movie(seconds: 1), length: .one, request: request())
        let take = try await movie(seconds: 1)

        await #expect(throws: ReelProject.Failure.self) {
            try await saver.adoptRecording(at: take, length: .one, request: request())
        }

        #expect(FileManager.default.fileExists(atPath: take.path))
        #expect(storedFiles().count == 1)
    }

    @Test func deletingRemovesTheRecordAndTheFile() async throws {
        try await saver.adoptRecording(at: movie(seconds: 1), length: .one, request: request())

        try saver.delete(try #require(try clips().first))

        #expect(try clips().isEmpty)
        #expect(storedFiles().isEmpty)
    }

    @Test func aBrokenSourceLeavesNothingBehind() async throws {
        let junk = URL.temporaryDirectory.appending(path: "\(UUID().uuidString).mov")
        try Data("not a movie".utf8).write(to: junk)

        await #expect(throws: (any Error).self) {
            try await importTwoSeconds(of: junk, request: request())
        }

        #expect(try clips().isEmpty)
        #expect(storedFiles().isEmpty)
    }

    @Test func cleanupRemovesOnlyFilesNoRecordNeeds() async throws {
        try await saver.adoptRecording(at: movie(seconds: 1), length: .one, request: request())
        let kept = storedFiles()
        try Data("x".utf8).write(to: store.url(forFileName: "stray.mov"))

        ClipStorage.removeOrphans(in: store, context: context, now: Date.now.addingTimeInterval(2 * 60 * 60))

        #expect(storedFiles() == kept)
    }

    @Test func theJournalIsCreatedOnce() throws {
        let first = try ReelProject.journal(in: context)
        let second = try ReelProject.journal(in: context)

        #expect(first.id == second.id)
        #expect(try context.fetchCount(FetchDescriptor<ReelProject>()) == 1)
    }
}
