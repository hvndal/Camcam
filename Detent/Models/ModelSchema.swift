import SwiftData

enum DetentSchema {
    static var models: [any PersistentModel.Type] {
        [ReelProject.self, DayClip.self]
    }

    static func makeContainer(inMemory: Bool = false) throws -> ModelContainer {
        let schema = Schema(models)
        let configuration = ModelConfiguration(
            schema: schema,
            isStoredInMemoryOnly: inMemory,
            // Zero servers: never mirror to iCloud, whatever entitlements exist.
            cloudKitDatabase: .none
        )
        return try ModelContainer(for: schema, configurations: [configuration])
    }
}
