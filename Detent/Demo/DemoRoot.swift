#if DEBUG
import DetentCore
import SwiftData
import SwiftUI

/// Screens that can be opened directly with `-DetentDemo <name>`, seeded with
/// synthetic footage in a throwaway store. CI screenshots these.
enum DemoScreen: String {
    case sheet, quickadd, day, trim, capture

    static var requested: DemoScreen? {
        let arguments = ProcessInfo.processInfo.arguments
        guard let flag = arguments.firstIndex(of: "-DetentDemo"), arguments.indices.contains(flag + 1) else {
            return nil
        }
        return DemoScreen(rawValue: arguments[flag + 1])
    }
}

struct DemoRoot: View {
    let screen: DemoScreen

    private struct Seeded {
        let footage: Set<DayKey>
        let sheet: ContactSheetView.SheetRoute?
        let cover: ContactSheetView.CoverRoute?
    }

    @Environment(\.modelContext) private var context
    @State private var seeded: Seeded?
    @State private var store = ClipFileStore(
        root: URL.temporaryDirectory.appending(path: "demo-\(UUID().uuidString)", directoryHint: .isDirectory)
    )

    var body: some View {
        if let seeded {
            ContactSheetView(
                footage: PhotoFootage(fixedDays: seeded.footage),
                sheet: seeded.sheet,
                cover: seeded.cover
            )
            .environment(\.clipStore, store)
        } else {
            DesignTokens.Palette.canvas.color
                .ignoresSafeArea()
                .task {
                    do {
                        seeded = try await seed()
                        // Tells the screenshot script the data is in place.
                        try Data().write(to: URL.temporaryDirectory.appending(path: "demo-ready"))
                    } catch {
                        print("Demo seeding failed: \(error)")
                    }
                }
        }
    }

    private func seed() async throws -> Seeded {
        let today = DayKey(date: .now)
        let past = MonthRef(containing: today).days.filter { $0 < today }
        let pick = { (indexes: [Int]) in indexes.filter(past.indices.contains).map { past[$0] } }
        let saver = ClipSaver(store: store, context: context)

        for (number, day) in pick([0, 1, 3, 4, 6, 8, 9, 10, 13, 14, 15, 18, 20, 21, 22, 25]).enumerated() {
            let take = ScratchSpace().newURL(fileExtension: "mov")
            let colour = SyntheticMovie.filmColours[number % SyntheticMovie.filmColours.count]
            try await SyntheticMovie.write(to: take, seconds: 1, colours: [colour])
            try await saver.adoptRecording(at: take, length: .one, request: ClipRequest(day: day, replacing: false))
        }

        let open = pick([2]).first ?? today
        var sheet: ContactSheetView.SheetRoute?
        var cover: ContactSheetView.CoverRoute?
        switch screen {
        case .sheet:
            break
        case .quickadd:
            sheet = .add(ClipRequest(day: open, replacing: false))
        case .day:
            sheet = .day(past.first ?? today)
        case .trim:
            let source = ScratchSpace().newURL(fileExtension: "mov")
            try await SyntheticMovie.write(to: source, seconds: 6, colours: SyntheticMovie.filmColours)
            cover = .trim(TrimSource(
                request: ClipRequest(day: open, replacing: false), url: source, assetIdentifier: nil
            ))
        case .capture:
            cover = .capture(ClipRequest(day: today, replacing: false))
        }
        return Seeded(footage: Set(pick([2, 7, 11, 19, 23, 24])), sheet: sheet, cover: cover)
    }
}
#endif
