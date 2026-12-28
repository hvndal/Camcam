import SwiftUI

/// The M1 shell: month title, drafting rule and empty hint.
/// M2 replaces the body below the rule with the contact sheet grid.
struct RootView: View {
    var body: some View {
        VStack(alignment: .leading, spacing: DesignTokens.Spacing.medium) {
            Text(Date.now, format: .dateTime.month(.wide).year())
                .font(DesignTokens.Typography.editorialTitle)
                .foregroundStyle(DesignTokens.Palette.inkPrimary.color)
                .accessibilityAddTraits(.isHeader)

            Rectangle()
                .fill(DesignTokens.Palette.hairline.color)
                .frame(height: DesignTokens.Stroke.hairline)

            Text("sheet.empty.hint")
                .font(DesignTokens.Typography.label)
                .foregroundStyle(DesignTokens.Palette.inkSecondary.color)
        }
        .padding(DesignTokens.Spacing.large)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(DesignTokens.Palette.canvas.color)
    }
}

#Preview("Contact Paper") {
    RootView()
}

#Preview("Darkroom") {
    RootView()
        .preferredColorScheme(.dark)
}
