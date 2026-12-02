// ============================================================
//  Locket O
//  Crafted by @camtu (github.com/camt39)
//  Copyright © 2026 @camtu. All rights reserved.
// ============================================================

import SwiftUI

struct CaptionPillView: View {
    let text: String
    let style: CaptionStyle
    var fontSize: CGFloat = 14

    var body: some View {
        if !text.isEmpty || !style.emoji.isEmpty {
            HStack(spacing: 6) {
                if !style.emoji.isEmpty {
                    Text(style.emoji)
                        .font(.system(size: fontSize + 1))
                }
                if !text.isEmpty {
                    Text(text)
                        .font(.system(size: fontSize, weight: .semibold, design: .rounded))
                        .foregroundColor(Color(hex: style.textHexColor))
                        .lineLimit(2)
                        .multilineTextAlignment(.center)
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .background(
                LinearGradient(
                    colors: style.bgHexColors.map { Color(hex: $0) },
                    startPoint: .leading,
                    endPoint: .trailing
                )
            )
            .overlay(
                Group {
                    if style.hasSnowEffect {
                        HStack(spacing: 18) {
                            Text("❄️").font(.system(size: 8)).opacity(0.7)
                            Spacer()
                            Text("❄️").font(.system(size: 9)).opacity(0.6)
                        }
                        .padding(.horizontal, 6)
                    }
                }
            )
            .clipShape(Capsule())
            .shadow(color: .black.opacity(0.35), radius: 6, x: 0, y: 3)
        }
    }
}
