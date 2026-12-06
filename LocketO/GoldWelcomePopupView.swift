// ============================================================
//  Locket O — V11 Pro Layout, Multi-Month Calendar & Seamless Theme
//  Crafted by @camtu (github.com/camt39)
//  Copyright © 2026 @camtu. All rights reserved.
// ============================================================

import SwiftUI

struct GoldWelcomePopupView: View {
    var onDismiss: () -> Void
    @Environment(\.openURL) private var openURL

    var body: some View {
        ZStack {
            Color.black.opacity(0.72)
                .ignoresSafeArea()
                .onTapGesture { onDismiss() }

            VStack(spacing: 16) {
                // Gold gradient badge tag
                Text(AppSignature.popupTag)
                    .font(.system(size: 11, weight: .heavy, design: .rounded))
                    .foregroundColor(.black)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 6)
                    .background(
                        LinearGradient(
                            colors: [Color(hex: "#FFE066"), Color(hex: "#FFB800"), Color(hex: "#FF8A00")],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .clipShape(Capsule())

                Text(AppSignature.popupTitle)
                    .font(.system(size: 24, weight: .heavy, design: .rounded))
                    .foregroundColor(.white)
                    .multilineTextAlignment(.center)

                // Async image from CamTu popup config
                AsyncImage(url: URL(string: AppSignature.popupImageURL)) { phase in
                    switch phase {
                    case .success(let image):
                        image
                            .resizable()
                            .scaledToFill()
                            .frame(width: 140, height: 140)
                            .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 28, style: .continuous)
                                    .stroke(Color(hex: "#FFB800"), lineWidth: 2.5)
                            )
                    default:
                        ZStack {
                            RoundedRectangle(cornerRadius: 28, style: .continuous)
                                .fill(Color.white.opacity(0.08))
                                .frame(width: 140, height: 140)
                            Image(systemName: "crown.fill")
                                .font(.system(size: 46))
                                .foregroundColor(Color(hex: "#FFB800"))
                        }
                    }
                }

                VStack(spacing: 6) {
                    Text(AppSignature.popupSubtitle)
                        .font(.system(size: 16, weight: .bold, design: .rounded))
                        .foregroundColor(.white)
                        .multilineTextAlignment(.center)
                    Text(AppSignature.popupBody)
                        .font(.system(size: 14, design: .rounded))
                        .foregroundColor(.white.opacity(0.72))
                        .multilineTextAlignment(.center)
                }
                .padding(.horizontal, 8)

                HStack(spacing: 10) {
                    Button {
                        if let url = URL(string: AppSignature.tiktokURL) {
                            openURL(url)
                        }
                    } label: {
                        Text("Mở TikTok")
                            .font(.system(size: 14, weight: .bold, design: .rounded))
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 13)
                            .background(Color.white.opacity(0.14))
                            .clipShape(Capsule())
                    }

                    Button {
                        onDismiss()
                    } label: {
                        Text("Xong rồi nhé!")
                            .font(.system(size: 15, weight: .heavy, design: .rounded))
                            .foregroundColor(.black)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 13)
                            .background(
                                LinearGradient(
                                    colors: [Color(hex: "#FFE066"), Color(hex: "#FFB800")],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                            .clipShape(Capsule())
                    }
                }
                .padding(.top, 4)
            }
            .padding(24)
            .background(Color(hex: "#1C1C1E"))
            .clipShape(RoundedRectangle(cornerRadius: 34, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 34, style: .continuous)
                    .stroke(Color(hex: "#FFB800").opacity(0.45), lineWidth: 1.5)
            )
            .padding(.horizontal, 26)
            .shadow(color: .black.opacity(0.55), radius: 22)
        }
    }
}
