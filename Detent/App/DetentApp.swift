import SwiftData
import SwiftUI

@main
struct DetentApp: App {
    private let container: ModelContainer

    init() {
        do {
            #if DEBUG
            container = try DetentSchema.makeContainer(inMemory: DemoScreen.requested != nil)
            #else
            container = try DetentSchema.makeContainer()
            #endif
        } catch {
            fatalError("Could not open the local store: \(error)")
        }
    }

    var body: some Scene {
        WindowGroup {
            root
                // Vermilion is reserved for the record dot, dial needle and
                // active day, so the app-wide tint is ink.
                .tint(DesignTokens.Palette.inkPrimary.color)
        }
        .modelContainer(container)
    }

    @ViewBuilder private var root: some View {
        #if DEBUG
        if let screen = DemoScreen.requested {
            DemoRoot(screen: screen)
        } else {
            ContactSheetView()
        }
        #else
        ContactSheetView()
        #endif
    }
}
