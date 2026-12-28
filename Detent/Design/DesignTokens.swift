import SwiftUI
import UIKit

/// Every colour, type style and measurement in the app.
///
/// Aesthetic: 35mm contact sheet meets a Braun pocket tape deck. No gradients,
/// no drop shadows, no glows.
enum DesignTokens {
    /// Light is "Contact Paper", dark is "Darkroom".
    enum Palette: CaseIterable, Sendable {
        /// App background and Museum Frame border.
        case canvas
        /// Auto-Fill tray, dial backing, empty slots.
        case surface
        /// 0.5pt drafting rules and dividers.
        case hairline
        /// Headers, active labels, stamps.
        case inkPrimary
        /// Frame numbers, weather tags, empty hints.
        case inkSecondary
        /// Record dot, dial needle and active day. Nothing else.
        case signal

        var hex: (light: UInt32, dark: UInt32) {
            switch self {
            case .canvas: (0xF4F1EA, 0x121110)
            case .surface: (0xEAE5DB, 0x1C1A18)
            case .hairline: (0xD6CFC3, 0x2C2824)
            case .inkPrimary: (0x1A1816, 0xF2EDE4)
            case .inkSecondary: (0x6B655D, 0x9A9287)
            case .signal: (0xD94826, 0xF05A36)
            }
        }

        var uiColor: UIColor {
            let pair = hex
            return UIColor { traits in
                UIColor(rgb: traits.userInterfaceStyle == .dark ? pair.dark : pair.light)
            }
        }

        var color: Color { Color(uiColor: uiColor) }
    }

    /// Text styles rather than point sizes, so everything follows Dynamic Type.
    /// System designs only: Apple fonts are never bundled (TN3214).
    enum Typography {
        static let editorialTitle = Font.system(.largeTitle, design: .serif)
        static let sheetTitle = Font.system(.title3, design: .serif)
        static let frameNumber = Font.system(.caption2, design: .monospaced).monospacedDigit()
        static let stamp = Font.system(.caption, design: .monospaced).monospacedDigit()
        static let dialTick = Font.system(.caption2, design: .monospaced, weight: .medium).monospacedDigit()
        static let label = Font.system(.subheadline, design: .default, weight: .medium)
    }

    enum Tracking {
        static let shortLabel: CGFloat = -0.2
    }

    enum Radius {
        /// Cut film, not rounded cards.
        static let frame: CGFloat = 2
    }

    enum Stroke {
        static let hairline: CGFloat = 0.5
        static let outline: CGFloat = 1
    }

    /// Measurements of a contact sheet frame.
    enum Frame {
        static let columns = 3
        /// Portrait, so faces survive the crop from 9:16.
        static let aspectRatio: CGFloat = 3 / 4
        static let footageDot: CGFloat = 6
        static let perforationDash: [CGFloat] = [3, 3]
        static let perforationOpacity: Double = 0.45
        static let lockedOpacity: Double = 0.35
        /// Longest edge, in pixels, of a decoded thumbnail.
        static let thumbnailPixels: CGFloat = 640
    }

    enum Control {
        static let target: CGFloat = 44
        static let recordRing: CGFloat = 72
        static let recordDot: CGFloat = 56
        static let recordStop: CGFloat = 28
        static let quickAddHeight: CGFloat = 220
        static let filmstripHeight: CGFloat = 56
        static let filmstripFrames = 8
        static let filmstripPixels: CGFloat = 160
    }

    enum Spacing {
        static let extraSmall: CGFloat = 4
        static let small: CGFloat = 8
        static let medium: CGFloat = 16
        static let large: CGFloat = 24
        static let extraLarge: CGFloat = 32
    }
}

private extension UIColor {
    convenience init(rgb: UInt32) {
        self.init(
            red: CGFloat((rgb >> 16) & 0xFF) / 255,
            green: CGFloat((rgb >> 8) & 0xFF) / 255,
            blue: CGFloat(rgb & 0xFF) / 255,
            alpha: 1
        )
    }
}
