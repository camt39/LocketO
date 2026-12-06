// ============================================================
//  Locket O — V9 Pro UI, Auto-Align PTB & Exposure Edition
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
    case glass = "Kính mờ 🫧"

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

/// 19 Camera Filters matching CamTu Locket Gold Camera Filter 🎞️ pack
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
    case kodakGold = "Kodak Gold"
    case hoangHon = "Hoàng Hôn"
    case vintage90s = "Vintage 90s"
    case bangGia = "Băng Giá"
    case neonDem = "Neon Đêm"
    case caPheSua = "Cà Phê Sữa"
    case daoNgot = "Đào Ngọt"
    case dienAnh = "Điện Ảnh"
    case moSuong = "Mờ Sương"
    case sacNetHD = "Sắc Nét HD"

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
        case .kodakGold: return ["#FBBF24", "#B45309"]
        case .hoangHon: return ["#F97316", "#BE185D"]
        case .vintage90s: return ["#A37B5C", "#3E2723"]
        case .bangGia: return ["#E0F2FE", "#38BDF8"]
        case .neonDem: return ["#312E81", "#EC4899"]
        case .caPheSua: return ["#D6B89A", "#78583C"]
        case .daoNgot: return ["#FDBA74", "#FB7185"]
        case .dienAnh: return ["#0F766E", "#D97706"]
        case .moSuong: return ["#CBD5E1", "#64748B"]
        case .sacNetHD: return ["#0EA5E9", "#10B981"]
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
    case starryGold = "Đêm Đầy Sao"
    case iosHome = "Màn Hình iOS"
    case locketReact = "Locket Reactions"

    var id: String { rawValue }

    var bgHex: String {
        switch self {
        case .none: return "#000000"
        case .classicWhite: return "#FAF9F6"
        case .filmBlack: return "#121214"
        case .berryPastel: return "#FCE7F3"
        case .y2kHolo: return "#E0E7FF"
        case .starryGold: return "#141E38"
        case .iosHome: return "#1C1C1E"
        case .locketReact: return "#FFF5F7"
        }
    }

    var textHex: String {
        switch self {
        case .none, .filmBlack, .starryGold, .iosHome: return "#FFFFFF"
        case .classicWhite, .berryPastel, .y2kHolo, .locketReact: return "#1F2937"
        }
    }

    var badgeText: String {
        switch self {
        case .none: return ""
        case .classicWhite: return "LOCKET GOLD • MEMORIES"
        case .filmBlack: return "KODAK 400 • LOCKET O"
        case .berryPastel: return "🍓 BERRY DAYS • @CAMTU"
        case .y2kHolo: return "✨ Y2K STUDIO • 2026"
        case .starryGold: return "⭐ ĐÊM ĐẦY SAO • @CAMTU"
        case .iosHome: return "iOS HOME • LOCKET GOLD"
        case .locketReact: return "❤️ 😂 🔥 😍 🥺 • LOCKET"
        }
    }
}

/// Remote PNG Photobooth overlays hosted on camt39/LocketGold/main/images/ (cached locally!)
struct RemotePTBFrame: Codable, Equatable, Identifiable {
    var id: String
    var name: String
    var layout: PhotoboothLayout
    var imageURL: String
    var badgeColors: [String]

    static let camtuBase = "https://raw.githubusercontent.com/camt39/LocketGold/main/images/"

    static let presets: [RemotePTBFrame] = [
        // 9 khung tự chế CamTu
        RemotePTBFrame(id: "pb_khung4_stardust", name: "Stardust ✨", layout: .fourCut, imageURL: camtuBase + "pb_khung4_stardust.png", badgeColors: ["#1B2845", "#D4AF37"]),
        RemotePTBFrame(id: "pb_khung4_kodak400", name: "Kodak 400 🎞️", layout: .fourCut, imageURL: camtuBase + "pb_khung4_kodak400.png", badgeColors: ["#B86B28", "#F2D2A9"]),
        RemotePTBFrame(id: "pb_khung4_bloom_diary", name: "Bloom Diary 🌸", layout: .fourCut, imageURL: camtuBase + "pb_khung4_bloom_diary.png", badgeColors: ["#7E9A7B", "#E6EAD8"]),
        RemotePTBFrame(id: "pb_khung4_besties", name: "Besties Y2K 💅", layout: .fourCut, imageURL: camtuBase + "pb_khung4_besties.png", badgeColors: ["#4A7298", "#D2E2F2"]),
        RemotePTBFrame(id: "pb_khung2_shin_chan", name: "Shin-Chan Neon", layout: .twoCut, imageURL: camtuBase + "pb_khung2_shin_chan.png", badgeColors: ["#2B3A67", "#E6F468"]),
        RemotePTBFrame(id: "pb_khung2_cafeday", name: "Café Day ☕", layout: .twoCut, imageURL: camtuBase + "pb_khung2_cafeday.png", badgeColors: ["#8CA876", "#EFE8D8"]),
        RemotePTBFrame(id: "pb_khung3_pixel1", name: "Player 1 Pixel 🎮", layout: .threeCut, imageURL: camtuBase + "pb_khung3_pixel1.png", badgeColors: ["#5B3E96", "#6FE7FF"]),
        RemotePTBFrame(id: "pb_khung3_music", name: "Now Playing 🎵", layout: .threeCut, imageURL: camtuBase + "pb_khung3_music.png", badgeColors: ["#2E3868", "#B9A8D9"]),
        RemotePTBFrame(id: "pb_khung3_daily_us", name: "The Daily Us 📰", layout: .threeCut, imageURL: camtuBase + "pb_khung3_daily_us.png", badgeColors: ["#3A3A3A", "#E5DFD3"]),

        // Khung 2-3-4 ảnh nổi bật từ Locket_Popup_Camtu-v9_final
        RemotePTBFrame(id: "pb_khung2_Polaroid_vintage", name: "Polaroid Vintage", layout: .twoCut, imageURL: camtuBase + "pb_khung2_Polaroid_vintage.png", badgeColors: ["#8D7B66", "#E7DDCC"]),
        RemotePTBFrame(id: "pb_khung2_soulmate", name: "Soulmate 💞", layout: .twoCut, imageURL: camtuBase + "pb_khung2_soulmate.png", badgeColors: ["#353535", "#D6CBB8"]),
        RemotePTBFrame(id: "pb_khung3_photo_iphone", name: "Photo iPhone 📱", layout: .threeCut, imageURL: camtuBase + "pb_khung3_photo_iphone.png", badgeColors: ["#CAC9D2", "#EE7472"]),
        RemotePTBFrame(id: "pb_khung3_Vinyl", name: "Vinyl Memories 🎵", layout: .threeCut, imageURL: camtuBase + "pb_khung3_Vinyl.png", badgeColors: ["#581C24", "#A33A42"]),
        RemotePTBFrame(id: "pb_khung4_berry_days", name: "Berry Days 🍓", layout: .fourCut, imageURL: camtuBase + "pb_khung4_berry_days.png", badgeColors: ["#FFB6C1", "#FF69B4"]),
        RemotePTBFrame(id: "pb_khung4_holo_4cut", name: "Y2K Holo 4 ô", layout: .fourCut, imageURL: camtuBase + "pb_khung4_holo_4cut.png", badgeColors: ["#C4B5FD", "#E0E7FF"]),
        RemotePTBFrame(id: "pb_khung4_shin1", name: "Shin Xanh 4 ô", layout: .fourCut, imageURL: camtuBase + "pb_khung4_shin1.png", badgeColors: ["#279ED6", "#CDEFFC"]),

        // 1 ảnh
        RemotePTBFrame(id: "pb_khung1_sao_kinh_mo", name: "Sao Trên Kính Mờ ✨", layout: .single, imageURL: camtuBase + "pb_khung1_sao_kinh_mo.png", badgeColors: ["#334155", "#94A3B8"]),
        RemotePTBFrame(id: "cmt_lien_quan_love_lop", name: "Liên Quân: Love Hay Lớp", layout: .single, imageURL: camtuBase + "cmt_lien_quan_love_lop.png", badgeColors: ["#1D4ED8", "#93C5FD"]),
        RemotePTBFrame(id: "pb_khung1_siri_tua_den_doan_giau", name: "Hey Siri: Tua Đoạn Giàu", layout: .single, imageURL: camtuBase + "pb_khung1_siri_tua_den_doan_giau.png", badgeColors: ["#7C3AED", "#F472B6"]),
        RemotePTBFrame(id: "pb_khung1_siri_khoi_phuc_so_du", name: "Hey Siri: Khôi Phục Số Dư", layout: .single, imageURL: camtuBase + "pb_khung1_siri_khoi_phuc_so_du.png", badgeColors: ["#0EA5E9", "#6366F1"]),
        RemotePTBFrame(id: "pb_khung1_nhin_lai_quang_thoi_gian", name: "Nhìn Lại Quãng Thời Gian", layout: .single, imageURL: camtuBase + "pb_khung1_nhin_lai_quang_thoi_gian.png", badgeColors: ["#78350F", "#FDE68A"]),
        RemotePTBFrame(id: "pb_khung1_ngoc_nghech", name: "Ngốc Nghếch 🤪", layout: .single, imageURL: camtuBase + "pb_khung1_ngoc_nghech.png", badgeColors: ["#EC4899", "#FBCFE8"]),
        RemotePTBFrame(id: "pb_khung1_ronaldo_cr7", name: "Ronaldo CR7 ⚽", layout: .single, imageURL: camtuBase + "pb_khung1_ronaldo_cr7.png", badgeColors: ["#DC2626", "#16A34A"]),
        RemotePTBFrame(id: "pb_khung1_snoopy_may_anh", name: "Máy Ảnh Snoopy 📸", layout: .single, imageURL: camtuBase + "pb_khung1_snoopy_may_anh.png", badgeColors: ["#475569", "#E2E8F0"]),

        // 2 ảnh
        RemotePTBFrame(id: "pb_khung2_dual_camera", name: "Camera Kép 💞", layout: .twoCut, imageURL: camtuBase + "pb_khung2_dual_camera.png", badgeColors: ["#18181B", "#52525B"]),

        // 4 ảnh
        RemotePTBFrame(id: "pb_khung4_dem_day_sao", name: "Đêm Đầy Sao 🌌", layout: .fourCut, imageURL: camtuBase + "pb_khung4_dem_day_sao.png", badgeColors: ["#1E1B4B", "#6366F1"]),
        RemotePTBFrame(id: "pb_khung4_snoopy_instagram", name: "Snoopy Instagram", layout: .fourCut, imageURL: camtuBase + "pb_khung4_snoopy_instagram.png", badgeColors: ["#F43F5E", "#FBBF24"]),
        RemotePTBFrame(id: "pb_khung4_ngay_moi", name: "Ngày Mới Vui Vẻ ☀️", layout: .fourCut, imageURL: camtuBase + "pb_khung4_ngay_moi.png", badgeColors: ["#38BDF8", "#FDE047"]),
        RemotePTBFrame(id: "pb_khung4_ios_home", name: "Màn Hình iOS 📱", layout: .fourCut, imageURL: camtuBase + "pb_khung4_ios_home.png", badgeColors: ["#1E293B", "#60A5FA"]),
        RemotePTBFrame(id: "pb_khung4_locket_reactions", name: "Locket Reactions ❤️", layout: .fourCut, imageURL: camtuBase + "pb_khung4_locket_reactions.png", badgeColors: ["#F59E0B", "#FB7185"]),
        RemotePTBFrame(id: "pb_khung4_jack97", name: "Jack97 🌟", layout: .fourCut, imageURL: camtuBase + "pb_khung4_jack97.png", badgeColors: ["#0F172A", "#EAB308"])
    ]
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
        "🎨 Nhãn Dán ✨",
        "🎨 Nền Chill 🌙",
        "🎨 Mùa Đông & Lễ Hội ❄️",
        "🎨 Linhtinh cùng CamTu ✨"
    ]

    static let quotePool: [String] = [
        "“Hồi chiều trời mưa, tự nhiên nhớ một người...”",
        "“Đừng chờ hoàn hảo mới bắt đầu, cứ chụp trước đã.”",
        "“Bình yên đôi khi chỉ là một tấm Locket lúc tan tầm.”",
        "“Cà phê đắng nhưng mà có người gửi ảnh thì ngọt.”",
        "“Thời gian trôi nhanh quá, giữ lại khoảnh khắc này thôi.”",
        "“Người bình thường ngủ sớm, người đặc biệt thức chụp Locket.”"
    ]

    static let breakingNewsPool: [String] = [
        "TIN NÓNG: Phát hiện người đẹp đang lướt Locket O",
        "TIN NÓNG: Chủ tài khoản đang cực kỳ rảnh rỗi",
        "TIN NÓNG: Cảnh báo độ dễ thương vượt mức cho phép",
        "TIN NÓNG: Hôm nay trời đẹp nhưng vẫn lười ra đường",
        "TIN NÓNG: Cần gấp một ly trà sữa full topping"
    ]

    static let presets: [CaptionStyle] = [
        // 1. General (khớp đầy đủ bản CamTu: standard, gold, quote, breaking_news, time, locket_count, colors, link, streak)
        CaptionStyle(id: "classic", section: "🎨 General", name: "Mặc định", defaultText: "", emoji: "", bgHexColors: ["#1C1C1ECC", "#1C1C1ECC"], textHexColor: "#FFFFFF", effect: .none),
        CaptionStyle(id: "gold", section: "🎨 General", name: "Locket Gold", defaultText: "Locket Gold ✨", emoji: "👑", bgHexColors: ["#FFB800", "#FF8A00"], textHexColor: "#111111", effect: .sparkle),
        CaptionStyle(id: "quote", section: "🎨 General", name: "Trích dẫn", defaultText: "“Hồi chiều trời mưa...”", emoji: "❝", bgHexColors: ["#1F1C2C", "#605C78"], textHexColor: "#FFFFFF", effect: .none),
        CaptionStyle(id: "breaking_news", section: "🎨 General", name: "Tin nóng", defaultText: "TIN NÓNG: Đang lướt Locket O", emoji: "🚨", bgHexColors: ["#D31027", "#EA384D"], textHexColor: "#FFFFFF", effect: .sparkle),
        CaptionStyle(id: "time_now", section: "🎨 General", name: "Giờ hiện tại", defaultText: "", emoji: "🕒", bgHexColors: ["#27272ACC", "#18181BCC"], textHexColor: "#FFFFFF", effect: .none),
        CaptionStyle(id: "locket_count", section: "🎨 General", name: "Đếm Locket", defaultText: "Locket hôm nay", emoji: "📸", bgHexColors: ["#1E293B", "#334155"], textHexColor: "#FFFFFF", effect: .sparkle),
        CaptionStyle(id: "colors", section: "🎨 General", name: "Bảng màu", defaultText: "Vibe hôm nay", emoji: "🎨", bgHexColors: ["#EC4899", "#8B5CF6"], textHexColor: "#FFFFFF", effect: .sparkle),
        CaptionStyle(id: "link", section: "🎨 General", name: "Gắn Link", defaultText: "tiktok.com/@tictocuser039", emoji: "🔗", bgHexColors: ["#0F172A", "#1E40AF"], textHexColor: "#FFFFFF", effect: .none),
        CaptionStyle(id: "streak", section: "🎨 General", name: "Chuỗi Locket", defaultText: "Giữ chuỗi đi ba 🔥", emoji: "🔥", bgHexColors: ["#F97316", "#EF4444"], textHexColor: "#FFFFFF", effect: .sparkle),

        // 2. Nhãn Dán ✨ (11 mẫu kính mờ ultra_thin từ Locket_Popup_Camtu-v7 + 3 mẫu meme)
        CaptionStyle(id: "st_cute_hong", section: "🎨 Nhãn Dán ✨", name: "cute hong", defaultText: "cute hong", emoji: "🎀", bgHexColors: ["#FFFFFF33", "#FBCFE855"], textHexColor: "#FFFFFF", effect: .snow),
        CaptionStyle(id: "st_oc_tom", section: "🎨 Nhãn Dán ✨", name: "óc tôm à =))", defaultText: "óc tôm à =))", emoji: "🦐", bgHexColors: ["#FFFFFF30", "#FDBA7444"], textHexColor: "#FFFFFF", effect: .glass),
        CaptionStyle(id: "st_map_nhu_heo", section: "🎨 Nhãn Dán ✨", name: "mập như heo", defaultText: "mập như heo", emoji: "🐷", bgHexColors: ["#5C4033CC", "#3E2723CC"], textHexColor: "#8ED0F9", effect: .glass),
        CaptionStyle(id: "st_meo_meo", section: "🎨 Nhãn Dán ✨", name: "mèo méo", defaultText: "mèo méo", emoji: "🐱", bgHexColors: ["#FFFFFF33", "#E2E8F044"], textHexColor: "#FFFFFF", effect: .glass),
        CaptionStyle(id: "st_cuu_toi", section: "🎨 Nhãn Dán ✨", name: "Áaaa cứu tôi", defaultText: "Áaaa cứu tôi", emoji: "🆘", bgHexColors: ["#FFFFFF30", "#FCA5A544"], textHexColor: "#FFFFFF", effect: .glass),
        CaptionStyle(id: "st_tra_sua", section: "🎨 Nhãn Dán ✨", name: "mị thèm trà sữa", defaultText: "mị thèm trà sữa", emoji: "🧋", bgHexColors: ["#FFFFFF30", "#D6B89A55"], textHexColor: "#FFFFFF", effect: .glass),
        CaptionStyle(id: "st_ngai_chet", section: "🎨 Nhãn Dán ✨", name: "ngại chết >.<", defaultText: "ngại chết >.<", emoji: "😳", bgHexColors: ["#FFFFFF33", "#F9A8D455"], textHexColor: "#FFFFFF", effect: .snow),
        CaptionStyle(id: "st_doiiii", section: "🎨 Nhãn Dán ✨", name: "dỗiiii", defaultText: "dỗiiii", emoji: "😤", bgHexColors: ["#FFFFFF30", "#C4B5FD44"], textHexColor: "#FFFFFF", effect: .glass),
        CaptionStyle(id: "st_buon_ngu", section: "🎨 Nhãn Dán ✨", name: "bố buồn ngủ rồii", defaultText: "bố buồn ngủ rồii", emoji: "😴", bgHexColors: ["#FFFFFF30", "#93C5FD44"], textHexColor: "#FFFFFF", effect: .snow),
        CaptionStyle(id: "st_banh_bong", section: "🎨 Nhãn Dán ✨", name: "Banh bóng gì không bạn", defaultText: "Banh bóng gì không bạn", emoji: "⚽", bgHexColors: ["#166534CC", "#15803DCC"], textHexColor: "#FFFFFF", effect: .glass),
        CaptionStyle(id: "st_say_gay", section: "🎨 Nhãn Dán ✨", name: "Anh trai say gay", defaultText: "Anh trai say gay", emoji: "🏳️‍🌈", bgHexColors: ["#EC4899CC", "#8B5CF6CC"], textHexColor: "#FFFFFF", effect: .sparkle),
        CaptionStyle(id: "st_hdpe", section: "🎨 Nhãn Dán ✨", name: "HDPE là ngon luôn", defaultText: "HDPE là ngon luôn", emoji: "🔥", bgHexColors: ["#F7C948", "#F2A93B"], textHexColor: "#1C1C1E", effect: .sparkle),
        CaptionStyle(id: "st_cong_chua", section: "🎨 Nhãn Dán ✨", name: "Công chúa phòng trọ", defaultText: "Công chúa phòng trọ", emoji: "👑", bgHexColors: ["#F687B3", "#ED64A6"], textHexColor: "#FFFFFF", effect: .hearts),
        CaptionStyle(id: "st_may_tay", section: "🎨 Nhãn Dán ✨", name: "Mày tày rồi", defaultText: "Mày tày rồi", emoji: "💀", bgHexColors: ["#8B5CF6", "#A855F7"], textHexColor: "#FFFFFF", effect: .none),

        // 3. Nền Chill 🌙 (5 mẫu chuẩn từ Locket_Popup_Camtu-v7)
        CaptionStyle(id: "chill_hoang_hon", section: "🎨 Nền Chill 🌙", name: "ngắm hoàng hôn xíu", defaultText: "ngắm hoàng hôn xíu", emoji: "🌇", bgHexColors: ["#F97316CC", "#BE185DCC"], textHexColor: "#FFFFFF", effect: .glass),
        CaptionStyle(id: "chill_di_bien", section: "🎨 Nền Chill 🌙", name: "tự nhiên thèm đi biển", defaultText: "tự nhiên thèm đi biển", emoji: "🌊", bgHexColors: ["#0284C7CC", "#38BDF8CC"], textHexColor: "#FFFFFF", effect: .glass),
        CaptionStyle(id: "chill_dem_yen", section: "🎨 Nền Chill 🌙", name: "đêm nay yên ghê", defaultText: "đêm nay yên ghê", emoji: "🌙", bgHexColors: ["#1E1B4BCC", "#312E81CC"], textHexColor: "#E0E7FF", effect: .sparkle),
        CaptionStyle(id: "chill_nhe_nhang", section: "🎨 Nền Chill 🌙", name: "hôm nay nhẹ nhàng xíu", defaultText: "hôm nay nhẹ nhàng xíu", emoji: "🍃", bgHexColors: ["#4D7C0FCC", "#84A98CCC"], textHexColor: "#FFFFFF", effect: .glass),
        CaptionStyle(id: "chill_hit_tho", section: "🎨 Nền Chill 🌙", name: "hít thở một cái nào", defaultText: "hít thở một cái nào", emoji: "☁️", bgHexColors: ["#64748BCC", "#94A3B8CC"], textHexColor: "#FFFFFF", effect: .glass),

        // 4. Mùa Đông & Lễ Hội ❄️ (bộ 6 mẫu + lạnh thấy mẹ)
        CaptionStyle(id: "xin_chao_mua_dong", section: "🎨 Mùa Đông & Lễ Hội ❄️", name: "Xin Chào Mùa Đông", defaultText: "Xin Chào Mùa Đông", emoji: "❄️", bgHexColors: ["#DCF2F6", "#89CFD9"], textHexColor: "#0B3D47", effect: .snow),
        CaptionStyle(id: "em_yeu_mua_dong", section: "🎨 Mùa Đông & Lễ Hội ❄️", name: "Em Yêu Mùa Đông", defaultText: "Em Yêu Mùa Đông", emoji: "❄️", bgHexColors: ["#9D8BBF", "#D9B2D3"], textHexColor: "#221233", effect: .snow),
        CaptionStyle(id: "dong_nho_em", section: "🎨 Mùa Đông & Lễ Hội ❄️", name: "Đông Nhớ Em", defaultText: "Đông Nhớ Em", emoji: "❄️", bgHexColors: ["#2A0FB3", "#5A24C2"], textHexColor: "#FFFFFF", effect: .snow),
        CaptionStyle(id: "dong_nho_anh", section: "🎨 Mùa Đông & Lễ Hội ❄️", name: "Đông Nhớ Anh", defaultText: "Đông Nhớ Anh", emoji: "❄️", bgHexColors: ["#DCF2F6", "#89CFD9"], textHexColor: "#0B3D47", effect: .snow),
        CaptionStyle(id: "lanh_ve_lo", section: "🎨 Mùa Đông & Lễ Hội ❄️", name: "Lạnh Vê Lờ", defaultText: "Lạnh Vê Lờ", emoji: "❄️", bgHexColors: ["#DCF2F6", "#89CFD9"], textHexColor: "#0B3D47", effect: .snow),
        CaptionStyle(id: "lanh_thay_me", section: "🎨 Mùa Đông & Lễ Hội ❄️", name: "lạnh thấy mẹ 🥶", defaultText: "lạnh thấy mẹ 🥶", emoji: "❄️", bgHexColors: ["#BEDCEB", "#D9E9EF"], textHexColor: "#0B3D47", effect: .snow),
        CaptionStyle(id: "giang_sinh", section: "🎨 Mùa Đông & Lễ Hội ❄️", name: "Giáng Sinh", defaultText: "Giáng Sinh an lành", emoji: "🎄", bgHexColors: ["#C81D25", "#E5383B"], textHexColor: "#FFFFFF", effect: .snow),

        // 5. Linhtinh cùng CamTu ✨ (trọn bộ caption tự chế của CamTu)
        CaptionStyle(id: "bogo_sipeo", section: "🎨 Linhtinh cùng CamTu ✨", name: "보고 싶어 🥺", defaultText: "보고 싶어 🥺", emoji: "", bgHexColors: ["#DCE3F2", "#89A4D8"], textHexColor: "#1A2233", effect: .hearts),
        CaptionStyle(id: "nho_toi_chua", section: "🎨 Linhtinh cùng CamTu ✨", name: "nhớ tôi chưa?", defaultText: "nhớ tôi chưa?", emoji: "💌", bgHexColors: ["#EC4899", "#F43F5E"], textHexColor: "#FFFFFF", effect: .hearts),
        CaptionStyle(id: "ilove_xienban", section: "🎨 Linhtinh cùng CamTu ✨", name: "I love xiên bẩn", defaultText: "I love xiên bẩn 🍢", emoji: "🍢", bgHexColors: ["#EA580C", "#F59E0B"], textHexColor: "#FFFFFF", effect: .sparkle),
        CaptionStyle(id: "ilove_micay", section: "🎨 Linhtinh cùng CamTu ✨", name: "I love mì cay", defaultText: "I love mì cay 🍜", emoji: "🌶️", bgHexColors: ["#DC2626", "#F97316"], textHexColor: "#FFFFFF", effect: .sparkle),
        CaptionStyle(id: "het_tien_roi", section: "🎨 Linhtinh cùng CamTu ✨", name: "hết tiền rồi", defaultText: "hết tiền rồi 😭", emoji: "💸", bgHexColors: ["#334155", "#64748B"], textHexColor: "#FFFFFF", effect: .none),
        CaptionStyle(id: "muadong_eya", section: "🎨 Linhtinh cùng CamTu ✨", name: "mùa đông eya", defaultText: "mùa đông eya ❄️", emoji: "❄️", bgHexColors: ["#7DD3FC", "#38BDF8"], textHexColor: "#0C4A6E", effect: .snow),
        CaptionStyle(id: "thuong_bangai", section: "🎨 Linhtinh cùng CamTu ✨", name: "thương bạn gái", defaultText: "thương bạn gái 💗", emoji: "💗", bgHexColors: ["#F472B6", "#FB7185"], textHexColor: "#FFFFFF", effect: .hearts),
        CaptionStyle(id: "vietnam", section: "🎨 Linhtinh cùng CamTu ✨", name: "VIỆT NAM 🇻🇳", defaultText: "VIỆT NAM 🇻🇳", emoji: "⭐", bgHexColors: ["#DA251D", "#B91C1C"], textHexColor: "#FFFF00", effect: .sparkle),
        CaptionStyle(id: "locket_cute", section: "🎨 Linhtinh cùng CamTu ✨", name: "Locket tuyên dương bạn cute", defaultText: "Locket tuyên dương bạn cute", emoji: "💛", bgHexColors: ["#FFB800", "#F59E0B"], textHexColor: "#111111", effect: .sparkle)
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

    var isVideo: Bool { videoFileName != nil }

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
