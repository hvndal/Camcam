import DetentCore
import Foundation
import Testing

struct ScratchSpaceTests {
    private let root = URL.temporaryDirectory
        .appending(path: "ScratchSpaceTests-\(UUID().uuidString)", directoryHint: .isDirectory)

    @Test func newFilesAreUniqueAndTheirFolderExists() throws {
        defer { try? FileManager.default.removeItem(at: root) }
        let scratch = ScratchSpace(root: root)

        let first = scratch.newURL(fileExtension: "mov")
        try Data("x".utf8).write(to: first)

        #expect(first != scratch.newURL(fileExtension: "mov"))
        #expect(first.pathExtension == "mov")
    }

    @Test func purgeRemovesEverythingLeftBehind() throws {
        defer { try? FileManager.default.removeItem(at: root) }
        let scratch = ScratchSpace(root: root)
        let abandoned = scratch.newURL(fileExtension: "mov")
        try Data("x".utf8).write(to: abandoned)

        scratch.purge()

        #expect(!FileManager.default.fileExists(atPath: abandoned.path))
    }
}
