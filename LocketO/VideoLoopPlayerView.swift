// ============================================================
//  Locket O — V6 Ultra-Smooth & Username Account Edition
//  Crafted by @camtu (github.com/camt39)
//  Copyright © 2026 @camtu. All rights reserved.
// ============================================================

import AVFoundation
import SwiftUI

struct VideoLoopPlayerView: UIViewRepresentable {
    let url: URL
    let isMuted: Bool
    let isPlaying: Bool

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    func makeUIView(context: Context) -> PlayerContainerView {
        let view = PlayerContainerView()
        context.coordinator.configure(url: url, in: view, isMuted: isMuted, isPlaying: isPlaying)
        return view
    }

    func updateUIView(_ uiView: PlayerContainerView, context: Context) {
        context.coordinator.update(url: url, in: uiView, isMuted: isMuted, isPlaying: isPlaying)
    }

    static func dismantleUIView(_ uiView: PlayerContainerView, coordinator: Coordinator) {
        coordinator.teardown()
    }

    final class Coordinator {
        private var player: AVQueuePlayer?
        private var looper: AVPlayerLooper?
        private var currentURL: URL?

        func configure(url: URL, in view: PlayerContainerView, isMuted: Bool, isPlaying: Bool) {
            let item = AVPlayerItem(url: url)
            let queue = AVQueuePlayer(playerItem: item)
            let looper = AVPlayerLooper(player: queue, templateItem: item)

            queue.isMuted = isMuted
            view.playerLayer.player = queue
            view.playerLayer.videoGravity = .resizeAspectFill

            self.player = queue
            self.looper = looper
            self.currentURL = url

            if isPlaying {
                queue.play()
            } else {
                queue.pause()
            }
        }

        func update(url: URL, in view: PlayerContainerView, isMuted: Bool, isPlaying: Bool) {
            if currentURL != url {
                teardown()
                configure(url: url, in: view, isMuted: isMuted, isPlaying: isPlaying)
                return
            }
            player?.isMuted = isMuted
            if isPlaying {
                if player?.timeControlStatus != .playing {
                    player?.play()
                }
            } else {
                player?.pause()
            }
        }

        func teardown() {
            let p = player
            let l = looper
            player = nil
            looper = nil
            currentURL = nil
            p?.pause()
            DispatchQueue.global(qos: .utility).async {
                _ = l
                p?.removeAllItems()
            }
        }

        deinit {
            teardown()
        }
    }

    final class PlayerContainerView: UIView {
        override class var layerClass: AnyClass { AVPlayerLayer.self }
        var playerLayer: AVPlayerLayer {
            layer as! AVPlayerLayer
        }
    }
}
