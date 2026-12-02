// ============================================================
//  Locket O — V6 Ultra-Smooth & Username Account Edition
//  Crafted by @camtu (github.com/camt39)
//  Copyright © 2026 @camtu. All rights reserved.
// ============================================================

import AVFoundation
import Foundation

final class AudioManager: NSObject, ObservableObject, AVAudioPlayerDelegate {
    @Published var isRecording = false
    @Published var isPlaying = false
    @Published var playingPostID: UUID?
    @Published var recordedURL: URL?
    @Published var recordedDuration: Double = 0
    @Published var isSpeakerEnabled = true

    private var recorder: AVAudioRecorder?
    private var player: AVAudioPlayer?
    private var timer: Timer?
    private var recordStartTime: Date?

    func toggleRecording() {
        if isRecording {
            stopRecording()
        } else {
            startRecording()
        }
    }

    func startRecording() {
        AVAudioApplication.requestRecordPermission { [weak self] granted in
            guard granted, let self else { return }
            DispatchQueue.main.async {
                do {
                    let session = AVAudioSession.sharedInstance()
                    try session.setCategory(.playAndRecord, mode: .default, options: [.defaultToSpeaker])
                    try session.setActive(true)

                    let url = FileManager.default.temporaryDirectory
                        .appendingPathComponent("locketo_voice_\(UUID().uuidString).m4a")
                    let settings: [String: Any] = [
                        AVFormatIDKey: Int(kAudioFormatMPEG4AAC),
                        AVSampleRateKey: 44100,
                        AVNumberOfChannelsKey: 1,
                        AVEncoderAudioQualityKey: AVAudioQuality.high.rawValue
                    ]

                    self.recorder = try AVAudioRecorder(url: url, settings: settings)
                    self.recorder?.record()
                    self.recordedURL = url
                    self.recordedDuration = 0
                    self.recordStartTime = Date()
                    self.isRecording = true

                    self.timer?.invalidate()
                    self.timer = Timer.scheduledTimer(withTimeInterval: 0.2, repeats: true) { [weak self] _ in
                        guard let self, let start = self.recordStartTime else { return }
                        let elapsed = Date().timeIntervalSince(start)
                        self.recordedDuration = elapsed
                        if elapsed >= 15.0 {
                            self.stopRecording()
                        }
                    }
                } catch {}
            }
        }
    }

    func stopRecording() {
        recorder?.stop()
        timer?.invalidate()
        timer = nil
        isRecording = false
    }

    func clearRecording() {
        let oldRecorder = recorder
        let oldPlayer = player
        let oldURL = recordedURL
        recorder = nil
        player = nil
        timer?.invalidate()
        timer = nil
        isRecording = false
        isPlaying = false
        playingPostID = nil
        recordedURL = nil
        recordedDuration = 0

        DispatchQueue.global(qos: .utility).async {
            oldRecorder?.stop()
            oldPlayer?.stop()
            if let oldURL {
                try? FileManager.default.removeItem(at: oldURL)
            }
        }
    }

    func play(url: URL, postID: UUID? = nil) {
        if isPlaying && playingPostID == postID {
            stopPlayback()
            return
        }
        stopPlayback()

        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playback, mode: .default)
            try session.setActive(true)

            player = try AVAudioPlayer(contentsOf: url)
            player?.delegate = self
            player?.volume = isSpeakerEnabled ? 1.0 : 0.0
            player?.play()
            isPlaying = true
            playingPostID = postID
        } catch {}
    }

    func toggleSpeaker() {
        isSpeakerEnabled.toggle()
        player?.volume = isSpeakerEnabled ? 1.0 : 0.0
    }

    func stopPlayback() {
        player?.stop()
        player = nil
        isPlaying = false
        playingPostID = nil
    }

    func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        DispatchQueue.main.async {
            self.isPlaying = false
            self.playingPostID = nil
        }
    }
}
