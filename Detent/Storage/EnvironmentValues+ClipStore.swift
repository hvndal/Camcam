import DetentCore
import SwiftUI

extension EnvironmentValues {
    /// Where clip media lives. Overridden by demos and tests.
    @Entry var clipStore: ClipFileStore = ClipStorage.standard
}
