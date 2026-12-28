import DetentCore
import SwiftUI

/// One frame of the contact sheet: a number in the film margin, then the frame.
struct FrameTile: View {
    let tile: SheetDay
    let fileName: String?

    @Environment(\.clipStore) private var store
    @State private var thumbnail: CGImage?

    var body: some View {
        VStack(alignment: .leading, spacing: DesignTokens.Spacing.extraSmall) {
            margin
            frame
                .aspectRatio(DesignTokens.Frame.aspectRatio, contentMode: .fit)
                .clipShape(RoundedRectangle(cornerRadius: DesignTokens.Radius.frame))
        }
        .padding(DesignTokens.Spacing.extraSmall)
        .background(DesignTokens.Palette.canvas.color)
        .contentShape(Rectangle())
        .task(id: fileName) {
            guard let fileName, let url = try? store.url(forFileName: fileName) else {
                thumbnail = nil
                return
            }
            thumbnail = await Thumbnails.shared.image(for: url, maxPixels: DesignTokens.Frame.thumbnailPixels)
        }
    }

    /// The day number lives here, never over a face.
    private var margin: some View {
        HStack {
            Text(tile.day.day, format: .number.precision(.integerLength(2)))
                .font(DesignTokens.Typography.frameNumber)
                .foregroundStyle(
                    tile.isToday ? DesignTokens.Palette.signal.color : DesignTokens.Palette.inkSecondary.color
                )
            Spacer(minLength: 0)
            if case .empty(hasFootage: true) = tile.content {
                Circle()
                    .strokeBorder(DesignTokens.Palette.inkSecondary.color, lineWidth: DesignTokens.Stroke.outline)
                    .frame(width: DesignTokens.Frame.footageDot, height: DesignTokens.Frame.footageDot)
            }
        }
    }

    @ViewBuilder private var frame: some View {
        switch tile.content {
        case .filled:
            DesignTokens.Palette.surface.color
                .overlay {
                    if let thumbnail {
                        Image(decorative: thumbnail, scale: 1)
                            .resizable()
                            .scaledToFill()
                    }
                }
                .clipped()
        case .empty:
            perforatedSlot
                .overlay {
                    Image(systemName: "plus")
                        .font(DesignTokens.Typography.label)
                        .foregroundStyle(DesignTokens.Palette.inkSecondary.color)
                }
        case .future:
            perforatedSlot
                .opacity(DesignTokens.Frame.lockedOpacity)
        }
    }

    private var perforatedSlot: some View {
        RoundedRectangle(cornerRadius: DesignTokens.Radius.frame)
            .strokeBorder(
                DesignTokens.Palette.inkSecondary.color.opacity(DesignTokens.Frame.perforationOpacity),
                style: StrokeStyle(lineWidth: DesignTokens.Stroke.outline, dash: DesignTokens.Frame.perforationDash)
            )
    }
}
