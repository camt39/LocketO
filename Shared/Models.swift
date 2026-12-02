// ============================================================
//  Locket O — V7 Full-Theme & Account Edition
//  Crafted by @camtu (github.com/camt39)
//  Copyright © 2026 @camtu. All rights reserved.
// ============================================================

import Foundation
import SwiftUI

enum CaptionEffect: String, Codable, CaseIterable, Identifiable {
    case none = "Không"
    case snow = "Tuyết rơi ❄️"
    case sparkle = "Lấp lánh ✨"
    case hearts = "Thả tim 💕"

    var id: String { rawValue }
}

enum CameraTheme: String, Codable, CaseIterable, Identifiable {
    case skyBlue = "Xanh Pastel"
    case pink = "Hồng Pastel"
    case gold = "Vàng Gold"
    case cyber = "Tím Lavender"
    case ocean = "Xanh Biển"
    case mono = "Đen Tuyền"

    var id: String { rawValue }

    var accentHex: String {
        switch self {
        case .skyBlue: return "#8ED0F9"
        case .pink: return "#F9A8D4"
        case .gold: return "#FFB800"
        case .cyber: return "#C084FC"
        case .ocean: return "#38BDF8"
        case .mono: return "#FFFFFF"
        }
    }

    /// Full-app 3-stop background gradient matching the selected theme
    var bgHexColors: [String] {
        switch self {
        case .skyBlue: return ["#4D5E68", "#39474F", "#283238"]
        case .pink: return ["#623E4E", "#4A2D3B", "#311C26"]
        case .gold: return ["#52411D", "#3B2E14", "#241B0B"]
        case .cyber: return ["#483863", "#35284A", "#211930"]
        case .ocean: return ["#284F66", "#1C394A", "#122532"]
        case .mono: return ["#141416", "#0A0A0C", "#000000"]
        }
    }

    /// Subtle translucent pill/card tint matching the theme
    var surfaceHex: String {
        switch self {
        case .skyBlue: return "#1E282E"
        case .pink: return "#2B1821"
        case .gold: return "#241C0C"
        case .cyber: return "#1F172E"
        case .ocean: return "#10222E"
        case .mono: return "#1C1C1E"
        }
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        let raw = (try? container.decode(String.self)) ?? ""
        switch raw {
        case "Xanh Pastel": self = .skyBlue
        case "Hồng Pastel": self = .pink
        case "Vàng Gold", "Locket Gold": self = .gold
        case "Tím Lavender", "Tím Neon": self = .cyber
        case "Xanh Biển": self = .ocean
        case "Đen Tuyền", "Tối Giản": self = .mono
        default: self = .skyBlue
        }
    }
}

enum CameraFilterType: String, Codable, CaseIterable, Identifiable {
    case original = "Gốc"
    case film35mm = "Film 35mm"
    case blueHour = "Blue Hour"
    case hongSua = "Hồng Sữa"
    case matcha = "Xanh Matcha"
    case timY2K = "Tím Y2K"
    case trangDen = "Trắng Đen"
    case nangAm = "Nắng Ấm"
    case pastel = "Pastel Dịu"

    var id: String { rawValue }

    var previewColors: [String] {
        switch self {
        case .original: return ["#2C2C2E", "#1C1C1E"]
        case .film35mm: return ["#C87D55", "#5C3A21"]
        case .blueHour: return ["#1E3A8A", "#60A5FA"]
        case .hongSua: return ["#FBCFE8", "#F472B6"]
        case .matcha: return ["#84A98C", "#52796F"]
        case .timY2K: return ["#7C3AED", "#EC4899"]
        case .trangDen: return ["#111111", "#8E8E93"]
        case .nangAm: return ["#F59E0B", "#FDE68A"]
        case .pastel: return ["#DDD6FE", "#BAE6FD"]
        }
    }
}

enum PhotoboothLayout: String, Codable, CaseIterable, Identifiable {
    case single = "1 ảnh"
    case twoCut = "2 ảnh"
    case threeCut = "3 ảnh"
    case fourCut = "4 ảnh"

    var id: String { rawValue }

    var shotCount: Int {
        switch self {
        case .single: return 1
        case .twoCut: return 2
        case .threeCut: return 3
        case .fourCut: return 4
        }
    }
}

enum PhotoboothFrameTheme: String, Codable, CaseIterable, Identifiable {
    case none = "Không khung"
    case classicWhite = "Polaroid Trắng"
    case filmBlack = "Cuộn Phim 35mm"
    case berryPastel = "Berry Pastel"
    case y2kHolo = "Y2K Holo"
    case starryGold = "Stardust Gold"

    var id: String { rawValue }

    var bgHex: String {
        switch self {
        case .none: return "#000000"
        case .classicWhite: return "#FAF9F6"
        case .filmBlack: return "#121214"
        case .berryPastel: return "#FCE7F3"
        case .y2kHolo: return "#E0E7FF"
        case .starryGold: return "#1B2845"
        }
    }

    var textHex: String {
        switch self {
        case .none, .filmBlack, .starryGold: return "#FFFFFF"
        case .classicWhite, .berryPastel, .y2kHolo: return "#1F2937"
        }
    }

    var badgeText: String {
        switch self {
        case .none: return ""
        case .classicWhite: return "LOCKET O • MEMORIES"
        case .filmBlack: return "KODAK 400 • LOCKET O"
        case .berryPastel: return "🍓 BERRY DAYS • @CAMTU"
        case .y2kHolo: return "✨ Y2K STUDIO • 2026"
        case .starryGold: return "⭐ STARDUST • LOCKET O"
        }
    }
}

struct CaptionStyle: Codable, Equatable, Identifiable {
    var id: String
    var section: String
    var name: String
    var defaultText: String
    var emoji: String
    var bgHexColors: [String]
    var textHexColor: String
    var effect: CaptionEffect

    static let sections: [String] = [
        "🎨 General",
        "🎨 Mùa Đông & Lễ Hội ❄️",
        "🎨 Linh tinh cùng CamTu ✨",
        "🎨 Trích dẫn & Tin nóng 📰"
    ]

    static let presets: [CaptionStyle] = [
        CaptionStyle(id: "classic", section: "🎨 General", name: "Mặc định", defaultText: "", emoji: "", bgHexColors: ["#1C1C1ECC", "#1C1C1ECC"], textHexColor: "#FFFFFF", effect: .none),
        CaptionStyle(id: "gold", section: "🎨 General", name: "Locket Gold", defaultText: "Locket O Gold ✨", emoji: "💛", bgHexColors: ["#FFB800", "#FF8A00"], textHexColor: "#111111", effect: .sparkle),
        CaptionStyle(id: "time_now", section: "🎨 General", name: "Giờ hiện tại", defaultText: "", emoji: "🕒", bgHexColors: ["#27272ACC", "#18181BCC"], textHexColor: "#FFFFFF", effect: .none),
        CaptionStyle(id: "locket_count", section: "🎨 General", name: "Đếm Locket", defaultText: "Locket hôm nay", emoji: "📸", bgHexColors: ["#1E293B", "#334155"], textHexColor: "#FFFFFF", effect: .sparkle),

        CaptionStyle(id: "xin_chao_mua_dong", section: "🎨 Mùa Đông & Lễ Hội ❄️", name: "Xin Chào Mùa Đông", defaultText: "Xin Chào Mùa Đông", emoji: "❄️", bgHexColors: ["#DCF2F6", "#89CFD9"], textHexColor: "#0B3D47", effect: .snow),
        CaptionStyle(id: "em_yeu_mua_dong", section: "🎨 Mùa Đông & Lễ Hội ❄️", name: "Em Yêu Mùa Đông", defaultText: "Em Yêu Mùa Đông", emoji: "❄️", bgHexColors: ["#9D8BBF", "#D9B2D3"], textHexColor: "#221233", effect: .snow),
        CaptionStyle(id: "dong_nho_em", section: "🎨 Mùa Đông & Lễ Hội ❄️", name: "Đông Nhớ Em", defaultText: "Đông Nhớ Em", emoji: "❄️", bgHexColors: ["#2A0FB3", "#5A24C2"], textHexColor: "#FFFFFF", effect: .snow),
        CaptionStyle(id: "dong_nho_anh", section: "🎨 Mùa Đông & Lễ Hội ❄️", name: "Đông Nhớ Anh", defaultText: "Đông Nhớ Anh", emoji: "❄️", bgHexColors: ["#DCF2F6", "#89CFD9"], textHexColor: "#0B3D47", effect: .snow),
        CaptionStyle(id: "lanh_ve_lo", section: "🎨 Mùa Đông & Lễ Hội ❄️", name: "Lạnh Vê Lờ", defaultText: "Lạnh Vê Lờ", emoji: "🥶", bgHexColors: ["#BEDCEB", "#D9E9EF"], textHexColor: "#0B3D47", effect: .snow),
        CaptionStyle(id: "giang_sinh", section: "🎨 Mùa Đông & Lễ Hội ❄️", name: "Giáng Sinh", defaultText: "Giáng Sinh an lành", emoji: "🎄", bgHexColors: ["#C81D25", "#E5383B"], textHexColor: "#FFFFFF", effect: .snow),

        CaptionStyle(id: "cong_chua", section: "🎨 Linh tinh cùng CamTu ✨", name: "Công chúa phòng trọ", defaultText: "Công chúa phòng trọ", emoji: "👑", bgHexColors: ["#F687B3", "#ED64A6"], textHexColor: "#FFFFFF", effect: .hearts),
        CaptionStyle(id: "hdpe", section: "🎨 Linh tinh cùng CamTu ✨", name: "HDPE là ngon luôn", defaultText: "HDPE là ngon luôn", emoji: "🔥", bgHexColors: ["#F7C948", "#F2A93B"], textHexColor: "#1C1C1E", effect: .sparkle),
        CaptionStyle(id: "may_tay_roi", section: "🎨 Linh tinh cùng CamTu ✨", name: "Mày tày rồi", defaultText: "Mày tày rồi", emoji: "💀", bgHexColors: ["#8B5CF6", "#A855F7"], textHexColor: "#FFFFFF", effect: .none),
        CaptionStyle(id: "bogo_sipeo", section: "🎨 Linh tinh cùng CamTu ✨", name: "보고 싶어 🥺", defaultText: "보고 싶어 🥺", emoji: "🥺", bgHexColors: ["#DCE3F2", "#89A4D8"], textHexColor: "#1A2233", effect: .hearts),
        CaptionStyle(id: "het_tien", section: "🎨 Linh tinh cùng CamTu ✨", name: "Hết tiền rồi", defaultText: "Hết tiền rồi 😭", emoji: "💸", bgHexColors: ["#334155", "#64748B"], textHexColor: "#FFFFFF", effect: .none),
        CaptionStyle(id: "ilove_micay", section: "🎨 Linh tinh cùng CamTu ✨", name: "I love mì cay", defaultText: "I love mì cay 🍜", emoji: "🌶️", bgHexColors: ["#DC2626", "#F97316"], textHexColor: "#FFFFFF", effect: .sparkle),
        CaptionStyle(id: "nho_toi_chua", section: "🎨 Linh tinh cùng CamTu ✨", name: "Nhớ tôi chưa?", defaultText: "Nhớ tôi chưa?", emoji: "💌", bgHexColors: ["#EC4899", "#F43F5E"], textHexColor: "#FFFFFF", effect: .hearts),

        CaptionStyle(id: "quote_1", section: "🎨 Trích dẫn & Tin nóng 📰", name: "Trích dẫn", defaultText: "“Hồi chiều trời mưa...”", emoji: "💬", bgHexColors: ["#1F1C2C", "#928DAB"], textHexColor: "#FFFFFF", effect: .none),
        CaptionStyle(id: "breaking_news", section: "🎨 Trích dẫn & Tin nóng 📰", name: "Tin nóng", defaultText: "TIN NÓNG: Đang lướt Locket O", emoji: "🚨", bgHexColors: ["#D31027", "#EA384D"], textHexColor: "#FFFFFF", effect: .sparkle)
    ]

    static func find(by id: String) -> CaptionStyle {
        presets.first(where: { $0.id == id }) ?? presets[0]
    }
}

struct StickerBadge: Codable, Equatable, Identifiable {
    var id: String
    var emoji: String
    var label: String

    static let presets: [StickerBadge] = [
        StickerBadge(id: "none", emoji: "", label: "Không"),
        StickerBadge(id: "crown", emoji: "👑", label: "Vương miện"),
        StickerBadge(id: "cat", emoji: "🐱", label: "Mèo"),
        StickerBadge(id: "sparkle", emoji: "✨", label: "Lấp lánh"),
        StickerBadge(id: "heart", emoji: "💖", label: "Tim"),
        StickerBadge(id: "fire", emoji: "🔥", label: "Cháy"),
        StickerBadge(id: "bow", emoji: "🎀", label: "Nơ"),
        StickerBadge(id: "star", emoji: "⭐", label: "Sao"),
        StickerBadge(id: "ghost", emoji: "👻", label: "Ma cute")
    ]
}

struct FriendProfile: Codable, Identifiable, Equatable, Hashable {
    var id: String
    var displayName: String
    var friendCode: String
    var avatarEmoji: String
    var isGold: Bool
    var friendshipID: String?

    init(
        id: String = UUID().uuidString,
        displayName: String,
        friendCode: String,
        avatarEmoji: String = "💛",
        isGold: Bool = true,
        friendshipID: String? = nil
    ) {
        self.id = id
        self.displayName = displayName
        self.friendCode = friendCode
        self.avatarEmoji = avatarEmoji
        self.isGold = isGold
        self.friendshipID = friendshipID
    }
}

struct FriendRequestItem: Codable, Identifiable, Equatable {
    var id: String
    var requesterID: String
    var requesterName: String
    var requesterCode: String
    var requesterEmoji: String
}

struct LocketPost: Codable, Identifiable, Equatable {
    var id: UUID
    var imageFileName: String
    var videoFileName: String?
    var videoDuration: Double
    var remoteImageURL: String?
    var caption: String
    var captionStyle: CaptionStyle
    var voiceFileName: String?
    var voiceDuration: Double
    var stickerEmoji: String?
    var filterName: String?
    var authorID: String?
    var authorName: String
    var recipientIDs: [String]
    var createdAt: Date
    var reactions: [String: Int]

    var isVideo: Bool {
        videoFileName != nil
    }

    init(
        id: UUID = UUID(),
        imageFileName: String,
        videoFileName: String? = nil,
        videoDuration: Double = 0,
        remoteImageURL: String? = nil,
        caption: String,
        captionStyle: CaptionStyle = CaptionStyle.presets[0],
        voiceFileName: String? = nil,
        voiceDuration: Double = 0,
        stickerEmoji: String? = nil,
        filterName: String? = nil,
        authorID: String? = nil,
        authorName: String = "CamTu",
        recipientIDs: [String] = [],
        createdAt: Date = Date(),
        reactions: [String: Int] = [:]
    ) {
        self.id = id
        self.imageFileName = imageFileName
        self.videoFileName = videoFileName
        self.videoDuration = videoDuration
        self.remoteImageURL = remoteImageURL
        self.caption = caption
        self.captionStyle = captionStyle
        self.voiceFileName = voiceFileName
        self.voiceDuration = voiceDuration
        self.stickerEmoji = stickerEmoji
        self.filterName = filterName
        self.authorID = authorID
        self.authorName = authorName
        self.recipientIDs = recipientIDs
        self.createdAt = createdAt
        self.reactions = reactions
    }

    enum CodingKeys: String, CodingKey {
        case id, imageFileName, videoFileName, videoDuration, remoteImageURL, caption, captionStyle
        case voiceFileName, voiceDuration, stickerEmoji, filterName, authorID, authorName
        case recipientIDs, createdAt, reactions
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(UUID.self, forKey: .id)
        imageFileName = try c.decode(String.self, forKey: .imageFileName)
        videoFileName = try c.decodeIfPresent(String.self, forKey: .videoFileName)
        videoDuration = try c.decodeIfPresent(Double.self, forKey: .videoDuration) ?? 0
        remoteImageURL = try c.decodeIfPresent(String.self, forKey: .remoteImageURL)
        caption = try c.decodeIfPresent(String.self, forKey: .caption) ?? ""
        captionStyle = try c.decodeIfPresent(CaptionStyle.self, forKey: .captionStyle) ?? CaptionStyle.presets[0]
        voiceFileName = try c.decodeIfPresent(String.self, forKey: .voiceFileName)
        voiceDuration = try c.decodeIfPresent(Double.self, forKey: .voiceDuration) ?? 0
        stickerEmoji = try c.decodeIfPresent(String.self, forKey: .stickerEmoji)
        filterName = try c.decodeIfPresent(String.self, forKey: .filterName)
        authorID = try c.decodeIfPresent(String.self, forKey: .authorID)
        authorName = try c.decodeIfPresent(String.self, forKey: .authorName) ?? "CamTu"
        recipientIDs = try c.decodeIfPresent([String].self, forKey: .recipientIDs) ?? []
        createdAt = try c.decodeIfPresent(Date.self, forKey: .createdAt) ?? Date()
        reactions = try c.decodeIfPresent([String: Int].self, forKey: .reactions) ?? [:]
    }
}

enum WidgetFrameMode: String, Codable, CaseIterable, Identifiable {
    case none = "Không viền"
    case goldGlow = "Viền Gold"
    case polaroid = "Khung Trắng"
    case customPNG = "Ảnh PNG tùy chỉnh"

    var id: String { rawValue }
}

extension Date {
    func shortTimeAgo() -> String {
        let diff = Int(Date().timeIntervalSince(self))
        if diff < 60 { return "Vừa xong" }
        let mins = diff / 60
        if mins < 60 { return "\(mins) phút trước" }
        let hours = mins / 60
        if hours < 24 { return "\(hours) giờ trước" }
        let days = hours / 24
        if days < 7 { return "\(days) ngày trước" }
        let fmt = DateFormatter()
        fmt.dateFormat = "dd/MM"
        return fmt.string(from: self)
    }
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
