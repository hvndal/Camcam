import DetentCore
import SwiftUI

struct QuickAddSheet: View {
    let request: ClipRequest
    let onShoot: () -> Void
    let onPick: () -> Void

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        ScrollView {
            content
        }
        .background(DesignTokens.Palette.canvas.color)
        .presentationDetents(typeSize.isAccessibilitySize ? [.large] : [.height(DesignTokens.Control.quickAddHeight)])
    }

    private var content: some View {
        VStack(spacing: DesignTokens.Spacing.small) {
            Text(verbatim: request.day.date().formatted(Date.FormatStyle.sheet().weekday(.wide).month(.wide).day()))
                .font(DesignTokens.Typography.sheetTitle)
                .foregroundStyle(DesignTokens.Palette.inkPrimary.color)
                .accessibilityAddTraits(.isHeader)
                .padding(.bottom, DesignTokens.Spacing.small)
            Button("add.shoot", action: onShoot)
            Button("add.pick", action: onPick)
        }
        .buttonStyle(DraftButtonStyle())
        .padding(DesignTokens.Spacing.large)
        .frame(maxWidth: .infinity)
    }
}
