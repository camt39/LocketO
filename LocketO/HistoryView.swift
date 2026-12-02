// ============================================================
//  Locket O — V5 Smooth & Fast Edition
//  Crafted by @camtu (github.com/camt39)
//  Copyright © 2026 @camtu. All rights reserved.
// ============================================================

import SwiftUI

struct HistoryView: View {
    @Binding var posts: [LocketPost]
    var accentColor: Color
    var onBackToCamera: (() -> Void)? = nil
    var onSelectPost: (UUID) -> Void

    var body: some View {
        NavigationStack {
            ZStack {
                Color.black.ignoresSafeArea()

                if posts.isEmpty {
                    VStack(spacing: 12) {
                        Image(systemName: "photo.on.rectangle.angled")
                            .font(.system(size: 42))
                            .foregroundColor(accentColor)
                        Text("Chưa có ảnh hay video nào")
                            .font(.system(size: 18, weight: .bold, design: .rounded))
                            .foregroundColor(.white)
                        Text("Vuốt sang phải để về Camera chụp ảnh hoặc quay video nhé!")
                            .font(.system(size: 14, design: .rounded))
                            .foregroundColor(.gray)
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
                                            .fill(Color(hex: "#1C1C1E"))
                                            .aspectRatio(1, contentMode: .fit)
                                    }

                                    // Video badge (top-right)
                                    if post.isVideo {
                                        VStack {
                                            HStack {
                                                Spacer()
                                                HStack(spacing: 3) {
                                                    Image(systemName: "play.fill")
                                                        .font(.system(size: 9))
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

                                    // Voice caption badge (bottom-right)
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
                                .onTapGesture {
                                    onSelectPost(post.id)
                                }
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
                    ToolbarItem(placement: .navigationBarLeading) {
                        Button {
                            onBackToCamera()
                        } label: {
                            HStack(spacing: 4) {
                                Image(systemName: "chevron.left")
                                Text("Camera")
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
