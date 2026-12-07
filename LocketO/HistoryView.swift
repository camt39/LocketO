// ============================================================
//  Locket O — V19 Native UIKit Vertical Paging, Instant Shutter & Sliding Captions
//  Crafted by @camtu (github.com/camt39)
//  Copyright © 2026 @camtu. All rights reserved.
// ============================================================

import SwiftUI

struct HistoryView: View {
    @Binding var posts: [LocketPost]
    var theme: CameraTheme
    var accentColor: Color
    var myAvatarImage: UIImage? = nil
    var avatarFrame: AvatarFrameStyle = .theme
    var onBackToCamera: (() -> Void)? = nil
    var onOpenFriends: (() -> Void)? = nil
    var onSelectPost: (UUID) -> Void

    @State private var showSimpleGrid: Bool = false
    @State private var cachedPostsByDay: [Date: LocketPost] = [:]
    @State private var cachedMonthCounts: [Date: Int] = [:]
    @State private var cachedMonths: [Date] = []
    @State private var cachedStreakDays: Int = 0

    private let calendar = Calendar.current

    private func rebuildCalendarCache() {
        let now = Date()
        let currentStart = calendar.date(from: calendar.dateComponents([.year, .month], from: now)) ?? now
        let prevMonth = calendar.date(byAdding: .month, value: -1, to: currentStart) ?? currentStart

        var byDay: [Date: LocketPost] = [:]
        var mCounts: [Date: Int] = [:]
        var monthStarts: Set<Date> = [prevMonth, currentStart]
        var uniqueDays: Set<Date> = []

        for post in posts {
            let dayStart = calendar.startOfDay(for: post.createdAt)
            if byDay[dayStart] == nil { byDay[dayStart] = post }
            uniqueDays.insert(dayStart)
            if let mStart = calendar.date(from: calendar.dateComponents([.year, .month], from: post.createdAt)) {
                monthStarts.insert(mStart)
                mCounts[mStart, default: 0] += 1
            }
        }

        let sortedDays = uniqueDays.sorted(by: >)
        var streak = 0
        if let newest = sortedDays.first {
            let today = calendar.startOfDay(for: now)
            let yesterday = calendar.date(byAdding: .day, value: -1, to: today) ?? today
            if newest == today || newest == yesterday {
                streak = 1
                var cursor = newest
                for day in sortedDays.dropFirst() {
                    if let expected = calendar.date(byAdding: .day, value: -1, to: cursor), day == expected {
                        streak += 1
                        cursor = day
                    } else {
                        break
                    }
                }
            } else {
                streak = 1
            }
        }

        cachedPostsByDay = byDay
        cachedMonthCounts = mCounts
        cachedMonths = monthStarts.sorted()
        cachedStreakDays = streak
    }

    private func monthTitle(for date: Date) -> String {
        date.formattedMonthYearVN()
    }

    private var timelineMonths: [Date] { cachedMonths }
    private var currentStreakDays: Int { cachedStreakDays }

    private func postForDay(_ date: Date) -> LocketPost? {
        cachedPostsByDay[calendar.startOfDay(for: date)]
    }

    private func daysInMonth(_ monthStart: Date) -> [Date?] {
        guard let interval = calendar.dateInterval(of: .month, for: monthStart),
              let range = calendar.range(of: .day, in: .month, for: monthStart) else {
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
            ZStack {
                Text("Kỷ niệm")
                    .font(.system(size: 20, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity, alignment: .center)

                HStack {
                    Button {
                        withAnimation(.easeOut(duration: 0.2)) { showSimpleGrid.toggle() }
                    } label: {
                        Image(systemName: showSimpleGrid ? "calendar" : "square.grid.3x3.fill")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundColor(.white)
                            .frame(width: 44, height: 44)
                            .background(Color.black.opacity(0.28))
                            .clipShape(Circle())
                    }

                    Spacer()

                    Button {
                        onOpenFriends?()
                    } label: {
                        UserAvatarView(
                            image: myAvatarImage,
                            initial: String(SharedStore.shared.displayName.prefix(1)).uppercased(),
                            frameStyle: avatarFrame,
                            accentColor: accentColor,
                            size: 44
                        )
                    }
                }
            }
            .frame(height: 44)
            .padding(.horizontal, 16)
            .padding(.top, 14)
            .padding(.bottom, 12)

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
            .padding(.bottom, 84)
        }
        .background(Color.clear)
        .onAppear { rebuildCalendarCache() }
        .onChange(of: posts.count) { _, _ in rebuildCalendarCache() }
        .preferredColorScheme(.dark)
    }

    private var memoriesCalendarScroll: some View {
        let months = timelineMonths
        return ScrollViewReader { proxy in
            ScrollView(showsIndicators: false) {
                VStack(spacing: 12) {
                    ForEach(Array(months.enumerated()), id: \.element) { index, monthStart in
                        monthCalendarCard(for: monthStart)
                            .id(monthStart)

                        if index < months.count - 1 {
                            Text("⋮")
                                .font(.system(size: 18, weight: .bold))
                                .foregroundColor(.white.opacity(0.32))
                        }
                    }
                }
                .padding(.horizontal, 14)
                .padding(.bottom, 14)
            }
            .onAppear {
                if let latest = months.last {
                    proxy.scrollTo(latest, anchor: .bottom)
                }
            }
        }
    }

    @ViewBuilder
    private func monthCalendarCard(for monthStart: Date) -> some View {
        let countInMonth = cachedMonthCounts[monthStart] ?? 0

        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(monthTitle(for: monthStart))
                    .font(.system(size: 18, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                Spacer()
                if countInMonth > 0 {
                    Text("\(countInMonth) ảnh")
                        .font(.system(size: 12, weight: .semibold, design: .rounded))
                        .foregroundColor(accentColor)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(Color.white.opacity(0.08))
                        .clipShape(Capsule())
                }
            }
            .padding(.horizontal, 4)

            LazyVGrid(
                columns: Array(repeating: GridItem(.flexible(), spacing: 7), count: 7),
                spacing: 7
            ) {
                ForEach(Array(daysInMonth(monthStart).enumerated()), id: \.offset) { _, dateOpt in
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

    @ViewBuilder
    private func thumbnailCell(post: LocketPost, cornerRadius: CGFloat) -> some View {
        ZStack(alignment: .topTrailing) {
            AsyncThumbImageView(fileName: post.imageFileName)
                .aspectRatio(1, contentMode: .fit)
                .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .stroke(accentColor.opacity(0.85), lineWidth: 1.5)
                )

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
                            AsyncThumbImageView(fileName: post.imageFileName)
                                .aspectRatio(1, contentMode: .fit)
                                .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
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

struct AsyncThumbImageView: View {
    let fileName: String
    @State private var uiImage: UIImage?

    init(fileName: String) {
        self.fileName = fileName
        _uiImage = State(initialValue: SharedStore.shared.loadCachedThumbnail(fileName: fileName))
    }

    var body: some View {
        Group {
            if let img = uiImage {
                Image(uiImage: img)
                    .resizable()
                    .scaledToFill()
            } else {
                Color.white.opacity(0.1)
            }
        }
        .task(id: fileName) {
            if uiImage == nil {
                uiImage = await SharedStore.shared.loadThumbnailAsync(fileName: fileName)
            }
        }
    }
}
