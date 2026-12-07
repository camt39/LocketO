// ============================================================
//  Locket O — V19 Native UIKit Vertical Paging, Instant Shutter & Sliding Captions
//  Crafted by @camtu (github.com/camt39)
//  Copyright © 2026 @camtu. All rights reserved.
// ============================================================

import Foundation
import SwiftUI

enum ProfileBadge: String, Codable, CaseIterable, Identifiable {
    case none = "none"
    case goldCrown = "gold_crown"
    case verifiedBlue = "verified_blue"
    case verifiedGold = "verified_gold"
    case verifiedPink = "verified_pink"
    case star = "star"
    case diamond = "diamond"
    case flame = "flame"
    case heart = "heart"
    case ribbon = "ribbon"
    case sparkle = "sparkle"
    case butterfly = "butterfly"
    case blossom = "blossom"

    var id: String { rawValue }

    var label: String {
        switch self {
        case .none: return "Không"
        case .goldCrown: return "Vương miện"
        case .verifiedBlue: return "Tích xanh"
        case .verifiedGold: return "Tích vàng"
        case .verifiedPink: return "Tích hồng"
        case .star: return "Ngôi sao"
        case .diamond: return "Kim cương"
        case .flame: return "Ngọn lửa"
        case .heart: return "Trái tim"
        case .ribbon: return "Nơ hồng"
        case .sparkle: return "Lấp lánh"
        case .butterfly: return "Bướm"
        case .blossom: return "Hoa đào"
        }
    }

    var emoji: String? {
        switch self {
        case .goldCrown: return "👑"
        case .star: return "⭐"
        case .diamond: return "💎"
        case .flame: return "🔥"
        case .heart: return "💖"
        case .ribbon: return "🎀"
        case .sparkle: return "✨"
        case .butterfly: return "🦋"
        case .blossom: return "🌸"
        case .none, .verifiedBlue, .verifiedGold, .verifiedPink: return nil
        }
    }

    var sfSymbol: String? {
        switch self {
        case .verifiedBlue, .verifiedGold, .verifiedPink: return "checkmark.seal.fill"
        default: return nil
        }
    }

    var symbolColorHex: String {
        switch self {
        case .verifiedBlue: return "#38BDF8"
        case .verifiedGold: return "#FFB800"
        case .verifiedPink: return "#F472B6"
        default: return "#FFFFFF"
        }
    }
}

struct ProfileBadgeView: View {
    let badge: ProfileBadge
    var size: CGFloat = 14

    var body: some View {
        if let sym = badge.sfSymbol {
            Image(systemName: sym)
                .font(.system(size: size, weight: .bold))
                .foregroundColor(Color(hex: badge.symbolColorHex))
        } else if let emo = badge.emoji {
            Text(emo)
                .font(.system(size: size))
        }
    }
}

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
    case sunset = "Hoàng Hôn"
    case aurora = "Cực Quang"
    case cottonCandy = "Kẹo Bông"
    case matcha = "Matcha"
    case sakura = "Anh Đào"
    case peach = "Đào Ngọt"
    case midnight = "Đêm Sao"
    case wine = "Rượu Vang"
    case mono = "Đen Tuyền"

    var id: String { rawValue }

    var accentHex: String {
        switch self {
        case .skyBlue: return "#8ED0F9"
        case .pink: return "#F9A8D4"
        case .gold: return "#FFB800"
        case .cyber: return "#C084FC"
        case .ocean: return "#38BDF8"
        case .sunset: return "#FDBA74"
        case .aurora: return "#5EEAD4"
        case .cottonCandy: return "#F9A8D4"
        case .matcha: return "#A7F3D0"
        case .sakura: return "#FBCFE8"
        case .peach: return "#FDA4AF"
        case .midnight: return "#93C5FD"
        case .wine: return "#FB7185"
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
        case .sunset: return ["#7C3A4D", "#9B4B44", "#3B1E2E"]
        case .aurora: return ["#1B5456", "#2B3D75", "#121A36"]
        case .cottonCandy: return ["#6A4673", "#465D82", "#282D4A"]
        case .matcha: return ["#3D5440", "#2B3E2F", "#1A261D"]
        case .sakura: return ["#7A445C", "#593044", "#361B29"]
        case .peach: return ["#7A4A3A", "#593329", "#361D17"]
        case .midnight: return ["#1C294A", "#131C36", "#0A0F1F"]
        case .wine: return ["#5C1E33", "#3E1222", "#220912"]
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
        case .sunset: return "#2E1721"
        case .aurora: return "#102130"
        case .cottonCandy: return "#211E36"
        case .matcha: return "#172419"
        case .sakura: return "#2E1723"
        case .peach: return "#2E1A14"
        case .midnight: return "#0F162B"
        case .wine: return "#260B15"
        case .mono: return "#1C1C1E"
        }
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        let raw = (try? container.decode(String.self)) ?? ""
        if let exact = CameraTheme(rawValue: raw) {
            self = exact
            return
        }
        switch raw {
        case "Locket Gold": self = .gold
        case "Tím Neon": self = .cyber
        case "Tối Giản": self = .mono
        default: self = .skyBlue
        }
    }
}

enum AvatarFrameStyle: String, Codable, CaseIterable, Identifiable {
    case theme = "Mặc định"
    case gold = "Vàng Gold"
    case rainbow = "Cầu vồng"
    case neonPink = "Hồng Neon"
    case y2k = "Tím Y2K"
    case ice = "Xanh Băng"
    case sakura = "Hoa Đào"
    case starlight = "Ánh Sao"
    case cat = "Tai Mèo"

    var id: String { rawValue }

    var gradientHexes: [String] {
        switch self {
        case .theme: return []
        case .gold: return ["#FFE066", "#FFB800", "#FF7A00"]
        case .rainbow: return ["#FF6B6B", "#FFD93D", "#6BCB77", "#4D96FF", "#C084FC", "#FF6B6B"]
        case .neonPink: return ["#FF9CEE", "#F43F5E", "#EC4899"]
        case .y2k: return ["#A855F7", "#38BDF8", "#EC4899"]
        case .ice: return ["#E0F2FE", "#38BDF8", "#0284C7"]
        case .sakura: return ["#FCE7F3", "#F472B6", "#FB7185"]
        case .starlight: return ["#FDE047", "#6366F1", "#C084FC"]
        case .cat: return ["#FBCFE8", "#F9A8D4", "#F472B6"]
        }
    }

    var cornerOrnament: String? {
        switch self {
        case .gold: return "👑"
        case .sakura: return "🌸"
        case .starlight: return "✨"
        case .cat: return "🐱"
        case .ice: return "❄️"
        default: return nil
        }
    }
}

struct UserAvatarView: View {
    let image: UIImage?
    let initial: String
    let frameStyle: AvatarFrameStyle
    let accentColor: Color
    var size: CGFloat = 44

    var body: some View {
        ZStack {
            if let image {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
                    .frame(width: size, height: size)
                    .clipShape(Circle())
            } else {
                Circle()
                    .fill(Color.black.opacity(0.35))
                    .frame(width: size, height: size)
                Text(initial)
                    .font(.system(size: size * 0.41, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
            }
        }
        .overlay(ringOverlay)
        .overlay(alignment: .topTrailing) {
            if let orn = frameStyle.cornerOrnament {
                Text(orn)
                    .font(.system(size: max(11, size * 0.28)))
                    .offset(x: size * 0.08, y: -size * 0.1)
            }
        }
    }

    @ViewBuilder
    private var ringOverlay: some View {
        let lineW = max(2.0, size * 0.055)
        if frameStyle == .theme {
            Circle().stroke(accentColor, lineWidth: lineW)
        } else if frameStyle == .rainbow {
            Circle()
                .stroke(
                    AngularGradient(
                        colors: frameStyle.gradientHexes.map { Color(hex: $0) },
                        center: .center
                    ),
                    lineWidth: lineW + 0.5
                )
        } else {
            Circle()
                .stroke(
                    LinearGradient(
                        colors: frameStyle.gradientHexes.map { Color(hex: $0) },
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: lineW + 0.5
                )
        }
    }
}

struct ChatMessage: Codable, Identifiable, Equatable {
    var id: UUID
    var senderID: String
    var receiverID: String
    var content: String
    var createdAt: Date

    init(
        id: UUID = UUID(),
        senderID: String,
        receiverID: String,
        content: String,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.senderID = senderID
        self.receiverID = receiverID
        self.content = content
        self.createdAt = createdAt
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
        // === KHUNG 1 ẢNH (109 mẫu) ===
        RemotePTBFrame(id: "pb_khung1_locket_camera", name: "Locket Camera", layout: .single, imageURL: camtuBase + "pb_khung1_locket_camera.png", badgeColors: ["#202020", "#E7B439"]),
        RemotePTBFrame(id: "pb_khung1_shin_chan", name: "Shin-Chan", layout: .single, imageURL: camtuBase + "pb_khung1_shin_chan.png", badgeColors: ["#f00008", "#faed32"]),
        RemotePTBFrame(id: "pb_khung1_sao_kinh_mo", name: "Sao Trên Kính Mờ", layout: .single, imageURL: camtuBase + "pb_khung1_sao_kinh_mo.png", badgeColors: ["#24324F", "#A6BAD3"]),
        RemotePTBFrame(id: "cmt_lien_quan_love_lop", name: "Liên Quân: Love Hay Lớp", layout: .single, imageURL: camtuBase + "cmt_lien_quan_love_lop.png", badgeColors: ["#332D47", "#FFF2DB"]),
        RemotePTBFrame(id: "pb_khung1_siri_tua_den_doan_giau", name: "Hey Siri, Tua Đến Đoạn Giàu", layout: .single, imageURL: camtuBase + "pb_khung1_siri_tua_den_doan_giau.png", badgeColors: ["#332D47", "#FFF2DB"]),
        RemotePTBFrame(id: "pb_khung1_siri_khoi_phuc_so_du", name: "Hey Siri, Khôi Phục Số Dư", layout: .single, imageURL: camtuBase + "pb_khung1_siri_khoi_phuc_so_du.png", badgeColors: ["#332D47", "#FFF2DB"]),
        RemotePTBFrame(id: "pb_khung1_nhin_lai_quang_thoi_gian", name: "Nhìn Lại Quãng Thời Gian", layout: .single, imageURL: camtuBase + "pb_khung1_nhin_lai_quang_thoi_gian.png", badgeColors: ["#422E52", "#F8E3EB"]),
        RemotePTBFrame(id: "pb_khung1_ngoc_nghech", name: "Ngốc Nghếch", layout: .single, imageURL: camtuBase + "pb_khung1_ngoc_nghech.png", badgeColors: ["#4F2F46", "#FFE3B2"]),
        RemotePTBFrame(id: "pb_khung1_ronaldo_cr7", name: "Ronaldo CR7", layout: .single, imageURL: camtuBase + "pb_khung1_ronaldo_cr7.png", badgeColors: ["#202020", "#E32B36"]),
        RemotePTBFrame(id: "pb_khung1_snoopy_may_anh", name: "Máy Ảnh Snoopy", layout: .single, imageURL: camtuBase + "pb_khung1_snoopy_may_anh.png", badgeColors: ["#694E5D", "#F9D9CD"]),
        RemotePTBFrame(id: "pb_khung1_color", name: "Cầu Vồng Kẹo Ngọt", layout: .single, imageURL: camtuBase + "pb_khung1_color.png", badgeColors: ["#D968A1", "#FFF0BD"]),
        RemotePTBFrame(id: "pb_khung1_meow", name: "Meow", layout: .single, imageURL: camtuBase + "pb_khung1_meow.png", badgeColors: ["#AB773F", "#F6E5CB"]),
        RemotePTBFrame(id: "pb_khung1_sao_nen_trang", name: "Sao Nền Trắng", layout: .single, imageURL: camtuBase + "pb_khung1_sao_nen_trang.png", badgeColors: ["#515B69", "#E8EDF2"]),
        RemotePTBFrame(id: "pb_khung1_nen_mua", name: "Nền Mưa", layout: .single, imageURL: camtuBase + "pb_khung1_nen_mua.png", badgeColors: ["#657D92", "#C6DCE8"]),
        RemotePTBFrame(id: "pb_khung1_meme_meo", name: "Mèo Meme", layout: .single, imageURL: camtuBase + "pb_khung1_meme_meo.png", badgeColors: ["#826751", "#D5A64F"]),
        RemotePTBFrame(id: "pb_khung1_faker", name: "Faker", layout: .single, imageURL: camtuBase + "pb_khung1_faker.png", badgeColors: ["#282622", "#C7A44E"]),
        RemotePTBFrame(id: "pb_khung1_mona_lisa", name: "Mona Lisa", layout: .single, imageURL: camtuBase + "pb_khung1_mona_lisa.png", badgeColors: ["#5D512B", "#B5A06A"]),
        RemotePTBFrame(id: "pb_khung1_spotifyPC", name: "Spotify PC", layout: .single, imageURL: camtuBase + "pb_khung1_spotifyPC.png", badgeColors: ["#23282B", "#22C55E"]),
        RemotePTBFrame(id: "pb_khung1_spotify_hong", name: "Spotify Hồng", layout: .single, imageURL: camtuBase + "pb_khung1_spotify_hong.png", badgeColors: ["#C83978", "#F5A8CC"]),
        RemotePTBFrame(id: "pb_khung1_camfuji", name: "Fuji Film", layout: .single, imageURL: camtuBase + "pb_khung1_camfuji.png", badgeColors: ["#161616", "#EAA32B"]),
        RemotePTBFrame(id: "pb_khung1_messi", name: "Messi Cúp", layout: .single, imageURL: camtuBase + "pb_khung1_messi.png", badgeColors: ["#258599", "#D5AF49"]),
        RemotePTBFrame(id: "pb_khung1_ronaldo_cup", name: "Ronaldo Cúp", layout: .single, imageURL: camtuBase + "pb_khung1_ronaldo_cup.png", badgeColors: ["#A82432", "#C8CED3"]),
        RemotePTBFrame(id: "pb_khung1_menu_ios", name: "Menu iOS", layout: .single, imageURL: camtuBase + "pb_khung1_menu_ios.png", badgeColors: ["#36343D", "#96909F"]),
        RemotePTBFrame(id: "pb_khung1_the_hinh", name: "Thể Hình 💪", layout: .single, imageURL: camtuBase + "pb_khung1_the_hinh.png", badgeColors: ["#6E4634", "#B58B6C"]),
        RemotePTBFrame(id: "pb_khung1_iphone", name: "Now Playing", layout: .single, imageURL: camtuBase + "pb_khung1_iphone.png", badgeColors: ["#303A43", "#9AA9B2"]),
        RemotePTBFrame(id: "pb_khung1_tivi", name: "Ký Ức Màn Hình", layout: .single, imageURL: camtuBase + "pb_khung1_tivi.png", badgeColors: ["#686962", "#CBC4AD"]),
        RemotePTBFrame(id: "pb_khung1_the_gioi_cua_2_ta", name: "Thế Giới Của Hai Ta", layout: .single, imageURL: camtuBase + "pb_khung1_the_gioi_cua_2_ta.png", badgeColors: ["#222222", "#E5E5E5"]),
        RemotePTBFrame(id: "pb_khung1_selflove", name: "Self Love Club", layout: .single, imageURL: camtuBase + "pb_khung1_selflove.png", badgeColors: ["#383530", "#DED6C8"]),
        RemotePTBFrame(id: "pb_khung1_ptb", name: "MIXTAPE VOIL.1", layout: .single, imageURL: camtuBase + "pb_khung1_ptb.png", badgeColors: ["#222222", "#E5E5E5"]),
        RemotePTBFrame(id: "pb_khung1_oi_tinh_yeu", name: "Ôi, Tình Yêu!", layout: .single, imageURL: camtuBase + "pb_khung1_oi_tinh_yeu.png", badgeColors: ["#90F000", "#306000"]),
        RemotePTBFrame(id: "pb_khung1_card", name: "Thẻ Thanh Xuân", layout: .single, imageURL: camtuBase + "pb_khung1_card.png", badgeColors: ["#103060", "#4060A0"]),
        RemotePTBFrame(id: "pb_khung1_love_e_nhiu", name: "Love Em Nhiều", layout: .single, imageURL: camtuBase + "pb_khung1_love_e_nhiu.png", badgeColors: ["#E77C30", "#CA58B5"]),
        RemotePTBFrame(id: "pb_khung1_ki_niem_tuoi_dep", name: "Kỷ Niệm Tươi Đẹp", layout: .single, imageURL: camtuBase + "pb_khung1_ki_niem_tuoi_dep.png", badgeColors: ["#252525", "#DAD7CE"]),
        RemotePTBFrame(id: "pb_khung1_ins", name: "Instagram Moments", layout: .single, imageURL: camtuBase + "pb_khung1_ins.png", badgeColors: ["#343434", "#F05B65"]),
        RemotePTBFrame(id: "pb_khung1_hoi_chieu_troi_mua", name: "Hồi Chiều Trời Mưa", layout: .single, imageURL: camtuBase + "pb_khung1_hoi_chieu_troi_mua.png", badgeColors: ["#C02030", "#E0D0B0"]),
        RemotePTBFrame(id: "pb_khung1_dia", name: "Chiếc Đĩa Kỷ Niệm", layout: .single, imageURL: camtuBase + "pb_khung1_dia.png", badgeColors: ["#8B641E", "#D4C6A1"]),
        RemotePTBFrame(id: "pb_khung1_chuong_cuoi", name: "Chương Cuối Thanh Xuân", layout: .single, imageURL: camtuBase + "pb_khung1_chuong_cuoi.png", badgeColors: ["#515151", "#D1D1D1"]),
        RemotePTBFrame(id: "pb_khung1_maytinh", name: "Màn Hình Hoài Niệm", layout: .single, imageURL: camtuBase + "pb_khung1_maytinh.png", badgeColors: ["#706050", "#C0A080"]),
        RemotePTBFrame(id: "pb_khung1_mat_tin_hieu", name: "No Signal", layout: .single, imageURL: camtuBase + "pb_khung1_mat_tin_hieu.png", badgeColors: ["#402060", "#8050B0"]),
        RemotePTBFrame(id: "pb_khung1_Camera_iPhone", name: "Camera iPhone", layout: .single, imageURL: camtuBase + "pb_khung1_Camera_iPhone.png", badgeColors: ["#7A1F1F", "#C84B4B"]),
        RemotePTBFrame(id: "pb_khung1_khong_buong", name: "Không Buông", layout: .single, imageURL: camtuBase + "pb_khung1_khong_buong.png", badgeColors: ["#355C7D", "#6C8FA8"]),
        RemotePTBFrame(id: "trend_gay_meter", name: "Gay Meter · Random 🌈", layout: .single, imageURL: camtuBase + "trend_gay_meter.png", badgeColors: ["#A28ADD", "#EF648D"]),
        RemotePTBFrame(id: "pb_khung1_chua_som", name: "Chửa Sớm", layout: .single, imageURL: camtuBase + "pb_khung1_chua_som.png", badgeColors: ["#252525", "#D8C6B1"]),
        RemotePTBFrame(id: "trend_bang_tin_khan", name: "Bảng Tin Khẩn", layout: .single, imageURL: camtuBase + "trend_bang_tin_khan.png", badgeColors: ["#D62828", "#1D4ED8"]),
        RemotePTBFrame(id: "trend_ve_giu_xe", name: "Vé Gửi Xe", layout: .single, imageURL: camtuBase + "trend_ve_giu_xe.png", badgeColors: ["#6F8750", "#CDDAB6"]),
        RemotePTBFrame(id: "trend_vo_hoc_sinh", name: "Vở Học Sinh", layout: .single, imageURL: camtuBase + "trend_vo_hoc_sinh.png", badgeColors: ["#D94742", "#E9C85E"]),
        RemotePTBFrame(id: "trend_giao_vien_cham_bai", name: "Giáo Viên Chấm Bài", layout: .single, imageURL: camtuBase + "trend_giao_vien_cham_bai.png", badgeColors: ["#C83232", "#F2C7BD"]),
        RemotePTBFrame(id: "trend_nhiem_vu_hom_nay_la", name: "Nhiệm Vụ Hôm Nay", layout: .single, imageURL: camtuBase + "trend_nhiem_vu_hom_nay_la.png", badgeColors: ["#65846A", "#F0E3CC"]),
        RemotePTBFrame(id: "trend_hoa_don_di_choi", name: "Hóa Đơn Đi Chơi", layout: .single, imageURL: camtuBase + "trend_hoa_don_di_choi.png", badgeColors: ["#A67C52", "#E5E7EB"]),
        RemotePTBFrame(id: "trend_binh_luan_duoc_ghim", name: "Bình Luận Được Ghim", layout: .single, imageURL: camtuBase + "trend_binh_luan_duoc_ghim.png", badgeColors: ["#9CA3AF", "#111827"]),
        RemotePTBFrame(id: "trend_camera_an_ninh", name: "Camera An Ninh", layout: .single, imageURL: camtuBase + "trend_camera_an_ninh.png", badgeColors: ["#374151", "#EF4444"]),
        RemotePTBFrame(id: "trend_thong_bao_ngan_hang", name: "Thông Báo Ngân Hàng", layout: .single, imageURL: camtuBase + "trend_thong_bao_ngan_hang.png", badgeColors: ["#16A34A", "#E5E7EB"]),
        RemotePTBFrame(id: "trend_chat_nhom_leak", name: "Chat Nhóm Leak", layout: .single, imageURL: camtuBase + "trend_chat_nhom_leak.png", badgeColors: ["#1559E8", "#D5E3FF"]),
        RemotePTBFrame(id: "pb_khung1_photobooth_cute", name: "Photobooth Cute", layout: .single, imageURL: camtuBase + "pb_khung1_photobooth_cute.png", badgeColors: ["#FFD6E0", "#FFE4EC"]),
        RemotePTBFrame(id: "pb_khung1_frame_classic_pb", name: "Photobooth Cổ Điển", layout: .single, imageURL: camtuBase + "pb_khung1_frame_classic_pb.png", badgeColors: ["#FF758C", "#FF7EB3"]),
        RemotePTBFrame(id: "pb_khung1_hello_kitty_pastel_ngot_ngao", name: "Hello Kitty Ngọt Ngào", layout: .single, imageURL: camtuBase + "pb_khung1_hello_kitty_pastel_ngot_ngao.png", badgeColors: ["#FF758C", "#FF7EB3"]),
        RemotePTBFrame(id: "pb_khung1_hello_kitty_hong_pastel", name: "Khung Hello Kitty Hồng", layout: .single, imageURL: camtuBase + "pb_khung1_hello_kitty_hong_pastel.png", badgeColors: ["#FF758C", "#FF7EB3"]),
        RemotePTBFrame(id: "pb_khung1_pastel_vien_ren", name: "Nơ Pastel Viền Ren", layout: .single, imageURL: camtuBase + "pb_khung1_pastel_vien_ren.png", badgeColors: ["#FF758C", "#FF7EB3"]),
        RemotePTBFrame(id: "pb_khung1_hoa_pastel_vien_xanh_xinh", name: "Hoa Xinh Pastel", layout: .single, imageURL: camtuBase + "pb_khung1_hoa_pastel_vien_xanh_xinh.png", badgeColors: ["#51e6e4", "#fce03f"]),
        RemotePTBFrame(id: "pb_khung1_spiderred", name: "Nhện Đỏ", layout: .single, imageURL: camtuBase + "pb_khung1_spiderred.png", badgeColors: ["#8F1D28", "#B8B0AE"]),
        RemotePTBFrame(id: "pb_khung1_khong_gian_xanh_pastel", name: "Không Gian Xanh", layout: .single, imageURL: camtuBase + "pb_khung1_khong_gian_xanh_pastel.png", badgeColors: ["#66BDE6", "#F4D260"]),
        RemotePTBFrame(id: "pb_khung1_ngoi_sao_hong_pastel", name: "Ngôi Sao Hồng", layout: .single, imageURL: camtuBase + "pb_khung1_ngoi_sao_hong_pastel.png", badgeColors: ["#EF82BB", "#FFD4E8"]),
        RemotePTBFrame(id: "pb_khung1_pastel_so_hai_cau", name: "Sò Hải Cẩu Pastel", layout: .single, imageURL: camtuBase + "pb_khung1_pastel_so_hai_cau.png", badgeColors: ["#8DC6F0", "#D8ECFC"]),
        RemotePTBFrame(id: "pb_khung1_anh_hellokitty_v_sao", name: "Hello Kitty & Sao", layout: .single, imageURL: camtuBase + "pb_khung1_anh_hellokitty_v_sao.png", badgeColors: ["#780c23", "#a94770"]),
        RemotePTBFrame(id: "pb_khung1_xanh_tay_sao_vang", name: "Sao Vàng Xanh", layout: .single, imageURL: camtuBase + "pb_khung1_xanh_tay_sao_vang.png", badgeColors: ["#6fb1d3", "#cdd64c"]),
        RemotePTBFrame(id: "pb_khung1_sinh_nhat_hello_kitty", name: "Sinh Nhật Hello Kitty", layout: .single, imageURL: camtuBase + "pb_khung1_sinh_nhat_hello_kitty.png", badgeColors: ["#B94C49", "#ECD5AF"]),
        RemotePTBFrame(id: "pb_khung1_y2k_silver_holo", name: "Khung Y2K Silver Holo", layout: .single, imageURL: camtuBase + "pb_khung1_y2k_silver_holo.png", badgeColors: ["#C4B5FD", "#E0E7FF"]),
        RemotePTBFrame(id: "pb_khung1_denim_ripped", name: "Khung Denim Cá Tính", layout: .single, imageURL: camtuBase + "pb_khung1_denim_ripped.png", badgeColors: ["#294D75", "#ADBFD0"]),
        RemotePTBFrame(id: "pb_khung1_film_nostalgia", name: "Khung Film Hoài Cổ", layout: .single, imageURL: camtuBase + "pb_khung1_film_nostalgia.png", badgeColors: ["#D6A36A", "#FDE68A"]),
        RemotePTBFrame(id: "pb_khung1_locket", name: "Practical Magic 2", layout: .single, imageURL: camtuBase + "pb_khung1_locket.png", badgeColors: ["#A78036", "#E6CEA0"]),
        RemotePTBFrame(id: "pb_khung1_thu_tinh", name: "Thư Tình Gửi Cậu 💌", layout: .single, imageURL: camtuBase + "pb_khung1_thu_tinh.png", badgeColors: ["#E8A9B5", "#F8D9D9"]),
        RemotePTBFrame(id: "pb_khung1_cute", name: "Cute Hết Cứu 🎀", layout: .single, imageURL: camtuBase + "pb_khung1_cute.png", badgeColors: ["#FF9BCB", "#F9D5EA"]),
        RemotePTBFrame(id: "pb_khung1_anh_tho", name: "Ảnh Thờ 🤡", layout: .single, imageURL: camtuBase + "pb_khung1_anh_tho.png", badgeColors: ["#C78B38", "#E5B96E"]),
        RemotePTBFrame(id: "pb_khung1_matmoc", name: "Mặt Mộc 🤪", layout: .single, imageURL: camtuBase + "pb_khung1_matmoc.png", badgeColors: ["#383538", "#C4A374"]),
        RemotePTBFrame(id: "pb_khung1_luffy", name: "Truy Nã", layout: .single, imageURL: camtuBase + "pb_khung1_luffy.png", badgeColors: ["#D9C3A7", "#FFF1D8"]),
        RemotePTBFrame(id: "cmt_phai_luon_tu_te", name: "Phải Luôn Tử Tế", layout: .single, imageURL: camtuBase + "cmt_phai_luon_tu_te.png", badgeColors: ["#31343B", "#EF164C"]),
        RemotePTBFrame(id: "cmt_chi_can_mot_vet_xuoc", name: "Chỉ Cần Một Vết Xước", layout: .single, imageURL: camtuBase + "cmt_chi_can_mot_vet_xuoc.png", badgeColors: ["#145B83", "#D3E2EC"]),
        RemotePTBFrame(id: "cmt_siuu", name: "Ronaldo SIUUU", layout: .single, imageURL: camtuBase + "cmt_siuu.png", badgeColors: ["#344B5B", "#E84B60"]),
        RemotePTBFrame(id: "cmt_binh_luan_minh_tue", name: "Trend Tíc Tóc", layout: .single, imageURL: camtuBase + "cmt_binh_luan_minh_tue.png", badgeColors: ["#557C77", "#D9E4DA"]),
        RemotePTBFrame(id: "cmt_locket", name: "Locket Việt Nam", layout: .single, imageURL: camtuBase + "cmt_locket.png", badgeColors: ["#D99D17", "#F9D766"]),
        RemotePTBFrame(id: "cmt_sontung", name: "Sơn Tùng MTP", layout: .single, imageURL: camtuBase + "cmt_sontung.png", badgeColors: ["#344C47", "#DF5B69"]),
        RemotePTBFrame(id: "cmt_xinh", name: "Ai Cho Xinh Vậy", layout: .single, imageURL: camtuBase + "cmt_xinh.png", badgeColors: ["#F43F5E", "#FB7185"]),
        RemotePTBFrame(id: "cmt_posst", name: "Tấm Cuối Đáng Đăng", layout: .single, imageURL: camtuBase + "cmt_posst.png", badgeColors: ["#EF4444", "#60A5FA"]),
        RemotePTBFrame(id: "cmt_flash", name: "Flash Đổi Nhân Cách", layout: .single, imageURL: camtuBase + "cmt_flash.png", badgeColors: ["#06B6D4", "#EF4444"]),
        RemotePTBFrame(id: "cmt_duanma", name: "Dự án ma", layout: .single, imageURL: camtuBase + "cmt_duanma.png", badgeColors: ["#EF4444", "#60A5FA"]),
        RemotePTBFrame(id: "cmt_dichup", name: "Chụp 3 Tấm Lựa 3 Tiếng", layout: .single, imageURL: camtuBase + "cmt_dichup.png", badgeColors: ["#06B6D4", "#FB7185"]),
        RemotePTBFrame(id: "cmt_chuano", name: "Đừng Khinh Thường Hoa", layout: .single, imageURL: camtuBase + "cmt_chuano.png", badgeColors: ["#06B6D4", "#EF4444"]),
        RemotePTBFrame(id: "cmt_anhdim", name: "Bạn Thân Giữ Ảnh Dìm", layout: .single, imageURL: camtuBase + "cmt_anhdim.png", badgeColors: ["#EF4444", "#22D3EE"]),
        RemotePTBFrame(id: "pb_khung1_khong_can_ai_duyet", name: "Không Cần Ai Duyệt", layout: .single, imageURL: camtuBase + "pb_khung1_khong_can_ai_duyet.png", badgeColors: ["#414141", "#D8D8D8"]),
        RemotePTBFrame(id: "pb_khung1_ban_la_gi_ma_toi_phai_ban_tam", name: "Bạn Là Gì?", layout: .single, imageURL: camtuBase + "pb_khung1_ban_la_gi_ma_toi_phai_ban_tam.png", badgeColors: ["#292929", "#DEDEDE"]),
        RemotePTBFrame(id: "pb_khung1_ong_troi_that_bat_cong", name: "Ông Trời Thật Bất Công", layout: .single, imageURL: camtuBase + "pb_khung1_ong_troi_that_bat_cong.png", badgeColors: ["#343434", "#D4C9BB"]),
        RemotePTBFrame(id: "pb_khung1_yeu_giau_chu_co_phai_yeu_dau_dau_ma_doi_ghen", name: "Yêu Giấu Chứ Có Phải Yêu Dấu", layout: .single, imageURL: camtuBase + "pb_khung1_yeu_giau_chu_co_phai_yeu_dau_dau_ma_doi_ghen.png", badgeColors: ["#343434", "#D4C9BB"]),
        RemotePTBFrame(id: "pb_khung1_me_con_dien", name: "Mẹ Con Điên", layout: .single, imageURL: camtuBase + "pb_khung1_me_con_dien.png", badgeColors: ["#343434", "#D4C9BB"]),
        RemotePTBFrame(id: "pb_khung1_thieu_vang_ngot_ngao_cua_em", name: "Thiếu Vắng Ngọt Ngào Của Em", layout: .single, imageURL: camtuBase + "pb_khung1_thieu_vang_ngot_ngao_cua_em.png", badgeColors: ["#343434", "#D4C9BB"]),
        RemotePTBFrame(id: "pb_khung1_loi_cua_tao_a", name: "Lỗi Của Tao À?", layout: .single, imageURL: camtuBase + "pb_khung1_loi_cua_tao_a.png", badgeColors: ["#343434", "#D4C9BB"]),
        RemotePTBFrame(id: "pb_khung1_tao_song_sao", name: "Tao Sống Sao Kệ Tao?", layout: .single, imageURL: camtuBase + "pb_khung1_tao_song_sao.png", badgeColors: ["#343434", "#D4C9BB"]),
        RemotePTBFrame(id: "pb_khung1_tuyet_vong", name: "Tuyệt Vọng", layout: .single, imageURL: camtuBase + "pb_khung1_tuyet_vong.png", badgeColors: ["#242424", "#B8B8B8"]),
        RemotePTBFrame(id: "pb_khung1_dech_quan_tam", name: "Đếch Quan Tâm", layout: .single, imageURL: camtuBase + "pb_khung1_dech_quan_tam.png", badgeColors: ["#607EA9", "#D4DCEA"]),
        RemotePTBFrame(id: "pb_khung1_met5_ma_cai_toi5m1", name: "Mét 5 Mà Cái Tôi 5m1", layout: .single, imageURL: camtuBase + "pb_khung1_met5_ma_cai_toi5m1.png", badgeColors: ["#343434", "#D4C9BB"]),
        RemotePTBFrame(id: "pb_khung1_99_phan_tram_co_the_la_ngai", name: "99% Cơ Thể Là Ngại", layout: .single, imageURL: camtuBase + "pb_khung1_99_phan_tram_co_the_la_ngai.png", badgeColors: ["#343434", "#D4C9BB"]),
        RemotePTBFrame(id: "pb_khung1_noi_ko_buon_la_noi_doi", name: "Nói Không Buồn Là Nói Dối", layout: .single, imageURL: camtuBase + "pb_khung1_noi_ko_buon_la_noi_doi.png", badgeColors: ["#343434", "#D4C9BB"]),
        RemotePTBFrame(id: "pb_khung1_mo_long_lan_nao_la_du_ma_lan_do", name: "Mở Lòng Lần Nào Là Đủ Má Lần Đó", layout: .single, imageURL: camtuBase + "pb_khung1_mo_long_lan_nao_la_du_ma_lan_do.png", badgeColors: ["#343434", "#D4C9BB"]),
        RemotePTBFrame(id: "pb_khung1_uoc_gi_buon_cung_ra_tien", name: "Ước Gì Buồn Cũng Ra Tiền", layout: .single, imageURL: camtuBase + "pb_khung1_uoc_gi_buon_cung_ra_tien.png", badgeColors: ["#343434", "#D4C9BB"]),
        RemotePTBFrame(id: "pb_khung1_han_toan", name: "Hận Toán", layout: .single, imageURL: camtuBase + "pb_khung1_han_toan.png", badgeColors: ["#DC2626", "#303030"]),
        RemotePTBFrame(id: "pb_khung1_khong_tin_dan_ong", name: "Không Tin Đàn Ông", layout: .single, imageURL: camtuBase + "pb_khung1_khong_tin_dan_ong.png", badgeColors: ["#343434", "#D4C9BB"]),
        RemotePTBFrame(id: "pb_khung1_kho_do_danh", name: "Khó Dỗ Dành", layout: .single, imageURL: camtuBase + "pb_khung1_kho_do_danh.png", badgeColors: ["#343434", "#D4C9BB"]),
        RemotePTBFrame(id: "pb_khung1_xinh_gai_tinh_quai", name: "Xinh Gái Tinh Quái", layout: .single, imageURL: camtuBase + "pb_khung1_xinh_gai_tinh_quai.png", badgeColors: ["#343434", "#D4C9BB"]),
        RemotePTBFrame(id: "pb_khung1_song_basic", name: "Sống Basic Cho Đời Cơ Bản", layout: .single, imageURL: camtuBase + "pb_khung1_song_basic.png", badgeColors: ["#CF0875", "#F5B7D6"]),
        RemotePTBFrame(id: "pb_khung1_hoang_tu_am_o", name: "Hoàng Tử Ẩm Ơ", layout: .single, imageURL: camtuBase + "pb_khung1_hoang_tu_am_o.png", badgeColors: ["#343434", "#D4C9BB"]),
        // === KHUNG 2 ẢNH (24 mẫu) ===
        RemotePTBFrame(id: "pb_khung2_Polaroid_vintage", name: "Polaroid Vintage", layout: .twoCut, imageURL: camtuBase + "pb_khung2_Polaroid_vintage.png", badgeColors: ["#8D7B66", "#E7DDCC"]),
        RemotePTBFrame(id: "pb_khung2_soulmate", name: "Soulmate", layout: .twoCut, imageURL: camtuBase + "pb_khung2_soulmate.png", badgeColors: ["#353535", "#D6CBB8"]),
        RemotePTBFrame(id: "pb_khung2_shin_chan", name: "Shin-Chan Neon", layout: .twoCut, imageURL: camtuBase + "pb_khung2_shin_chan.png", badgeColors: ["#2B3A67", "#E6F468"]),
        RemotePTBFrame(id: "pb_khung2_cafeday", name: "Café Day", layout: .twoCut, imageURL: camtuBase + "pb_khung2_cafeday.png", badgeColors: ["#8CA876", "#EFE8D8"]),
        RemotePTBFrame(id: "pb_khung2_dual_camera", name: "Camera Kép", layout: .twoCut, imageURL: camtuBase + "pb_khung2_dual_camera.png", badgeColors: ["#1F2941", "#F6D3A6"]),
        RemotePTBFrame(id: "pb_khung2_merry_christmas", name: "Giáng Sinh Len Ấm", layout: .twoCut, imageURL: camtuBase + "pb_khung2_merry_christmas.png", badgeColors: ["#97312F", "#EADCC5"]),
        RemotePTBFrame(id: "pb_khung2_monkey", name: "Đôi Bạn Monkey", layout: .twoCut, imageURL: camtuBase + "pb_khung2_monkey.png", badgeColors: ["#514D29", "#A77B56"]),
        RemotePTBFrame(id: "pb_khung2_love_postcard", name: "Love Postcard", layout: .twoCut, imageURL: camtuBase + "pb_khung2_love_postcard.png", badgeColors: ["#673C52", "#DAB8C8"]),
        RemotePTBFrame(id: "pb_khung2_camera_pic", name: "Camera Kỷ Niệm", layout: .twoCut, imageURL: camtuBase + "pb_khung2_camera_pic.png", badgeColors: ["#11182C", "#CBD0D9"]),
        RemotePTBFrame(id: "pb_khung2_anhdep", name: "Hai Tấm Xinh Xinh", layout: .twoCut, imageURL: camtuBase + "pb_khung2_anhdep.png", badgeColors: ["#7F0000", "#D9A0A0"]),
        RemotePTBFrame(id: "pb_khung2_anhco", name: "Ký Ức Polaroid", layout: .twoCut, imageURL: camtuBase + "pb_khung2_anhco.png", badgeColors: ["#303030", "#D6D3CE"]),
        RemotePTBFrame(id: "pb_khung2_di_choi_thoi", name: "Hẹn Nhau Đi Chơi", layout: .twoCut, imageURL: camtuBase + "pb_khung2_di_choi_thoi.png", badgeColors: ["#9B292D", "#EAD4B5"]),
        RemotePTBFrame(id: "pb_khung2_len_do", name: "Lên Đồ Đi Chơi", layout: .twoCut, imageURL: camtuBase + "pb_khung2_len_do.png", badgeColors: ["#300020", "#B01060"]),
        RemotePTBFrame(id: "pb_khung2_tin_nong", name: "Tin Nóng Hôm Nay", layout: .twoCut, imageURL: camtuBase + "pb_khung2_tin_nong.png", badgeColors: ["#E0C080", "#F0D8B0"]),
        RemotePTBFrame(id: "pb_khung2_thang_ngay_ben_nhau", name: "Tháng Ngày Bên Nhau", layout: .twoCut, imageURL: camtuBase + "pb_khung2_thang_ngay_ben_nhau.png", badgeColors: ["#C00000", "#F02000"]),
        RemotePTBFrame(id: "pb_khung2_may_anh", name: "Góc Máy Thanh Xuân", layout: .twoCut, imageURL: camtuBase + "pb_khung2_may_anh.png", badgeColors: ["#77776F", "#D1CEC1"]),
        RemotePTBFrame(id: "pb_khung2_ki_niem", name: "Kỷ Niệm Chúng Mình", layout: .twoCut, imageURL: camtuBase + "pb_khung2_ki_niem.png", badgeColors: ["#E080F0", "#F0B0F0"]),
        RemotePTBFrame(id: "pb_khung2_khi_tinh_iu_den", name: "Khi Tình Yêu Đến", layout: .twoCut, imageURL: camtuBase + "pb_khung2_khi_tinh_iu_den.png", badgeColors: ["#0040E0", "#70A0F0"]),
        RemotePTBFrame(id: "pb_khung2_khi_e_vang", name: "Khi Em Vắng Anh", layout: .twoCut, imageURL: camtuBase + "pb_khung2_khi_e_vang.png", badgeColors: ["#252525", "#E5E5E5"]),
        RemotePTBFrame(id: "pb_khung2_dieu_em_uoc_ao", name: "Điều Em Ước Ao", layout: .twoCut, imageURL: camtuBase + "pb_khung2_dieu_em_uoc_ao.png", badgeColors: ["#B66ABB", "#EAD4E9"]),
        RemotePTBFrame(id: "pb_khung2_thelove", name: "The Love Times", layout: .twoCut, imageURL: camtuBase + "pb_khung2_thelove.png", badgeColors: ["#111111", "#EAEAEA"]),
        RemotePTBFrame(id: "pb_khung2_outfit", name: "Outfit Check", layout: .twoCut, imageURL: camtuBase + "pb_khung2_outfit.png", badgeColors: ["#2C2C2C", "#D8C6A3"]),
        RemotePTBFrame(id: "pb_khung2_thu_tinh", name: "Thư Tình Ngọt Ngào", layout: .twoCut, imageURL: camtuBase + "pb_khung2_thu_tinh.png", badgeColors: ["#F3C7CF", "#F8E4E8"]),
        RemotePTBFrame(id: "pb_khung2_cuoi_vespa", name: "Cưới Vespa", layout: .twoCut, imageURL: camtuBase + "pb_khung2_cuoi_vespa.png", badgeColors: ["#159AAF", "#F5E4CB"]),
        // === KHUNG 3 ẢNH (22 mẫu) ===
        RemotePTBFrame(id: "pb_khung3_photo_iphone", name: "Photo iPhone", layout: .threeCut, imageURL: camtuBase + "pb_khung3_photo_iphone.png", badgeColors: ["#CAC9D2", "#EE7472"]),
        RemotePTBFrame(id: "pb_khung3_Vinyl", name: "Vinyl Memories 🎵", layout: .threeCut, imageURL: camtuBase + "pb_khung3_Vinyl.png", badgeColors: ["#581C24", "#A33A42"]),
        RemotePTBFrame(id: "pb_khung3_pixel1", name: "Player 1 Pixel", layout: .threeCut, imageURL: camtuBase + "pb_khung3_pixel1.png", badgeColors: ["#5B3E96", "#6FE7FF"]),
        RemotePTBFrame(id: "pb_khung3_music", name: "Now Playing", layout: .threeCut, imageURL: camtuBase + "pb_khung3_music.png", badgeColors: ["#2E3868", "#B9A8D9"]),
        RemotePTBFrame(id: "pb_khung3_daily_us", name: "The Daily Us", layout: .threeCut, imageURL: camtuBase + "pb_khung3_daily_us.png", badgeColors: ["#3A3A3A", "#E5DFD3"]),
        RemotePTBFrame(id: "pb_khung3_christmas1", name: "Giáng Sinh Tuần Lộc", layout: .threeCut, imageURL: camtuBase + "pb_khung3_christmas1.png", badgeColors: ["#900D13", "#F0D4B8"]),
        RemotePTBFrame(id: "pb_khung3_christmas2", name: "Giáng Sinh Selfie", layout: .threeCut, imageURL: camtuBase + "pb_khung3_christmas2.png", badgeColors: ["#AF3038", "#EEE9E2"]),
        RemotePTBFrame(id: "pb_khung3_christmas3", name: "Ho Ho Ho!", layout: .threeCut, imageURL: camtuBase + "pb_khung3_christmas3.png", badgeColors: ["#9E1714", "#F3E4D3"]),
        RemotePTBFrame(id: "pb_khung3_we_are_friend", name: "Chúng Mình Là Bạn", layout: .threeCut, imageURL: camtuBase + "pb_khung3_we_are_friend.png", badgeColors: ["#D76A9A", "#FFE3EF"]),
        RemotePTBFrame(id: "pb_khung3_taste_of_love", name: "Hương Vị Tình Yêu", layout: .threeCut, imageURL: camtuBase + "pb_khung3_taste_of_love.png", badgeColors: ["#415C9E", "#D7E3F5"]),
        RemotePTBFrame(id: "pb_khung3_google", name: "Google: Tình Yêu Là Gì?", layout: .threeCut, imageURL: camtuBase + "pb_khung3_google.png", badgeColors: ["#4285F4", "#F8F1E6"]),
        RemotePTBFrame(id: "pb_khung3_polaroid2", name: "Polaroid Kỷ Niệm", layout: .threeCut, imageURL: camtuBase + "pb_khung3_polaroid2.png", badgeColors: ["#32312E", "#B99A7F"]),
        RemotePTBFrame(id: "pb_khung3_fruit", name: "Hội Trái Cây", layout: .threeCut, imageURL: camtuBase + "pb_khung3_fruit.png", badgeColors: ["#E97B91", "#B9D89F"]),
        RemotePTBFrame(id: "pb_khung3_da_bao", name: "Da Báo", layout: .threeCut, imageURL: camtuBase + "pb_khung3_da_bao.png", badgeColors: ["#694C35", "#8C2834"]),
        RemotePTBFrame(id: "pb_khung3_mothaiba", name: "Một Hai Ba", layout: .threeCut, imageURL: camtuBase + "pb_khung3_mothaiba.png", badgeColors: ["#7296BE", "#EACAD8"]),
        RemotePTBFrame(id: "pb_khung3_ngay_mai_tuoi_sang", name: "Ngày Mai Tươi Sáng", layout: .threeCut, imageURL: camtuBase + "pb_khung3_ngay_mai_tuoi_sang.png", badgeColors: ["#242424", "#D9D9D9"]),
        RemotePTBFrame(id: "pb_khung3_memory", name: "Memory Lane", layout: .threeCut, imageURL: camtuBase + "pb_khung3_memory.png", badgeColors: ["#103020", "#508060"]),
        RemotePTBFrame(id: "pb_khung3_Polaroid", name: "Polaroid Nhật Ký 📸", layout: .threeCut, imageURL: camtuBase + "pb_khung3_Polaroid.png", badgeColors: ["#DC2626", "#F5F5F5"]),
        RemotePTBFrame(id: "pb_khung3_photodump", name: "Photo Dump Hôm Nay ✨", layout: .threeCut, imageURL: camtuBase + "pb_khung3_photodump.png", badgeColors: ["#C49A6C", "#F5DEB3"]),
        RemotePTBFrame(id: "pb_khung3_hoi_ban_than", name: "Hội Bạn Thân", layout: .threeCut, imageURL: camtuBase + "pb_khung3_hoi_ban_than.png", badgeColors: ["#A0B060", "#F0C0C0"]),
        RemotePTBFrame(id: "pb_khung3_hen_nha", name: "Hẹn Nhau Nha", layout: .threeCut, imageURL: camtuBase + "pb_khung3_hen_nha.png", badgeColors: ["#E0B0B0", "#F0A0A0"]),
        RemotePTBFrame(id: "pb_khung3_love_so_much", name: "Love So Much", layout: .threeCut, imageURL: camtuBase + "pb_khung3_love_so_much.png", badgeColors: ["#7A0010", "#C0182B"]),
        // === KHUNG 4 ẢNH (45 mẫu) ===
        RemotePTBFrame(id: "pb_khung4_berry_days", name: "Photobooth Berry Days", layout: .fourCut, imageURL: camtuBase + "pb_khung4_berry_days.png", badgeColors: ["#FFB6C1", "#FF69B4"]),
        RemotePTBFrame(id: "pb_khung4_stardust", name: "Stardust ✨", layout: .fourCut, imageURL: camtuBase + "pb_khung4_stardust.png", badgeColors: ["#1B2845", "#D4AF37"]),
        RemotePTBFrame(id: "pb_khung4_kodak400", name: "Kodak 400", layout: .fourCut, imageURL: camtuBase + "pb_khung4_kodak400.png", badgeColors: ["#B86B28", "#F2D2A9"]),
        RemotePTBFrame(id: "pb_khung4_bloom_diary", name: "Bloom Diary", layout: .fourCut, imageURL: camtuBase + "pb_khung4_bloom_diary.png", badgeColors: ["#7E9A7B", "#E6EAD8"]),
        RemotePTBFrame(id: "pb_khung4_besties", name: "Besties Y2K", layout: .fourCut, imageURL: camtuBase + "pb_khung4_besties.png", badgeColors: ["#4A7298", "#D2E2F2"]),
        RemotePTBFrame(id: "pb_khung4_dem_day_sao", name: "Đêm Đầy Sao", layout: .fourCut, imageURL: camtuBase + "pb_khung4_dem_day_sao.png", badgeColors: ["#204C9A", "#F4CB4D"]),
        RemotePTBFrame(id: "pb_khung4_snoopy_instagram", name: "Snoopy Instagram", layout: .fourCut, imageURL: camtuBase + "pb_khung4_snoopy_instagram.png", badgeColors: ["#694E5D", "#F9D9CD"]),
        RemotePTBFrame(id: "pb_khung4_ngay_moi", name: "Ngày Mới Vui Vẻ", layout: .fourCut, imageURL: camtuBase + "pb_khung4_ngay_moi.png", badgeColors: ["#91476B", "#FFCDE3"]),
        RemotePTBFrame(id: "pb_khung4_ios_home", name: "Màn Hình iOS", layout: .fourCut, imageURL: camtuBase + "pb_khung4_ios_home.png", badgeColors: ["#253C54", "#A6CFF0"]),
        RemotePTBFrame(id: "pb_khung4_locket_reactions", name: "Locket Reactions", layout: .fourCut, imageURL: camtuBase + "pb_khung4_locket_reactions.png", badgeColors: ["#253C54", "#A6CFF0"]),
        RemotePTBFrame(id: "pb_khung4_jack97", name: "Jack97", layout: .fourCut, imageURL: camtuBase + "pb_khung4_jack97.png", badgeColors: ["#201709", "#F5D16B"]),
        RemotePTBFrame(id: "pb_khung4_merry_christmas", name: "Thư Giáng Sinh", layout: .fourCut, imageURL: camtuBase + "pb_khung4_merry_christmas.png", badgeColors: ["#202020", "#B72424"]),
        RemotePTBFrame(id: "pb_khung4_christmas_palette", name: "Giáng Sinh Tuyết Xanh", layout: .fourCut, imageURL: camtuBase + "pb_khung4_christmas_palette.png", badgeColors: ["#426E89", "#DCEFF8"]),
        RemotePTBFrame(id: "pb_khung4_happy_birthday", name: "Sinh Nhật Y2K", layout: .fourCut, imageURL: camtuBase + "pb_khung4_happy_birthday.png", badgeColors: ["#242424", "#C4E76B"]),
        RemotePTBFrame(id: "pb_khung4_shin1", name: "Shin Xanh Tinh Nghịch", layout: .fourCut, imageURL: camtuBase + "pb_khung4_shin1.png", badgeColors: ["#279ED6", "#CDEFFC"]),
        RemotePTBFrame(id: "pb_khung4_shin2", name: "Shin Hồng Dễ Thương", layout: .fourCut, imageURL: camtuBase + "pb_khung4_shin2.png", badgeColors: ["#ED75B1", "#FFE1EF"]),
        RemotePTBFrame(id: "pb_khung4_shin3", name: "Shin Cam Năng Động", layout: .fourCut, imageURL: camtuBase + "pb_khung4_shin3.png", badgeColors: ["#EF6217", "#FFE1BC"]),
        RemotePTBFrame(id: "pb_khung4_smile", name: "Smile!", layout: .fourCut, imageURL: camtuBase + "pb_khung4_smile.png", badgeColors: ["#252525", "#FFF4D5"]),
        RemotePTBFrame(id: "pb_khung4_scrapbook_do", name: "Scrapbook Đỏ", layout: .fourCut, imageURL: camtuBase + "pb_khung4_scrapbook_do.png", badgeColors: ["#671C2A", "#E7E1D8"]),
        RemotePTBFrame(id: "pb_khung4_inspire_arena", name: "Inspire Arena", layout: .fourCut, imageURL: camtuBase + "pb_khung4_inspire_arena.png", badgeColors: ["#267BB5", "#B7D8F0"]),
        RemotePTBFrame(id: "pb_khung4_my_vault", name: "My Vault", layout: .fourCut, imageURL: camtuBase + "pb_khung4_my_vault.png", badgeColors: ["#292929", "#C4C8CE"]),
        RemotePTBFrame(id: "pb_khung4_cham_bi", name: "Chấm Bi", layout: .fourCut, imageURL: camtuBase + "pb_khung4_cham_bi.png", badgeColors: ["#694A4B", "#F0D4DE"]),
        RemotePTBFrame(id: "pb_khung4_cham_bi_den", name: "Chấm Bi Đen", layout: .fourCut, imageURL: camtuBase + "pb_khung4_cham_bi_den.png", badgeColors: ["#242424", "#ECECEC"]),
        RemotePTBFrame(id: "pb_khung4_likeble", name: "Likeble", layout: .fourCut, imageURL: camtuBase + "pb_khung4_likeble.png", badgeColors: ["#B39C57", "#F6ECD0"]),
        RemotePTBFrame(id: "pb_khung4_razzle", name: "Razzle Dazzle", layout: .fourCut, imageURL: camtuBase + "pb_khung4_razzle.png", badgeColors: ["#806044", "#D3BB91"]),
        RemotePTBFrame(id: "pb_khung4_your_title", name: "Your Title", layout: .fourCut, imageURL: camtuBase + "pb_khung4_your_title.png", badgeColors: ["#60462D", "#ECD1A2"]),
        RemotePTBFrame(id: "pb_khung4_soulmate_film", name: "Soulmate Film", layout: .fourCut, imageURL: camtuBase + "pb_khung4_soulmate_film.png", badgeColors: ["#8C2937", "#F1E7DB"]),
        RemotePTBFrame(id: "pb_khung4_mimi", name: "Mimi Say Cheese", layout: .fourCut, imageURL: camtuBase + "pb_khung4_mimi.png", badgeColors: ["#5D8DBA", "#F6B8D3"]),
        RemotePTBFrame(id: "pb_khung4_fairy_film", name: "Fairy Film", layout: .fourCut, imageURL: camtuBase + "pb_khung4_fairy_film.png", badgeColors: ["#344F7B", "#D9BF94"]),
        RemotePTBFrame(id: "pb_khung4_foto_lush", name: "Foto Lush", layout: .fourCut, imageURL: camtuBase + "pb_khung4_foto_lush.png", badgeColors: ["#6F6A63", "#E9DFCA"]),
        RemotePTBFrame(id: "pb_khung4_photoism", name: "Photoism", layout: .fourCut, imageURL: camtuBase + "pb_khung4_photoism.png", badgeColors: ["#242424", "#B9A2BC"]),
        RemotePTBFrame(id: "pb_khung4_twinkle_booth", name: "Twinkle Booth", layout: .fourCut, imageURL: camtuBase + "pb_khung4_twinkle_booth.png", badgeColors: ["#674323", "#EAD298"]),
        RemotePTBFrame(id: "pb_khung4_equinox", name: "Equinox Studio", layout: .fourCut, imageURL: camtuBase + "pb_khung4_equinox.png", badgeColors: ["#174C9B", "#B62432"]),
        RemotePTBFrame(id: "pb_khung4_i_love_you", name: "I Love You", layout: .fourCut, imageURL: camtuBase + "pb_khung4_i_love_you.png", badgeColors: ["#795D3D", "#DCCBAA"]),
        RemotePTBFrame(id: "pb_khung4_film", name: "Cuộn Phim 35mm", layout: .fourCut, imageURL: camtuBase + "pb_khung4_film.png", badgeColors: ["#1C1C1C", "#B8B8B8"]),
        RemotePTBFrame(id: "pb_khung4_dream_cream", name: "Denim & Kem", layout: .fourCut, imageURL: camtuBase + "pb_khung4_dream_cream.png", badgeColors: ["#405978", "#F3E7D7"]),
        RemotePTBFrame(id: "pb_khung4_scrapbook", name: "Scrapbook Kỷ Niệm", layout: .fourCut, imageURL: camtuBase + "pb_khung4_scrapbook.png", badgeColors: ["#C9B08A", "#EADCC2"]),
        RemotePTBFrame(id: "pb_khung4_so_cool", name: "So Cool", layout: .fourCut, imageURL: camtuBase + "pb_khung4_so_cool.png", badgeColors: ["#D85C9A", "#F3B9D2"]),
        RemotePTBFrame(id: "pb_khung4_happy_snap", name: "Photobooth Happy Snap", layout: .fourCut, imageURL: camtuBase + "pb_khung4_happy_snap.png", badgeColors: ["#5F5098", "#C0B3E1"]),
        RemotePTBFrame(id: "pb_khung4_sky_diary", name: "Photobooth Sky Diary", layout: .fourCut, imageURL: camtuBase + "pb_khung4_sky_diary.png", badgeColors: ["#73815B", "#D9C69D"]),
        RemotePTBFrame(id: "pb_khung4_4cut", name: "Photobooth 4 ô", layout: .fourCut, imageURL: camtuBase + "pb_khung4_4cut.png", badgeColors: ["#FFD6E0", "#FFE4EC"]),
        RemotePTBFrame(id: "pb_khung4_holo_4cut", name: "Photobooth Y2K Holo", layout: .fourCut, imageURL: camtuBase + "pb_khung4_holo_4cut.png", badgeColors: ["#C4B5FD", "#E0E7FF"]),
        RemotePTBFrame(id: "pb_khung4_scrapbook_ripped_4cut", name: "Photobooth Scrapbook", layout: .fourCut, imageURL: camtuBase + "pb_khung4_scrapbook_ripped_4cut.png", badgeColors: ["#D6A36A", "#FDE68A"]),
        RemotePTBFrame(id: "pb_khung4_ripped_paper_4cut", name: "Photobooth Ripped Paper", layout: .fourCut, imageURL: camtuBase + "pb_khung4_ripped_paper_4cut.png", badgeColors: ["#8D2424", "#D6C9AE"]),
        RemotePTBFrame(id: "pb_khung4_denim_ripped_2x2", name: "Photobooth Denim 4 ô", layout: .fourCut, imageURL: camtuBase + "pb_khung4_denim_ripped_2x2.png", badgeColors: ["#315574", "#C1CCD4"])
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
        CaptionStyle(id: "voice_caption", section: "🎨 General", name: "Ghi âm Voice", defaultText: "", emoji: "🎙️", bgHexColors: ["#2C2C2ECC", "#1C1C1ECC"], textHexColor: "#FFFFFF", effect: .glass),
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
    var authorBadgeID: String?
    var recipientIDs: [String]
    var isPrivate: Bool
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
        authorBadgeID: String? = nil,
        recipientIDs: [String] = [],
        isPrivate: Bool = false,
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
        self.authorBadgeID = authorBadgeID
        self.recipientIDs = recipientIDs
        self.isPrivate = isPrivate
        self.createdAt = createdAt
        self.reactions = reactions
    }

    enum CodingKeys: String, CodingKey {
        case id, imageFileName, videoFileName, videoDuration, remoteImageURL, caption, captionStyle
        case voiceFileName, voiceDuration, stickerEmoji, filterName, authorID, authorName, authorBadgeID
        case recipientIDs, isPrivate, createdAt, reactions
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
        authorBadgeID = try c.decodeIfPresent(String.self, forKey: .authorBadgeID)
        recipientIDs = try c.decodeIfPresent([String].self, forKey: .recipientIDs) ?? []
        isPrivate = try c.decodeIfPresent(Bool.self, forKey: .isPrivate) ?? false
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

private enum CachedDateFormatters {
    static let dayMonth: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "dd/MM"
        return f
    }()

    static let hourMinute: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "HH:mm"
        return f
    }()

    static let monthYearVN: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "vi_VN")
        f.dateFormat = "'tháng' M yyyy"
        return f
    }()
}

extension Date {
    func compactTimeAgo() -> String {
        let diff = Int(Date().timeIntervalSince(self))
        if diff < 60 { return "vừa xong" }
        let mins = diff / 60
        if mins < 60 { return "\(mins)p" }
        let hours = mins / 60
        if hours < 24 { return "\(hours)g" }
        let days = hours / 24
        if days < 7 { return "\(days)n" }
        return CachedDateFormatters.dayMonth.string(from: self)
    }

    func shortTimeAgo() -> String {
        let diff = Int(Date().timeIntervalSince(self))
        if diff < 60 { return "Vừa xong" }
        let mins = diff / 60
        if mins < 60 { return "\(mins) phút trước" }
        let hours = mins / 60
        if hours < 24 { return "\(hours) giờ trước" }
        let days = hours / 24
        if days < 7 { return "\(days) ngày trước" }
        return CachedDateFormatters.dayMonth.string(from: self)
    }

    func formattedHourMinute() -> String {
        CachedDateFormatters.hourMinute.string(from: self)
    }

    func formattedMonthYearVN() -> String {
        CachedDateFormatters.monthYearVN.string(from: self)
    }
}

extension Color {
    init(hex: String) {
        var value: UInt64 = 0
        var digits = 0
        for byte in hex.utf8 {
            let nibble: UInt64
            if byte >= 48 && byte <= 57 { nibble = UInt64(byte - 48) }
            else if byte >= 65 && byte <= 70 { nibble = UInt64(byte - 55) }
            else if byte >= 97 && byte <= 102 { nibble = UInt64(byte - 87) }
            else { continue }
            value = (value << 4) | nibble
            digits += 1
        }
        let r, g, b, a: UInt64
        switch digits {
        case 6:
            (r, g, b, a) = ((value >> 16) & 0xFF, (value >> 8) & 0xFF, value & 0xFF, 255)
        case 8:
            (r, g, b, a) = ((value >> 24) & 0xFF, (value >> 16) & 0xFF, (value >> 8) & 0xFF, value & 0xFF)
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

/// Crisp 120Hz tactile button feedback (pure GPU scale, zero layout pass!)
struct CrispTapButtonStyle: ButtonStyle {
    var pressedScale: CGFloat = 0.93
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? pressedScale : 1.0)
            .opacity(configuration.isPressed ? 0.88 : 1.0)
            .animation(.interactiveSpring(response: 0.18, dampingFraction: 0.72), value: configuration.isPressed)
    }
}
