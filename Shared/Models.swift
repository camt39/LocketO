// ============================================================
//  Locket O
//  Crafted by @camtu (github.com/camt39)
//  Copyright © 2026 @camtu. All rights reserved.
// ============================================================

import Foundation
import SwiftUI

struct CaptionStyle: Codable, Equatable, Identifiable {
    var id: String
    var name: String
    var defaultText: String
    var emoji: String
    var iconURL: String?
    var bgHexColors: [String]
    var textHexColor: String
    var hasSnowEffect: Bool

    static let presets: [CaptionStyle] = [
        CaptionStyle(
            id: "classic",
            name: "Mặc định",
            defaultText: "",
            emoji: "",
            iconURL: nil,
            bgHexColors: ["#1C1C1ECC", "#1C1C1ECC"],
            textHexColor: "#FFFFFF",
            hasSnowEffect: false
        ),
        CaptionStyle(
            id: "gold",
            name: "Vàng Gold",
            defaultText: "Hôm nay thật tuyệt ✨",
            emoji: "✨",
            iconURL: nil,
            bgHexColors: ["#FFB800", "#FF8A00"],
            textHexColor: "#111111",
            hasSnowEffect: false
        ),
        CaptionStyle(
            id: "pink",
            name: "Công chúa",
            defaultText: "Công chúa phòng trọ",
            emoji: "👑",
            iconURL: nil,
            bgHexColors: ["#F687B3", "#ED64A6"],
            textHexColor: "#FFFFFF",
            hasSnowEffect: false
        ),
        CaptionStyle(
            id: "christmas",
            name: "Giáng Sinh",
            defaultText: "Giáng Sinh an lành",
            emoji: "🎄",
            iconURL: nil,
            bgHexColors: ["#C81D25", "#E5383B"],
            textHexColor: "#FFFFFF",
            hasSnowEffect: true
        ),
        CaptionStyle(
            id: "purple",
            name: "Tím Chill",
            defaultText: "Chill một chút",
            emoji: "💜",
            iconURL: nil,
            bgHexColors: ["#7C3AED", "#A855F7"],
            textHexColor: "#FFFFFF",
            hasSnowEffect: false
        ),
        CaptionStyle(
            id: "ocean",
            name: "Biển Xanh",
            defaultText: "Đang ở đây nè",
            emoji: "🌊",
            iconURL: nil,
            bgHexColors: ["#0EA5E9", "#2563EB"],
            textHexColor: "#FFFFFF",
            hasSnowEffect: false
        )
    ]
}

struct LocketPost: Codable, Identifiable, Equatable {
    var id: UUID
    var imageFileName: String
    var caption: String
    var captionStyle: CaptionStyle
    var authorName: String
    var createdAt: Date
    var reactions: [String: Int]

    init(
        id: UUID = UUID(),
        imageFileName: String,
        caption: String,
        captionStyle: CaptionStyle = CaptionStyle.presets[0],
        authorName: String = "Bạn",
        createdAt: Date = Date(),
        reactions: [String: Int] = [:]
    ) {
        self.id = id
        self.imageFileName = imageFileName
        self.caption = caption
        self.captionStyle = captionStyle
        self.authorName = authorName
        self.createdAt = createdAt
        self.reactions = reactions
    }
}

enum WidgetFrameMode: String, Codable, CaseIterable, Identifiable {
    case none = "Không viền"
    case goldGlow = "Viền Gold"
    case polaroid = "Khung Trắng"
    case customPNG = "Ảnh PNG tùy chỉnh"

    var id: String { rawValue }
}

extension Color {
    init(hex: String) {
        let cleaned = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: cleaned).scanHexInt64(&int)
        let r, g, b, a: UInt64
        switch cleaned.count {
        case 6:
            (r, g, b, a) = ((int >> 16) & 0xFF, (int >> 8) & 0xFF, int & 0xFF, 255)
        case 8:
            (r, g, b, a) = ((int >> 24) & 0xFF, (int >> 16) & 0xFF, (int >> 8) & 0xFF, int & 0xFF)
        default:
            (r, g, b, a) = (28, 28, 30, 220)
        }
        self.init(
            .sRGB,
            red: Double(r) / 255.0,
            green: Double(g) / 255.0,
            blue: Double(b) / 255.0,
            opacity: Double(a) / 255.0
        )
    }
}
