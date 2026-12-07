// ============================================================
//  Locket O — V19 Native UIKit Vertical Paging, Instant Shutter & Sliding Captions
//  Crafted by @camtu (github.com/camt39)
//  Copyright © 2026 @camtu. All rights reserved.
// ============================================================

import SwiftUI
import WidgetKit

struct SettingsView: View {
    var onSaved: (String) -> Void
    @Environment(\.dismiss) private var dismiss

    @State private var displayName: String = SharedStore.shared.displayName
    @State private var profileBadge: ProfileBadge = SharedStore.shared.profileBadge
    @State private var cameraTheme: CameraTheme = SharedStore.shared.cameraTheme
    @State private var frameMode: WidgetFrameMode = SharedStore.shared.widgetFrameMode
    @State private var frameURL: String = SharedStore.shared.customWidgetFrameURLString
    @State private var pinnedWidgetPostID: String? = SharedStore.shared.pinnedWidgetPostID
    @State private var myOwnPosts: [LocketPost] = SharedStore.shared.loadPosts().filter { SharedStore.shared.isMyOwnPost($0) }
    @State private var isDownloadingFrame = false
    @State private var statusText: String?

    @State private var ptbCacheSizeText: String = "Đang tính..."
    @State private var mediaSizeText: String = "Đang tính..."
    @State private var isClearingCache: Bool = false

    @State private var signatureTapCount = 0
    @State private var showEasterEggAlert = false

    var body: some View {
        NavigationView {
            Form {
                Section("Hồ sơ & Giao diện") {
                    TextField("Tên hiển thị", text: $displayName)

                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            Text("Huy hiệu")
                                .font(.subheadline)
                            Spacer()
                            HStack(spacing: 4) {
                                Text(displayName.isEmpty ? AppSignature.authorName : displayName)
                                    .font(.system(size: 13, weight: .bold, design: .rounded))
                                    .foregroundColor(.white)
                                if profileBadge != .none {
                                    ProfileBadgeView(badge: profileBadge, size: 13)
                                }
                            }
                            .padding(.horizontal, 10)
                            .padding(.vertical, 4)
                            .background(Color.black.opacity(0.28))
                            .clipShape(Capsule())
                        }

                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 10) {
                                ForEach(ProfileBadge.allCases) { badge in
                                    let isSelected = (profileBadge == badge)
                                    Button {
                                        withAnimation(.easeInOut(duration: 0.18)) {
                                            profileBadge = badge
                                        }
                                        HapticEngine.shared.light()
                                    } label: {
                                        VStack(spacing: 5) {
                                            ZStack {
                                                Circle()
                                                    .fill(isSelected ? Color(hex: cameraTheme.accentHex).opacity(0.28) : Color.black.opacity(0.28))
                                                    .frame(width: 44, height: 44)
                                                if badge == .none {
                                                    Image(systemName: "nosign")
                                                        .font(.system(size: 16, weight: .semibold))
                                                        .foregroundColor(.white.opacity(0.6))
                                                } else {
                                                    ProfileBadgeView(badge: badge, size: 20)
                                                }
                                            }
                                            .overlay(
                                                Circle()
                                                    .stroke(isSelected ? Color(hex: cameraTheme.accentHex) : Color.white.opacity(0.18), lineWidth: isSelected ? 2.5 : 1)
                                            )

                                            Text(badge.label)
                                                .font(.system(size: 10, weight: .semibold, design: .rounded))
                                                .foregroundColor(isSelected ? Color(hex: cameraTheme.accentHex) : .white.opacity(0.85))
                                                .lineLimit(1)
                                        }
                                        .frame(width: 56)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            .padding(.vertical, 4)
                        }
                    }

                    VStack(alignment: .leading, spacing: 10) {
                        Text("Chủ đề")
                            .font(.subheadline)
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 12) {
                                ForEach(CameraTheme.allCases) { theme in
                                    Button {
                                        withAnimation(.easeInOut(duration: 0.2)) {
                                            cameraTheme = theme
                                        }
                                        HapticEngine.shared.light()
                                    } label: {
                                        VStack(spacing: 6) {
                                            ZStack {
                                                Circle()
                                                    .fill(
                                                        LinearGradient(
                                                            colors: theme.bgHexColors.map { Color(hex: $0) },
                                                            startPoint: .topLeading,
                                                            endPoint: .bottomTrailing
                                                        )
                                                    )
                                                    .frame(width: 48, height: 48)
                                                Circle()
                                                    .fill(Color(hex: theme.accentHex))
                                                    .frame(width: 18, height: 18)
                                            }
                                            .overlay(
                                                Circle()
                                                    .stroke(cameraTheme == theme ? Color(hex: theme.accentHex) : Color.white.opacity(0.25), lineWidth: cameraTheme == theme ? 3 : 1)
                                            )
                                            Text(theme.rawValue)
                                                .font(.system(size: 11, weight: .semibold, design: .rounded))
                                                .foregroundColor(cameraTheme == theme ? Color(hex: theme.accentHex) : .white)
                                                .lineLimit(1)
                                        }
                                        .frame(width: 66)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            .padding(.vertical, 4)
                        }
                    }
                }
                .listRowBackground(Color(hex: cameraTheme.surfaceHex).opacity(0.85))

                Section("Khung viền Widget") {
                    Picker("Kiểu viền", selection: $frameMode) {
                        ForEach(WidgetFrameMode.allCases) { mode in
                            Text(mode.rawValue).tag(mode)
                        }
                    }

                    if frameMode == .customPNG {
                        HStack(spacing: 8) {
                            Button("🌌 Starry Night") {
                                frameURL = AppSignature.defaultWidgetStarryURL
                            }
                            .buttonStyle(.bordered)
                            .tint(Color(hex: cameraTheme.accentHex))

                            Button("🖍️ Shin-chan") {
                                frameURL = AppSignature.defaultWidgetShinURL
                            }
                            .buttonStyle(.bordered)
                            .tint(Color(hex: cameraTheme.accentHex))
                        }

                        TextField("Dán link ảnh PNG nền trong suốt...", text: $frameURL)
                            .keyboardType(.URL)
                            .autocapitalization(.none)
                            .disableAutocorrection(true)

                        Button {
                            Task {
                                isDownloadingFrame = true
                                let ok = await SharedStore.shared.downloadAndSaveCustomFrame(from: frameURL)
                                isDownloadingFrame = false
                                statusText = ok ? "Đã tải và áp dụng viền PNG!" : "Link ảnh không hợp lệ hoặc lỗi mạng."
                            }
                        } label: {
                            HStack {
                                if isDownloadingFrame { ProgressView().padding(.trailing, 6) }
                                Text("Tải & Áp dụng viền PNG lên Widget")
                                    .foregroundColor(Color(hex: cameraTheme.accentHex))
                            }
                        }
                        .disabled(frameURL.isEmpty || isDownloadingFrame)
                    }

                    if let statusText {
                        Text(statusText).font(.footnote).foregroundColor(.white.opacity(0.75))
                    }

                    // Chọn ảnh của chính mình hiển thị lên Widget (hoặc tự động theo ảnh mới nhất)
                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            Text("Ảnh hiển thị trên Widget")
                                .font(.subheadline)
                            Spacer()
                            Text(pinnedWidgetPostID == nil ? "Tự động (Mới nhất)" : "Ảnh đã chọn")
                                .font(.caption.bold())
                                .foregroundColor(Color(hex: cameraTheme.accentHex))
                        }

                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 10) {
                                // Option 0: Auto latest (friends or self)
                                Button {
                                    pinnedWidgetPostID = nil
                                    HapticEngine.shared.light()
                                } label: {
                                    VStack(spacing: 4) {
                                        ZStack {
                                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                                .fill(Color.black.opacity(0.35))
                                                .frame(width: 58, height: 58)
                                            Image(systemName: "sparkles")
                                                .font(.system(size: 20, weight: .bold))
                                                .foregroundColor(pinnedWidgetPostID == nil ? Color(hex: cameraTheme.accentHex) : .white.opacity(0.7))
                                        }
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                                .stroke(pinnedWidgetPostID == nil ? Color(hex: cameraTheme.accentHex) : Color.white.opacity(0.2), lineWidth: pinnedWidgetPostID == nil ? 2.5 : 1)
                                        )
                                        Text("Mới nhất")
                                            .font(.system(size: 10, weight: .semibold, design: .rounded))
                                            .foregroundColor(pinnedWidgetPostID == nil ? Color(hex: cameraTheme.accentHex) : .white.opacity(0.8))
                                    }
                                }
                                .buttonStyle(.plain)

                                // User's own captured photos
                                ForEach(myOwnPosts.prefix(30)) { post in
                                    let isPinned = (pinnedWidgetPostID == post.id.uuidString)
                                    Button {
                                        pinnedWidgetPostID = post.id.uuidString
                                        HapticEngine.shared.light()
                                    } label: {
                                        VStack(spacing: 4) {
                                            ZStack(alignment: .topTrailing) {
                                                AsyncThumbImageView(fileName: post.imageFileName)
                                                    .frame(width: 58, height: 58)
                                                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))

                                                if isPinned {
                                                    Image(systemName: "checkmark.circle.fill")
                                                        .font(.system(size: 16))
                                                        .foregroundColor(Color(hex: cameraTheme.accentHex))
                                                        .background(Color.black.clipShape(Circle()))
                                                        .offset(x: 4, y: -4)
                                                }
                                            }
                                            .overlay(
                                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                                    .stroke(isPinned ? Color(hex: cameraTheme.accentHex) : Color.white.opacity(0.18), lineWidth: isPinned ? 2.5 : 1)
                                            )

                                            Text(post.createdAt.shortTimeAgo())
                                                .font(.system(size: 9, weight: .medium, design: .rounded))
                                                .foregroundColor(isPinned ? Color(hex: cameraTheme.accentHex) : .white.opacity(0.7))
                                                .lineLimit(1)
                                                .frame(width: 58)
                                        }
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            .padding(.vertical, 4)
                        }
                    }
                }
                .listRowBackground(Color(hex: cameraTheme.surfaceHex).opacity(0.85))

                Section("Dung lượng & Bộ nhớ đệm") {
                    HStack {
                        Text("Bộ nhớ đệm khung PTB")
                        Spacer()
                        Text(ptbCacheSizeText)
                            .font(.subheadline.bold())
                            .foregroundColor(Color(hex: cameraTheme.accentHex))
                    }

                    HStack {
                        Text("Ảnh, Video & Ghi âm")
                        Spacer()
                        Text(mediaSizeText)
                            .font(.subheadline)
                            .foregroundColor(.white.opacity(0.75))
                    }

                    Button {
                        guard !isClearingCache else { return }
                        isClearingCache = true
                        HapticEngine.shared.medium()
                        Task.detached(priority: .userInitiated) {
                            let freed = SharedStore.shared.clearPTBAndTempCache()
                            let stats = SharedStore.shared.calculateStorageBreakdown()
                            await MainActor.run {
                                ptbCacheSizeText = SharedStore.formatByteSize(stats.ptbCacheBytes)
                                mediaSizeText = SharedStore.formatByteSize(stats.mediaBytes)
                                isClearingCache = false
                                let freedStr = SharedStore.formatByteSize(freed)
                                statusText = freed > 0
                                    ? "Đã dọn \(freedStr) bộ nhớ đệm khung PTB ✨"
                                    : "Bộ nhớ đệm hiện đã sạch ✨"
                            }
                        }
                    } label: {
                        HStack {
                            if isClearingCache {
                                ProgressView().padding(.trailing, 6)
                            } else {
                                Image(systemName: "trash.circle.fill")
                                    .foregroundColor(Color(hex: cameraTheme.accentHex))
                            }
                            Text("Dọn bộ nhớ đệm khung PTB")
                                .fontWeight(.semibold)
                                .foregroundColor(Color(hex: cameraTheme.accentHex))
                        }
                    }
                    .disabled(isClearingCache)

                    Text("Chỉ xóa khung PTB tải sẵn và tệp tạm, giữ nguyên 100% ảnh, video và tài khoản của bạn.")
                        .font(.caption)
                        .foregroundColor(.white.opacity(0.65))
                }
                .listRowBackground(Color(hex: cameraTheme.surfaceHex).opacity(0.85))

                Section("Thông tin") {
                    HStack {
                        Text("Tác giả")
                        Spacer()
                        Text(AppSignature.authorHandle)
                            .foregroundColor(Color(hex: cameraTheme.accentHex))
                            .fontWeight(.semibold)
                    }
                    HStack {
                        Text("Phiên bản")
                        Spacer()
                        Text("21.0.0 • \(AppSignature.editionTag)")
                            .font(.caption)
                            .foregroundColor(.white.opacity(0.7))
                    }
                    .contentShape(Rectangle())
                    .onTapGesture {
                        signatureTapCount += 1
                        if signatureTapCount >= 5 {
                            signatureTapCount = 0
                            HapticEngine.shared.heavy()
                            showEasterEggAlert = true
                        }
                    }
                }
                .listRowBackground(Color(hex: cameraTheme.surfaceHex).opacity(0.85))
            }
            .scrollContentBackground(.hidden)
            .background(
                LinearGradient(
                    colors: cameraTheme.bgHexColors.map { Color(hex: $0) },
                    startPoint: .top,
                    endPoint: .bottom
                )
                .ignoresSafeArea()
            )
            .navigationTitle("Cài đặt Gold")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Lưu") {
                        SharedStore.shared.displayName = displayName.isEmpty ? AppSignature.authorName : displayName
                        SharedStore.shared.profileBadge = profileBadge
                        SharedStore.shared.cameraTheme = cameraTheme
                        SharedStore.shared.widgetFrameMode = frameMode
                        SharedStore.shared.pinnedWidgetPostID = pinnedWidgetPostID
                        WidgetCenter.shared.reloadAllTimelines()
                        onSaved("Đã lưu cài đặt ✨")
                        dismiss()
                    }
                    .foregroundColor(Color(hex: cameraTheme.accentHex))
                    .fontWeight(.bold)
                }
            }
            .alert("✨ Dấu ấn Locket O", isPresented: $showEasterEggAlert) {
                Button("Đóng", role: .cancel) {}
            } message: {
                Text("\(AppSignature.secretMessage)\nMã chữ ký: \(AppSignature.watermarkID)")
            }
        }
        .task {
            let stats = await Task.detached(priority: .utility) {
                SharedStore.shared.calculateStorageBreakdown()
            }.value
            ptbCacheSizeText = SharedStore.formatByteSize(stats.ptbCacheBytes)
            mediaSizeText = SharedStore.formatByteSize(stats.mediaBytes)
        }
        .preferredColorScheme(.dark)
    }
}
