// ============================================================
//  Locket O — V4 Video & Swipe Edition
//  Crafted by @camtu (github.com/camt39)
//  Copyright © 2026 @camtu. All rights reserved.
// ============================================================

import SwiftUI
import PhotosUI

struct ContentView: View {
    @StateObject private var camera = CameraManager()
    @StateObject private var audio = AudioManager()
    @StateObject private var cloud = CloudSyncManager()
    @State private var posts: [LocketPost] = SharedStore.shared.loadPosts()

    // 2D Swipe Navigation State:
    // Horizontal TabView: 0 = Bạn bè (trái) | 1 = Camera & Bảng tin dọc (giữa) | 2 = Lưới ảnh (phải)
    @State private var selectedTab: Int = 1
    // Vertical Paging inside Tab 1: "camera" | post.id.uuidString | "empty_feed"
    @State private var activePageID: String? = "camera"

    @State private var selectedFriendFilterID: String? = nil
    @State private var selectedRecipientIDs: Set<String> = []

    // Gold Theme State
    @State private var accentColor: Color = Color(hex: SharedStore.shared.cameraTheme.accentHex)
    @State private var isGoldBadge: Bool = SharedStore.shared.isGoldBadgeEnabled

    // Capture & Video State
    @State private var captureMode: CaptureMode = .photo
    @State private var selectedPhotoItem: PhotosPickerItem?
    @State private var rawCapturedImage: UIImage?
    @State private var previewImage: UIImage?
    @State private var previewVideoURL: URL?
    @State private var previewVideoDuration: Double = 0
    @State private var isVideoMuted: Bool = false // Speaker toggle for video playback!

    @State private var selectedFilter: CameraFilterType = .original
    @State private var baseZoomFactor: CGFloat = 1.0

    // Photobooth State
    @State private var ptbLayout: PhotoboothLayout = .single
    @State private var ptbTheme: PhotoboothFrameTheme = .none
    @State private var ptbShots: [UIImage] = []

    // Caption & Sticker State
    @State private var captionText: String = ""
    @State private var selectedStyle: CaptionStyle = CaptionStyle.presets[0]
    @State private var selectedSticker: StickerBadge = StickerBadge.presets[0]

    // Sheets
    @State private var showSettingsSheet = false
    @State private var showFilterPTBSheet = false
    @State private var showCaptionSheet = false
    @State private var showStickerBar = false
    @State private var toastMessage: String?

    private let reactionEmojis = ["❤️", "😂", "🔥", "😍", "🥺"]

    private var isEditingCapture: Bool {
        previewImage != nil || previewVideoURL != nil
    }

    private var filteredPosts: [LocketPost] {
        guard let filterID = selectedFriendFilterID else { return posts }
        return posts.filter { $0.authorID == filterID || $0.recipientIDs.contains(filterID) }
    }

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            if isEditingCapture {
                // Full-screen Capture Editor (locks horizontal/vertical swipes so you can edit & swipe filters smoothly)
                captureEditorView
                    .transition(.opacity)
            } else {
                // 3-Tab Horizontal Swipe: [0: Bạn bè] <-> [1: Camera + Bảng tin dọc] <-> [2: Lưới ảnh]
                TabView(selection: $selectedTab) {
                    FriendsView(
                        cloud: cloud,
                        accentColor: accentColor,
                        onBackToCamera: {
                            withAnimation(.spring()) { selectedTab = 1 }
                        },
                        onToast: { msg in
                            showToast(msg)
                            posts = SharedStore.shared.loadPosts()
                        }
                    )
                    .tag(0)

                    verticalCameraAndFeedTab
                        .tag(1)

                    HistoryView(
                        posts: $posts,
                        accentColor: accentColor,
                        onBackToCamera: {
                            withAnimation(.spring()) { selectedTab = 1 }
                        },
                        onSelectPost: { postID in
                            withAnimation(.spring()) {
                                selectedTab = 1
                                activePageID = postID.uuidString
                            }
                        }
                    )
                    .tag(2)
                }
                .tabViewStyle(.page(indexDisplayMode: .never))
                .ignoresSafeArea()
            }

            // Floating Toast Banner
            if let toast = toastMessage {
                VStack {
                    Text(toast)
                        .font(.system(size: 14, weight: .semibold, design: .rounded))
                        .foregroundColor(.black)
                        .padding(.horizontal, 18)
                        .padding(.vertical, 10)
                        .background(accentColor)
                        .clipShape(Capsule())
                        .shadow(radius: 10)
                        .padding(.top, 56)
                    Spacer()
                }
                .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
        .onAppear {
            camera.checkPermissionsAndStart()
            camera.onShotCaptured = { img in
                handleCapturedShot(img)
            }
            camera.onVideoCaptured = { url, thumb, duration in
                handleCapturedVideo(url: url, thumb: thumb, duration: duration)
            }
            reloadSettings()
            posts = SharedStore.shared.loadPosts()
            Task {
                if cloud.isCloudReady {
                    await cloud.refreshAll()
                    posts = SharedStore.shared.loadPosts()
                }
            }
        }
        .onChange(of: selectedPhotoItem) { _, newItem in
            guard let newItem else { return }
            Task {
                if let data = try? await newItem.loadTransferable(type: Data.self),
                   let img = UIImage(data: data) {
                    await MainActor.run {
                        handleCapturedShot(img.fixedOrientation().croppedToSquare())
                    }
                }
            }
        }
        .sheet(isPresented: $showSettingsSheet, onDismiss: {
            reloadSettings()
        }) {
            SettingsView { msg in
                reloadSettings()
                showToast(msg)
            }
        }
        .sheet(isPresented: $showFilterPTBSheet) {
            filterAndPTBSheet
                .presentationDetents([.medium])
                .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $showCaptionSheet) {
            captionPickerSheet
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
        }
    }

    private func reloadSettings() {
        accentColor = Color(hex: SharedStore.shared.cameraTheme.accentHex)
        isGoldBadge = SharedStore.shared.isGoldBadgeEnabled
    }

    // MARK: - TAB 1: VERTICAL PAGING (Camera <-> Full-screen Feed)
    private var verticalCameraAndFeedTab: some View {
        ScrollView(.vertical, showsIndicators: false) {
            LazyVStack(spacing: 0) {
                cameraPage
                    .containerRelativeFrame([.horizontal, .vertical])
                    .id("camera")

                if filteredPosts.isEmpty {
                    emptyFeedPage
                        .containerRelativeFrame([.horizontal, .vertical])
                        .id("empty_feed")
                } else {
                    ForEach(filteredPosts) { post in
                        feedPostPage(post)
                            .containerRelativeFrame([.horizontal, .vertical])
                            .id(post.id.uuidString)
                    }
                }
            }
            .scrollTargetLayout()
        }
        .scrollTargetBehavior(.paging)
        .scrollPosition(id: $activePageID)
        .ignoresSafeArea(edges: .bottom)
    }

    // MARK: - PAGE 0: LIVE CAMERA SCREEN
    private var cameraPage: some View {
        VStack(spacing: 12) {
            topBar

            Spacer(minLength: 2)

            liveCameraViewfinder

            if ptbLayout != .single {
                ptbProgressBar
            } else {
                // Quick Photo / Video mode switch (Locket style)
                HStack(spacing: 6) {
                    ForEach(CaptureMode.allCases) { mode in
                        Button {
                            withAnimation(.easeInOut(duration: 0.18)) {
                                captureMode = mode
                            }
                        } label: {
                            Text(mode.rawValue)
                                .font(.system(size: 13, weight: .bold, design: .rounded))
                                .foregroundColor(captureMode == mode ? .black : .white.opacity(0.75))
                                .padding(.horizontal, 14)
                                .padding(.vertical, 6)
                                .background(captureMode == mode ? accentColor : Color.white.opacity(0.12))
                                .clipShape(Capsule())
                        }
                    }
                }
            }

            Spacer(minLength: 2)

            cameraBottomControls

            swipeUpHistoryHint
        }
        .padding(.horizontal, 16)
        .padding(.top, 52)
        .padding(.bottom, 26)
    }

    // MARK: - EMPTY FEED PAGE (So swiping UP always gives instant visual feedback!)
    private var emptyFeedPage: some View {
        VStack(spacing: 16) {
            HStack {
                Button {
                    withAnimation(.spring()) { activePageID = "camera" }
                } label: {
                    Image(systemName: "chevron.up")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(.white)
                        .frame(width: 42, height: 42)
                        .background(Color.white.opacity(0.14))
                        .clipShape(Circle())
                }
                Spacer()
                Text("Bảng tin Locket O")
                    .font(.system(size: 15, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                Spacer()
                Color.clear.frame(width: 42, height: 42)
            }
            .padding(.top, 52)

            Spacer()

            Image(systemName: "sparkles")
                .font(.system(size: 46))
                .foregroundColor(accentColor)
            Text("Chưa có ảnh hay video nào")
                .font(.system(size: 19, weight: .bold, design: .rounded))
                .foregroundColor(.white)
            Text("Vuốt xuống để quay lại Camera chụp tấm đầu tiên hoặc quay video gửi lên Widget!")
                .font(.system(size: 14, design: .rounded))
                .foregroundColor(.gray)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)

            Button {
                withAnimation(.spring()) { activePageID = "camera" }
            } label: {
                Text("Về Camera")
                    .font(.system(size: 15, weight: .bold, design: .rounded))
                    .foregroundColor(.black)
                    .padding(.horizontal, 24)
                    .padding(.vertical, 12)
                    .background(accentColor)
                    .clipShape(Capsule())
            }
            .padding(.top, 6)

            Spacer()
        }
        .padding(.horizontal, 16)
    }

    // MARK: - FULL-SCREEN CAPTURE EDITOR (Photo OR Recorded Video)
    private var captureEditorView: some View {
        VStack(spacing: 12) {
            HStack {
                Text(previewVideoURL != nil ? "Xem lại Video" : "Gửi đến...")
                    .font(.system(size: 17, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                Spacer()
                if previewVideoURL != nil {
                    Text(String(format: "%.1fs", previewVideoDuration))
                        .font(.system(size: 13, weight: .bold, design: .monospaced))
                        .foregroundColor(.black)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(accentColor)
                        .clipShape(Capsule())
                }
            }
            .padding(.top, 52)

            Spacer(minLength: 2)

            // Square Preview Card (Video Loop OR Photo)
            GeometryReader { geo in
                let side = geo.size.width
                ZStack {
                    if let vidURL = previewVideoURL {
                        VideoLoopPlayerView(url: vidURL, isMuted: isVideoMuted, isPlaying: true)
                            .frame(width: side, height: side)
                            .clipped()

                        // Speaker button on Video Preview!
                        VStack {
                            HStack {
                                Button {
                                    isVideoMuted.toggle()
                                    showToast(isVideoMuted ? "Đã tắt tiếng Video 🔇" : "Đã bật tiếng Video 🔊")
                                } label: {
                                    Image(systemName: isVideoMuted ? "speaker.slash.fill" : "speaker.wave.2.fill")
                                        .font(.system(size: 16, weight: .bold))
                                        .foregroundColor(isVideoMuted ? .white : .black)
                                        .frame(width: 40, height: 40)
                                        .background(isVideoMuted ? Color.black.opacity(0.6) : accentColor)
                                        .clipShape(Circle())
                                }
                                .padding(16)
                                Spacer()
                            }
                            Spacer()
                        }
                    } else if let image = previewImage {
                        Image(uiImage: image)
                            .resizable()
                            .scaledToFill()
                            .frame(width: side, height: side)
                            .clipped()
                            .gesture(
                                DragGesture(minimumDistance: 30)
                                    .onEnded { value in
                                        if abs(value.translation.width) > abs(value.translation.height) {
                                            cycleFilter(forward: value.translation.width < 0)
                                        }
                                    }
                            )
                    }

                    if !selectedSticker.emoji.isEmpty {
                        VStack {
                            HStack {
                                Spacer()
                                Text(selectedSticker.emoji)
                                    .font(.system(size: 46))
                                    .shadow(radius: 6)
                                    .padding(18)
                            }
                            Spacer()
                        }
                    }

                    // Voice Preview button (for photo voice caption)
                    if previewVideoURL == nil, let recURL = audio.recordedURL, !audio.isRecording {
                        VStack {
                            HStack {
                                Button {
                                    audio.play(url: recURL)
                                } label: {
                                    HStack(spacing: 5) {
                                        Image(systemName: audio.isPlaying ? "speaker.wave.3.fill" : "play.fill")
                                        Text(String(format: "%.0fs", max(1, audio.recordedDuration)))
                                    }
                                    .font(.system(size: 12, weight: .bold, design: .rounded))
                                    .foregroundColor(.black)
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 7)
                                    .background(accentColor)
                                    .clipShape(Capsule())
                                }
                                .padding(16)
                                Spacer()
                            }
                            Spacer()
                        }
                    }

                    // Caption Field Overlay
                    VStack {
                        Spacer()
                        HStack(spacing: 6) {
                            if audio.recordedURL != nil {
                                Image(systemName: "waveform")
                                    .foregroundColor(Color(hex: selectedStyle.textHexColor))
                            }
                            if !selectedStyle.emoji.isEmpty {
                                Text(selectedStyle.emoji)
                                    .font(.system(size: 16))
                            }
                            TextField("Thêm tin nhắn...", text: $captionText)
                                .font(.system(size: 15, weight: .semibold, design: .rounded))
                                .foregroundColor(Color(hex: selectedStyle.textHexColor))
                                .multilineTextAlignment(.center)
                                .submitLabel(.done)
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 10)
                        .background(
                            LinearGradient(
                                colors: selectedStyle.bgHexColors.map { Color(hex: $0) },
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .clipShape(Capsule())
                        .padding(.horizontal, 22)
                        .padding(.bottom, 16)
                    }
                }
                .frame(width: side, height: side)
                .clipShape(RoundedRectangle(cornerRadius: 46, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 46, style: .continuous)
                        .stroke(Color.white.opacity(0.16), lineWidth: 1.5)
                )
            }
            .aspectRatio(1, contentMode: .fit)

            editingQuickBar
            recipientPickerBar

            Spacer(minLength: 2)

            // Editor Bottom Controls: Cancel | Send | Save
            HStack {
                Button {
                    resetEditor()
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 22, weight: .bold))
                        .foregroundColor(.white)
                        .frame(width: 56, height: 56)
                        .background(Color.white.opacity(0.14))
                        .clipShape(Circle())
                }

                Spacer()

                Button {
                    postCurrentCapture()
                } label: {
                    Image(systemName: "paperplane.fill")
                        .font(.system(size: 28, weight: .bold))
                        .foregroundColor(.black)
                        .frame(width: 78, height: 78)
                        .background(accentColor)
                        .clipShape(Circle())
                        .shadow(color: accentColor.opacity(0.45), radius: 12)
                }

                Spacer()

                Button {
                    saveCurrentCaptureToPhotos()
                } label: {
                    Image(systemName: "arrow.down.to.line")
                        .font(.system(size: 22, weight: .bold))
                        .foregroundColor(.white)
                        .frame(width: 56, height: 56)
                        .background(Color.white.opacity(0.14))
                        .clipShape(Circle())
                }
            }
            .padding(.horizontal, 14)
            .padding(.bottom, 28)
        }
        .padding(.horizontal, 16)
    }

    // MARK: - PAGE 1..N: FULL-SCREEN FEED POST (With Video Playback + Speaker Icon!)
    @ViewBuilder
    private func feedPostPage(_ post: LocketPost) -> some View {
        let isThisPageVisible = (selectedTab == 1 && activePageID == post.id.uuidString)

        VStack(spacing: 14) {
            HStack {
                Button {
                    withAnimation(.spring()) { activePageID = "camera" }
                } label: {
                    Image(systemName: "chevron.up")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(.white)
                        .frame(width: 42, height: 42)
                        .background(Color.white.opacity(0.14))
                        .clipShape(Circle())
                }

                Spacer()

                Menu {
                    Button("Tất cả bạn bè") { selectedFriendFilterID = nil }
                    ForEach(cloud.friends) { f in
                        Button("\(f.avatarEmoji) \(f.displayName)") {
                            selectedFriendFilterID = f.id
                        }
                    }
                } label: {
                    HStack(spacing: 6) {
                        Text(selectedFriendName)
                            .font(.system(size: 15, weight: .bold, design: .rounded))
                        Image(systemName: "chevron.down")
                            .font(.system(size: 11, weight: .bold))
                    }
                    .foregroundColor(.white)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    .background(Color.white.opacity(0.14))
                    .clipShape(Capsule())
                }

                Spacer()

                Button {
                    withAnimation(.spring()) { selectedTab = 2 }
                } label: {
                    Image(systemName: "square.grid.2x2.fill")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundColor(.white)
                        .frame(width: 42, height: 42)
                        .background(Color.white.opacity(0.14))
                        .clipShape(Circle())
                }
            }
            .padding(.top, 52)

            Spacer(minLength: 4)

            // Post Square Card (Video Player OR Image)
            GeometryReader { geo in
                let side = geo.size.width
                ZStack {
                    if let vidName = post.videoFileName {
                        let vidURL = SharedStore.shared.videoURL(fileName: vidName)
                        VideoLoopPlayerView(
                            url: vidURL,
                            isMuted: isVideoMuted,
                            isPlaying: isThisPageVisible
                        )
                        .frame(width: side, height: side)
                        .clipped()

                        // SPEAKER ICON ON VIDEO POST!
                        VStack {
                            HStack {
                                Button {
                                    isVideoMuted.toggle()
                                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                                } label: {
                                    Image(systemName: isVideoMuted ? "speaker.slash.fill" : "speaker.wave.2.fill")
                                        .font(.system(size: 16, weight: .bold))
                                        .foregroundColor(isVideoMuted ? .white : .black)
                                        .frame(width: 40, height: 40)
                                        .background(isVideoMuted ? Color.black.opacity(0.6) : accentColor)
                                        .clipShape(Circle())
                                }
                                .padding(16)
                                Spacer()
                            }
                            Spacer()
                        }
                    } else if let img = SharedStore.shared.loadImage(fileName: post.imageFileName) {
                        Image(uiImage: img)
                            .resizable()
                            .scaledToFill()
                            .frame(width: side, height: side)
                            .clipped()
                    } else {
                        Color(hex: "#1C1C1E")
                            .frame(width: side, height: side)
                    }

                    if let sticker = post.stickerEmoji, !sticker.isEmpty {
                        VStack {
                            HStack {
                                Spacer()
                                Text(sticker)
                                    .font(.system(size: 44))
                                    .padding(18)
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
                                HStack(spacing: 8) {
                                    Image(systemName: (audio.isPlaying && audio.playingPostID == post.id) ? "speaker.wave.3.fill" : "speaker.wave.2.fill")
                                        .font(.system(size: 14, weight: .bold))
                                        .foregroundColor(Color(hex: post.captionStyle.textHexColor))
                                    CaptionPillView(
                                        text: post.caption,
                                        style: post.captionStyle,
                                        hasVoice: true,
                                        voiceDuration: post.voiceDuration
                                    )
                                }
                            }
                            .padding(.bottom, 18)
                            .padding(.horizontal, 16)
                        } else {
                            CaptionPillView(text: post.caption, style: post.captionStyle)
                                .padding(.bottom, 18)
                                .padding(.horizontal, 16)
                        }
                    }
                }
                .frame(width: side, height: side)
                .clipShape(RoundedRectangle(cornerRadius: 46, style: .continuous))
            }
            .aspectRatio(1, contentMode: .fit)

            HStack(spacing: 8) {
                Text(post.authorName)
                    .font(.system(size: 15, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                Text("•")
                    .foregroundColor(.gray)
                Text(post.createdAt, style: .relative)
                    .font(.system(size: 14, design: .rounded))
                    .foregroundColor(.gray)
            }

            HStack(spacing: 10) {
                ForEach(reactionEmojis, id: \.self) { emoji in
                    let count = post.reactions[emoji] ?? 0
                    Button {
                        UIImpactFeedbackGenerator(style: .light).impactOccurred()
                        SharedStore.shared.addReaction(emoji: emoji, to: post.id)
                        posts = SharedStore.shared.loadPosts()
                        if let updated = posts.first(where: { $0.id == post.id }) {
                            Task { await cloud.syncReaction(postID: post.id, reactions: updated.reactions) }
                        }
                    } label: {
                        HStack(spacing: 4) {
                            Text(emoji).font(.system(size: 18))
                            if count > 0 {
                                Text("\(count)")
                                    .font(.system(size: 12, weight: .bold, design: .rounded))
                                    .foregroundColor(.white)
                            }
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(Color.white.opacity(count > 0 ? 0.24 : 0.12))
                        .clipShape(Capsule())
                    }
                }
            }

            Spacer(minLength: 4)

            HStack {
                Button {
                    withAnimation(.spring()) { selectedTab = 2 }
                } label: {
                    Image(systemName: "square.grid.3x3.fill")
                        .font(.system(size: 20))
                        .foregroundColor(.white)
                        .frame(width: 48, height: 48)
                        .background(Color.white.opacity(0.14))
                        .clipShape(Circle())
                }

                Spacer()

                Button {
                    withAnimation(.spring()) { activePageID = "camera" }
                } label: {
                    ZStack {
                        Circle()
                            .stroke(accentColor, lineWidth: 3.5)
                            .frame(width: 58, height: 58)
                        Circle()
                            .fill(Color.white)
                            .frame(width: 46, height: 46)
                    }
                }

                Spacer()

                Menu {
                    Button {
                        SharedStore.shared.pinToWidget(post)
                        posts = SharedStore.shared.loadPosts()
                        showToast("Đã ghim lên Widget ✨")
                    } label: {
                        Label("Đặt làm ảnh Widget", systemImage: "pin.fill")
                    }

                    Button {
                        if let vidName = post.videoFileName {
                            let url = SharedStore.shared.videoURL(fileName: vidName)
                            UISaveVideoAtPathToSavedPhotosAlbum(url.path, nil, nil, nil)
                            showToast("Đã lưu Video vào Thư viện 🎬")
                        } else if let img = SharedStore.shared.loadImage(fileName: post.imageFileName) {
                            UIImageWriteToSavedPhotosAlbum(img, nil, nil, nil)
                            showToast("Đã lưu ảnh về máy 📸")
                        }
                    } label: {
                        Label("Lưu vào Thư viện", systemImage: "arrow.down.to.line")
                    }

                    Button(role: .destructive) {
                        SharedStore.shared.deletePost(post)
                        posts = SharedStore.shared.loadPosts()
                        if posts.isEmpty {
                            activePageID = "camera"
                        }
                    } label: {
                        Label("Xóa bài này", systemImage: "trash")
                    }
                } label: {
                    Image(systemName: "ellipsis")
                        .font(.system(size: 20, weight: .bold))
                        .foregroundColor(.white)
                        .frame(width: 48, height: 48)
                        .background(Color.white.opacity(0.14))
                        .clipShape(Circle())
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 26)
        }
        .padding(.horizontal, 16)
    }

    private var selectedFriendName: String {
        if let fid = selectedFriendFilterID,
           let f = cloud.friends.first(where: { $0.id == fid }) {
            return "\(f.avatarEmoji) \(f.displayName)"
        }
        return "Tất cả bạn bè"
    }

    // MARK: - Top Bar (Synced with Horizontal Swipe Tabs!)
    private var topBar: some View {
        HStack {
            Button {
                showSettingsSheet = true
            } label: {
                ZStack {
                    Circle()
                        .fill(Color.white.opacity(0.14))
                        .frame(width: 42, height: 42)
                    Text(String(SharedStore.shared.displayName.prefix(1)).uppercased())
                        .font(.system(size: 17, weight: .bold, design: .rounded))
                        .foregroundColor(.white)
                }
                .overlay(
                    Circle()
                        .stroke(isGoldBadge ? accentColor : Color.clear, lineWidth: 2)
                )
            }

            Spacer()

            // Tap or Swipe Right to open Friends Tab (Tab 0)
            Button {
                withAnimation(.spring()) { selectedTab = 0 }
            } label: {
                HStack(spacing: 6) {
                    if isGoldBadge {
                        Image(systemName: "crown.fill")
                            .font(.system(size: 12))
                            .foregroundColor(accentColor)
                    } else {
                        Image(systemName: "person.2.fill")
                            .font(.system(size: 13))
                    }
                    Text(cloud.friends.isEmpty ? "Bạn bè" : "\(cloud.friends.count) Bạn bè")
                        .font(.system(size: 15, weight: .bold, design: .rounded))
                    if !cloud.incomingRequests.isEmpty {
                        Text("\(cloud.incomingRequests.count)")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundColor(.white)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color.red)
                            .clipShape(Capsule())
                    }
                }
                .foregroundColor(.white)
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .background(Color.white.opacity(0.14))
                .clipShape(Capsule())
            }

            Spacer()

            // Tap or Swipe Left to open Grid Tab (Tab 2)
            Button {
                withAnimation(.spring()) { selectedTab = 2 }
            } label: {
                ZStack(alignment: .topTrailing) {
                    Image(systemName: "square.grid.2x2.fill")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundColor(.white)
                        .frame(width: 42, height: 42)
                        .background(Color.white.opacity(0.14))
                        .clipShape(Circle())
                    if !posts.isEmpty {
                        Text("\(posts.count)")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundColor(.black)
                            .padding(.horizontal, 5)
                            .padding(.vertical, 2)
                            .background(accentColor)
                            .clipShape(Capsule())
                            .offset(x: 4, y: -4)
                    }
                }
            }
        }
    }

    // MARK: - Live Camera Viewfinder (NO useless speaker icon here!)
    private var liveCameraViewfinder: some View {
        GeometryReader { geo in
            let side = geo.size.width
            ZStack {
                if camera.isAuthorized {
                    CameraPreviewView(session: camera.session)
                        .frame(width: side, height: side)
                        .onTapGesture(count: 2) {
                            UIImpactFeedbackGenerator(style: .light).impactOccurred()
                            camera.flipCamera()
                        }
                        .gesture(
                            MagnificationGesture()
                                .onChanged { value in
                                    camera.setZoom(baseZoomFactor * value)
                                }
                                .onEnded { _ in
                                    baseZoomFactor = camera.zoomFactor
                                }
                        )
                } else {
                    VStack(spacing: 10) {
                        Image(systemName: "camera.fill")
                            .font(.system(size: 36))
                            .foregroundColor(.gray)
                        Text(camera.errorMessage ?? "Đang khởi động camera...")
                            .font(.system(size: 14, design: .rounded))
                            .foregroundColor(.gray)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal)
                    }
                    .frame(width: side, height: side)
                    .background(Color(hex: "#161618"))
                }

                // Clean Camera HUD: Flash & Mic (top-left), Recording timer (top-center), Zoom (bottom-center), Filter/PTB (bottom-right)
                VStack {
                    HStack(alignment: .top) {
                        VStack(spacing: 10) {
                            Button {
                                camera.isFlashOn.toggle()
                            } label: {
                                Image(systemName: camera.isFlashOn ? "bolt.fill" : "bolt.slash.fill")
                                    .font(.system(size: 16, weight: .semibold))
                                    .foregroundColor(camera.isFlashOn ? accentColor : .white)
                                    .frame(width: 38, height: 38)
                                    .background(Color.black.opacity(0.48))
                                    .clipShape(Circle())
                            }

                            Button {
                                camera.isMicEnabled.toggle()
                                showToast(camera.isMicEnabled ? "Mic quay video: Bật 🎙️" : "Mic quay video: Tắt 🔇")
                            } label: {
                                Image(systemName: camera.isMicEnabled ? "mic.fill" : "mic.slash.fill")
                                    .font(.system(size: 15, weight: .semibold))
                                    .foregroundColor(camera.isMicEnabled ? .white : .red)
                                    .frame(width: 38, height: 38)
                                    .background(Color.black.opacity(0.48))
                                    .clipShape(Circle())
                            }
                        }

                        Spacer()

                        if camera.isRecordingVideo {
                            HStack(spacing: 6) {
                                Circle()
                                    .fill(Color.red)
                                    .frame(width: 8, height: 8)
                                Text(String(format: "00:%02d", Int(camera.recordingSeconds)))
                                    .font(.system(size: 13, weight: .bold, design: .monospaced))
                                    .foregroundColor(.white)
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(Color.black.opacity(0.65))
                            .clipShape(Capsule())
                        } else if selectedFilter != .original || ptbLayout != .single || ptbTheme != .none {
                            Text(ptbLayout != .single ? "PTB \(ptbLayout.rawValue)" : selectedFilter.rawValue)
                                .font(.system(size: 11, weight: .bold, design: .rounded))
                                .foregroundColor(.black)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 5)
                                .background(accentColor)
                                .clipShape(Capsule())
                        }
                    }
                    .padding(16)

                    Spacer()

                    HStack {
                        Color.clear.frame(width: 36, height: 36)

                        Spacer()

                        Button {
                            camera.cycleZoom()
                            baseZoomFactor = camera.zoomFactor
                        } label: {
                            Text(String(format: "%.1fx", camera.zoomFactor))
                                .font(.system(size: 13, weight: .bold, design: .rounded))
                                .foregroundColor(.white)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 6)
                                .background(Color.black.opacity(0.55))
                                .clipShape(Capsule())
                        }

                        Spacer()

                        Button {
                            showFilterPTBSheet = true
                        } label: {
                            Image(systemName: "face.smiling.inverse")
                                .font(.system(size: 17, weight: .semibold))
                                .foregroundColor((selectedFilter != .original || ptbLayout != .single) ? accentColor : .white)
                                .frame(width: 36, height: 36)
                                .background(Color.black.opacity(0.55))
                                .clipShape(Circle())
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.bottom, 14)
                }
            }
            .frame(width: side, height: side)
            .clipShape(RoundedRectangle(cornerRadius: 46, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 46, style: .continuous)
                    .stroke(camera.isRecordingVideo ? Color.red : Color.white.opacity(0.14), lineWidth: camera.isRecordingVideo ? 3 : 1.5)
            )
        }
        .aspectRatio(1, contentMode: .fit)
    }

    // MARK: - Camera Bottom Controls (Tap = Photo, Tap in Video Mode or Long-Press = Record Video!)
    private var cameraBottomControls: some View {
        HStack {
            PhotosPicker(selection: $selectedPhotoItem, matching: .images) {
                Image(systemName: "photo.on.rectangle.angled")
                    .font(.system(size: 22, weight: .semibold))
                    .foregroundColor(.white)
                    .frame(width: 56, height: 56)
                    .background(Color.white.opacity(0.14))
                    .clipShape(Circle())
            }
            .disabled(camera.isRecordingVideo)

            Spacer()

            // Shutter Button with Live Video Progress Ring
            ZStack {
                Circle()
                    .stroke(camera.isRecordingVideo ? Color.red.opacity(0.35) : accentColor, lineWidth: 5)
                    .frame(width: 86, height: 86)

                if camera.isRecordingVideo {
                    Circle()
                        .trim(from: 0, to: CGFloat(camera.recordingSeconds / camera.maxVideoDuration))
                        .stroke(Color.red, style: StrokeStyle(lineWidth: 5, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                        .frame(width: 86, height: 86)
                        .animation(.linear(duration: 0.1), value: camera.recordingSeconds)
                }

                if camera.isRecordingVideo {
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(Color.red)
                        .frame(width: 34, height: 34)
                } else {
                    Circle()
                        .fill(captureMode == .video ? Color.red : Color.white)
                        .frame(width: 68, height: 68)
                }
            }
            .onTapGesture {
                UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                if camera.isRecordingVideo {
                    camera.stopRecordingVideo()
                } else if captureMode == .video {
                    camera.startRecordingVideo()
                } else {
                    camera.capturePhoto()
                }
            }
            .onLongPressGesture(minimumDuration: 0.35, pressing: { pressing in
                if pressing && !camera.isRecordingVideo && ptbLayout == .single {
                    UIImpactFeedbackGenerator(style: .heavy).impactOccurred()
                    camera.startRecordingVideo()
                } else if !pressing && camera.isRecordingVideo && captureMode == .photo {
                    camera.stopRecordingVideo()
                }
            }, perform: {})

            Spacer()

            Button {
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                camera.flipCamera()
            } label: {
                Image(systemName: "arrow.triangle.2.circlepath.camera.fill")
                    .font(.system(size: 22, weight: .semibold))
                    .foregroundColor(.white)
                    .frame(width: 56, height: 56)
                    .background(Color.white.opacity(0.14))
                    .clipShape(Circle())
            }
            .disabled(camera.isRecordingVideo)
        }
        .padding(.horizontal, 14)
    }

    private var swipeUpHistoryHint: some View {
        Button {
            withAnimation(.spring()) {
                activePageID = filteredPosts.first?.id.uuidString ?? "empty_feed"
            }
        } label: {
            VStack(spacing: 2) {
                Text(filteredPosts.isEmpty ? "Vuốt lên xem bảng tin" : "Lịch sử (\(filteredPosts.count)) • Vuốt lên")
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                    .foregroundColor(.white.opacity(0.85))
                Image(systemName: "chevron.down")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(.white.opacity(0.6))
            }
            .padding(.top, 2)
        }
    }

    private var recipientPickerBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                Button {
                    selectedRecipientIDs.removeAll()
                } label: {
                    Text("Tất cả (\(cloud.friends.count))")
                        .font(.system(size: 12, weight: .bold, design: .rounded))
                        .foregroundColor(selectedRecipientIDs.isEmpty ? .black : .white)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(selectedRecipientIDs.isEmpty ? accentColor : Color.white.opacity(0.14))
                        .clipShape(Capsule())
                }

                ForEach(cloud.friends) { friend in
                    let isSelected = selectedRecipientIDs.contains(friend.id)
                    Button {
                        if isSelected {
                            selectedRecipientIDs.remove(friend.id)
                        } else {
                            selectedRecipientIDs.insert(friend.id)
                        }
                    } label: {
                        HStack(spacing: 4) {
                            Text(friend.avatarEmoji)
                            Text(friend.displayName)
                                .font(.system(size: 12, weight: .semibold, design: .rounded))
                        }
                        .foregroundColor(isSelected ? .black : .white)
                        .padding(.horizontal, 11)
                        .padding(.vertical, 6)
                        .background(isSelected ? accentColor : Color.white.opacity(0.14))
                        .clipShape(Capsule())
                    }
                }
            }
            .padding(.horizontal, 2)
        }
    }

    private var ptbProgressBar: some View {
        HStack(spacing: 10) {
            Text("Photobooth \(ptbShots.count)/\(ptbLayout.shotCount)")
                .font(.system(size: 13, weight: .bold, design: .rounded))
                .foregroundColor(accentColor)
            if !ptbShots.isEmpty {
                Button("Chụp lại") { ptbShots.removeAll() }
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(.white.opacity(0.8))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(Color.white.opacity(0.15))
                    .clipShape(Capsule())
            }
        }
    }

    private var editingQuickBar: some View {
        VStack(spacing: 8) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    Button {
                        showCaptionSheet = true
                    } label: {
                        Label("Chú thích", systemImage: "text.bubble.fill")
                            .font(.system(size: 13, weight: .semibold, design: .rounded))
                            .foregroundColor(.black)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 7)
                            .background(accentColor)
                            .clipShape(Capsule())
                    }

                    if previewVideoURL == nil {
                        Button {
                            audio.toggleRecording()
                        } label: {
                            Label(
                                audio.isRecording ? String(format: "Dừng %.0fs", audio.recordedDuration) : (audio.recordedURL != nil ? "Ghi lại" : "Ghi âm"),
                                systemImage: audio.isRecording ? "stop.circle.fill" : "mic.fill"
                            )
                            .font(.system(size: 13, weight: .semibold, design: .rounded))
                            .foregroundColor(.white)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 7)
                            .background(audio.isRecording ? Color.red : Color.white.opacity(0.16))
                            .clipShape(Capsule())
                        }
                    }

                    Button {
                        withAnimation { showStickerBar.toggle() }
                    } label: {
                        Label("Nhãn dán", systemImage: "face.smiling")
                            .font(.system(size: 13, weight: .semibold, design: .rounded))
                            .foregroundColor(.white)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 7)
                            .background(showStickerBar ? Color.white.opacity(0.3) : Color.white.opacity(0.16))
                            .clipShape(Capsule())
                    }

                    if previewVideoURL == nil {
                        Button {
                            showFilterPTBSheet = true
                        } label: {
                            Label(selectedFilter.rawValue, systemImage: "camera.filters")
                                .font(.system(size: 13, weight: .semibold, design: .rounded))
                                .foregroundColor(.white)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 7)
                                .background(Color.white.opacity(0.16))
                                .clipShape(Capsule())
                        }
                    }
                }
            }

            if showStickerBar {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 10) {
                        ForEach(StickerBadge.presets) { sticker in
                            Button {
                                selectedSticker = sticker
                            } label: {
                                Text(sticker.emoji.isEmpty ? "✕" : sticker.emoji)
                                    .font(.system(size: 22))
                                    .frame(width: 38, height: 38)
                                    .background(selectedSticker.id == sticker.id ? accentColor.opacity(0.35) : Color.white.opacity(0.12))
                                    .clipShape(Circle())
                            }
                        }
                    }
                }
            }
        }
    }

    // MARK: - Filter & PTB Sheet
    private var filterAndPTBSheet: some View {
        NavigationView {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    Text("🎞️ Bộ lọc màu")
                        .font(.headline)
                        .foregroundColor(.white)

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 12) {
                            ForEach(CameraFilterType.allCases) { filter in
                                Button {
                                    selectedFilter = filter
                                    if let raw = rawCapturedImage {
                                        previewImage = FilterEngine.shared.apply(filter: filter, to: raw)
                                    }
                                } label: {
                                    VStack(spacing: 6) {
                                        Circle()
                                            .fill(
                                                LinearGradient(
                                                    colors: filter.previewColors.map { Color(hex: $0) },
                                                    startPoint: .topLeading,
                                                    endPoint: .bottomTrailing
                                                )
                                            )
                                            .frame(width: 54, height: 54)
                                            .overlay(
                                                Circle()
                                                    .stroke(selectedFilter == filter ? accentColor : Color.white.opacity(0.2), lineWidth: selectedFilter == filter ? 3 : 1)
                                            )
                                        Text(filter.rawValue)
                                            .font(.system(size: 11, weight: .semibold, design: .rounded))
                                            .foregroundColor(selectedFilter == filter ? accentColor : .white)
                                    }
                                }
                            }
                        }
                    }

                    Divider()

                    Text("📸 Photobooth Cục Bộ")
                        .font(.headline)
                        .foregroundColor(.white)

                    Picker("Số ảnh", selection: $ptbLayout) {
                        ForEach(PhotoboothLayout.allCases) { layout in
                            Text(layout.rawValue).tag(layout)
                        }
                    }
                    .pickerStyle(.segmented)
                    .onChange(of: ptbLayout) { _, _ in
                        ptbShots.removeAll()
                        if ptbLayout != .single {
                            captureMode = .photo
                            if ptbTheme == .none { ptbTheme = .classicWhite }
                        }
                    }

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 10) {
                            ForEach(PhotoboothFrameTheme.allCases) { theme in
                                Button {
                                    ptbTheme = theme
                                } label: {
                                    Text(theme.rawValue)
                                        .font(.system(size: 13, weight: .semibold, design: .rounded))
                                        .foregroundColor(ptbTheme == theme ? .black : .white)
                                        .padding(.horizontal, 14)
                                        .padding(.vertical, 8)
                                        .background(ptbTheme == theme ? accentColor : Color.white.opacity(0.14))
                                        .clipShape(Capsule())
                                }
                            }
                        }
                    }
                }
                .padding()
            }
            .background(Color.black.ignoresSafeArea())
            .navigationTitle("Tạo diện mạo")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Xong") { showFilterPTBSheet = false }
                        .foregroundColor(accentColor)
                        .fontWeight(.bold)
                }
            }
        }
        .preferredColorScheme(.dark)
    }

    // MARK: - Categorized Caption Sheet
    private var captionPickerSheet: some View {
        NavigationView {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    ForEach(CaptionStyle.sections, id: \.self) { sec in
                        let items = CaptionStyle.presets.filter { $0.section == sec }
                        if !items.isEmpty {
                            VStack(alignment: .leading, spacing: 10) {
                                Text(sec)
                                    .font(.system(size: 15, weight: .bold, design: .rounded))
                                    .foregroundColor(.white)

                                LazyVGrid(columns: [GridItem(.adaptive(minimum: 145), spacing: 10)], spacing: 10) {
                                    ForEach(items) { style in
                                        Button {
                                            selectedStyle = style
                                            if style.id == "time_now" {
                                                let fmt = DateFormatter()
                                                fmt.dateFormat = "HH:mm"
                                                captionText = fmt.string(from: Date())
                                            } else if style.id == "locket_count" {
                                                captionText = "Locket thứ \(posts.count + 1) 📸"
                                            } else if !style.defaultText.isEmpty {
                                                captionText = style.defaultText
                                            }
                                            showCaptionSheet = false
                                        } label: {
                                            CaptionPillView(
                                                text: style.defaultText.isEmpty ? style.name : style.defaultText,
                                                style: style,
                                                fontSize: 12
                                            )
                                            .frame(maxWidth: .infinity)
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
                .padding()
            }
            .background(Color.black.ignoresSafeArea())
            .navigationTitle("Chú thích CamTu")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Đóng") { showCaptionSheet = false }
                        .foregroundColor(accentColor)
                }
            }
        }
        .preferredColorScheme(.dark)
    }

    // MARK: - Helper Actions
    private func cycleFilter(forward: Bool) {
        let all = CameraFilterType.allCases
        guard let idx = all.firstIndex(of: selectedFilter), let raw = rawCapturedImage else { return }
        let nextIdx = forward ? (idx + 1) % all.count : (idx - 1 + all.count) % all.count
        selectedFilter = all[nextIdx]
        previewImage = FilterEngine.shared.apply(filter: selectedFilter, to: raw)
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        showToast("Màu: \(selectedFilter.rawValue)")
    }

    private func handleCapturedShot(_ image: UIImage) {
        let filtered = FilterEngine.shared.apply(filter: selectedFilter, to: image)
        if ptbLayout == .single && ptbTheme == .none {
            rawCapturedImage = image
            previewImage = filtered
            previewVideoURL = nil
        } else {
            ptbShots.append(filtered)
            if ptbShots.count >= ptbLayout.shotCount {
                let composed = FilterEngine.shared.composePhotobooth(
                    shots: ptbShots,
                    layout: ptbLayout,
                    theme: ptbTheme
                )
                rawCapturedImage = composed
                previewImage = composed
                previewVideoURL = nil
                ptbShots.removeAll()
                showToast("Đã ghép xong Photobooth! 📸")
            } else {
                showToast("Đã chụp \(ptbShots.count)/\(ptbLayout.shotCount) ảnh")
            }
        }
    }

    private func handleCapturedVideo(url: URL, thumb: UIImage, duration: Double) {
        rawCapturedImage = thumb
        previewImage = thumb
        previewVideoURL = url
        previewVideoDuration = duration
        isVideoMuted = false
    }

    private func postCurrentCapture() {
        guard let img = previewImage else { return }
        audio.stopRecording()
        UIImpactFeedbackGenerator(style: .heavy).impactOccurred()

        let recipients = Array(selectedRecipientIDs)
        if let added = SharedStore.shared.addPost(
            image: img,
            tempVideoURL: previewVideoURL,
            videoDuration: previewVideoDuration,
            caption: captionText,
            style: selectedStyle,
            tempAudioURL: audio.recordedURL,
            voiceDuration: audio.recordedDuration,
            stickerEmoji: selectedSticker.emoji,
            filterName: selectedFilter == .original ? nil : selectedFilter.rawValue,
            recipientIDs: recipients
        ) {
            posts = SharedStore.shared.loadPosts()
            let imageCopy = img
            if cloud.isCloudReady {
                Task { await cloud.uploadPostToCloud(post: added, image: imageCopy) }
            }
            resetEditor()
            showToast(added.isVideo ? "Đã đăng Video lên Bảng tin & Widget! 🎬" : "Đã gửi lên Widget! 💛")
        }
    }

    private func saveCurrentCaptureToPhotos() {
        if let vidURL = previewVideoURL {
            UISaveVideoAtPathToSavedPhotosAlbum(vidURL.path, nil, nil, nil)
            showToast("Đã lưu Video vào Thư viện 🎬")
        } else if let img = previewImage {
            UIImageWriteToSavedPhotosAlbum(img, nil, nil, nil)
            showToast("Đã lưu ảnh vào Thư viện 📸")
        }
    }

    private func resetEditor() {
        withAnimation {
            if let vidURL = previewVideoURL {
                try? FileManager.default.removeItem(at: vidURL)
            }
            rawCapturedImage = nil
            previewImage = nil
            previewVideoURL = nil
            previewVideoDuration = 0
            captionText = ""
            selectedStyle = CaptionStyle.presets[0]
            selectedSticker = StickerBadge.presets[0]
            selectedRecipientIDs.removeAll()
            showStickerBar = false
            audio.clearRecording()
        }
    }

    private func showToast(_ text: String) {
        withAnimation(.spring()) {
            toastMessage = text
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.2) {
            withAnimation {
                if toastMessage == text {
                    toastMessage = nil
                }
            }
        }
    }
}
