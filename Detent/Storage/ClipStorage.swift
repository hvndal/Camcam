import DetentCore
import Foundation
import SwiftData

enum ClipStorage {
    /// How long a file nothing points to is left alone.
    static let orphanGracePeriod: TimeInterval = 60 * 60

    static var standard: ClipFileStore {
        ClipFileStore(root: .applicationSupportDirectory)
    }

    /// Deletes media no record needs. Does nothing if the records cannot be read.
    static func removeOrphans(in store: ClipFileStore, context: ModelContext, now: Date = .now) {
        guard let referenced = try? DayClip.referencedMediaFileNames(in: context) else { return }
        _ = try? store.removeOrphans(referenced: referenced, olderThan: orphanGracePeriod, now: now)
    }
}
