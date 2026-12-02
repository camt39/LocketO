// ============================================================
//  Locket O — V3 Gold & Friends Edition
//  Crafted by @camtu (github.com/camt39)
//  Copyright © 2026 @camtu. All rights reserved.
// ============================================================

import SwiftUI

struct HistoryView: View {
    @Binding var posts: [LocketPost]
    var accentColor: Color
    var onSelectPost: (UUID) -> Void

    @Environment(\.dismiss) private var dismiss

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
                        Text("Vuốt xuống về Camera để chụp ảnh hoặc Photobooth nhé!")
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
                                    dismiss()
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
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Xong") { dismiss() }
                        .foregroundColor(accentColor)
                        .fontWeight(.semibold)
                }
            }
        }
        .preferredColorScheme(.dark)
    }
}
