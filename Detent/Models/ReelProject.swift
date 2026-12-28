import DetentCore
import Foundation
import SwiftData

/// One reel: a set of days, at most one clip per day.
@Model
final class ReelProject {
    var id: UUID
    var title: String
    var createdAt: Date

    @Relationship(deleteRule: .cascade, inverse: \DayClip.project)
    var clips: [DayClip] = []

    init(id: UUID = UUID(), title: String, createdAt: Date = .now) {
        self.id = id
        self.title = title
        self.createdAt = createdAt
    }

    enum Failure: Error, Equatable {
        case dayOccupied(DayKey)
    }

    func clip(on day: DayKey) -> DayClip? {
        clips.first { $0.dayKey == day.rawValue }
    }

    /// Files a clip under this reel.
    ///
    /// A filled day is never overwritten silently: this throws unless the caller
    /// passes `replacingExisting`. A `#Unique` constraint would not do, because
    /// SwiftData resolves a collision by upserting.
    ///
    /// The replaced clip's media stays on disk until orphan cleanup.
    func add(_ clip: DayClip, in context: ModelContext, replacingExisting: Bool = false) throws {
        // Filing a clip that is already here must not count as a collision.
        if clips.contains(where: { $0 === clip }) { return }
        if let existing = self.clip(on: clip.day) {
            guard replacingExisting else { throw Failure.dayOccupied(clip.day) }
            clips.removeAll { $0 === existing }
            context.delete(existing)
        }
        // Insert first, then link from the to-many side: the reliable order.
        context.insert(clip)
        clips.append(clip)
    }
}
