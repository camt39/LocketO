// ============================================================
//  Locket O — V13 Chat, Avatar Frames, Gradient Themes & Widget Picker
//  Crafted by @camtu (github.com/camt39)
//  Copyright © 2026 @camtu. All rights reserved.
// ============================================================

import SwiftUI

struct CaptionPillView: View {
    let text: String
    let style: CaptionStyle
    var hasVoice: Bool = false
    var voiceDuration: Double = 0
    var fontSize: CGFloat = 14

    var body: some View {
        if !text.isEmpty || !style.emoji.isEmpty || hasVoice {
            HStack(spacing: 6) {
                if hasVoice {
                    Image(systemName: "waveform")
                        .font(.system(size: fontSize, weight: .bold))
                        .foregroundColor(Color(hex: style.textHexColor))
                }
                if !style.emoji.isEmpty {
                    Text(style.emoji)
                        .font(.system(size: fontSize + 1))
                }
                if !text.isEmpty {
                    Text(text)
                        .font(.system(size: fontSize, weight: .semibold, design: .rounded))
                        .foregroundColor(Color(hex: style.textHexColor))
                        .lineLimit(3)
                        .multilineTextAlignment(.center)
                } else if hasVoice {
                    Text(String(format: "Ghi âm %.0fs", max(1, voiceDuration)))
                        .font(.system(size: fontSize, weight: .semibold, design: .rounded))
                        .foregroundColor(Color(hex: style.textHexColor))
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .background(pillBackground)
            .overlay(effectOverlay)
            .clipShape(Capsule())
            .overlay(
                Capsule()
                    .stroke(style.effect == .glass ? Color.white.opacity(0.28) : Color.clear, lineWidth: 1)
            )
            .shadow(color: .black.opacity(0.35), radius: 7, x: 0, y: 3)
        }
    }

    @ViewBuilder
    private var pillBackground: some View {
        if style.effect == .glass {
            ZStack {
                Rectangle().fill(.ultraThinMaterial)
                LinearGradient(
                    colors: style.bgHexColors.map { Color(hex: $0) },
                    startPoint: .leading,
                    endPoint: .trailing
                )
            }
        } else {
            LinearGradient(
                colors: style.bgHexColors.map { Color(hex: $0) },
                startPoint: .leading,
                endPoint: .trailing
            )
        }
    }

    @ViewBuilder
    private var effectOverlay: some View {
        switch style.effect {
        case .none, .glass:
            EmptyView()
        case .snow:
            HStack {
                Text("❄️").font(.system(size: 8)).opacity(0.75).offset(y: -4)
                Spacer()
                Text("❄️").font(.system(size: 7)).opacity(0.65).offset(y: 4)
                Spacer()
                Text("❄️").font(.system(size: 9)).opacity(0.7).offset(y: -3)
            }
            .padding(.horizontal, 8)
        case .sparkle:
            HStack {
                Text("✨").font(.system(size: 8)).opacity(0.8).offset(y: -4)
                Spacer()
                Text("✨").font(.system(size: 9)).opacity(0.75).offset(y: 4)
            }
            .padding(.horizontal, 6)
        case .hearts:
            HStack {
                Text("💕").font(.system(size: 8)).opacity(0.75).offset(y: -4)
                Spacer()
                Text("💖").font(.system(size: 8)).opacity(0.75).offset(y: 4)
            }
            .padding(.horizontal, 6)
        }
    }
}
