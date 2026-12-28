import SwiftData
import SwiftUI

@main
struct DetentApp: App {
    private let container: ModelContainer

    init() {
        do {
            container = try DetentSchema.makeContainer()
        } catch {
            fatalError("Could not open the local store: \(error)")
        }
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                // Vermilion is reserved for the record dot, dial needle and
                // active day, so the app-wide tint is ink.
                .tint(DesignTokens.Palette.inkPrimary.color)
        }
        .modelContainer(container)
    }
}
