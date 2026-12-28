import Foundation

/// Owns the `Clips` directory where trimmed source media lives.
///
/// Records keep bare file names, never paths: the app's container path changes
/// between installs and restores.
public struct ClipFileStore: Sendable {
    public enum Failure: Error, Equatable {
        case invalidFileName
    }

    public let directory: URL

    /// - Parameter root: normally the app's Application Support directory.
    public init(root: URL) {
        directory = root.appending(path: "Clips", directoryHint: .isDirectory)
    }

    public func prepare() throws {
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    }

    public func makeFileName(fileExtension: String) -> String {
        "\(UUID().uuidString).\(fileExtension)"
    }

    public func url(forFileName name: String) throws -> URL {
        // Separators are checked byte by byte, as the file system sees them.
        let forbidden: [UInt8] = [UInt8(ascii: "/"), 0]
        guard !name.isEmpty, name != ".", name != "..", !name.utf8.contains(where: forbidden.contains) else {
            throw Failure.invalidFileName
        }
        return directory.appending(path: name, directoryHint: .notDirectory)
    }

    /// Deletes files no record points to, and returns their names.
    ///
    /// - Parameter age: files modified more recently than this are kept, so an
    ///   import that has not been saved yet is not deleted from under itself.
    @discardableResult
    public func removeOrphans(
        referenced: Set<String>,
        olderThan age: TimeInterval,
        now: Date = .now
    ) throws -> [String] {
        let manager = FileManager.default
        // Nothing referenced more often means the records failed to load than
        // that every file is junk, so delete nothing.
        guard !referenced.isEmpty, manager.fileExists(atPath: directory.path) else { return [] }

        var removed: [String] = []
        for name in try manager.contentsOfDirectory(atPath: directory.path) where !referenced.contains(name) {
            let url = try url(forFileName: name)
            let attributes = try manager.attributesOfItem(atPath: url.path)
            guard let modified = attributes[.modificationDate] as? Date,
                  now.timeIntervalSince(modified) > age
            else { continue }
            try manager.removeItem(at: url)
            removed.append(name)
        }
        return removed.sorted()
    }
}
