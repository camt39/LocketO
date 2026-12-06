// ============================================================
//  Locket O — V8 CamTu Locket Gold Edition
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
        guard filter != .original, let ciImage = CIImage(image: image) else { return image }
        var output: CIImage = ciImage

        switch filter {
        case .original:
            return image
        case .film35mm:
            let f = CIFilter.photoEffectTransfer()
            f.inputImage = ciImage
            if let out = f.outputImage { output = out }
            let vig = CIFilter.vignette()
            vig.inputImage = output
            vig.intensity = 0.65
            vig.radius = 2.0
            if let out = vig.outputImage { output = out }
        case .blueHour:
            let t = CIFilter.temperatureAndTint()
            t.inputImage = ciImage
            t.neutral = CIVector(x: 4200, y: 0)
            t.targetNeutral = CIVector(x: 6500, y: 0)
            if let out = t.outputImage { output = out }
        case .hongSua:
            let c = CIFilter.colorControls()
            c.inputImage = ciImage
            c.saturation = 1.15
            c.brightness = 0.06
            c.contrast = 0.95
            if let out = c.outputImage { output = out }
            let m = CIFilter.colorMatrix()
            m.inputImage = output
            m.rVector = CIVector(x: 1.07, y: 0, z: 0, w: 0)
            m.gVector = CIVector(x: 0, y: 0.96, z: 0, w: 0)
            m.bVector = CIVector(x: 0, y: 0, z: 1.04, w: 0)
            if let out = m.outputImage { output = out }
        case .matcha:
            let m = CIFilter.colorMatrix()
            m.inputImage = ciImage
            m.rVector = CIVector(x: 0.94, y: 0, z: 0, w: 0)
            m.gVector = CIVector(x: 0, y: 1.07, z: 0, w: 0)
            m.bVector = CIVector(x: 0, y: 0, z: 0.92, w: 0)
            if let out = m.outputImage { output = out }
        case .timY2K:
            let m = CIFilter.colorMatrix()
            m.inputImage = ciImage
            m.rVector = CIVector(x: 1.05, y: 0, z: 0, w: 0)
            m.gVector = CIVector(x: 0, y: 0.90, z: 0, w: 0)
            m.bVector = CIVector(x: 0, y: 0, z: 1.14, w: 0)
            if let out = m.outputImage { output = out }
        case .trangDen:
            let noir = CIFilter.photoEffectNoir()
            noir.inputImage = ciImage
            if let out = noir.outputImage { output = out }
        case .nangAm:
            let t = CIFilter.temperatureAndTint()
            t.inputImage = ciImage
            t.neutral = CIVector(x: 8200, y: 0)
            t.targetNeutral = CIVector(x: 6500, y: 0)
            if let out = t.outputImage { output = out }
        case .pastel:
            let fade = CIFilter.photoEffectFade()
            fade.inputImage = ciImage
            if let out = fade.outputImage { output = out }
        case .kodakGold:
            let t = CIFilter.temperatureAndTint()
            t.inputImage = ciImage
            t.neutral = CIVector(x: 7600, y: 10)
            t.targetNeutral = CIVector(x: 6500, y: 0)
            if let out = t.outputImage { output = out }
            let c = CIFilter.colorControls()
            c.inputImage = output
            c.saturation = 1.2
            c.contrast = 1.08
            if let out = c.outputImage { output = out }
        case .hoangHon:
            let m = CIFilter.colorMatrix()
            m.inputImage = ciImage
            m.rVector = CIVector(x: 1.12, y: 0, z: 0, w: 0)
            m.gVector = CIVector(x: 0, y: 0.95, z: 0, w: 0)
            m.bVector = CIVector(x: 0, y: 0, z: 0.85, w: 0)
            if let out = m.outputImage { output = out }
        case .vintage90s:
            let sepia = CIFilter.sepiaTone()
            sepia.inputImage = ciImage
            sepia.intensity = 0.45
            if let out = sepia.outputImage { output = out }
            let vig = CIFilter.vignette()
            vig.inputImage = output
            vig.intensity = 0.8
            if let out = vig.outputImage { output = out }
        case .bangGia:
            let t = CIFilter.temperatureAndTint()
            t.inputImage = ciImage
            t.neutral = CIVector(x: 3800, y: 0)
            t.targetNeutral = CIVector(x: 6500, y: 0)
            if let out = t.outputImage { output = out }
            let c = CIFilter.colorControls()
            c.inputImage = output
            c.brightness = 0.05
            if let out = c.outputImage { output = out }
        case .neonDem:
            let c = CIFilter.colorControls()
            c.inputImage = ciImage
            c.saturation = 1.35
            c.contrast = 1.15
            if let out = c.outputImage { output = out }
            let m = CIFilter.colorMatrix()
            m.inputImage = output
            m.rVector = CIVector(x: 1.08, y: 0, z: 0, w: 0)
            m.gVector = CIVector(x: 0, y: 0.88, z: 0, w: 0)
            m.bVector = CIVector(x: 0, y: 0, z: 1.18, w: 0)
            if let out = m.outputImage { output = out }
        case .caPheSua:
            let chrome = CIFilter.photoEffectInstant()
            chrome.inputImage = ciImage
            if let out = chrome.outputImage { output = out }
        case .daoNgot:
            let m = CIFilter.colorMatrix()
            m.inputImage = ciImage
            m.rVector = CIVector(x: 1.10, y: 0, z: 0, w: 0)
            m.gVector = CIVector(x: 0, y: 1.0, z: 0, w: 0)
            m.bVector = CIVector(x: 0, y: 0, z: 0.92, w: 0)
            if let out = m.outputImage { output = out }
        case .dienAnh:
            let proc = CIFilter.photoEffectProcess()
            proc.inputImage = ciImage
            if let out = proc.outputImage { output = out }
        case .moSuong:
            let c = CIFilter.colorControls()
            c.inputImage = ciImage
            c.contrast = 0.85
            c.brightness = 0.08
            c.saturation = 0.88
            if let out = c.outputImage { output = out }
        case .sacNetHD:
            let sharp = CIFilter.sharpenLuminance()
            sharp.inputImage = ciImage
            sharp.sharpness = 0.65
            if let out = sharp.outputImage { output = out }
            let c = CIFilter.colorControls()
            c.inputImage = output
            c.contrast = 1.08
            c.saturation = 1.12
            if let out = c.outputImage { output = out }
        }

        guard let cg = context.createCGImage(output, from: output.extent) else { return image }
        return UIImage(cgImage: cg, scale: image.scale, orientation: image.imageOrientation)
    }

    /// Composes 1/2/3/4 shots into either a local styled Photobooth OR a transparent PNG frame downloaded from camt39/LocketGold!
    func composePhotobooth(
        shots: [UIImage],
        layout: PhotoboothLayout,
        theme: PhotoboothFrameTheme,
        overlayPNG: UIImage? = nil
    ) -> UIImage {
        let canvasSize = CGSize(width: 1080, height: 1080)
        let renderer = UIGraphicsImageRenderer(size: canvasSize)

        return renderer.image { ctx in
            let bgColor = overlayPNG != nil ? UIColor.black : UIColor(hex: theme.bgHex)
            bgColor.setFill()
            ctx.fill(CGRect(origin: .zero, size: canvasSize))

            let hasLocalFrame = (overlayPNG == nil && theme != .none)
            let pad: CGFloat = overlayPNG != nil ? 28 : (hasLocalFrame ? 38 : 0)
            let bottomFooter: CGFloat = overlayPNG != nil ? 28 : (hasLocalFrame ? 96 : 0)
            let gap: CGFloat = overlayPNG != nil ? 16 : 18

            let contentW = canvasSize.width - pad * 2
            let contentH = canvasSize.height - pad - bottomFooter

            var rects: [CGRect] = []
            switch layout {
            case .single:
                rects = [overlayPNG != nil ? CGRect(origin: .zero, size: canvasSize) : CGRect(x: pad, y: pad, width: contentW, height: contentH)]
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
                    let radius: CGFloat = hasLocalFrame ? 24 : 0
                    let path = UIBezierPath(roundedRect: rect, cornerRadius: radius)
                    path.addClip()
                    drawAspectFill(image: img, in: rect)
                    ctx.cgContext.restoreGState()
                }
            }

            if let overlayPNG {
                // Draw transparent PNG frame from camt39/LocketGold right over the shots!
                overlayPNG.draw(in: CGRect(origin: .zero, size: canvasSize))
            } else if hasLocalFrame && !theme.badgeText.isEmpty {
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
