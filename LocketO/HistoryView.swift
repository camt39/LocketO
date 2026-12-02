// ============================================================
//  Locket O
//  Crafted by @camtu (github.com/camt39)
//  Copyright © 2026 @camtu. All rights reserved.
// ============================================================

import SwiftUI

struct HistoryView: View {
    @Binding var posts: [LocketPost]
    var onPinned: () -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var isGridMode = false
    private let reactionEmojis = ["❤️", "😂", "🔥", "😍", "🥺"]

    var body: some View {
        NavigationView {
            ZStack {
                Color.black.ignoresSafeArea()

                if posts.isEmpty {
                    VStack(spacing: 12) {
                        Image(systemName: "sparkles")
                            .font(.system(size: 40))
                            .foregroundColor(Color(hex: "#FFB800"))
                        Text("Chưa có ảnh nào")
                            .font(.system(size: 18, weight: .bold, design: .rounded))
                            .foregroundColor(.white)
                        Text("Chụp hoặc chọn ảnh từ thư viện để hiển thị ở đây và trên Widget.")
                            .font(.system(size: 14, design: .rounded))
                            .foregroundColor(.gray)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 32)
                    }
                } else if isGridMode {
                    ScrollView {
                        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 3), spacing: 6) {
                            ForEach(posts) { post in
                                if let img = SharedStore.shared.loadImage(fileName: post.imageFileName) {
                                    Image(uiImage: img)
                                        .resizable()
                                        .scaledToFill()
                                        .aspectRatio(1, contentMode: .fit)
                                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                                        .onTapGesture {
                                            isGridMode = false
                                        }
                                }
                            }
                        }
                        .padding(12)
                    }
                } else {
                    ScrollView {
                        LazyVStack(spacing: 28) {
                            ForEach(posts) { post in
                                postCard(post)
                            }
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 12)
                    }
                }
            }
            .navigationTitle("Lịch sử ảnh")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button {
                        isGridMode.toggle()
                    } label: {
                        Image(systemName: isGridMode ? "rectangle.portrait" : "square.grid.3x3.fill")
                            .foregroundColor(.white)
                    }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Xong") { dismiss() }
                        .foregroundColor(Color(hex: "#FFB800"))
                        .fontWeight(.semibold)
                }
            }
        }
        .preferredColorScheme(.dark)
    }

    @ViewBuilder
    private func postCard(_ post: LocketPost) -> some View {
        VStack(spacing: 12) {
            ZStack(alignment: .bottom) {
                if let img = SharedStore.shared.loadImage(fileName: post.imageFileName) {
                    Image(uiImage: img)
                        .resizable()
                        .scaledToFill()
                        .aspectRatio(1, contentMode: .fit)
                        .clipShape(RoundedRectangle(cornerRadius: 42, style: .continuous))
                }

                CaptionPillView(text: post.caption, style: post.captionStyle)
                    .padding(.bottom, 16)
                    .padding(.horizontal, 16)
            }

            HStack {
                Text(post.authorName)
                    .font(.system(size: 14, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                Text("•")
                    .foregroundColor(.gray)
                Text(post.createdAt, style: .relative)
                    .font(.system(size: 13, design: .rounded))
                    .foregroundColor(.gray)

                Spacer()

                Button {
                    SharedStore.shared.pinToWidget(post)
                    posts = SharedStore.shared.loadPosts()
                    onPinned()
                } label: {
                    Label("Đặt Widget", systemImage: "pin.fill")
                        .font(.system(size: 12, weight: .semibold, design: .rounded))
                        .foregroundColor(.black)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(Color(hex: "#FFB800"))
                        .clipShape(Capsule())
                }

                Button(role: .destructive) {
                    SharedStore.shared.deletePost(post)
                    posts = SharedStore.shared.loadPosts()
                } label: {
                    Image(systemName: "trash")
                        .font(.system(size: 14))
                        .foregroundColor(.red.opacity(0.85))
                        .padding(8)
                        .background(Color.white.opacity(0.1))
                        .clipShape(Circle())
                }
            }
            .padding(.horizontal, 6)

            HStack(spacing: 10) {
                ForEach(reactionEmojis, id: \.self) { emoji in
                    let count = post.reactions[emoji] ?? 0
                    Button {
                        UIImpactFeedbackGenerator(style: .light).impactOccurred()
                        SharedStore.shared.addReaction(emoji: emoji, to: post.id)
                        posts = SharedStore.shared.loadPosts()
                    } label: {
                        HStack(spacing: 4) {
                            Text(emoji)
                            if count > 0 {
                                Text("\(count)")
                                    .font(.system(size: 12, weight: .bold, design: .rounded))
                                    .foregroundColor(.white)
                            }
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 7)
                        .background(Color.white.opacity(count > 0 ? 0.2 : 0.1))
                        .clipShape(Capsule())
                    }
                }
            }
        }
    }
}
