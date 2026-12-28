import DetentCore
import Foundation
import Testing

struct ClipFileStoreTests {
    private let root = FileManager.default.temporaryDirectory
        .appending(path: "ClipFileStoreTests-\(UUID().uuidString)", directoryHint: .isDirectory)

    private func write(_ name: String, in store: ClipFileStore, modified: Date) throws {
        let url = try store.url(forFileName: name)
        try Data("x".utf8).write(to: url)
        try FileManager.default.setAttributes([.modificationDate: modified], ofItemAtPath: url.path)
    }

    private func names(in store: ClipFileStore) throws -> [String] {
        try FileManager.default.contentsOfDirectory(atPath: store.directory.path).sorted()
    }

    @Test func prepareCreatesTheClipsDirectory() throws {
        defer { try? FileManager.default.removeItem(at: root) }
        let store = ClipFileStore(root: root)

        try store.prepare()

        var isDirectory: ObjCBool = false
        #expect(FileManager.default.fileExists(atPath: store.directory.path, isDirectory: &isDirectory))
        #expect(isDirectory.boolValue)
        #expect(store.directory.lastPathComponent == "Clips")
    }

    @Test func newFileNamesAreUniqueAndKeepTheExtension() {
        let store = ClipFileStore(root: root)

        let first = store.makeFileName(fileExtension: "mov")
        let second = store.makeFileName(fileExtension: "mov")

        #expect(first != second)
        #expect(first.hasSuffix(".mov"))
    }

    // The last two slip past a `Character`-based check: "/" joined to a
    // combining accent is one grapheme, and a NUL truncates the file path.
    @Test(arguments: ["", ".", "..", "../escape.mov", "nested/clip.mov", "../\u{301}x", "..\u{0}"])
    func namesThatLeaveTheDirectoryAreRejected(name: String) {
        let store = ClipFileStore(root: root)

        #expect(throws: ClipFileStore.Failure.invalidFileName) {
            try store.url(forFileName: name)
        }
    }

    @Test func orphanCleanupKeepsReferencedAndRecentFiles() throws {
        defer { try? FileManager.default.removeItem(at: root) }
        let store = ClipFileStore(root: root)
        try store.prepare()
        let now = Date(timeIntervalSince1970: 1_800_000_000)
        let old = now.addingTimeInterval(-7200)
        try write("kept.mov", in: store, modified: old)
        try write("orphan.mov", in: store, modified: old)
        try write("importing.mov", in: store, modified: now.addingTimeInterval(-10))

        let removed = try store.removeOrphans(referenced: ["kept.mov"], olderThan: 3600, now: now)

        #expect(removed == ["orphan.mov"])
        #expect(try names(in: store) == ["importing.mov", "kept.mov"])
    }

    /// An empty reference set usually means the records did not load, and
    /// deleting everything on that basis would destroy the diary.
    @Test func orphanCleanupWithNothingReferencedKeepsEverything() throws {
        defer { try? FileManager.default.removeItem(at: root) }
        let store = ClipFileStore(root: root)
        try store.prepare()
        let now = Date(timeIntervalSince1970: 1_800_000_000)
        try write("a.mov", in: store, modified: now.addingTimeInterval(-7200))

        #expect(try store.removeOrphans(referenced: [], olderThan: 3600, now: now) == [])
        #expect(try names(in: store) == ["a.mov"])
    }

    @Test func orphanCleanupWithoutADirectoryDoesNothing() throws {
        let store = ClipFileStore(root: root)

        #expect(try store.removeOrphans(referenced: [], olderThan: 0) == [])
    }
}
