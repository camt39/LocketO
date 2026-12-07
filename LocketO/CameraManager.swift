// ============================================================
//  Locket O — V19 Native UIKit Vertical Paging, Instant Shutter & Sliding Captions
//  Crafted by @camtu (github.com/camt39)
//  Copyright © 2026 @camtu. All rights reserved.
// ============================================================

import AVFoundation
import AudioToolbox
import SwiftUI
import UIKit

final class CameraManager: NSObject, ObservableObject {
    @Published var isAuthorized = false
    @Published var isFlashOn = false
    @Published var isMicEnabled = true
    @Published var isUsingFrontCamera = false
    @Published var isRecordingVideo = false
    @Published var recordingSeconds: Double = 0
    @Published var zoomFactor: CGFloat = 1.0
    @Published var exposureBias: Float = 0.0
    @Published var errorMessage: String?

    var maxVideoDuration: Double = 15.0
    var onShotCaptured: ((UIImage) -> Void)?
    var onVideoCaptured: ((URL, UIImage, Double) -> Void)?

    let session = AVCaptureSession()
    private let sessionQueue = DispatchQueue(label: "com.camtu.locketo.camera.queue")
    private let photoOutput = AVCapturePhotoOutput()
    private let movieOutput = AVCaptureMovieFileOutput()

    private var currentVideoInput: AVCaptureDeviceInput?
    private var currentAudioInput: AVCaptureDeviceInput?
    private var isConfigured = false
    private var recordTimer: Timer?
    private var recordStartDate: Date?

    func checkPermissionsAndStart() {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            DispatchQueue.main.async { self.isAuthorized = true }
            requestMicAndStart()
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .video) { granted in
                DispatchQueue.main.async { self.isAuthorized = granted }
                if granted { self.requestMicAndStart() }
            }
        default:
            DispatchQueue.main.async {
                self.isAuthorized = false
                self.errorMessage = "Vui lòng cấp quyền Camera trong Cài đặt iPhone."
            }
        }
    }

    private func requestMicAndStart() {
        AVAudioApplication.requestRecordPermission { _ in
            self.startSession()
        }
    }

    func startSession() {
        sessionQueue.async {
            if !self.isConfigured { self.configureSession(position: .back) }
            if !self.session.isRunning { self.session.startRunning() }
        }
    }

    func stopSession() {
        sessionQueue.async {
            if self.session.isRunning { self.session.stopRunning() }
        }
    }

    private func configureSession(position: AVCaptureDevice.Position) {
        session.beginConfiguration()
        if session.canSetSessionPreset(.hd1280x720) {
            session.sessionPreset = .hd1280x720
        } else {
            session.sessionPreset = .high
        }

        if let current = currentVideoInput { session.removeInput(current) }

        guard let videoDevice = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: position),
              let videoInput = try? AVCaptureDeviceInput(device: videoDevice),
              session.canAddInput(videoInput) else {
            session.commitConfiguration()
            return
        }

        session.addInput(videoInput)
        currentVideoInput = videoInput

        if currentAudioInput == nil,
           let audioDevice = AVCaptureDevice.default(for: .audio),
           let audioInput = try? AVCaptureDeviceInput(device: audioDevice),
           session.canAddInput(audioInput) {
            session.addInput(audioInput)
            currentAudioInput = audioInput
        }

        if !isConfigured {
            if session.canAddOutput(photoOutput) {
                session.addOutput(photoOutput)
                photoOutput.isHighResolutionCaptureEnabled = false
                photoOutput.maxPhotoQualityPrioritization = .speed
            }
            if session.canAddOutput(movieOutput) {
                session.addOutput(movieOutput)
                movieOutput.maxRecordedDuration = CMTime(seconds: maxVideoDuration, preferredTimescale: 600)
            }
        }

        session.commitConfiguration()
        isConfigured = true
    }

    func flipCamera() {
        guard !isRecordingVideo else { return }
        let nextFront = !isUsingFrontCamera
        DispatchQueue.main.async {
            self.isUsingFrontCamera = nextFront
            self.zoomFactor = 1.0
            self.exposureBias = 0.0
        }
        sessionQueue.async {
            self.configureSession(position: nextFront ? .front : .back)
        }
    }

    func cycleZoom() {
        let next: CGFloat
        if zoomFactor < 1.5 { next = 2.0 }
        else if zoomFactor < 2.5 { next = 3.0 }
        else { next = 1.0 }
        setZoom(next)
    }

    func setZoom(_ factor: CGFloat) {
        sessionQueue.async {
            guard let device = self.currentVideoInput?.device else { return }
            let clamped = max(1.0, min(factor, min(device.activeFormat.videoMaxZoomFactor, 5.0)))
            do {
                try device.lockForConfiguration()
                device.videoZoomFactor = clamped
                device.unlockForConfiguration()
                DispatchQueue.main.async { self.zoomFactor = clamped }
            } catch {}
        }
    }

    func setExposureBias(_ bias: Float) {
        let clamped = max(-2.0, min(bias, 2.0))
        DispatchQueue.main.async { self.exposureBias = clamped }
        sessionQueue.async {
            guard let device = self.currentVideoInput?.device else { return }
            let minB = max(device.minExposureTargetBias, -2.5)
            let maxB = min(device.maxExposureTargetBias, 2.5)
            let target = max(minB, min(clamped, maxB))
            do {
                try device.lockForConfiguration()
                device.setExposureTargetBias(target, completionHandler: nil)
                device.unlockForConfiguration()
            } catch {}
        }
    }

    func focusAndExpose(at normalizedPoint: CGPoint) {
        sessionQueue.async {
            guard let device = self.currentVideoInput?.device else { return }
            let pt = CGPoint(
                x: max(0, min(1, normalizedPoint.x)),
                y: max(0, min(1, normalizedPoint.y))
            )
            do {
                try device.lockForConfiguration()
                if device.isFocusPointOfInterestSupported {
                    device.focusPointOfInterest = pt
                    device.focusMode = .autoFocus
                }
                if device.isExposurePointOfInterestSupported {
                    device.exposurePointOfInterest = pt
                    device.exposureMode = .continuousAutoExposure
                }
                device.setExposureTargetBias(0.0, completionHandler: nil)
                device.unlockForConfiguration()
                DispatchQueue.main.async { self.exposureBias = 0.0 }
            } catch {}
        }
    }

    func capturePhoto() {
        sessionQueue.async {
            let settings = AVCapturePhotoSettings()
            settings.photoQualityPrioritization = .speed
            if self.photoOutput.supportedFlashModes.contains(.on) && !self.isUsingFrontCamera {
                settings.flashMode = self.isFlashOn ? .on : .off
            }
            self.photoOutput.capturePhoto(with: settings, delegate: self)
        }
    }

    func startRecordingVideo() {
        sessionQueue.async {
            guard !self.movieOutput.isRecording else { return }
            if !self.isUsingFrontCamera, self.isFlashOn, let device = self.currentVideoInput?.device, device.hasTorch {
                try? device.lockForConfiguration()
                try? device.setTorchModeOn(level: 0.7)
                device.unlockForConfiguration()
            }
            if let audioConn = self.movieOutput.connection(with: .audio) {
                audioConn.isEnabled = self.isMicEnabled
            }
            if let videoConn = self.movieOutput.connection(with: .video) {
                if videoConn.isVideoMirroringSupported {
                    videoConn.isVideoMirrored = self.isUsingFrontCamera
                }
                let codecs = self.movieOutput.availableVideoCodecTypes
                if let codec: AVVideoCodecType = codecs.contains(.hevc) ? .hevc : (codecs.contains(.h264) ? .h264 : nil) {
                    let compression: [String: Any] = [
                        AVVideoAverageBitRateKey: 2_400_000,
                        AVVideoExpectedSourceFrameRateKey: 30
                    ]
                    let outputSettings: [String: Any] = [
                        AVVideoCodecKey: codec,
                        AVVideoCompressionPropertiesKey: compression
                    ]
                    self.movieOutput.setOutputSettings(outputSettings, for: videoConn)
                }
            }

            let tempURL = FileManager.default.temporaryDirectory
                .appendingPathComponent("locketo_rec_\(UUID().uuidString).mov")
            self.movieOutput.maxRecordedDuration = CMTime(seconds: self.maxVideoDuration, preferredTimescale: 600)
            self.movieOutput.startRecording(to: tempURL, recordingDelegate: self)

            DispatchQueue.main.async {
                self.isRecordingVideo = true
                self.recordingSeconds = 0
                self.recordStartDate = Date()
                self.recordTimer?.invalidate()
                self.recordTimer = Timer.scheduledTimer(withTimeInterval: 0.25, repeats: true) { [weak self] _ in
                    guard let self, let start = self.recordStartDate else { return }
                    let elapsed = Date().timeIntervalSince(start)
                    self.recordingSeconds = min(elapsed, self.maxVideoDuration)
                    if elapsed >= self.maxVideoDuration { self.stopRecordingVideo() }
                }
            }
        }
    }

    func stopRecordingVideo() {
        sessionQueue.async {
            if let device = self.currentVideoInput?.device, device.hasTorch && device.torchMode != .off {
                try? device.lockForConfiguration()
                device.torchMode = .off
                device.unlockForConfiguration()
            }
            if self.movieOutput.isRecording { self.movieOutput.stopRecording() }
        }
        DispatchQueue.main.async {
            self.recordTimer?.invalidate()
            self.recordTimer = nil
            self.isRecordingVideo = false
        }
    }
}

extension CameraManager: AVCapturePhotoCaptureDelegate {
    func photoOutput(_ output: AVCapturePhotoOutput, willCapturePhotoFor resolvedSettings: AVCaptureResolvedPhotoSettings) {
        AudioServicesDisposeSystemSoundID(1108)
    }

    func photoOutput(_ output: AVCapturePhotoOutput, didFinishProcessingPhoto photo: AVCapturePhoto, error: Error?) {
        guard error == nil, let data = photo.fileDataRepresentation() else { return }
        let mirrorFront = self.isUsingFrontCamera
        DispatchQueue.global(qos: .userInteractive).async {
            guard let raw = UIImage(data: data) else { return }
            // Single-pass 1080x1080 square aspect-fill render (10x faster than 12MP double bitmap!)
            let targetSide: CGFloat = 1080
            let format = UIGraphicsImageRendererFormat()
            format.scale = 1.0
            format.opaque = true
            let renderer = UIGraphicsImageRenderer(size: CGSize(width: targetSide, height: targetSide), format: format)
            let squared = renderer.image { ctx in
                if mirrorFront {
                    ctx.cgContext.translateBy(x: targetSide, y: 0)
                    ctx.cgContext.scaleBy(x: -1.0, y: 1.0)
                }
                let ratio = raw.size.width / max(1, raw.size.height)
                let drawRect: CGRect
                if ratio > 1.0 {
                    let newW = targetSide * ratio
                    drawRect = CGRect(x: (targetSide - newW) / 2.0, y: 0, width: newW, height: targetSide)
                } else {
                    let newH = targetSide / max(0.01, ratio)
                    drawRect = CGRect(x: 0, y: (targetSide - newH) / 2.0, width: targetSide, height: newH)
                }
                raw.draw(in: drawRect)
            }
            DispatchQueue.main.async { self.onShotCaptured?(squared) }
        }
    }
}

extension CameraManager: AVCaptureFileOutputRecordingDelegate {
    func fileOutput(_ output: AVCaptureFileOutput, didFinishRecordingTo outputFileURL: URL, from connections: [AVCaptureConnection], error: Error?) {
        let asset = AVURLAsset(url: outputFileURL)
        let duration = CMTimeGetSeconds(asset.duration)
        let generator = AVAssetImageGenerator(asset: asset)
        generator.appliesPreferredTrackTransform = true
        let time = CMTime(seconds: 0.1, preferredTimescale: 600)
        var thumb = UIImage(systemName: "video.fill") ?? UIImage()
        if let cg = try? generator.copyCGImage(at: time, actualTime: nil) {
            thumb = UIImage(cgImage: cg).fixedOrientation().croppedToSquare()
        }
        DispatchQueue.main.async {
            self.isRecordingVideo = false
            self.recordTimer?.invalidate()
            self.recordTimer = nil
            if duration >= 0.3 {
                self.onVideoCaptured?(outputFileURL, thumb, duration.isFinite ? duration : 1.0)
            }
        }
    }
}

struct CameraPreviewView: UIViewRepresentable {
    let session: AVCaptureSession
    func makeUIView(context: Context) -> PreviewUIView {
        let view = PreviewUIView()
        view.videoPreviewLayer.session = session
        view.videoPreviewLayer.videoGravity = .resizeAspectFill
        return view
    }
    func updateUIView(_ uiView: PreviewUIView, context: Context) {}
    final class PreviewUIView: UIView {
        override class var layerClass: AnyClass { AVCaptureVideoPreviewLayer.self }
        var videoPreviewLayer: AVCaptureVideoPreviewLayer { layer as! AVCaptureVideoPreviewLayer }
    }
}
