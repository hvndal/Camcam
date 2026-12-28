import DetentCore
import SwiftUI

struct QuickAddSheet: View {
    let request: ClipRequest
    let onShoot: () -> Void
    let onPick: () -> Void

    var body: some View {
        VStack(spacing: DesignTokens.Spacing.small) {
            Text(request.day.date(), format: .dateTime.weekday(.wide).month(.wide).day())
                .font(DesignTokens.Typography.sheetTitle)
                .foregroundStyle(DesignTokens.Palette.inkPrimary.color)
                .accessibilityAddTraits(.isHeader)
                .padding(.bottom, DesignTokens.Spacing.small)
            Button("add.shoot", action: onShoot)
            Button("add.pick", action: onPick)
        }
        .buttonStyle(DraftButtonStyle())
        .padding(DesignTokens.Spacing.large)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(DesignTokens.Palette.canvas.color)
        .presentationDetents([.height(DesignTokens.Control.quickAddHeight)])
    }
}
