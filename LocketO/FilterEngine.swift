// ============================================================
//  Locket O — V2 Gold Edition
//  Crafted by @camtu (github.com/camt39)
//  Copyright © 2026 @camtu. All rights reserved.
// ============================================================

import CoreImage
import CoreImage.CIFilterBuiltins
import UIKit

final class FilterEngine {
    static let shared = FilterEngine()
    private let context = CIContext()

    func apply(filter: CameraFilterType, to image: UIImage) -> UIImage {
        guard filter != .original, let ciImage = CIImage(image: image) else {
            return image
        }

        var output: CIImage = ciImage

        switch filter {
        case .original:
            return image
        case .film35mm:
            let mono = CIFilter.photoEffectTransfer()
            mono.inputImage = ciImage
            if let out = mono.outputImage { output = out }
            let vig = CIFilter.vignette()
            vig.inputImage = output
            vig.intensity = 0.65
            vig.radius = 2.0
            if let out = vig.outputImage { output = out }
        case .blueHour:
            let temp = CIFilter.temperatureAndTint()
            temp.inputImage = ciImage
            temp.neutral = CIVector(x: 4200, y: 0)
            temp.targetNeutral = CIVector(x: 6500, y: 0)
            if let out = temp.outputImage { output = out }
        case .hongSua:
            let controls = CIFilter.colorControls()
            controls.inputImage = ciImage
            controls.saturation = 1.15
            controls.brightness = 0.06
            controls.contrast = 0.95
            if let out = controls.outputImage { output = out }
            let tint = CIFilter.colorMatrix()
            tint.inputImage = output
            tint.rVector = CIVector(x: 1.06, y: 0, z: 0, w: 0)
            tint.gVector = CIVector(x: 0, y: 0.96, z: 0, w: 0)
            tint.bVector = CIVector(x: 0, y: 0, z: 1.03, w: 0)
            if let out = tint.outputImage { output = out }
        case .matcha:
            let tint = CIFilter.colorMatrix()
            tint.inputImage = ciImage
            tint.rVector = CIVector(x: 0.94, y: 0, z: 0, w: 0)
            tint.gVector = CIVector(x: 0, y: 1.06, z: 0, w: 0)
            tint.bVector = CIVector(x: 0, y: 0, z: 0.92, w: 0)
            if let out = tint.outputImage { output = out }
        case .timY2K:
            let tint = CIFilter.colorMatrix()
            tint.inputImage = ciImage
            tint.rVector = CIVector(x: 1.05, y: 0, z: 0, w: 0)
            tint.gVector = CIVector(x: 0, y: 0.90, z: 0, w: 0)
            tint.bVector = CIVector(x: 0, y: 0, z: 1.14, w: 0)
            if let out = tint.outputImage { output = out }
        case .trangDen:
            let noir = CIFilter.photoEffectNoir()
            noir.inputImage = ciImage
            if let out = noir.outputImage { output = out }
        case .nangAm:
            let temp = CIFilter.temperatureAndTint()
            temp.inputImage = ciImage
            temp.neutral = CIVector(x: 8200, y: 0)
            temp.targetNeutral = CIVector(x: 6500, y: 0)
            if let out = temp.outputImage { output = out }
        case .pastel:
            let fade = CIFilter.photoEffectFade()
            fade.inputImage = ciImage
            if let out = fade.outputImage { output = out }
        }

        guard let cg = context.createCGImage(output, from: output.extent) else {
            return image
        }
        return UIImage(cgImage: cg, scale: image.scale, orientation: image.imageOrientation)
    }

    /// Composes 1, 2, 3, or 4 captured shots into a square Photobooth frame locally on device.
    func composePhotobooth(
        shots: [UIImage],
        layout: PhotoboothLayout,
        theme: PhotoboothFrameTheme
    ) -> UIImage {
        let canvasSize = CGSize(width: 1080, height: 1080)
        let renderer = UIGraphicsImageRenderer(size: canvasSize)

        return renderer.image { ctx in
            let bgColor = UIColor(hex: theme.bgHex)
            bgColor.setFill()
            ctx.fill(CGRect(origin: .zero, size: canvasSize))

            let pad: CGFloat = theme == .none ? 0 : 38
            let bottomFooter: CGFloat = theme == .none ? 0 : 96
            let gap: CGFloat = 18

            let contentW = canvasSize.width - pad * 2
            let contentH = canvasSize.height - pad - bottomFooter

            var rects: [CGRect] = []
            switch layout {
            case .single:
                rects = [CGRect(x: pad, y: pad, width: contentW, height: contentH)]
            case .twoCut:
                let w = (contentW - gap) / 2
                rects = [
                    CGRect(x: pad, y: pad, width: w, height: contentH),
                    CGRect(x: pad + w + gap, y: pad, width: w, height: contentH)
                ]
            case .threeCut:
                let topH = (contentH - gap) * 0.52
                let botH = contentH - gap - topH
                let botW = (contentW - gap) / 2
                rects = [
                    CGRect(x: pad, y: pad, width: contentW, height: topH),
                    CGRect(x: pad, y: pad + topH + gap, width: botW, height: botH),
                    CGRect(x: pad + botW + gap, y: pad + topH + gap, width: botW, height: botH)
                ]
            case .fourCut:
                let w = (contentW - gap) / 2
                let h = (contentH - gap) / 2
                rects = [
                    CGRect(x: pad, y: pad, width: w, height: h),
                    CGRect(x: pad + w + gap, y: pad, width: w, height: h),
                    CGRect(x: pad, y: pad + h + gap, width: w, height: h),
                    CGRect(x: pad + w + gap, y: pad + h + gap, width: w, height: h)
                ]
            }

            for (idx, rect) in rects.enumerated() {
                let img = idx < shots.count ? shots[idx] : shots.last
                if let img {
                    ctx.cgContext.saveGState()
                    let path = UIBezierPath(roundedRect: rect, cornerRadius: theme == .none ? 0 : 24)
                    path.addClip()
                    drawAspectFill(image: img, in: rect)
                    ctx.cgContext.restoreGState()
                }
            }

            if theme != .none && !theme.badgeText.isEmpty {
                let attrs: [NSAttributedString.Key: Any] = [
                    .font: UIFont.systemFont(ofSize: 28, weight: .bold),
                    .foregroundColor: UIColor(hex: theme.textHex)
                ]
                let text = theme.badgeText as NSString
                let size = text.size(withAttributes: attrs)
                let textPoint = CGPoint(
                    x: (canvasSize.width - size.width) / 2,
                    y: canvasSize.height - bottomFooter + (bottomFooter - size.height) / 2 - 4
                )
                text.draw(at: textPoint, withAttributes: attrs)
            }
        }
    }

    private func drawAspectFill(image: UIImage, in rect: CGRect) {
        let imgRatio = image.size.width / max(1, image.size.height)
        let rectRatio = rect.width / max(1, rect.height)
        var drawRect = rect
        if imgRatio > rectRatio {
            let newW = rect.height * imgRatio
            drawRect = CGRect(x: rect.midX - newW / 2, y: rect.minY, width: newW, height: rect.height)
        } else {
            let newH = rect.width / imgRatio
            drawRect = CGRect(x: rect.minX, y: rect.midY - newH / 2, width: rect.width, height: newH)
        }
        image.draw(in: drawRect)
    }
}

extension UIColor {
    convenience init(hex: String) {
        let cleaned = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: cleaned).scanHexInt64(&int)
        let r = CGFloat((int >> 16) & 0xFF) / 255.0
        let g = CGFloat((int >> 8) & 0xFF) / 255.0
        let b = CGFloat(int & 0xFF) / 255.0
        self.init(red: r, green: g, blue: b, alpha: 1.0)
    }
}
