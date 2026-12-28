import Foundation

/// Working files that are only needed while the app is running: picker copies
/// and unsaved camera takes. Purged at launch, when none can be in use.
public struct ScratchSpace: Sendable {
    private let directory: URL

    public init(root: URL = .temporaryDirectory) {
        directory = root.appending(path: "Scratch", directoryHint: .isDirectory)
    }

    /// A fresh, unused location. Creates the folder if needed.
    public func newURL(fileExtension: String) -> URL {
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        return directory.appending(path: "\(UUID().uuidString).\(fileExtension)", directoryHint: .notDirectory)
    }

    public func purge() {
        try? FileManager.default.removeItem(at: directory)
    }
}
