// ============================================================
//  Locket O — V10 Unified UI, Unseen History & 200 PTB Edition
//  Crafted by @camtu (github.com/camt39)
//  Copyright © 2026 @camtu. All rights reserved.
// ============================================================

import SwiftUI

struct HistoryView: View {
    @Binding var posts: [LocketPost]
    var theme: CameraTheme
    var accentColor: Color
    var onBackToCamera: (() -> Void)? = nil
    var onOpenFriends: (() -> Void)? = nil
    var onSelectPost: (UUID) -> Void

    @State private var showSimpleGrid: Bool = false
    @State private var displayedMonth: Date = Date()

    private let calendar = Calendar.current

    private var monthTitle: String {
        let fmt = DateFormatter()
        fmt.locale = Locale(identifier: "vi_VN")
        fmt.dateFormat = "'tháng' M yyyy"
        return fmt.string(from: displayedMonth)
    }

    private var currentStreakDays: Int {
        guard !posts.isEmpty else { return 0 }
        let uniqueDays = Set(posts.map { calendar.startOfDay(for: $0.createdAt) }).sorted(by: >)
        guard let newest = uniqueDays.first else { return 0 }
        let today = calendar.startOfDay(for: Date())
        let yesterday = calendar.date(byAdding: .day, value: -1, to: today) ?? today
        guard newest == today || newest == yesterday else { return 1 }

        var streak = 1
        var cursor = newest
        for day in uniqueDays.dropFirst() {
            if let expected = calendar.date(byAdding: .day, value: -1, to: cursor), day == expected {
                streak += 1
                cursor = day
            } else {
                break
            }
        }
        return streak
    }

    private func postForDay(_ date: Date) -> LocketPost? {
        posts.first { calendar.isDate($0.createdAt, inSameDayAs: date) }
    }

    private var daysInDisplayedMonth: [Date?] {
        guard let interval = calendar.dateInterval(of: .month, for: displayedMonth),
              let range = calendar.range(of: .day, in: .month, for: displayedMonth) else {
            return []
        }
        let firstWeekday = calendar.component(.weekday, from: interval.start)
        let leadingBlanks = (firstWeekday + 5) % 7
        var items: [Date?] = Array(repeating: nil, count: leadingBlanks)
        for day in range {
            if let d = calendar.date(byAdding: .day, value: day - 1, to: interval.start) {
                items.append(d)
            }
        }
        return items
    }

    var body: some View {
        VStack(spacing: 0) {
            // Header aligned cleanly right below the iPhone notch/Dynamic Island
            HStack {
                Button {
                    withAnimation(.easeOut(duration: 0.2)) { showSimpleGrid.toggle() }
                } label: {
                    Image(systemName: showSimpleGrid ? "calendar" : "square.grid.3x3.fill")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(.white)
                        .frame(width: 42, height: 42)
                        .background(Color.black.opacity(0.28))
                        .clipShape(Circle())
                }

                Spacer()

                Text("Kỷ niệm")
                    .font(.system(size: 20, weight: .bold, design: .rounded))
                    .foregroundColor(.white)

                Spacer()

                Button {
                    onOpenFriends?()
                } label: {
                    ZStack {
                        Circle()
                            .fill(Color.black.opacity(0.35))
                            .frame(width: 42, height: 42)
                        Text(String(SharedStore.shared.displayName.prefix(1)).uppercased())
                            .font(.system(size: 17, weight: .bold, design: .rounded))
                            .foregroundColor(.white)
                    }
                    .overlay(Circle().stroke(accentColor, lineWidth: 2))
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 6)
            .padding(.bottom, 10)

            if showSimpleGrid {
                simpleThreeColumnGrid
            } else {
                memoriesCalendarScroll
            }

            // Bottom Stats Pill: "💛 X Locket | 🔥 chuỗi Y ngày"
            HStack(spacing: 16) {
                HStack(spacing: 6) {
                    Text("💛")
                    Text("\(posts.count)")
                        .font(.system(size: 15, weight: .bold, design: .rounded))
                        .foregroundColor(.white)
                    Text("Locket")
                        .font(.system(size: 14, weight: .medium, design: .rounded))
                        .foregroundColor(.white.opacity(0.65))
                }

                Rectangle()
                    .fill(Color.white.opacity(0.2))
                    .frame(width: 1, height: 16)

                HStack(spacing: 5) {
                    Text("🔥")
                    Text("chuỗi")
                        .font(.system(size: 14, weight: .medium, design: .rounded))
                        .foregroundColor(.white.opacity(0.65))
                    Text("\(currentStreakDays) ngày")
                        .font(.system(size: 15, weight: .bold, design: .rounded))
                        .foregroundColor(.white)
                }
            }
            .padding(.horizontal, 22)
            .padding(.vertical, 10)
            .background(Color.black.opacity(0.28))
            .clipShape(Capsule())
            .padding(.bottom, 82) // Reserve exact room for the shared floating bottom dock
        }
        .background(Color.clear)
        .preferredColorScheme(.dark)
    }

    private var memoriesCalendarScroll: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 12) {
                if !posts.isEmpty {
                    VStack(alignment: .leading, spacing: 10) {
                        LazyVGrid(
                            columns: Array(repeating: GridItem(.flexible(), spacing: 7), count: 7),
                            spacing: 7
                        ) {
                            ForEach(Array(posts.prefix(21))) { post in
                                thumbnailCell(post: post, cornerRadius: 10)
                                    .onTapGesture { onSelectPost(post.id) }
                            }
                        }
                    }
                    .padding(14)
                    .background(Color.black.opacity(0.24))
                    .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
                }

                Text("⋮")
                    .font(.system(size: 18, weight: .bold))
                    .foregroundColor(.white.opacity(0.32))

                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Text(monthTitle)
                            .font(.system(size: 18, weight: .bold, design: .rounded))
                            .foregroundColor(.white)
                        Spacer()
                        HStack(spacing: 14) {
                            Button {
                                if let prev = calendar.date(byAdding: .month, value: -1, to: displayedMonth) {
                                    displayedMonth = prev
                                }
                            } label: {
                                Image(systemName: "chevron.left")
                                    .font(.system(size: 14, weight: .bold))
                                    .foregroundColor(.white.opacity(0.8))
                            }
                            Button {
                                if let next = calendar.date(byAdding: .month, value: 1, to: displayedMonth) {
                                    displayedMonth = next
                                }
                            } label: {
                                Image(systemName: "chevron.right")
                                    .font(.system(size: 14, weight: .bold))
                                    .foregroundColor(.white.opacity(0.8))
                            }
                        }
                    }
                    .padding(.horizontal, 4)

                    LazyVGrid(
                        columns: Array(repeating: GridItem(.flexible(), spacing: 7), count: 7),
                        spacing: 7
                    ) {
                        ForEach(Array(daysInDisplayedMonth.enumerated()), id: \.offset) { _, dateOpt in
                            if let date = dateOpt {
                                if let post = postForDay(date) {
                                    thumbnailCell(post: post, cornerRadius: 11)
                                        .onTapGesture { onSelectPost(post.id) }
                                } else if calendar.isDateInToday(date) {
                                    Button {
                                        onBackToCamera?()
                                    } label: {
                                        RoundedRectangle(cornerRadius: 11, style: .continuous)
                                            .fill(Color.white.opacity(0.08))
                                            .aspectRatio(1, contentMode: .fit)
                                            .overlay(
                                                RoundedRectangle(cornerRadius: 11, style: .continuous)
                                                    .stroke(accentColor, lineWidth: 2)
                                            )
                                            .overlay(
                                                Image(systemName: "plus")
                                                    .font(.system(size: 18, weight: .bold))
                                                    .foregroundColor(.white)
                                            )
                                    }
                                } else {
                                    RoundedRectangle(cornerRadius: 11, style: .continuous)
                                        .fill(Color.white.opacity(0.08))
                                        .aspectRatio(1, contentMode: .fit)
                                }
                            } else {
                                Color.clear.aspectRatio(1, contentMode: .fit)
                            }
                        }
                    }
                }
                .padding(14)
                .background(Color.black.opacity(0.24))
                .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 12)
        }
    }

    @ViewBuilder
    private func thumbnailCell(post: LocketPost, cornerRadius: CGFloat) -> some View {
        ZStack(alignment: .topTrailing) {
            if let img = SharedStore.shared.loadThumbnail(fileName: post.imageFileName) {
                Image(uiImage: img)
                    .resizable()
                    .scaledToFill()
                    .aspectRatio(1, contentMode: .fit)
                    .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                            .stroke(accentColor.opacity(0.85), lineWidth: 1.5)
                    )
            } else {
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(Color.white.opacity(0.1))
                    .aspectRatio(1, contentMode: .fit)
            }

            if post.voiceFileName != nil || post.isVideo {
                Image(systemName: post.isVideo ? "play.fill" : "music.note")
                    .font(.system(size: 9, weight: .bold))
                    .foregroundColor(.white)
                    .padding(3)
                    .background(Color.black.opacity(0.65))
                    .clipShape(Circle())
                    .offset(x: 2, y: -2)
            }
        }
    }

    private var simpleThreeColumnGrid: some View {
        ScrollView {
            if posts.isEmpty {
                VStack(spacing: 12) {
                    Image(systemName: "photo.on.rectangle.angled")
                        .font(.system(size: 40))
                        .foregroundColor(accentColor)
                    Text("Chưa có ảnh hay video nào")
                        .font(.system(size: 17, weight: .bold, design: .rounded))
                        .foregroundColor(.white)
                }
                .padding(.top, 80)
            } else {
                LazyVGrid(
                    columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 3),
                    spacing: 8
                ) {
                    ForEach(posts) { post in
                        ZStack(alignment: .topTrailing) {
                            if let img = SharedStore.shared.loadThumbnail(fileName: post.imageFileName) {
                                Image(uiImage: img)
                                    .resizable()
                                    .scaledToFill()
                                    .aspectRatio(1, contentMode: .fit)
                                    .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                            }
                            if post.isVideo {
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
                        }
                        .onTapGesture { onSelectPost(post.id) }
                    }
                }
                .padding(14)
            }
        }
    }
}
