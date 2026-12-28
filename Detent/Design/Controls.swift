import DetentCore
import SwiftUI

/// A flat drafting-table button: ink on paper with a hairline rule.
struct DraftButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(DesignTokens.Typography.label)
            .foregroundStyle(
                isEnabled ? DesignTokens.Palette.inkPrimary.color : DesignTokens.Palette.inkSecondary.color
            )
            .frame(maxWidth: .infinity, minHeight: DesignTokens.Control.target)
            .padding(.horizontal, DesignTokens.Spacing.medium)
            .background(
                configuration.isPressed ? DesignTokens.Palette.hairline.color : DesignTokens.Palette.surface.color
            )
            .overlay(
                RoundedRectangle(cornerRadius: DesignTokens.Radius.frame)
                    .strokeBorder(DesignTokens.Palette.hairline.color, lineWidth: DesignTokens.Stroke.outline)
            )
            .clipShape(RoundedRectangle(cornerRadius: DesignTokens.Radius.frame))
    }
}

struct ClipLengthPicker: View {
    @Binding var selection: ClipLength
    let options: [ClipLength]

    var body: some View {
        Picker("capture.length", selection: $selection) {
            ForEach(options, id: \.self) { length in
                Text("length.seconds \(length.rawValue)")
                    .tag(length)
            }
        }
        .pickerStyle(.segmented)
    }
}
