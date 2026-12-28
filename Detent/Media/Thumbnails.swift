import CoreGraphics
import Foundation

/// Decoded frame tiles. Clip files never change once written, so the file name
/// is a sufficient key.
actor Thumbnails {
    static let shared = Thumbnails()

    private var cache: [URL: CGImage] = [:]

    func image(for url: URL, maxPixels: CGFloat) async -> CGImage? {
        if let cached = cache[url] { return cached }
        let middle = ((try? await MediaTools.duration(of: url)) ?? 0) / 2
        guard let image = try? await MediaTools.frame(of: url, at: middle, maxPixels: maxPixels) else { return nil }
        cache[url] = image
        return image
    }
}
