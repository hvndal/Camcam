import Foundation
import SwiftData

extension ReelProject {
    /// The single journal every day is filed into. Created on first use.
    static func journal(in context: ModelContext) throws -> ReelProject {
        var descriptor = FetchDescriptor<ReelProject>(sortBy: [SortDescriptor(\.createdAt)])
        descriptor.fetchLimit = 1
        if let existing = try context.fetch(descriptor).first { return existing }

        let journal = ReelProject(title: "")
        context.insert(journal)
        try context.save()
        return journal
    }
}
