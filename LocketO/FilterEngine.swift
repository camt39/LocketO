// ============================================================
//  Locket O — V19 Native UIKit Vertical Paging, Instant Shutter & Sliding Captions
//  Crafted by @camtu (github.com/camt39)
//  Copyright © 2026 @camtu. All rights reserved.
// ============================================================

import CoreImage
import CoreImage.CIFilterBuiltins
import UIKit

final class FilterEngine {
    static let shared = FilterEngine()
    private let context = CIContext(options: [.useSoftwareRenderer: false, .cacheIntermediates: false])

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

    /// Composes 1/2/3/4 shots into either a local styled Photobooth OR an auto-aligned transparent PNG frame!
    func composePhotobooth(
        shots: [UIImage],
        layout: PhotoboothLayout,
        theme: PhotoboothFrameTheme,
        overlayPNG: UIImage? = nil
    ) -> UIImage {
        let canvasSize = CGSize(width: 1080, height: 1080)
        let renderer = UIGraphicsImageRenderer(size: canvasSize)

        let detectedSlots: [CGRect] = overlayPNG.map {
            detectTransparentSlots(in: $0, expectedCount: layout.shotCount, canvasSize: canvasSize)
        } ?? []

        return renderer.image { ctx in
            let bgColor = overlayPNG != nil ? UIColor.white : UIColor(hex: theme.bgHex)
            bgColor.setFill()
            ctx.fill(CGRect(origin: .zero, size: canvasSize))

            let hasLocalFrame = (overlayPNG == nil && theme != .none)
            var rects: [CGRect] = []

            if !detectedSlots.isEmpty {
                rects = detectedSlots
            } else {
                let pad: CGFloat = hasLocalFrame ? 38 : (overlayPNG != nil ? 24 : 0)
                let bottomFooter: CGFloat = hasLocalFrame ? 96 : (overlayPNG != nil ? 24 : 0)
                let gap: CGFloat = 18
                let contentW = canvasSize.width - pad * 2
                let contentH = canvasSize.height - pad - bottomFooter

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
                    y: canvasSize.height - 96 + (96 - size.height) / 2 - 4
                )
                text.draw(at: textPoint, withAttributes: attrs)
            }
        }
    }

    /// Scans the PNG alpha channel at 128x128 (~2ms) to find exact interior transparent photo cutouts.
    private func detectTransparentSlots(in image: UIImage, expectedCount: Int, canvasSize: CGSize) -> [CGRect] {
        guard let cgImage = image.cgImage else { return [] }
        let gridW = 128
        let gridH = 128
        var pixels = [UInt8](repeating: 0, count: gridW * gridH * 4)

        let colorSpace = CGColorSpaceCreateDeviceRGB()
        guard let ctx = CGContext(
            data: &pixels,
            width: gridW,
            height: gridH,
            bitsPerComponent: 8,
            bytesPerRow: gridW * 4,
            space: colorSpace,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else { return [] }

        ctx.draw(cgImage, in: CGRect(x: 0, y: 0, width: gridW, height: gridH))

        var isTrans = [Bool](repeating: false, count: gridW * gridH)
        for i in 0..<(gridW * gridH) {
            isTrans[i] = pixels[i * 4 + 3] < 140
        }

        // 1. Flood-fill exterior transparent margins from outer edges
        var visited = [Bool](repeating: false, count: gridW * gridH)
        var queue = [Int]()
        queue.reserveCapacity(gridW * gridH / 4)

        func enqueueIfTrans(_ x: Int, _ y: Int) {
            let idx = y * gridW + x
            if isTrans[idx] && !visited[idx] {
                visited[idx] = true
                queue.append(idx)
            }
        }

        for x in 0..<gridW {
            enqueueIfTrans(x, 0)
            enqueueIfTrans(x, gridH - 1)
        }
        for y in 0..<gridH {
            enqueueIfTrans(0, y)
            enqueueIfTrans(gridW - 1, y)
        }

        var head = 0
        while head < queue.count {
            let cur = queue[head]
            head += 1
            let cx = cur % gridW
            let cy = cur / gridW
            if cx > 0 { enqueueIfTrans(cx - 1, cy) }
            if cx + 1 < gridW { enqueueIfTrans(cx + 1, cy) }
            if cy > 0 { enqueueIfTrans(cx, cy - 1) }
            if cy + 1 < gridH { enqueueIfTrans(cx, cy + 1) }
        }

        if expectedCount == 1 {
            var interiorCount = 0
            for i in 0..<(gridW * gridH) where isTrans[i] && !visited[i] {
                interiorCount += 1
            }
            if interiorCount < 250 {
                return [CGRect(origin: .zero, size: canvasSize)]
            }
        }

        // 2. Find connected interior transparent holes
        struct Hole {
            var minX: Int
            var minY: Int
            var maxX: Int
            var maxY: Int
            var area: Int
        }

        var holes: [Hole] = []
        for y in 1..<(gridH - 1) {
            for x in 1..<(gridW - 1) {
                let startIdx = y * gridW + x
                if isTrans[startIdx] && !visited[startIdx] {
                    visited[startIdx] = true
                    var compQueue = [startIdx]
                    var cHead = 0
                    var minX = x, maxX = x, minY = y, maxY = y

                    while cHead < compQueue.count {
                        let cur = compQueue[cHead]
                        cHead += 1
                        let cx = cur % gridW
                        let cy = cur / gridW
                        if cx < minX { minX = cx }
                        if cx > maxX { maxX = cx }
                        if cy < minY { minY = cy }
                        if cy > maxY { maxY = cy }

                        let neighbors = [
                            (cx - 1, cy), (cx + 1, cy),
                            (cx, cy - 1), (cx, cy + 1)
                        ]
                        for (nx, ny) in neighbors {
                            if nx >= 0 && nx < gridW && ny >= 0 && ny < gridH {
                                let nIdx = ny * gridW + nx
                                if isTrans[nIdx] && !visited[nIdx] {
                                    visited[nIdx] = true
                                    compQueue.append(nIdx)
                                }
                            }
                        }
                    }

                    if compQueue.count >= 180 {
                        holes.append(Hole(minX: minX, minY: minY, maxX: maxX, maxY: maxY, area: compQueue.count))
                    }
                }
            }
        }

        guard !holes.isEmpty else { return [] }

        let topHoles = Array(holes.sorted { $0.area > $1.area }.prefix(expectedCount))
        let sortedHoles = topHoles.sorted { a, b in
            if abs(a.minY - b.minY) > 14 {
                return a.minY < b.minY
            }
            return a.minX < b.minX
        }

        let scaleX = canvasSize.width / CGFloat(gridW)
        let scaleY = canvasSize.height / CGFloat(gridH)
        let tuckPad: CGFloat = 10.0

        return sortedHoles.map { h in
            let x = max(0, CGFloat(h.minX) * scaleX - tuckPad)
            let y = max(0, CGFloat(h.minY) * scaleY - tuckPad)
            let right = min(canvasSize.width, CGFloat(h.maxX + 1) * scaleX + tuckPad)
            let bottom = min(canvasSize.height, CGFloat(h.maxY + 1) * scaleY + tuckPad)
            return CGRect(x: x, y: y, width: max(10, right - x), height: max(10, bottom - y))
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
