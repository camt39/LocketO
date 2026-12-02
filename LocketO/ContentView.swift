// ============================================================
//  Locket O — V6 Ultra-Smooth & Username Account Edition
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

    // Horizontal Tabs matching the 3-icon Floating Bottom Dock in screenshot:
    // Tab 0 = Lưới ảnh (trái) | Tab 1 = Camera & Bảng tin dọc (giữa) | Tab 2 = Bạn bè & Tài khoản (phải)
    @State private var selectedTab: Int = 1
    @State private var activePageID: String? = "camera"

    @State private var selectedFriendFilterID: String? = nil
    @State private var selectedRecipientIDs: Set<String> = []

    // Theme State (Default SkyBlue matching screenshot!)
    @State private var accentColor: Color = Color(hex: SharedStore.shared.cameraTheme.accentHex)
    @State private var isGoldBadge: Bool = SharedStore.shared.isGoldBadgeEnabled

    // Unified Shutter Gesture State
    @State private var isShutterPressed: Bool = false
    @State private var holdVideoWorkItem: DispatchWorkItem?

    // Capture & Video Editor State (Presented as an OVERLAY so TabView & Camera are NEVER destroyed!)
    @State private var selectedPhotoItem: PhotosPickerItem?
    @State private var rawCapturedImage: UIImage?
    @State private var previewImage: UIImage?
    @State private var previewVideoURL: URL?
    @State private var previewVideoDuration: Double = 0
    @State private var isVideoMuted: Bool = false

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
            // Soft dark slate background inspired by the screenshot
            LinearGradient(
                colors: [Color(hex: "#384349"), Color(hex: "#2B343B"), Color(hex: "#1E252A")],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            // ALWAYS KEEP TabView MOUNTED! (Fixes 3-second freeze when pressing X!)
            TabView(selection: $selectedTab) {
                HistoryView(
                    posts: $posts,
                    accentColor: accentColor,
                    onBackToCamera: {
                        withAnimation(.easeOut(duration: 0.2)) { selectedTab = 1 }
                    },
                    onSelectPost: { postID in
                        withAnimation(.easeOut(duration: 0.2)) {
                            selectedTab = 1
                            activePageID = postID.uuidString
                        }
                    }
                )
                .tag(0)

                verticalCameraAndFeedTab
                    .tag(1)

                FriendsView(
                    cloud: cloud,
                    accentColor: accentColor,
                    onBackToCamera: {
                        withAnimation(.easeOut(duration: 0.2)) { selectedTab = 1 }
                    },
                    onToast: { msg in
                        showToast(msg)
                        posts = SharedStore.shared.loadPosts()
                    }
                )
                .tag(2)
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .ignoresSafeArea()

            // INSTANT OVERLAY EDITOR (Zero view-tree rebuild when pressing X!)
            if isEditingCapture {
                captureEditorOverlay
                    .zIndex(10)
            }

            if let toast = toastMessage {
                VStack {
                    Text(toast)
                        .font(.system(size: 14, weight: .semibold, design: .rounded))
                        .foregroundColor(.black)
                        .padding(.horizontal, 18)
                        .padding(.vertical, 10)
                        .background(accentColor)
                        .clipShape(Capsule())
                        .padding(.top, 56)
                    Spacer()
                }
                .zIndex(20)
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
            Task.detached(priority: .userInitiated) {
                if let data = try? await newItem.loadTransferable(type: Data.self),
                   let img = UIImage(data: data) {
                    let squared = img.fixedOrientation().croppedToSquare()
                    await MainActor.run {
                        handleCapturedShot(squared)
                        selectedPhotoItem = nil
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

    // MARK: - PAGE 0: EXACT SCREENSHOT CAMERA LAYOUT
    private var cameraPage: some View {
        VStack(spacing: 14) {
            topBar

            Spacer(minLength: 4)

            liveCameraViewfinder

            if ptbLayout != .single {
                ptbProgressBar
            }

            Spacer(minLength: 4)

            cameraBottomControls

            historyPillRow

            floatingBottomDock
        }
        .padding(.horizontal, 16)
        .padding(.top, 52)
        .padding(.bottom, 22)
    }

    // MARK: - TOP BAR (Left: Megaphone Settings | Center: Friends Pill | Right: Avatar Account)
    private var topBar: some View {
        HStack {
            // Megaphone icon (top-left) -> Settings
            Button {
                showSettingsSheet = true
            } label: {
                Image(systemName: "megaphone.fill")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(.white)
                    .frame(width: 44, height: 44)
                    .background(Color.black.opacity(0.28))
                    .clipShape(Circle())
            }

            Spacer()

            // Center Pill: "👥 X người bạn" -> Friends Tab
            Button {
                withAnimation(.easeOut(duration: 0.2)) { selectedTab = 2 }
            } label: {
                HStack(spacing: 7) {
                    Image(systemName: "person.2.fill")
                        .font(.system(size: 14, weight: .semibold))
                    Text(cloud.friends.isEmpty ? "Thêm bạn bè" : "\(cloud.friends.count) người bạn")
                        .font(.system(size: 15, weight: .bold, design: .rounded))
                }
                .foregroundColor(.white)
                .padding(.horizontal, 18)
                .padding(.vertical, 11)
                .background(Color.black.opacity(0.28))
                .clipShape(Capsule())
            }

            Spacer()

            // Top-right Avatar -> Account / Profile (Tab 2)
            Button {
                withAnimation(.easeOut(duration: 0.2)) { selectedTab = 2 }
            } label: {
                ZStack {
                    Circle()
                        .fill(Color.black.opacity(0.35))
                        .frame(width: 44, height: 44)
                    Text(String(SharedStore.shared.displayName.prefix(1)).uppercased())
                        .font(.system(size: 18, weight: .bold, design: .rounded))
                        .foregroundColor(.white)
                }
                .overlay(
                    Circle()
                        .stroke(cloud.isSignedIn ? accentColor : Color.white.opacity(0.35), lineWidth: 2)
                )
            }
        }
    }

    // MARK: - LIVE CAMERA VIEWFINDER (4 Corners EXACTLY like screenshot!)
    // Top-Left: Mic | Top-Right: 1x Zoom | Bottom-Left: Flash | Bottom-Right: Sparkles Filter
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

                VStack {
                    // TOP ROW: Top-Left = Mic | Center = Recording Timer | Top-Right = 1x Zoom
                    HStack {
                        Button {
                            camera.isMicEnabled.toggle()
                            showToast(camera.isMicEnabled ? "Mic quay video: Bật 🎙️" : "Mic quay video: Tắt 🔇")
                        } label: {
                            Image(systemName: camera.isMicEnabled ? "mic.fill" : "mic.slash.fill")
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundColor(camera.isMicEnabled ? .white : .white.opacity(0.75))
                                .frame(width: 38, height: 38)
                                .background(Color.black.opacity(0.38))
                                .clipShape(Circle())
                        }

                        Spacer()

                        if camera.isRecordingVideo {
                            HStack(spacing: 6) {
                                Circle().fill(Color.red).frame(width: 8, height: 8)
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

                        Spacer()

                        Button {
                            camera.cycleZoom()
                            baseZoomFactor = camera.zoomFactor
                        } label: {
                            Text(String(format: "%.0f×", camera.zoomFactor))
                                .font(.system(size: 13, weight: .bold, design: .rounded))
                                .foregroundColor(.white)
                                .frame(width: 38, height: 38)
                                .background(Color.black.opacity(0.38))
                                .clipShape(Circle())
                        }
                    }
                    .padding(16)

                    Spacer()

                    // BOTTOM ROW: Bottom-Left = Flash | Bottom-Right = Sparkles (Filter & PTB)
                    HStack {
                        Button {
                            camera.isFlashOn.toggle()
                        } label: {
                            Image(systemName: camera.isFlashOn ? "bolt.fill" : "bolt.slash.fill")
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundColor(camera.isFlashOn ? accentColor : .white)
                                .frame(width: 38, height: 38)
                                .background(Color.black.opacity(0.38))
                                .clipShape(Circle())
                        }

                        Spacer()

                        Button {
                            showFilterPTBSheet = true
                        } label: {
                            Image(systemName: "sparkles")
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundColor((selectedFilter != .original || ptbLayout != .single) ? accentColor : .white)
                                .frame(width: 38, height: 38)
                                .background(Color.black.opacity(0.38))
                                .clipShape(Circle())
                        }
                    }
                    .padding(16)
                }
            }
            .frame(width: side, height: side)
            .clipShape(RoundedRectangle(cornerRadius: 48, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 48, style: .continuous)
                    .stroke(camera.isRecordingVideo ? Color.red : Color.white.opacity(0.12), lineWidth: camera.isRecordingVideo ? 3 : 1)
            )
        }
        .aspectRatio(1, contentMode: .fit)
    }

    // MARK: - SHUTTER ROW (Gallery | White Shutter with Accent Ring | Flip Camera)
    private var cameraBottomControls: some View {
        HStack {
            PhotosPicker(selection: $selectedPhotoItem, matching: .images) {
                Image(systemName: "photo.stack")
                    .font(.system(size: 25, weight: .medium))
                    .foregroundColor(.white)
                    .frame(width: 56, height: 56)
            }
            .disabled(camera.isRecordingVideo)

            Spacer()

            ZStack {
                Circle()
                    .stroke(camera.isRecordingVideo ? Color.red.opacity(0.35) : accentColor, lineWidth: 4.5)
                    .frame(width: 86, height: 86)

                if camera.isRecordingVideo {
                    Circle()
                        .trim(from: 0, to: CGFloat(camera.recordingSeconds / camera.maxVideoDuration))
                        .stroke(Color.red, style: StrokeStyle(lineWidth: 4.5, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                        .frame(width: 86, height: 86)
                }

                Circle()
                    .fill(camera.isRecordingVideo ? Color.red : Color.white)
                    .frame(width: camera.isRecordingVideo ? 52 : 70, height: camera.isRecordingVideo ? 52 : 70)
                    .scaleEffect(isShutterPressed && !camera.isRecordingVideo ? 0.90 : 1.0)
                    .animation(.easeOut(duration: 0.1), value: isShutterPressed)
            }
            .contentShape(Circle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { _ in
                        guard !isShutterPressed else { return }
                        isShutterPressed = true

                        if ptbLayout == .single {
                            let work = DispatchWorkItem {
                                UIImpactFeedbackGenerator(style: .heavy).impactOccurred()
                                camera.startRecordingVideo()
                            }
                            holdVideoWorkItem = work
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.28, execute: work)
                        }
                    }
                    .onEnded { _ in
                        isShutterPressed = false
                        holdVideoWorkItem?.cancel()
                        holdVideoWorkItem = nil

                        if camera.isRecordingVideo {
                            camera.stopRecordingVideo()
                        } else {
                            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                            camera.capturePhoto()
                        }
                    }
            )

            Spacer()

            Button {
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                camera.flipCamera()
            } label: {
                Image(systemName: "arrow.triangle.2.circlepath")
                    .font(.system(size: 25, weight: .medium))
                    .foregroundColor(.white)
                    .frame(width: 56, height: 56)
            }
            .disabled(camera.isRecordingVideo)
        }
        .padding(.horizontal, 18)
    }

    // MARK: - HISTORY PILL ROW ("[9] Lịch sử ⌄" matching screenshot!)
    private var historyPillRow: some View {
        Button {
            withAnimation(.easeOut(duration: 0.22)) {
                activePageID = filteredPosts.first?.id.uuidString ?? "empty_feed"
            }
        } label: {
            HStack(spacing: 8) {
                if !posts.isEmpty {
                    Text("\(posts.count)")
                        .font(.system(size: 13, weight: .heavy, design: .rounded))
                        .foregroundColor(.black)
                        .frame(minWidth: 26, minHeight: 26)
                        .background(accentColor)
                        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                }
                Text("Lịch sử")
                    .font(.system(size: 16, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                Image(systemName: "chevron.down")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundColor(.white.opacity(0.75))
            }
        }
    }

    // MARK: - FLOATING BOTTOM DOCK (3 icons matching screenshot: Grid | Home | Friends/Messages)
    private var floatingBottomDock: some View {
        HStack(spacing: 22) {
            Button {
                withAnimation(.easeOut(duration: 0.2)) { selectedTab = 0 }
            } label: {
                Image(systemName: "square.grid.3x3.fill")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundColor(selectedTab == 0 ? .white : .white.opacity(0.6))
                    .frame(width: 44, height: 40)
            }

            Button {
                withAnimation(.easeOut(duration: 0.2)) {
                    selectedTab = 1
                    activePageID = "camera"
                }
            } label: {
                Image(systemName: "house.fill")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundColor(.white)
                    .frame(width: 52, height: 42)
                    .background(Color.white.opacity(0.18))
                    .clipShape(Capsule())
            }

            Button {
                withAnimation(.easeOut(duration: 0.2)) { selectedTab = 2 }
            } label: {
                ZStack(alignment: .topTrailing) {
                    Image(systemName: "message.fill")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundColor(selectedTab == 2 ? .white : .white.opacity(0.6))
                        .frame(width: 44, height: 40)
                    if !cloud.incomingRequests.isEmpty {
                        Text("\(cloud.incomingRequests.count)")
                            .font(.system(size: 10, weight: .heavy))
                            .foregroundColor(.black)
                            .frame(width: 18, height: 18)
                            .background(accentColor)
                            .clipShape(Circle())
                            .offset(x: 2, y: 0)
                    }
                }
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background(Color.black.opacity(0.28))
        .clipShape(Capsule())
    }

    // MARK: - INSTANT CAPTURE EDITOR OVERLAY (Pressing X responds in 0ms!)
    private var captureEditorOverlay: some View {
        ZStack {
            Color.black.ignoresSafeArea()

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

                GeometryReader { geo in
                    let side = geo.size.width
                    ZStack {
                        if let vidURL = previewVideoURL {
                            VideoLoopPlayerView(url: vidURL, isMuted: isVideoMuted, isPlaying: true)
                                .frame(width: side, height: side)
                                .clipped()

                            VStack {
                                HStack {
                                    Button {
                                        isVideoMuted.toggle()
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
                                                cycleFilterAsync(forward: value.translation.width < 0)
                                            }
                                        }
                                )
                        }

                        if !selectedSticker.emoji.isEmpty {
                            VStack {
                                HStack {
                                    Spacer()
                                    Text(selectedSticker.emoji).font(.system(size: 46)).padding(18)
                                }
                                Spacer()
                            }
                        }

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

                        VStack {
                            Spacer()
                            HStack(spacing: 6) {
                                if audio.recordedURL != nil {
                                    Image(systemName: "waveform")
                                        .foregroundColor(Color(hex: selectedStyle.textHexColor))
                                }
                                if !selectedStyle.emoji.isEmpty {
                                    Text(selectedStyle.emoji).font(.system(size: 16))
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
                    .clipShape(RoundedRectangle(cornerRadius: 48, style: .continuous))
                }
                .aspectRatio(1, contentMode: .fit)

                editingQuickBar
                recipientPickerBar

                Spacer(minLength: 2)

                HStack {
                    // INSTANT X BUTTON (0ms response!)
                    Button {
                        UIImpactFeedbackGenerator(style: .light).impactOccurred()
                        resetEditorInstantly()
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 22, weight: .bold))
                            .foregroundColor(.white)
                            .frame(width: 58, height: 58)
                            .background(Color.white.opacity(0.15))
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
                    }

                    Spacer()

                    Button {
                        saveCurrentCaptureToPhotos()
                    } label: {
                        Image(systemName: "arrow.down.to.line")
                            .font(.system(size: 22, weight: .bold))
                            .foregroundColor(.white)
                            .frame(width: 58, height: 58)
                            .background(Color.white.opacity(0.15))
                            .clipShape(Circle())
                    }
                }
                .padding(.horizontal, 14)
                .padding(.bottom, 28)
            }
            .padding(.horizontal, 16)
        }
    }

    // MARK: - EMPTY FEED PAGE
    private var emptyFeedPage: some View {
        VStack(spacing: 16) {
            HStack {
                Button {
                    withAnimation(.easeOut(duration: 0.2)) { activePageID = "camera" }
                } label: {
                    Image(systemName: "chevron.up")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(.white)
                        .frame(width: 42, height: 42)
                        .background(Color.black.opacity(0.3))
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
            Text("Vuốt xuống để về Camera — chạm chụp ảnh hoặc nhấn giữ nút tròn để quay video!")
                .font(.system(size: 14, design: .rounded))
                .foregroundColor(.white.opacity(0.7))
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)

            Button {
                withAnimation(.easeOut(duration: 0.2)) { activePageID = "camera" }
            } label: {
                Text("Về Camera")
                    .font(.system(size: 15, weight: .bold, design: .rounded))
                    .foregroundColor(.black)
                    .padding(.horizontal, 24)
                    .padding(.vertical, 12)
                    .background(accentColor)
                    .clipShape(Capsule())
            }

            Spacer()
        }
        .padding(.horizontal, 16)
    }

    // MARK: - FEED POST PAGE (Static phút/giờ/ngày + Video Speaker)
    @ViewBuilder
    private func feedPostPage(_ post: LocketPost) -> some View {
        let isThisPageVisible = (selectedTab == 1 && activePageID == post.id.uuidString && !isEditingCapture)

        VStack(spacing: 14) {
            HStack {
                Button {
                    withAnimation(.easeOut(duration: 0.2)) { activePageID = "camera" }
                } label: {
                    Image(systemName: "chevron.up")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(.white)
                        .frame(width: 42, height: 42)
                        .background(Color.black.opacity(0.3))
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
                    .background(Color.black.opacity(0.3))
                    .clipShape(Capsule())
                }

                Spacer()

                Button {
                    withAnimation(.easeOut(duration: 0.2)) { selectedTab = 0 }
                } label: {
                    Image(systemName: "square.grid.2x2.fill")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundColor(.white)
                        .frame(width: 42, height: 42)
                        .background(Color.black.opacity(0.3))
                        .clipShape(Circle())
                }
            }
            .padding(.top, 52)

            Spacer(minLength: 4)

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
                        Color(hex: "#1C1C1E").frame(width: side, height: side)
                    }

                    if let sticker = post.stickerEmoji, !sticker.isEmpty {
                        VStack {
                            HStack {
                                Spacer()
                                Text(sticker).font(.system(size: 44)).padding(18)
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
                .clipShape(RoundedRectangle(cornerRadius: 48, style: .continuous))
            }
            .aspectRatio(1, contentMode: .fit)

            HStack(spacing: 8) {
                Text(post.authorName)
                    .font(.system(size: 15, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                Text("•").foregroundColor(.white.opacity(0.6))
                Text(post.createdAt.shortTimeAgo())
                    .font(.system(size: 14, design: .rounded))
                    .foregroundColor(.white.opacity(0.7))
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
                        .background(Color.black.opacity(count > 0 ? 0.45 : 0.25))
                        .clipShape(Capsule())
                    }
                }
            }

            Spacer(minLength: 4)

            HStack {
                Button {
                    withAnimation(.easeOut(duration: 0.2)) { selectedTab = 0 }
                } label: {
                    Image(systemName: "square.grid.3x3.fill")
                        .font(.system(size: 20))
                        .foregroundColor(.white)
                        .frame(width: 48, height: 48)
                        .background(Color.black.opacity(0.3))
                        .clipShape(Circle())
                }

                Spacer()

                Button {
                    withAnimation(.easeOut(duration: 0.2)) { activePageID = "camera" }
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
                        if posts.isEmpty { activePageID = "camera" }
                    } label: {
                        Label("Xóa bài này", systemImage: "trash")
                    }
                } label: {
                    Image(systemName: "ellipsis")
                        .font(.system(size: 20, weight: .bold))
                        .foregroundColor(.white)
                        .frame(width: 48, height: 48)
                        .background(Color.black.opacity(0.3))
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
                        if isSelected { selectedRecipientIDs.remove(friend.id) }
                        else { selectedRecipientIDs.insert(friend.id) }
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
                        withAnimation(.easeOut(duration: 0.15)) { showStickerBar.toggle() }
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
                                        applyFilterAsync(filter: filter, to: raw)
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
                        if ptbLayout != .single && ptbTheme == .none {
                            ptbTheme = .classicWhite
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

    // MARK: - Non-blocking Helper Actions
    private func applyFilterAsync(filter: CameraFilterType, to raw: UIImage) {
        DispatchQueue.global(qos: .userInitiated).async {
            let result = FilterEngine.shared.apply(filter: filter, to: raw)
            DispatchQueue.main.async {
                self.previewImage = result
            }
        }
    }

    private func cycleFilterAsync(forward: Bool) {
        let all = CameraFilterType.allCases
        guard let idx = all.firstIndex(of: selectedFilter), let raw = rawCapturedImage else { return }
        let nextIdx = forward ? (idx + 1) % all.count : (idx - 1 + all.count) % all.count
        let nextFilter = all[nextIdx]
        selectedFilter = nextFilter
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        showToast("Màu: \(nextFilter.rawValue)")
        applyFilterAsync(filter: nextFilter, to: raw)
    }

    private func handleCapturedShot(_ image: UIImage) {
        let currentFilter = selectedFilter
        let currentLayout = ptbLayout
        let currentTheme = ptbTheme

        DispatchQueue.global(qos: .userInitiated).async {
            let filtered = FilterEngine.shared.apply(filter: currentFilter, to: image)
            DispatchQueue.main.async {
                if currentLayout == .single && currentTheme == .none {
                    self.rawCapturedImage = image
                    self.previewImage = filtered
                    self.previewVideoURL = nil
                } else {
                    self.ptbShots.append(filtered)
                    if self.ptbShots.count >= currentLayout.shotCount {
                        let shotsCopy = self.ptbShots
                        self.ptbShots.removeAll()
                        DispatchQueue.global(qos: .userInitiated).async {
                            let composed = FilterEngine.shared.composePhotobooth(
                                shots: shotsCopy,
                                layout: currentLayout,
                                theme: currentTheme
                            )
                            DispatchQueue.main.async {
                                self.rawCapturedImage = composed
                                self.previewImage = composed
                                self.previewVideoURL = nil
                                self.showToast("Đã ghép xong Photobooth! 📸")
                            }
                        }
                    } else {
                        self.showToast("Đã chụp \(self.ptbShots.count)/\(currentLayout.shotCount) ảnh")
                    }
                }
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

        let vidURL = previewVideoURL
        let vidDur = previewVideoDuration
        let cap = captionText
        let style = selectedStyle
        let audURL = audio.recordedURL
        let audDur = audio.recordedDuration
        let stick = selectedSticker.emoji
        let filt = selectedFilter == .original ? nil : selectedFilter.rawValue
        let recipients = Array(selectedRecipientIDs)

        // Close editor IMMEDIATELY (0ms lag!), save to disk in background
        resetEditorInstantly(keepTempFilesForSave: true)

        DispatchQueue.global(qos: .userInitiated).async {
            let added = SharedStore.shared.addPost(
                image: img,
                tempVideoURL: vidURL,
                videoDuration: vidDur,
                caption: cap,
                style: style,
                tempAudioURL: audURL,
                voiceDuration: audDur,
                stickerEmoji: stick,
                filterName: filt,
                recipientIDs: recipients
            )
            if let vidURL { try? FileManager.default.removeItem(at: vidURL) }
            if let audURL { try? FileManager.default.removeItem(at: audURL) }

            DispatchQueue.main.async {
                self.posts = SharedStore.shared.loadPosts()
                if let added {
                    self.showToast(added.isVideo ? "Đã đăng Video! 🎬" : "Đã gửi lên Widget! 💛")
                    if self.cloud.isCloudReady {
                        Task { await self.cloud.uploadPostToCloud(post: added, image: img) }
                    }
                }
            }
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

    /// Instant non-blocking X button reset!
    private func resetEditorInstantly(keepTempFilesForSave: Bool = false) {
        let oldVidURL = previewVideoURL

        // Clear UI state immediately (no heavy animation, no disk IO on main thread!)
        rawCapturedImage = nil
        previewImage = nil
        previewVideoURL = nil
        previewVideoDuration = 0
        captionText = ""
        selectedStyle = CaptionStyle.presets[0]
        selectedSticker = StickerBadge.presets[0]
        selectedRecipientIDs.removeAll()
        showStickerBar = false

        if !keepTempFilesForSave {
            audio.clearRecording()
            if let oldVidURL {
                DispatchQueue.global(qos: .utility).async {
                    try? FileManager.default.removeItem(at: oldVidURL)
                }
            }
        }
    }

    private func showToast(_ text: String) {
        withAnimation(.easeOut(duration: 0.2)) {
            toastMessage = text
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
            withAnimation(.easeOut(duration: 0.2)) {
                if toastMessage == text {
                    toastMessage = nil
                }
            }
        }
    }
}
