import DetentCore
import SwiftData
import SwiftUI

/// The frames of one month, three to a row, ruled like cut film.
struct MonthGrid: View {
    private let month: MonthRef
    private let today: DayKey
    private let footage: Set<DayKey>
    private let onSelect: (SheetDay) -> Void

    @Query private var clips: [DayClip]

    init(month: MonthRef, today: DayKey, footage: Set<DayKey>, onSelect: @escaping (SheetDay) -> Void) {
        self.month = month
        self.today = today
        self.footage = footage
        self.onSelect = onSelect
        let first = month.year * 10_000 + month.month * 100 + 1
        let last = first + 30
        _clips = Query(filter: #Predicate<DayClip> { $0.dayKey >= first && $0.dayKey <= last })
    }

    var body: some View {
        let files = Dictionary(clips.map { ($0.day, $0.mediaFileName) }, uniquingKeysWith: { first, _ in first })
        let tiles = SheetDay.month(month, today: today, filled: Set(files.keys), footage: footage)
        let columns = DesignTokens.Frame.columns
        let fillers = (columns - tiles.count % columns) % columns

        LazyVGrid(
            columns: Array(
                repeating: GridItem(.flexible(), spacing: DesignTokens.Stroke.hairline),
                count: columns
            ),
            spacing: DesignTokens.Stroke.hairline
        ) {
            ForEach(tiles) { tile in
                Button {
                    onSelect(tile)
                } label: {
                    FrameTile(tile: tile, fileName: files[tile.day])
                }
                .buttonStyle(.plain)
                .disabled(tile.content == .future)
                .accessibilityLabel(Text(label(for: tile)))
                .accessibilityValue(tile.isToday ? Text("tile.today") : Text(verbatim: ""))
            }
            // Blank paper to finish the last row, so the rules stay hairlines.
            ForEach(0..<fillers, id: \.self) { _ in
                FrameTile(tile: tiles[0], fileName: nil)
                    .hidden()
                    .background(DesignTokens.Palette.canvas.color)
                    .accessibilityHidden(true)
            }
        }
        .padding(.vertical, DesignTokens.Stroke.hairline)
        .background(DesignTokens.Palette.hairline.color)
    }

    private func label(for tile: SheetDay) -> LocalizedStringResource {
        let date = tile.day.date().formatted(Date.FormatStyle.sheet().month(.wide).day())
        return switch tile.content {
        case .filled: "tile.filled \(date)"
        case .empty(hasFootage: true): "tile.footage \(date)"
        case .empty(hasFootage: false): "tile.empty \(date)"
        case .future: "tile.future \(date)"
        }
    }
}
