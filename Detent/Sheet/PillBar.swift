import SwiftUI

/// Floating navigation. Auto-Fill arrives in M3 and Reel in M5.
struct PillBar: View {
    var body: some View {
        // Capped like a system tab bar; the large content viewer covers the rest.
        chrome.dynamicTypeSize(...DynamicTypeSize.accessibility1)
    }

    @ViewBuilder private var chrome: some View {
        if #available(iOS 26.0, *) {
            GlassEffectContainer {
                items.glassEffect(.regular.interactive(), in: .capsule)
            }
        } else {
            items
                .background(DesignTokens.Palette.surface.color, in: Capsule())
                .overlay(
                    Capsule().strokeBorder(DesignTokens.Palette.hairline.color, lineWidth: DesignTokens.Stroke.outline)
                )
        }
    }

    private var items: some View {
        HStack(spacing: DesignTokens.Spacing.extraSmall) {
            item("sheet.tab.sheet")
                .accessibilityAddTraits(.isSelected)
            item("sheet.tab.autofill")
                .disabled(true)
            item("sheet.tab.reel")
                .disabled(true)
        }
        .padding(.horizontal, DesignTokens.Spacing.small)
    }

    private func item(_ title: LocalizedStringKey) -> some View {
        PillItem(title: title)
    }

    private struct PillItem: View {
        let title: LocalizedStringKey

        @Environment(\.isEnabled) private var isEnabled

        var body: some View {
            Button {} label: {
                Text(title)
                    .font(DesignTokens.Typography.label)
                    .tracking(DesignTokens.Tracking.shortLabel)
                    .foregroundStyle(
                        isEnabled ? DesignTokens.Palette.inkPrimary.color : DesignTokens.Palette.inkSecondary.color
                    )
                    .padding(.horizontal, DesignTokens.Spacing.medium)
                    .frame(minHeight: DesignTokens.Control.target)
            }
            .buttonStyle(.plain)
            .accessibilityShowsLargeContentViewer()
        }
    }
}
