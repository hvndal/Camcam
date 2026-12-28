import AVFoundation
import DetentCore
import Foundation

/// Reading and cutting video files. Everything runs off the main actor.
enum MediaTools {
    enum Failure: Error {
        case cannotExport
    }

    @concurrent
    static func duration(of url: URL) async throws -> TimeInterval {
        try await AVURLAsset(url: url).load(.duration).seconds
    }

    /// When the footage was shot, if the file says.
    @concurrent
    static func creationDate(of url: URL) async -> Date? {
        guard let item = try? await AVURLAsset(url: url).load(.creationDate) else { return nil }
        return try? await item.load(.dateValue)
    }

    /// An upright frame, scaled so neither edge exceeds `maxPixels`.
    @concurrent
    static func frame(of url: URL, at seconds: TimeInterval, maxPixels: CGFloat) async throws -> CGImage {
        let generator = AVAssetImageGenerator(asset: AVURLAsset(url: url))
        generator.appliesPreferredTrackTransform = true
        generator.maximumSize = CGSize(width: maxPixels, height: maxPixels)
        return try await generator.image(at: CMTime(seconds: seconds, preferredTimescale: 600)).image
    }

    /// Frame-accurate cut. Re-encodes, because a passthrough cut can only start
    /// on a keyframe. HEVC keeps HDR footage in HDR.
    @concurrent
    static func trim(_ source: URL, to destination: URL, window: TrimWindow) async throws {
        let asset = AVURLAsset(url: source)
        let hevc = AVAssetExportPresetHEVCHighestQuality
        let supportsHEVC = await AVAssetExportSession.compatibility(
            ofExportPreset: hevc, with: asset, outputFileType: .mov
        )
        guard let session = AVAssetExportSession(
            asset: asset,
            presetName: supportsHEVC ? hevc : AVAssetExportPresetHighestQuality
        ) else { throw Failure.cannotExport }

        session.timeRange = CMTimeRange(
            start: CMTime(seconds: window.start, preferredTimescale: 600),
            duration: CMTime(seconds: window.duration, preferredTimescale: 600)
        )
        try await session.export(to: destination, as: .mov)
    }
}
