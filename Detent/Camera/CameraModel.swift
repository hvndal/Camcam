import AVFoundation
import DetentCore
import Observation

@MainActor @Observable
final class CameraModel {
    enum Phase: Equatable {
        case starting
        case ready
        case recording
        case review(URL)
        case denied
        case unavailable
    }

    private(set) var phase = Phase.starting
    var length = ClipLength.one
    var recordingFailed = false

    let service = CameraService()

    func start() async {
        guard CameraService.hasCamera else {
            phase = .unavailable
            return
        }
        guard await AVCaptureDevice.requestAccess(for: .video) else {
            phase = .denied
            return
        }
        // Without the microphone the clip is silent, which beats no clip.
        let audio = await AVCaptureDevice.requestAccess(for: .audio)
        do {
            try await service.start(withAudio: audio)
            phase = .ready
        } catch {
            phase = .unavailable
        }
    }

    func record() async {
        guard phase == .ready else { return }
        phase = .recording
        do {
            let url = try await service.record(seconds: length.seconds)
            await service.stop()
            let recorded = (try? await MediaTools.duration(of: url)) ?? 0
            guard length.accepts(recordedDuration: recorded) else {
                // Interrupted part way: offer a fresh take, not a stub.
                try? FileManager.default.removeItem(at: url)
                recordingFailed = true
                phase = .starting
                await start()
                return
            }
            phase = .review(url)
        } catch {
            phase = .ready
            recordingFailed = true
        }
    }

    func flip() async {
        guard phase == .ready else { return }
        try? await service.flip()
    }

    func retake() async {
        discardTake()
        phase = .starting
        await start()
    }

    func close() async {
        await service.stop()
    }

    /// Removes a take that was not kept. A kept take has already been moved.
    func discardTake() {
        if case .review(let url) = phase {
            try? FileManager.default.removeItem(at: url)
        }
    }
}
