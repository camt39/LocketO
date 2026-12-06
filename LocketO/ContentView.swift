// ============================================================
//  Locket O — V13 Chat, Avatar Frames, Gradient Themes & Widget Picker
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

    @Namespace private var dockNamespace
    @State private var selectedTab: Int = 1
    @State private var activePageID: String? = "camera"
    @State private var seenPostIDs: Set<String> = SharedStore.shared.loadSeenPostIDs()

    @State private var selectedFriendFilterID: String? = nil
    @State private var selectedRecipientIDs: Set<String> = []

    // Dynamic Full-App Theme State
    @State private var currentTheme: CameraTheme = SharedStore.shared.cameraTheme
    @State private var accentColor: Color = Color(hex: SharedStore.shared.cameraTheme.accentHex)
    @State private var currentProfileBadge: ProfileBadge = SharedStore.shared.profileBadge
    @State private var myAvatarImage: UIImage? = SharedStore.shared.loadMyAvatar()
    @State private var avatarFrame: AvatarFrameStyle = SharedStore.shared.avatarFrameStyle

    // Unified Shutter State
    @State private var isShutterPressed: Bool = false
    @State private var holdVideoWorkItem: DispatchWorkItem?

    // Capture & Video Overlay State
    @State private var selectedPhotoItem: PhotosPickerItem?
    @State private var rawCapturedImage: UIImage?
    @State private var previewImage: UIImage?
    @State private var previewVideoURL: URL?
    @State private var previewVideoDuration: Double = 0
    @State private var isVideoMuted: Bool = false

    @State private var selectedFilter: CameraFilterType = .original
    @State private var baseZoomFactor: CGFloat = 1.0

    // Tap-to-Focus & Exposure Brightness Slider (kéo sáng tối như Camera iOS)
    @State private var focusPoint: CGPoint? = nil
    @State private var showExposureHUD: Bool = false
    @State private var hideExposureWorkItem: DispatchWorkItem?

    // Photobooth State (Local + Remote GitHub PNG from camt39/LocketGold!)
    @State private var ptbLayout: PhotoboothLayout = .single
    @State private var ptbTheme: PhotoboothFrameTheme = .none
    @State private var selectedRemotePTB: RemotePTBFrame? = nil
    @State private var isLoadingPTBFrame: Bool = false
    @State private var ptbShots: [UIImage] = []

    // Caption & Sticker State
    @State private var captionText: String = ""
    @State private var selectedStyle: CaptionStyle = CaptionStyle.presets[0]
    @State private var selectedSticker: StickerBadge = StickerBadge.presets[0]

    // Sheets
    @State private var showSettingsSheet = false
    @State private var showFriendsAccountSheet = false
    @State private var showFilterPTBSheet = false
    @State private var sheetMainTab: Int = 0 // 0 = Khung PTB | 1 = Bộ lọc màu
    @State private var ptbSheetLayoutTab: PhotoboothLayout = .fourCut
    @State private var ptbSearchText: String = "" 
    @State private var showCaptionSheet = false
    @State private var showStickerBar = false
    @State private var toastMessage: String?

    private let reactionEmojis = ["❤️", "😂", "🔥", "😍", "🥺"]

    private var isEditingCapture: Bool {
        previewImage != nil || previewVideoURL != nil
    }

    /// Count ONLY unseen posts sent by friends (NOT your own captured photos!)
    private var unseenFriendPostsCount: Int {
        posts.filter { post in
            !SharedStore.shared.isMyOwnPost(post) && !seenPostIDs.contains(post.id.uuidString)
        }.count
    }

    private func markPostSeen(_ postID: UUID) {
        SharedStore.shared.markPostAsSeen(postID)
        seenPostIDs.insert(postID.uuidString)
    }

    private var filteredPosts: [LocketPost] {
        guard let filterID = selectedFriendFilterID else { return posts }
        return posts.filter { $0.authorID == filterID || $0.recipientIDs.contains(filterID) }
    }

    var body: some View {
        ZStack {
            // Dynamic Full-App Background Gradient matching selected Theme!
            LinearGradient(
                colors: currentTheme.bgHexColors.map { Color(hex: $0) },
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            TabView(selection: $selectedTab) {
                HistoryView(
                    posts: $posts,
                    theme: currentTheme,
                    accentColor: accentColor,
                    myAvatarImage: myAvatarImage,
                    avatarFrame: avatarFrame,
                    onBackToCamera: {
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.85)) { selectedTab = 1 }
                    },
                    onOpenFriends: {
                        showFriendsAccountSheet = true
                    },
                    onSelectPost: { postID in
                        markPostSeen(postID)
                        withAnimation(.easeOut(duration: 0.22)) {
                            selectedTab = 1
                            activePageID = postID.uuidString
                        }
                    }
                )
                .tag(0)

                verticalCameraAndFeedTab
                    .tag(1)

                MessagesView(
                    cloud: cloud,
                    theme: currentTheme,
                    accentColor: accentColor,
                    myAvatarImage: myAvatarImage,
                    avatarFrame: avatarFrame,
                    onBackToCamera: {
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.85)) { selectedTab = 1 }
                    },
                    onOpenFriendsAccount: {
                        showFriendsAccountSheet = true
                    }
                )
                .tag(2)
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .ignoresSafeArea(edges: .bottom)

            // ONE SHARED PERSISTENT FLOATING BOTTOM DOCK across Kỷ niệm <-> Camera <-> Bạn bè!
            if !isEditingCapture && (selectedTab != 1 || activePageID == "camera") {
                VStack {
                    Spacer()
                    sharedFloatingBottomDock
                        .padding(.bottom, 10)
                }
                .zIndex(5)
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }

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
            camera.onShotCaptured = { img in handleCapturedShot(img) }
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
        .sheet(isPresented: $showFriendsAccountSheet, onDismiss: {
            reloadSettings()
        }) {
            FriendsView(
                cloud: cloud,
                theme: currentTheme,
                accentColor: accentColor,
                onClose: {
                    showFriendsAccountSheet = false
                },
                onOpenSettings: {
                    showFriendsAccountSheet = false
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                        showSettingsSheet = true
                    }
                },
                onAvatarUpdated: {
                    myAvatarImage = SharedStore.shared.loadMyAvatar()
                    avatarFrame = SharedStore.shared.avatarFrameStyle
                },
                onToast: { msg in
                    showToast(msg)
                    posts = SharedStore.shared.loadPosts()
                }
            )
        }
        .sheet(isPresented: $showFilterPTBSheet) {
            filterAndPTBSheet
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $showCaptionSheet) {
            captionPickerSheet
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
        }
    }

    // MARK: - Native iOS Camera-style Exposure Brightness Slider (Kéo sáng tối)
    private var exposureSliderHUD: some View {
        let trackHeight: CGFloat = 148
        let normalized = CGFloat((camera.exposureBias + 2.0) / 4.0)
        let knobY = (1.0 - normalized) * trackHeight

        return VStack(spacing: 6) {
            Text(String(format: "%+.1f", camera.exposureBias))
                .font(.system(size: 10, weight: .bold, design: .monospaced))
                .foregroundColor(Color(hex: "#FFD60A"))
                .padding(.horizontal, 6)
                .padding(.vertical, 2)
                .background(Color.black.opacity(0.55))
                .clipShape(Capsule())

            ZStack(alignment: .top) {
                Capsule()
                    .fill(Color.white.opacity(0.35))
                    .frame(width: 3, height: trackHeight)

                Image(systemName: "sun.max.fill")
                    .font(.system(size: 17, weight: .bold))
                    .foregroundColor(Color(hex: "#FFD60A"))
                    .shadow(color: .black.opacity(0.6), radius: 3)
                    .offset(y: max(0, min(trackHeight - 18, knobY - 9)))
            }
            .frame(width: 38, height: trackHeight)
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { val in
                        let clampedY = max(0, min(trackHeight, val.location.y))
                        let ratio = Float(1.0 - (clampedY / trackHeight))
                        let bias = (ratio * 4.0) - 2.0
                        camera.setExposureBias(bias)
                        scheduleHideExposureHUD()
                    }
            )
        }
        .padding(.vertical, 8)
        .padding(.horizontal, 4)
        .background(Color.black.opacity(0.28))
        .clipShape(Capsule())
    }

    private func scheduleHideExposureHUD() {
        hideExposureWorkItem?.cancel()
        let item = DispatchWorkItem {
            withAnimation(.easeOut(duration: 0.25)) {
                showExposureHUD = false
            }
        }
        hideExposureWorkItem = item
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.8, execute: item)
    }

    private func reloadSettings() {
        currentTheme = SharedStore.shared.cameraTheme
        accentColor = Color(hex: currentTheme.accentHex)
        currentProfileBadge = SharedStore.shared.profileBadge
        myAvatarImage = SharedStore.shared.loadMyAvatar()
        avatarFrame = SharedStore.shared.avatarFrameStyle
    }

    // MARK: - TAB 1: VERTICAL PAGING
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
        .onChange(of: activePageID) { _, newID in
            if let idStr = newID, let uuid = UUID(uuidString: idStr) {
                markPostSeen(uuid)
            }
        }
        .ignoresSafeArea(edges: .bottom)
    }

    // MARK: - PAGE 0: CAMERA LAYOUT (Pixel-locked 44pt header + 24pt gap + 6pt-inset square!)
    private var cameraPage: some View {
        VStack(spacing: 0) {
            topBar
                .frame(height: 44)
                .padding(.horizontal, 16)
                .padding(.top, 4)

            Spacer().frame(height: 24)

            liveCameraViewfinder
                .padding(.horizontal, 6)

            if ptbLayout != .single {
                ptbProgressBar
                    .padding(.top, 10)
            }

            Spacer(minLength: 10)

            cameraBottomControls
                .padding(.horizontal, 16)

            Spacer(minLength: 10)

            historyPillRow

            Spacer(minLength: 10)
        }
        .padding(.bottom, 74)
    }

    private var topBar: some View {
        HStack {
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

            Button {
                showFriendsAccountSheet = true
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

            Button {
                showFriendsAccountSheet = true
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

    private var liveCameraViewfinder: some View {
        GeometryReader { geo in
            let side = geo.size.width
            ZStack {
                if camera.isAuthorized {
                    CameraPreviewView(session: camera.session)
                        .frame(width: side, height: side)
                        .contentShape(Rectangle())
                        .onTapGesture(count: 2) {
                            UIImpactFeedbackGenerator(style: .light).impactOccurred()
                            camera.flipCamera()
                        }
                        .simultaneousGesture(
                            SpatialTapGesture()
                                .onEnded { value in
                                    let loc = value.location
                                    focusPoint = loc
                                    let norm = CGPoint(x: loc.y / max(1, side), y: 1.0 - (loc.x / max(1, side)))
                                    camera.focusAndExpose(at: norm)
                                    withAnimation(.easeOut(duration: 0.15)) {
                                        showExposureHUD = true
                                    }
                                    scheduleHideExposureHUD()
                                }
                        )
                        .simultaneousGesture(
                            MagnificationGesture()
                                .onChanged { value in camera.setZoom(baseZoomFactor * value) }
                                .onEnded { _ in baseZoomFactor = camera.zoomFactor }
                        )
                        .overlay(alignment: .trailing) {
                            if showExposureHUD {
                                exposureSliderHUD
                                    .padding(.trailing, 16)
                                    .transition(.opacity)
                            }
                        }
                        .overlay {
                            if showExposureHUD, let pt = focusPoint {
                                RoundedRectangle(cornerRadius: 6, style: .continuous)
                                    .stroke(Color(hex: "#FFD60A"), lineWidth: 1.8)
                                    .frame(width: 64, height: 64)
                                    .position(
                                        x: min(max(44, pt.x), side - 44),
                                        y: min(max(44, pt.y), side - 44)
                                    )
                                    .allowsHitTesting(false)
                            }
                        }
                } else {
                    VStack(spacing: 10) {
                        Image(systemName: "camera.fill").font(.system(size: 36)).foregroundColor(.gray)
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
                    HStack {
                        Button {
                            camera.isMicEnabled.toggle()
                            showToast(camera.isMicEnabled ? "Mic quay video: Bật 🎙️" : "Mic quay video: Tắt 🔇")
                        } label: {
                            Image(systemName: camera.isMicEnabled ? "mic.fill" : "mic.slash.fill")
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundColor(.white)
                                .frame(width: 38, height: 38)
                                .background(camera.isMicEnabled ? Color.black.opacity(0.38) : Color(hex: "#C96A12"))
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
                        } else if let remote = selectedRemotePTB {
                            Text(remote.name)
                                .font(.system(size: 11, weight: .bold, design: .rounded))
                                .foregroundColor(.black)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 5)
                                .background(accentColor)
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
                    .stroke(camera.isRecordingVideo ? Color.red : Color.white.opacity(0.14), lineWidth: camera.isRecordingVideo ? 3 : 1)
            )
        }
        .aspectRatio(1, contentMode: .fit)
    }

    private var cameraBottomControls: some View {
        HStack {
            PhotosPicker(selection: $selectedPhotoItem, matching: .images) {
                if let latest = posts.first, let thumb = SharedStore.shared.loadThumbnail(fileName: latest.imageFileName) {
                    Image(uiImage: thumb)
                        .resizable()
                        .scaledToFill()
                        .frame(width: 44, height: 44)
                        .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 11, style: .continuous)
                                .stroke(Color.white.opacity(0.35), lineWidth: 1.5)
                        )
                        .rotationEffect(.degrees(-4))
                        .frame(width: 56, height: 56)
                } else {
                    Image(systemName: "photo.stack")
                        .font(.system(size: 25, weight: .medium))
                        .foregroundColor(.white)
                        .frame(width: 56, height: 56)
                }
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

    private var historyPillRow: some View {
        Button {
            withAnimation(.easeOut(duration: 0.22)) {
                activePageID = filteredPosts.first?.id.uuidString ?? "empty_feed"
            }
        } label: {
            HStack(spacing: 8) {
                if unseenFriendPostsCount > 0 {
                    Text("\(unseenFriendPostsCount)")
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

    private var sharedFloatingBottomDock: some View {
        HStack(spacing: 14) {
            dockButton(tab: 0, systemName: "calendar", badge: 0)
            dockButton(tab: 1, systemName: "house.fill", badge: 0)
            dockButton(tab: 2, systemName: "message.fill", badge: cloud.incomingRequests.count)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(.ultraThinMaterial.opacity(0.65))
        .background(Color.black.opacity(0.32))
        .clipShape(Capsule())
        .overlay(
            Capsule()
                .stroke(Color.white.opacity(0.12), lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.28), radius: 12, x: 0, y: 4)
    }

    @ViewBuilder
    private func dockButton(tab: Int, systemName: String, badge: Int) -> some View {
        let isActive = (selectedTab == tab)
        Button {
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            withAnimation(.spring(response: 0.28, dampingFraction: 0.82)) {
                selectedTab = tab
                if tab == 1 { activePageID = "camera" }
            }
        } label: {
            ZStack {
                if isActive {
                    Capsule()
                        .fill(Color.white.opacity(0.2))
                        .matchedGeometryEffect(id: "activeDockPill", in: dockNamespace)
                }

                ZStack(alignment: .topTrailing) {
                    Image(systemName: systemName)
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundColor(isActive ? .white : .white.opacity(0.62))

                    if badge > 0 {
                        Text("\(badge)")
                            .font(.system(size: 10, weight: .heavy))
                            .foregroundColor(.black)
                            .frame(width: 17, height: 17)
                            .background(accentColor)
                            .clipShape(Circle())
                            .offset(x: 10, y: -7)
                    }
                }
            }
            .frame(width: 54, height: 42)
        }
    }

    // MARK: - INSTANT CAPTURE EDITOR OVERLAY (Exact same geometry as Camera & History!)
    private var captureEditorOverlay: some View {
        ZStack {
            LinearGradient(
                colors: currentTheme.bgHexColors.map { Color(hex: $0) },
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            VStack(spacing: 0) {
                HStack {
                    Spacer()
                    Text(previewVideoURL != nil ? "Xem lại Video" : "Gửi đến...")
                        .font(.system(size: 18, weight: .bold, design: .rounded))
                        .foregroundColor(.white)
                    Spacer()
                }
                .overlay(alignment: .trailing) {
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
                .frame(height: 44)
                .padding(.horizontal, 16)
                .padding(.top, 4)

                Spacer().frame(height: 24)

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
                .padding(.horizontal, 6)

                editingQuickBar
                    .padding(.horizontal, 16)
                    .padding(.top, 12)

                recipientPickerBar
                    .padding(.horizontal, 16)
                    .padding(.top, 10)

                Spacer(minLength: 8)

                HStack {
                    Button {
                        UIImpactFeedbackGenerator(style: .light).impactOccurred()
                        resetEditorInstantly()
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 22, weight: .bold))
                            .foregroundColor(.white)
                            .frame(width: 58, height: 58)
                            .background(Color.black.opacity(0.3))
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
                            .background(Color.black.opacity(0.3))
                            .clipShape(Circle())
                    }
                }
                .padding(.horizontal, 30)
                .padding(.bottom, 26)
            }
        }
    }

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
            .padding(.top, 8)

            Spacer()

            Image(systemName: "sparkles").font(.system(size: 46)).foregroundColor(accentColor)
            Text("Chưa có ảnh hay video nào")
                .font(.system(size: 19, weight: .bold, design: .rounded))
                .foregroundColor(.white)
            Text("Vuốt xuống để về Camera — chạm chụp ảnh hoặc nhấn giữ nút tròn để quay video!")
                .font(.system(size: 14, design: .rounded))
                .foregroundColor(.white.opacity(0.75))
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

    @ViewBuilder
    private func feedPostPage(_ post: LocketPost) -> some View {
        let isThisPageVisible = (selectedTab == 1 && activePageID == post.id.uuidString && !isEditingCapture)
        let resolvedBadge: ProfileBadge = {
            if SharedStore.shared.isMyOwnPost(post) {
                return currentProfileBadge
            }
            if let bid = post.authorBadgeID, let b = ProfileBadge(rawValue: bid) {
                return b
            }
            return .none
        }()

        VStack(spacing: 0) {
            HStack {
                Button {
                    withAnimation(.easeOut(duration: 0.2)) { activePageID = "camera" }
                } label: {
                    Image(systemName: "chevron.up")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(.white)
                        .frame(width: 44, height: 44)
                        .background(Color.black.opacity(0.28))
                        .clipShape(Circle())
                }

                Spacer()

                Menu {
                    Button("Tất cả bạn bè") { selectedFriendFilterID = nil }
                    ForEach(cloud.friends) { f in
                        Button("\(f.avatarEmoji) \(f.displayName)") { selectedFriendFilterID = f.id }
                    }
                } label: {
                    HStack(spacing: 6) {
                        Text(selectedFriendName).font(.system(size: 15, weight: .bold, design: .rounded))
                        Image(systemName: "chevron.down").font(.system(size: 11, weight: .bold))
                    }
                    .foregroundColor(.white)
                    .padding(.horizontal, 18)
                    .padding(.vertical, 11)
                    .background(Color.black.opacity(0.28))
                    .clipShape(Capsule())
                }

                Spacer()

                Button {
                    withAnimation(.easeOut(duration: 0.2)) { selectedTab = 0 }
                } label: {
                    Image(systemName: "square.grid.2x2.fill")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundColor(.white)
                        .frame(width: 44, height: 44)
                        .background(Color.black.opacity(0.28))
                        .clipShape(Circle())
                }
            }
            .frame(height: 44)
            .padding(.horizontal, 16)
            .padding(.top, 4)

            Spacer().frame(height: 24)

            GeometryReader { geo in
                let side = geo.size.width
                ZStack {
                    if let vidName = post.videoFileName {
                        let vidURL = SharedStore.shared.videoURL(fileName: vidName)
                        VideoLoopPlayerView(url: vidURL, isMuted: isVideoMuted, isPlaying: isThisPageVisible)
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
            .padding(.horizontal, 6)

            HStack(spacing: 6) {
                Text(post.authorName)
                    .font(.system(size: 15, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                if resolvedBadge != .none {
                    ProfileBadgeView(badge: resolvedBadge, size: 14)
                }
                Text("•").foregroundColor(.white.opacity(0.6))
                Text(post.createdAt.shortTimeAgo())
                    .font(.system(size: 14, design: .rounded))
                    .foregroundColor(.white.opacity(0.75))
            }
            .padding(.top, 14)
            .padding(.bottom, 12)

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
                        Circle().stroke(accentColor, lineWidth: 3.5).frame(width: 58, height: 58)
                        Circle().fill(Color.white).frame(width: 46, height: 46)
                    }
                }

                Spacer()

                Menu {
                    Button {
                        SharedStore.shared.pinToWidget(post)
                        posts = SharedStore.shared.loadPosts()
                        showToast("Đã ghim lên Widget ✨")
                    } label: { Label("Đặt làm ảnh Widget", systemImage: "pin.fill") }

                    Button {
                        if let vidName = post.videoFileName {
                            let url = SharedStore.shared.videoURL(fileName: vidName)
                            UISaveVideoAtPathToSavedPhotosAlbum(url.path, nil, nil, nil)
                            showToast("Đã lưu Video vào Thư viện 🎬")
                        } else if let img = SharedStore.shared.loadImage(fileName: post.imageFileName) {
                            UIImageWriteToSavedPhotosAlbum(img, nil, nil, nil)
                            showToast("Đã lưu ảnh về máy 📸")
                        }
                    } label: { Label("Lưu vào Thư viện", systemImage: "arrow.down.to.line") }

                    Button(role: .destructive) {
                        SharedStore.shared.deletePost(post)
                        posts = SharedStore.shared.loadPosts()
                        if posts.isEmpty { activePageID = "camera" }
                    } label: { Label("Xóa bài này", systemImage: "trash") }
                } label: {
                    Image(systemName: "ellipsis")
                        .font(.system(size: 20, weight: .bold))
                        .foregroundColor(.white)
                        .frame(width: 48, height: 48)
                        .background(Color.black.opacity(0.3))
                        .clipShape(Circle())
                }
            }
            .padding(.horizontal, 32)
            .padding(.bottom, 26)
        }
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
                        .background(selectedRecipientIDs.isEmpty ? accentColor : Color.black.opacity(0.28))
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
                            Text(friend.displayName).font(.system(size: 12, weight: .semibold, design: .rounded))
                        }
                        .foregroundColor(isSelected ? .black : .white)
                        .padding(.horizontal, 11)
                        .padding(.vertical, 6)
                        .background(isSelected ? accentColor : Color.black.opacity(0.28))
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
                    .foregroundColor(.white.opacity(0.85))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(Color.black.opacity(0.3))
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
                            .background(audio.isRecording ? Color.red : Color.black.opacity(0.3))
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
                            .background(showStickerBar ? Color.white.opacity(0.28) : Color.black.opacity(0.3))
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
                                .background(Color.black.opacity(0.3))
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
                                    .background(selectedSticker.id == sticker.id ? accentColor.opacity(0.35) : Color.black.opacity(0.28))
                                    .clipShape(Circle())
                            }
                        }
                    }
                }
            }
        }
    }

    private var filterAndPTBSheet: some View {
        let matchingRemoteFrames = RemotePTBFrame.presets.filter { frame in
            frame.layout == ptbSheetLayoutTab &&
            (ptbSearchText.trimmingCharacters(in: .whitespaces).isEmpty ||
             frame.name.localizedCaseInsensitiveContains(ptbSearchText))
        }

        return NavigationView {
            VStack(spacing: 12) {
                // Top mode toggle: Khung PTB vs Bộ lọc màu
                Picker("Chế độ", selection: $sheetMainTab) {
                    Text("📸 Khung PTB (\(RemotePTBFrame.presets.count))").tag(0)
                    Text("🎞️ Bộ lọc màu (\(CameraFilterType.allCases.count))").tag(1)
                }
                .pickerStyle(.segmented)
                .padding(.horizontal)
                .padding(.top, 6)

                if sheetMainTab == 0 {
                    // 1-2-3-4 Shot Tab Picker
                    Picker("Số ảnh", selection: $ptbSheetLayoutTab) {
                        Text("1 ảnh").tag(PhotoboothLayout.single)
                        Text("2 ảnh").tag(PhotoboothLayout.twoCut)
                        Text("3 ảnh").tag(PhotoboothLayout.threeCut)
                        Text("4 ảnh").tag(PhotoboothLayout.fourCut)
                    }
                    .pickerStyle(.segmented)
                    .padding(.horizontal)

                    // Quick Search + Clear Frame pill
                    HStack(spacing: 8) {
                        HStack(spacing: 6) {
                            Image(systemName: "magnifyingglass")
                                .font(.system(size: 13))
                                .foregroundColor(.white.opacity(0.6))
                            TextField("Tìm khung (VD: Shin, Kitty, Polaroid...)", text: $ptbSearchText)
                                .font(.system(size: 13))
                                .foregroundColor(.white)
                                .autocorrectionDisabled()
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(Color.black.opacity(0.3))
                        .clipShape(Capsule())

                        if selectedRemotePTB != nil || ptbTheme != .none {
                            Button {
                                selectedRemotePTB = nil
                                ptbTheme = .none
                                ptbLayout = .single
                                ptbShots.removeAll()
                                showToast("Đã tắt khung Photobooth")
                            } label: {
                                Text("Tắt khung")
                                    .font(.system(size: 12, weight: .bold, design: .rounded))
                                    .foregroundColor(.black)
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 8)
                                    .background(accentColor)
                                    .clipShape(Capsule())
                            }
                        }
                    }
                    .padding(.horizontal)

                    // Visual 3-Column Preview Grid of CamTu PNG Frames
                    ScrollView {
                        LazyVGrid(
                            columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 3),
                            spacing: 12
                        ) {
                            ForEach(matchingRemoteFrames) { frame in
                                let isChosen = selectedRemotePTB?.id == frame.id
                                Button {
                                    selectedRemotePTB = frame
                                    ptbLayout = frame.layout
                                    ptbTheme = .none
                                    ptbShots.removeAll()
                                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                                    showFilterPTBSheet = false
                                    Task {
                                        isLoadingPTBFrame = true
                                        let loaded = await SharedStore.shared.loadOrDownloadPTBFrame(frame: frame)
                                        isLoadingPTBFrame = false
                                        showToast(loaded != nil ? "Đã chọn \(frame.name) ✨" : "Không tải được khung PNG")
                                    }
                                } label: {
                                    VStack(spacing: 6) {
                                        ZStack {
                                            LinearGradient(
                                                colors: frame.badgeColors.map { Color(hex: $0) },
                                                startPoint: .topLeading,
                                                endPoint: .bottomTrailing
                                            )
                                            AsyncImage(url: URL(string: frame.imageURL)) { phase in
                                                switch phase {
                                                case .success(let image):
                                                    image
                                                        .resizable()
                                                        .scaledToFill()
                                                default:
                                                    Image(systemName: "photo.on.rectangle")
                                                        .font(.system(size: 22))
                                                        .foregroundColor(.white.opacity(0.6))
                                                }
                                            }
                                        }
                                        .aspectRatio(1, contentMode: .fit)
                                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                                .stroke(isChosen ? accentColor : Color.white.opacity(0.18), lineWidth: isChosen ? 3 : 1)
                                        )

                                        Text(frame.name)
                                            .font(.system(size: 11, weight: .semibold, design: .rounded))
                                            .foregroundColor(isChosen ? accentColor : .white)
                                            .lineLimit(1)
                                    }
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.horizontal)
                        .padding(.top, 4)

                        // Offline local frames fallback strip
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Khung Offline (Không cần mạng)")
                                .font(.system(size: 13, weight: .bold, design: .rounded))
                                .foregroundColor(.white.opacity(0.75))
                                .padding(.horizontal)

                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 8) {
                                    ForEach(PhotoboothFrameTheme.allCases) { theme in
                                        Button {
                                            selectedRemotePTB = nil
                                            ptbLayout = ptbSheetLayoutTab
                                            ptbTheme = theme
                                            ptbShots.removeAll()
                                            showFilterPTBSheet = false
                                        } label: {
                                            Text(theme.rawValue)
                                                .font(.system(size: 12, weight: .semibold, design: .rounded))
                                                .foregroundColor((selectedRemotePTB == nil && ptbTheme == theme) ? .black : .white)
                                                .padding(.horizontal, 12)
                                                .padding(.vertical, 7)
                                                .background((selectedRemotePTB == nil && ptbTheme == theme) ? accentColor : Color.black.opacity(0.3))
                                                .clipShape(Capsule())
                                        }
                                    }
                                }
                                .padding(.horizontal)
                            }
                        }
                        .padding(.top, 14)
                        .padding(.bottom, 20)
                    }
                } else {
                    // 19 Camera Filters Grid
                    ScrollView {
                        LazyVGrid(
                            columns: Array(repeating: GridItem(.flexible(), spacing: 12), count: 4),
                            spacing: 16
                        ) {
                            ForEach(CameraFilterType.allCases) { filter in
                                Button {
                                    selectedFilter = filter
                                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                                    if let raw = rawCapturedImage { applyFilterAsync(filter: filter, to: raw) }
                                } label: {
                                    VStack(spacing: 6) {
                                        Circle()
                                            .fill(LinearGradient(colors: filter.previewColors.map { Color(hex: $0) }, startPoint: .topLeading, endPoint: .bottomTrailing))
                                            .frame(width: 58, height: 58)
                                            .overlay(Circle().stroke(selectedFilter == filter ? accentColor : Color.white.opacity(0.22), lineWidth: selectedFilter == filter ? 3 : 1))
                                        Text(filter.rawValue)
                                            .font(.system(size: 11, weight: .semibold, design: .rounded))
                                            .foregroundColor(selectedFilter == filter ? accentColor : .white)
                                            .lineLimit(1)
                                    }
                                }
                            }
                        }
                        .padding()
                    }
                }
            }
            .background(
                LinearGradient(colors: currentTheme.bgHexColors.map { Color(hex: $0) }, startPoint: .top, endPoint: .bottom)
                    .ignoresSafeArea()
            )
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
    private var captionPickerSheet: some View {
        NavigationView {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    ForEach(CaptionStyle.sections, id: \.self) { sec in
                        let items = CaptionStyle.presets.filter { $0.section == sec }
                        if !items.isEmpty {
                            VStack(alignment: .leading, spacing: 10) {
                                Text(sec).font(.system(size: 15, weight: .bold, design: .rounded)).foregroundColor(.white)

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
                                            } else if style.id == "quote" {
                                                captionText = CaptionStyle.quotePool.randomElement() ?? style.defaultText
                                            } else if style.id == "breaking_news" {
                                                captionText = CaptionStyle.breakingNewsPool.randomElement() ?? style.defaultText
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
            .background(
                LinearGradient(colors: currentTheme.bgHexColors.map { Color(hex: $0) }, startPoint: .top, endPoint: .bottom)
                    .ignoresSafeArea()
            )
            .navigationTitle("Chú thích CamTu")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Đóng") { showCaptionSheet = false }.foregroundColor(accentColor)
                }
            }
        }
        .preferredColorScheme(.dark)
    }

    private func applyFilterAsync(filter: CameraFilterType, to raw: UIImage) {
        DispatchQueue.global(qos: .userInitiated).async {
            let result = FilterEngine.shared.apply(filter: filter, to: raw)
            DispatchQueue.main.async { self.previewImage = result }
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
        let remotePTB = selectedRemotePTB

        DispatchQueue.global(qos: .userInitiated).async {
            let filtered = FilterEngine.shared.apply(filter: currentFilter, to: image)
            DispatchQueue.main.async {
                if currentLayout == .single && currentTheme == .none && remotePTB == nil {
                    self.rawCapturedImage = image
                    self.previewImage = filtered
                    self.previewVideoURL = nil
                } else {
                    self.ptbShots.append(filtered)
                    if self.ptbShots.count >= currentLayout.shotCount {
                        let shotsCopy = self.ptbShots
                        self.ptbShots.removeAll()
                        Task.detached(priority: .userInitiated) {
                            var overlayImg: UIImage? = nil
                            if let remotePTB {
                                overlayImg = SharedStore.shared.loadCachedPTBFrame(id: remotePTB.id)
                                if overlayImg == nil {
                                    overlayImg = await SharedStore.shared.loadOrDownloadPTBFrame(frame: remotePTB)
                                }
                            }
                            let composed = FilterEngine.shared.composePhotobooth(
                                shots: shotsCopy,
                                layout: currentLayout,
                                theme: currentTheme,
                                overlayPNG: overlayImg
                            )
                            await MainActor.run {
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

    private func resetEditorInstantly(keepTempFilesForSave: Bool = false) {
        let oldVidURL = previewVideoURL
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
        withAnimation(.easeOut(duration: 0.2)) { toastMessage = text }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
            withAnimation(.easeOut(duration: 0.2)) {
                if toastMessage == text { toastMessage = nil }
            }
        }
    }
}
