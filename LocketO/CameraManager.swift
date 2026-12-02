// ============================================================
//  Locket O — V3 Gold & Friends Edition
//  Crafted by @camtu (github.com/camt39)
//  Copyright © 2026 @camtu. All rights reserved.
// ============================================================

import AVFoundation
import SwiftUI
import UIKit

final class CameraManager: NSObject, ObservableObject {
    @Published var isAuthorized = false
    @Published var isFlashOn = false
    @Published var isMicEnabled = true
    @Published var isUsingFrontCamera = false
    @Published var capturedImage: UIImage?
    @Published var zoomFactor: CGFloat = 1.0
    @Published var errorMessage: String?

    var onShotCaptured: ((UIImage) -> Void)?

    let session = AVCaptureSession()
    private let sessionQueue = DispatchQueue(label: "com.camtu.locketo.camera.queue")
    private let photoOutput = AVCapturePhotoOutput()
    private var currentInput: AVCaptureDeviceInput?
    private var isConfigured = false

    func checkPermissionsAndStart() {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            DispatchQueue.main.async { self.isAuthorized = true }
            startSession()
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .video) { granted in
                DispatchQueue.main.async { self.isAuthorized = granted }
                if granted { self.startSession() }
            }
        default:
            DispatchQueue.main.async {
                self.isAuthorized = false
                self.errorMessage = "Vui lòng cấp quyền Camera trong Cài đặt iPhone."
            }
        }
    }

    func startSession() {
        sessionQueue.async {
            if !self.isConfigured {
                self.configureSession(position: .back)
            }
            if !self.session.isRunning {
                self.session.startRunning()
            }
        }
    }

    func stopSession() {
        sessionQueue.async {
            if self.session.isRunning {
                self.session.stopRunning()
            }
        }
    }

    private func configureSession(position: AVCaptureDevice.Position) {
        session.beginConfiguration()
        session.sessionPreset = .photo

        if let current = currentInput {
            session.removeInput(current)
        }

        guard let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: position),
              let input = try? AVCaptureDeviceInput(device: device),
              session.canAddInput(input) else {
            session.commitConfiguration()
            return
        }

        session.addInput(input)
        currentInput = input

        if !isConfigured && session.canAddOutput(photoOutput) {
            session.addOutput(photoOutput)
            photoOutput.isHighResolutionCaptureEnabled = true
        }

        session.commitConfiguration()
        isConfigured = true
    }

    func flipCamera() {
        let nextFront = !isUsingFrontCamera
        DispatchQueue.main.async {
            self.isUsingFrontCamera = nextFront
            self.zoomFactor = 1.0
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
            guard let device = self.currentInput?.device else { return }
            let clamped = max(1.0, min(factor, min(device.activeFormat.videoMaxZoomFactor, 5.0)))
            do {
                try device.lockForConfiguration()
                device.videoZoomFactor = clamped
                device.unlockForConfiguration()
                DispatchQueue.main.async {
                    self.zoomFactor = clamped
                }
            } catch {}
        }
    }

    func capturePhoto() {
        sessionQueue.async {
            let settings = AVCapturePhotoSettings()
            if self.photoOutput.supportedFlashModes.contains(.on) && !self.isUsingFrontCamera {
                settings.flashMode = self.isFlashOn ? .on : .off
            }
            self.photoOutput.capturePhoto(with: settings, delegate: self)
        }
    }
}

extension CameraManager: AVCapturePhotoCaptureDelegate {
    func photoOutput(_ output: AVCapturePhotoOutput, didFinishProcessingPhoto photo: AVCapturePhoto, error: Error?) {
        guard error == nil,
              let data = photo.fileDataRepresentation(),
              var image = UIImage(data: data) else { return }

        image = image.fixedOrientation().croppedToSquare()

        if isUsingFrontCamera, let cg = image.cgImage {
            image = UIImage(cgImage: cg, scale: image.scale, orientation: .upMirrored).fixedOrientation()
        }

        DispatchQueue.main.async {
            if let callback = self.onShotCaptured {
                callback(image)
            } else {
                self.capturedImage = image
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
        var videoPreviewLayer: AVCaptureVideoPreviewLayer {
            layer as! AVCaptureVideoPreviewLayer
        }
    }
}
