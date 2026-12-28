import AVFoundation
import DetentCore
import SwiftUI

/// Plays a file, or one window of it, on a loop.
struct LoopingVideo: UIViewRepresentable {
    let url: URL
    var window: TrimWindow?

    func makeUIView(context: Context) -> PlayerView {
        PlayerView()
    }

    func updateUIView(_ view: PlayerView, context: Context) {
        view.load(url, window: window)
        // Backgrounding pauses the player, and nothing else restarts it.
        if context.environment.scenePhase == .active { view.resume() }
    }

    static func dismantleUIView(_ view: PlayerView, coordinator: ()) {
        view.stop()
    }

    final class PlayerView: UIView {
        override static var layerClass: AnyClass { AVPlayerLayer.self }

        private let player = AVQueuePlayer()
        private var looper: AVPlayerLooper?
        private var loading: Task<Void, Never>?
        private var url: URL?
        private var trim: TrimWindow?

        override init(frame: CGRect) {
            super.init(frame: frame)
            (layer as? AVPlayerLayer)?.player = player
            (layer as? AVPlayerLayer)?.videoGravity = .resizeAspectFill
        }

        @available(*, unavailable)
        required init?(coder: NSCoder) {
            fatalError("Not used from a storyboard")
        }

        func load(_ newURL: URL, window newWindow: TrimWindow?) {
            guard newURL != url || newWindow != trim else { return }
            url = newURL
            trim = newWindow
            loading?.cancel()
            loading = Task { [weak self] in
                let asset = AVURLAsset(url: newURL)
                guard let duration = try? await asset.load(.duration), !Task.isCancelled else { return }
                self?.play(asset, duration: duration, window: newWindow)
            }
        }

        func resume() {
            if player.currentItem != nil, player.timeControlStatus == .paused { player.play() }
        }

        func stop() {
            loading?.cancel()
            looper?.disableLooping()
            player.removeAllItems()
        }

        private func play(_ asset: AVURLAsset, duration: CMTime, window: TrimWindow?) {
            var range = CMTimeRange(start: .zero, duration: duration)
            if let window {
                range = range.intersection(CMTimeRange(
                    start: CMTime(seconds: window.start, preferredTimescale: 600),
                    duration: CMTime(seconds: window.duration, preferredTimescale: 600)
                ))
            }
            // An empty range raises an exception Swift cannot catch.
            guard range.duration > .zero else { return }
            stop()
            looper = AVPlayerLooper(player: player, templateItem: AVPlayerItem(asset: asset), timeRange: range)
            player.play()
        }
    }
}
