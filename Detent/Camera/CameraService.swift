@preconcurrency import AVFoundation
import DetentCore
import Foundation

/// Hands the capture session to the preview layer. The session is only
/// configured and run on `CameraService`'s queue.
struct CameraPreviewSource: @unchecked Sendable {
    let session: AVCaptureSession
}

/// Owns the capture session. Its executor is a serial queue because session
/// calls such as `startRunning` block.
actor CameraService {
    enum Failure: Error {
        case unavailable
        case busy
        case recordingFailed
    }

    private let queue = DispatchSerialQueue(label: "detent.camera")
    nonisolated var unownedExecutor: UnownedSerialExecutor { queue.asUnownedSerialExecutor() }

    nonisolated let previewSource: CameraPreviewSource
    private let session: AVCaptureSession
    private let output = AVCaptureMovieFileOutput()
    private var videoInput: AVCaptureDeviceInput?
    private var audioInput: AVCaptureDeviceInput?
    private var rotation: AVCaptureDevice.RotationCoordinator?
    private var recorder: RecordingDelegate?
    private var position: AVCaptureDevice.Position = .back
    private var isConfigured = false

    init() {
        let session = AVCaptureSession()
        self.session = session
        previewSource = CameraPreviewSource(session: session)
    }

    static var hasCamera: Bool {
        AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back) != nil
    }

    func start(withAudio: Bool) throws {
        // A call can hold the audio session. A silent clip beats no camera.
        var audio = withAudio
        if audio {
            do { try activateAudio() } catch { audio = false }
        }
        // Set before any input is added, or the session rewrites the audio setup.
        session.automaticallyConfiguresApplicationAudioSession = false
        if !isConfigured { try configure() }
        setMicrophone(enabled: audio)
        if !session.isRunning { session.startRunning() }
    }

    /// Stops capture and hands audio back, so playback leaves the earpiece.
    func stop() {
        if session.isRunning { session.stopRunning() }
        let audio = AVAudioSession.sharedInstance()
        try? audio.setActive(false, options: .notifyOthersOnDeactivation)
        try? audio.setCategory(.ambient)
    }

    func flip() throws {
        guard !output.isRecording else { throw Failure.busy }
        let previous = position
        session.beginConfiguration()
        defer { session.commitConfiguration() }
        do {
            try useCamera(at: previous == .back ? .front : .back)
        } catch {
            try useCamera(at: previous)
            throw error
        }
    }

    /// Records exactly `seconds` and returns a temporary movie file.
    func record(seconds: TimeInterval) async throws -> URL {
        guard session.isRunning, !output.isRecording, recorder == nil else { throw Failure.busy }
        if let connection = output.connection(with: .video) {
            if let angle = rotation?.videoRotationAngleForHorizonLevelCapture,
               connection.isVideoRotationAngleSupported(angle) {
                connection.videoRotationAngle = angle
            }
            if connection.isVideoMirroringSupported {
                // The saved selfie matches what the preview showed.
                connection.automaticallyAdjustsVideoMirroring = false
                connection.isVideoMirrored = position == .front
            }
        }
        output.maxRecordedDuration = CMTime(seconds: seconds, preferredTimescale: 600)

        let delegate = RecordingDelegate()
        recorder = delegate
        defer { recorder = nil }
        let url = ScratchSpace().newURL(fileExtension: "mov")
        output.startRecording(to: url, recordingDelegate: delegate)
        for try await finished in delegate.results {
            return finished
        }
        throw Failure.recordingFailed
    }

    /// The session must not reconfigure audio itself, or AirPods drop to the
    /// phone-call profile. A2DP only: AirPods keep playing, the iPhone records.
    private func activateAudio() throws {
        let audio = AVAudioSession.sharedInstance()
        try audio.setCategory(.playAndRecord, mode: .videoRecording, options: [.allowBluetoothA2DP])
        try audio.setActive(true)
        if let builtIn = audio.availableInputs?.first(where: { $0.portType == .builtInMic }) {
            try? audio.setPreferredInput(builtIn)
        }
    }

    private func configure() throws {
        session.beginConfiguration()
        defer { session.commitConfiguration() }
        session.sessionPreset = .high
        try useCamera(at: position)
        guard session.canAddOutput(output) else { throw Failure.unavailable }
        session.addOutput(output)
        isConfigured = true
    }

    private func setMicrophone(enabled: Bool) {
        guard enabled != (audioInput != nil) else { return }
        session.beginConfiguration()
        defer { session.commitConfiguration() }
        if let audioInput {
            session.removeInput(audioInput)
            self.audioInput = nil
        } else if let microphone = AVCaptureDevice.default(for: .audio),
                  let input = try? AVCaptureDeviceInput(device: microphone),
                  session.canAddInput(input) {
            session.addInput(input)
            audioInput = input
        }
    }

    private func useCamera(at newPosition: AVCaptureDevice.Position) throws {
        guard let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: newPosition)
        else { throw Failure.unavailable }
        let input = try AVCaptureDeviceInput(device: device)
        if let videoInput { session.removeInput(videoInput) }
        videoInput = nil
        guard session.canAddInput(input) else { throw Failure.unavailable }
        session.addInput(input)
        videoInput = input
        position = newPosition
        rotation = AVCaptureDevice.RotationCoordinator(device: device, previewLayer: nil)
    }
}

/// Bridges the delegate callback. The stream buffers the result, so a callback
/// that fires before anyone is waiting is not lost.
private final class RecordingDelegate: NSObject, AVCaptureFileOutputRecordingDelegate, @unchecked Sendable {
    let results: AsyncThrowingStream<URL, any Error>
    private let continuation: AsyncThrowingStream<URL, any Error>.Continuation

    override init() {
        (results, continuation) = AsyncThrowingStream.makeStream(of: URL.self)
        super.init()
    }

    func fileOutput(
        _ output: AVCaptureFileOutput,
        didFinishRecordingTo outputFileURL: URL,
        from connections: [AVCaptureConnection],
        error: (any Error)?
    ) {
        // Reaching the duration limit arrives as an error with a success flag.
        let succeeded = error.map {
            ($0 as NSError).userInfo[AVErrorRecordingSuccessfullyFinishedKey] as? Bool ?? false
        } ?? true
        if succeeded {
            continuation.yield(outputFileURL)
            continuation.finish()
        } else {
            continuation.finish(throwing: error)
        }
    }
}
