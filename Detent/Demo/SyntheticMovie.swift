#if DEBUG
import AVFoundation

/// Writes small silent test footage, for demos and tests only.
enum SyntheticMovie {
    struct RGB: Sendable {
        let red: UInt8, green: UInt8, blue: UInt8

        init(_ hex: UInt32) {
            red = UInt8((hex >> 16) & 0xFF)
            green = UInt8((hex >> 8) & 0xFF)
            blue = UInt8(hex & 0xFF)
        }

        func scaled(_ factor: Double) -> RGB {
            let scale = { (value: UInt8) in UInt32(min(Double(value) * factor, 255)) }
            return RGB(scale(red) << 16 | scale(green) << 8 | scale(blue))
        }
    }

    enum Failure: Error {
        case cannotWrite
    }

    static let filmColours: [RGB] = [
        RGB(0x8A6F52), RGB(0x3E4A45), RGB(0xB48B5E), RGB(0x5A3B33), RGB(0x6B7A83), RGB(0x9C8466),
    ]

    /// - Parameter colours: one per second of footage, cycling.
    @concurrent
    static func write(
        to url: URL,
        seconds: Double,
        colours: [RGB],
        width: Int = 270,
        height: Int = 480,
        transform: CGAffineTransform = .identity
    ) async throws {
        let writer = try AVAssetWriter(outputURL: url, fileType: .mov)
        let input = AVAssetWriterInput(mediaType: .video, outputSettings: [
            AVVideoCodecKey: AVVideoCodecType.h264,
            AVVideoWidthKey: width,
            AVVideoHeightKey: height,
        ])
        input.transform = transform
        let adaptor = AVAssetWriterInputPixelBufferAdaptor(
            assetWriterInput: input,
            sourcePixelBufferAttributes: [
                kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA,
                kCVPixelBufferWidthKey as String: width,
                kCVPixelBufferHeightKey as String: height,
            ]
        )
        writer.add(input)
        guard writer.startWriting() else { throw writer.error ?? Failure.cannotWrite }
        writer.startSession(atSourceTime: .zero)

        let framesPerSecond = 30
        let count = Int(seconds * Double(framesPerSecond))
        for index in 0..<count {
            while !input.isReadyForMoreMediaData {
                try await Task.sleep(for: .milliseconds(2))
            }
            guard let pool = adaptor.pixelBufferPool else { throw Failure.cannotWrite }
            var buffer: CVPixelBuffer?
            CVPixelBufferPoolCreatePixelBuffer(nil, pool, &buffer)
            guard let buffer else { throw Failure.cannotWrite }
            fill(buffer, with: colours[(index / framesPerSecond) % colours.count])
            let time = CMTime(value: CMTimeValue(index), timescale: CMTimeScale(framesPerSecond))
            guard adaptor.append(buffer, withPresentationTime: time) else {
                throw writer.error ?? Failure.cannotWrite
            }
        }
        input.markAsFinished()
        writer.endSession(atSourceTime: CMTime(value: CMTimeValue(count), timescale: CMTimeScale(framesPerSecond)))
        await writer.finishWriting()
        guard writer.status == .completed else { throw writer.error ?? Failure.cannotWrite }
    }

    /// Three flat bands, so a frame reads as sky, subject and ground.
    private static func fill(_ buffer: CVPixelBuffer, with colour: RGB) {
        CVPixelBufferLockBaseAddress(buffer, [])
        defer { CVPixelBufferUnlockBaseAddress(buffer, []) }
        guard let base = CVPixelBufferGetBaseAddress(buffer) else { return }
        let width = CVPixelBufferGetWidth(buffer)
        let height = CVPixelBufferGetHeight(buffer)
        let stride = CVPixelBufferGetBytesPerRow(buffer)
        let bands = [colour.scaled(1.35), colour, colour.scaled(0.55)]
        for row in 0..<height {
            let band = bands[row < height * 2 / 5 ? 0 : row < height * 7 / 10 ? 1 : 2]
            let pixels = base.advanced(by: row * stride).assumingMemoryBound(to: UInt8.self)
            for column in 0..<width {
                pixels[column * 4] = band.blue
                pixels[column * 4 + 1] = band.green
                pixels[column * 4 + 2] = band.red
                pixels[column * 4 + 3] = 255
            }
        }
    }
}
#endif
