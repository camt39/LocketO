// ============================================================
//  Locket O — V6 Ultra-Smooth & Username Account Edition
//  Crafted by @camtu (github.com/camt39)
//  Copyright © 2026 @camtu. All rights reserved.
// ============================================================

import WidgetKit
import SwiftUI

struct LocketWidgetEntry: TimelineEntry {
    let date: Date
    let post: LocketPost?
    let image: UIImage?
    let frameMode: WidgetFrameMode
    let customFrameImage: UIImage?
}

struct LocketTimelineProvider: TimelineProvider {
    func placeholder(in context: Context) -> LocketWidgetEntry {
        LocketWidgetEntry(date: Date(), post: nil, image: nil, frameMode: .none, customFrameImage: nil)
    }

    func getSnapshot(in context: Context, completion: @escaping (LocketWidgetEntry) -> Void) {
        completion(loadLatestEntry())
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<LocketWidgetEntry>) -> Void) {
        let entry = loadLatestEntry()
        let nextUpdate = Calendar.current.date(byAdding: .minute, value: 30, to: Date()) ?? Date()
        completion(Timeline(entries: [entry], policy: .after(nextUpdate)))
    }

    private func loadLatestEntry() -> LocketWidgetEntry {
        let posts = SharedStore.shared.loadPosts()
        let latest = posts.first
        let img = latest.flatMap { SharedStore.shared.loadImage(fileName: $0.imageFileName) }
        let mode = SharedStore.shared.widgetFrameMode
        let frameImg = mode == .customPNG ? SharedStore.shared.loadCustomFrameImage() : nil
        return LocketWidgetEntry(
            date: Date(),
            post: latest,
            image: img,
            frameMode: mode,
            customFrameImage: frameImg
        )
    }
}

struct LocketOWidgetEntryView: View {
    var entry: LocketWidgetEntry

    var body: some View {
        ZStack {
            if let img = entry.image, let post = entry.post {
                Image(uiImage: img)
                    .resizable()
                    .scaledToFill()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .clipped()

                if let sticker = post.stickerEmoji, !sticker.isEmpty {
                    VStack {
                        HStack {
                            Spacer()
                            Text(sticker)
                                .font(.system(size: 26))
                                .padding(10)
                        }
                        Spacer()
                    }
                }

                VStack {
                    Spacer()
                    CaptionPillView(
                        text: post.caption,
                        style: post.captionStyle,
                        hasVoice: post.voiceFileName != nil,
                        voiceDuration: post.voiceDuration,
                        fontSize: 12
                    )
                    .padding(.horizontal, 10)
                    .padding(.bottom, 10)
                }
            } else {
                ZStack {
                    LinearGradient(
                        colors: [Color(hex: "#1C1C1E"), Color.black],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                    VStack(spacing: 6) {
                        Image(systemName: "camera.circle.fill")
                            .font(.system(size: 32))
                            .foregroundColor(Color(hex: "#FFB800"))
                        Text(AppSignature.appName)
                            .font(.system(size: 13, weight: .bold, design: .rounded))
                            .foregroundColor(.white)
                        Text("Chụp 1 ảnh để hiện ở đây")
                            .font(.system(size: 10, design: .rounded))
                            .foregroundColor(.gray)
                    }
                    .padding(8)
                }
            }

            frameOverlay
        }
    }

    @ViewBuilder
    private var frameOverlay: some View {
        switch entry.frameMode {
        case .none:
            EmptyView()
        case .goldGlow:
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .stroke(
                    LinearGradient(
                        colors: [Color(hex: "#FFE066"), Color(hex: "#FFB800"), Color(hex: "#FF7A00")],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 6
                )
        case .polaroid:
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .stroke(Color.white, lineWidth: 8)
        case .customPNG:
            if let frameImg = entry.customFrameImage {
                Image(uiImage: frameImg)
                    .resizable()
                    .scaledToFill()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .allowsHitTesting(false)
            }
        }
    }
}

struct LocketOWidget: Widget {
    let kind: String = "LocketOWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: LocketTimelineProvider()) { entry in
            LocketOWidgetEntryView(entry: entry)
                .containerBackground(for: .widget) { Color.black }
        }
        .configurationDisplayName("Locket O")
        .description("Hiển thị ảnh mới nhất từ bạn bè kèm caption, ghi âm, nhãn dán và khung viền.")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
        .contentMarginsDisabled()
    }
}

@main
struct LocketOWidgetBundle: WidgetBundle {
    var body: some Widget {
        LocketOWidget()
    }
}
