// ============================================================
//  Locket O — V7 Full-Theme & Account Edition
//  Crafted by @camtu (github.com/camt39)
//  Copyright © 2026 @camtu. All rights reserved.
// ============================================================

import SwiftUI

struct HistoryView: View {
    @Binding var posts: [LocketPost]
    var theme: CameraTheme
    var accentColor: Color
    var onBackToCamera: (() -> Void)? = nil
    var onSelectPost: (UUID) -> Void

    var body: some View {
        NavigationStack {
            ZStack {
                LinearGradient(
                    colors: theme.bgHexColors.map { Color(hex: $0) },
                    startPoint: .top,
                    endPoint: .bottom
                )
                .ignoresSafeArea()

                if posts.isEmpty {
                    VStack(spacing: 12) {
                        Image(systemName: "photo.on.rectangle.angled")
                            .font(.system(size: 42))
                            .foregroundColor(accentColor)
                        Text("Chưa có ảnh hay video nào")
                            .font(.system(size: 18, weight: .bold, design: .rounded))
                            .foregroundColor(.white)
                        Text("Vuốt sang trái để về Camera chụp ảnh hoặc giữ nút tròn để quay video!")
                            .font(.system(size: 14, design: .rounded))
                            .foregroundColor(.white.opacity(0.75))
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 32)
                    }
                } else {
                    ScrollView {
                        LazyVGrid(
                            columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 3),
                            spacing: 8
                        ) {
                            ForEach(posts) { post in
                                ZStack {
                                    if let img = SharedStore.shared.loadThumbnail(fileName: post.imageFileName) {
                                        Image(uiImage: img)
                                            .resizable()
                                            .scaledToFill()
                                            .aspectRatio(1, contentMode: .fit)
                                            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                                    } else {
                                        RoundedRectangle(cornerRadius: 20, style: .continuous)
                                            .fill(Color(hex: theme.surfaceHex))
                                            .aspectRatio(1, contentMode: .fit)
                                    }

                                    if post.isVideo {
                                        VStack {
                                            HStack {
                                                Spacer()
                                                HStack(spacing: 3) {
                                                    Image(systemName: "play.fill").font(.system(size: 9))
                                                    Text(String(format: "%.0fs", max(1, post.videoDuration)))
                                                        .font(.system(size: 10, weight: .bold, design: .rounded))
                                                }
                                                .foregroundColor(.white)
                                                .padding(.horizontal, 6)
                                                .padding(.vertical, 3)
                                                .background(Color.black.opacity(0.65))
                                                .clipShape(Capsule())
                                                .padding(6)
                                            }
                                            Spacer()
                                        }
                                    }

                                    if post.voiceFileName != nil {
                                        VStack {
                                            Spacer()
                                            HStack {
                                                Spacer()
                                                Image(systemName: "waveform.circle.fill")
                                                    .font(.system(size: 18))
                                                    .foregroundColor(accentColor)
                                                    .background(Color.black.opacity(0.6).clipShape(Circle()))
                                                    .padding(6)
                                            }
                                        }
                                    }
                                }
                                .onTapGesture { onSelectPost(post.id) }
                            }
                        }
                        .padding(12)
                    }
                }
            }
            .navigationTitle("Lưới ảnh (\(posts.count))")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                if let onBackToCamera {
                    ToolbarItem(placement: .navigationBarTrailing) {
                        Button {
                            onBackToCamera()
                        } label: {
                            HStack(spacing: 4) {
                                Text("Camera")
                                Image(systemName: "chevron.right")
                            }
                            .foregroundColor(accentColor)
                            .fontWeight(.semibold)
                        }
                    }
                }
            }
        }
        .preferredColorScheme(.dark)
    }
}
