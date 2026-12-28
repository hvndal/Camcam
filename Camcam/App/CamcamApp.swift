import SwiftData
import SwiftUI

@main
struct CamcamApp: App {
    private let container: ModelContainer

    init() {
        do {
            container = try CamcamSchema.makeContainer()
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
