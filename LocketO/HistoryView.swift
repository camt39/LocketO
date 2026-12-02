// ============================================================
//  Locket O — V2 Gold Edition
//  Crafted by @camtu (github.com/camt39)
//  Copyright © 2026 @camtu. All rights reserved.
// ============================================================

import SwiftUI

struct HistoryView: View {
    @Binding var posts: [LocketPost]
    @ObservedObject var audio: AudioManager
    var accentColor: Color
    var onPinned: () -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var isGridMode = true
    @State private var selectedPostID: UUID?
    private let reactionEmojis = ["❤️", "😂", "🔥", "😍", "🥺"]

    var body: some View {
        NavigationView {
            ZStack {
                Color.black.ignoresSafeArea()

                if posts.isEmpty {
                    VStack(spacing: 12) {
                        Image(systemName: "sparkles")
                            .font(.system(size: 40))
                            .foregroundColor(accentColor)
                        Text("Chưa có ảnh nào")
                            .font(.system(size: 18, weight: .bold, design: .rounded))
                            .foregroundColor(.white)
                        Text("Chụp ảnh hoặc Photobooth để xem tại đây và trên Widget.")
                            .font(.system(size: 14, design: .rounded))
                            .foregroundColor(.gray)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 32)
                    }
                } else if isGridMode {
                    // Authentic Locket 3-column rounded square grid
                    ScrollView {
                        LazyVGrid(
                            columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 3),
                            spacing: 8
                        ) {
                            ForEach(posts) { post in
                                ZStack(alignment: .bottomTrailing) {
                                    if let img = SharedStore.shared.loadImage(fileName: post.imageFileName) {
                                        Image(uiImage: img)
                                            .resizable()
                                            .scaledToFill()
                                            .aspectRatio(1, contentMode: .fit)
                                            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                                    }

                                    if post.voiceFileName != nil {
                                        Image(systemName: "waveform.circle.fill")
                                            .font(.system(size: 18))
                                            .foregroundColor(accentColor)
                                            .background(Color.black.opacity(0.6).clipShape(Circle()))
                                            .padding(6)
                                    }
                                }
                                .onTapGesture {
                                    selectedPostID = post.id
                                    withAnimation { isGridMode = false }
                                }
                            }
                        }
                        .padding(12)
                    }
                } else {
                    // Locket Vertical Feed
                    ScrollViewReader { proxy in
                        ScrollView {
                            LazyVStack(spacing: 32) {
                                ForEach(posts) { post in
                                    postCard(post)
                                        .id(post.id)
                                }
                            }
                            .padding(.horizontal, 16)
                            .padding(.vertical, 12)
                        }
                        .onAppear {
                            if let target = selectedPostID {
                                proxy.scrollTo(target, anchor: .center)
                            }
                        }
                    }
                }
            }
            .navigationTitle(isGridMode ? "Lưới ảnh (\(posts.count))" : "Bảng tin Locket O")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button {
                        withAnimation { isGridMode.toggle() }
                    } label: {
                        Image(systemName: isGridMode ? "rectangle.portrait" : "square.grid.3x3.fill")
                            .foregroundColor(.white)
                    }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Xong") {
                        audio.stopPlayback()
                        dismiss()
                    }
                    .foregroundColor(accentColor)
                    .fontWeight(.semibold)
                }
            }
        }
        .preferredColorScheme(.dark)
    }

    @ViewBuilder
    private func postCard(_ post: LocketPost) -> some View {
        VStack(spacing: 12) {
            ZStack {
                if let img = SharedStore.shared.loadImage(fileName: post.imageFileName) {
                    Image(uiImage: img)
                        .resizable()
                        .scaledToFill()
                        .aspectRatio(1, contentMode: .fit)
                        .clipShape(RoundedRectangle(cornerRadius: 44, style: .continuous))
                }

                if let sticker = post.stickerEmoji, !sticker.isEmpty {
                    VStack {
                        HStack {
                            Spacer()
                            Text(sticker)
                                .font(.system(size: 42))
                                .padding(16)
                        }
                        Spacer()
                    }
                }

                VStack {
                    Spacer()
                    if let voiceName = post.voiceFileName {
                        Button {
                            let url = SharedStore.shared.audioURL(fileName: voiceName)
                            audio.play(url: url, postID: post.id)
                        } label: {
                            CaptionPillView(
                                text: post.caption,
                                style: post.captionStyle,
                                hasVoice: true,
                                voiceDuration: post.voiceDuration
                            )
                        }
                        .padding(.bottom, 16)
                        .padding(.horizontal, 16)
                    } else {
                        CaptionPillView(text: post.caption, style: post.captionStyle)
                            .padding(.bottom, 16)
                            .padding(.horizontal, 16)
                    }
                }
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
                    Label("Widget", systemImage: "pin.fill")
                        .font(.system(size: 12, weight: .semibold, design: .rounded))
                        .foregroundColor(.black)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(accentColor)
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
                        .background(Color.white.opacity(count > 0 ? 0.22 : 0.1))
                        .clipShape(Capsule())
                    }
                }
            }
        }
    }
}
