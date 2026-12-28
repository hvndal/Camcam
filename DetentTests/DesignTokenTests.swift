import Foundation
import Testing
import UIKit
@testable import Detent

@MainActor
struct DesignTokenTests {
    private func hex(_ color: UIColor, _ style: UIUserInterfaceStyle) -> UInt32 {
        let resolved = color.resolvedColor(with: UITraitCollection(userInterfaceStyle: style))
        var red: CGFloat = 0, green: CGFloat = 0, blue: CGFloat = 0, alpha: CGFloat = 0
        resolved.getRed(&red, green: &green, blue: &blue, alpha: &alpha)
        let byte = { (component: CGFloat) in UInt32((component * 255).rounded()) }
        return byte(red) << 16 | byte(green) << 8 | byte(blue)
    }

    @Test(arguments: DesignTokens.Palette.allCases)
    func colourFollowsTheAppearance(token: DesignTokens.Palette) {
        #expect(hex(token.uiColor, .light) == token.hex.light)
        #expect(hex(token.uiColor, .dark) == token.hex.dark)
    }

    /// The first frame the user sees must already be canvas, not white or black.
    @Test func launchScreenUsesTheCanvasColour() throws {
        let launchScreen = try #require(Bundle.main.object(forInfoDictionaryKey: "UILaunchScreen") as? [String: Any])
        let name = try #require(launchScreen["UIColorName"] as? String)
        let colour = try #require(UIColor(named: name))

        #expect(hex(colour, .light) == DesignTokens.Palette.canvas.hex.light)
        #expect(hex(colour, .dark) == DesignTokens.Palette.canvas.hex.dark)
    }
}
