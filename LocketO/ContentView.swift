// ============================================================
//  Locket O — V19 Native UIKit Vertical Paging, Instant Shutter & Sliding Captions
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

    // nil = Mọi người | "__me__" = Bạn | friend.id = 1 người bạn cụ thể
    @State private var selectedFriendFilterID: String? = nil
    @State private var showHistoryFilterMenu: Bool = false
    @State private var historyReplyText: String = ""
    @State private var activityPostForSheet: LocketPost? = nil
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
    @State private var editorPreviewBaseImage: UIImage?
    @State private var previewImage: UIImage?
    @State private var previewVideoURL: URL?
    @State private var isPrivatePost: Bool = false
    @State private var quickCaptionIndex: Int = 0
    @State private var extraCarouselStyle: CaptionStyle? = nil
    @State private var editorSheetTab: Int = 0 // 0 = Chú thích | 1 = Bộ lọc
    @State private var showEditorPlusSheet: Bool = false
    @State private var filterIndicatorText: String? = nil
    @State private var shutterFlashOpacity: Double = 0.0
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

    private var quickCaptionPresets: [CaptionStyle] {
        let ids = ["classic", "voice_caption", "gold", "time_now", "breaking_news", "st_cute_hong", "chill_hoang_hon"]
        var list = ids.map { CaptionStyle.find(by: $0) }
        if let extra = extraCarouselStyle, !list.contains(where: { $0.id == extra.id }) {
            list.append(extra)
        }
        return list
    }

    private var shouldCameraSessionRun: Bool {
        selectedTab == 1 && activePageID == "camera" && !isEditingCapture && !showSettingsSheet && !showFriendsAccountSheet
    }

    @State private var stopCameraWorkItem: DispatchWorkItem?

    private func syncCameraSessionState() {
        stopCameraWorkItem?.cancel()
        stopCameraWorkItem = nil
        if shouldCameraSessionRun {
            camera.startSession()
        } else {
            // Keep camera warm for 1.8s so quick swipes back & forth have ZERO restart freeze
            let work = DispatchWorkItem {
                if !self.shouldCameraSessionRun {
                    self.camera.stopSession()
                }
            }
            stopCameraWorkItem = work
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.8, execute: work)
        }
    }

    private var isEditingCapture: Bool {
        previewImage != nil || previewVideoURL != nil
    }

    @State private var cachedFilteredPosts: [LocketPost] = []
    @State private var cachedUnseenCount: Int = 0
    @State private var cachedFriendsByID: [String: FriendProfile] = [:]

    private func rebuildFeedCaches() {
        let fMap = Dictionary(uniqueKeysWithValues: cloud.friends.map { ($0.id, $0) })
        cachedFriendsByID = fMap

        if let filterID = selectedFriendFilterID {
            if filterID == "__me__" {
                cachedFilteredPosts = posts.filter { SharedStore.shared.isMyOwnPost($0) }
            } else {
                cachedFilteredPosts = posts.filter { $0.authorID == filterID }
            }
        } else {
            cachedFilteredPosts = posts
        }

        cachedUnseenCount = posts.reduce(into: 0) { count, post in
            if !SharedStore.shared.isMyOwnPost(post) && !seenPostIDs.contains(post.id.uuidString) {
                count += 1
            }
        }
    }

    private var unseenFriendPostsCount: Int { cachedUnseenCount }

    @State private var seenDebounceWorkItem: DispatchWorkItem?

    private func markPostSeen(_ postID: UUID) {
        let idStr = postID.uuidString
        guard !seenPostIDs.contains(idStr) else { return }
        if let post = posts.first(where: { $0.id == postID }), SharedStore.shared.isMyOwnPost(post) {
            return
        }
        seenDebounceWorkItem?.cancel()
        let item = DispatchWorkItem {
            SharedStore.shared.markPostAsSeen(postID)
            DispatchQueue.main.async {
                if !self.seenPostIDs.contains(idStr) {
                    self.seenPostIDs.insert(idStr)
                }
            }
        }
        seenDebounceWorkItem = item
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35, execute: item)
    }

    private var filteredPosts: [LocketPost] { cachedFilteredPosts }

    private var currentActiveFeedPost: LocketPost? {
        guard let idStr = activePageID, idStr != "camera", idStr != "empty_feed" else { return nil }
        return filteredPosts.first { $0.id.uuidString == idStr }
    }

    private var isViewingHistoryFeed: Bool {
        selectedTab == 1 && !isEditingCapture && activePageID != "camera"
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
                        withAnimation(.snappy(duration: 0.22)) { selectedTab = 1 }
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
                        withAnimation(.snappy(duration: 0.22)) { selectedTab = 1 }
                    },
                    onOpenFriendsAccount: {
                        showFriendsAccountSheet = true
                    }
                )
                .tag(2)
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .ignoresSafeArea(edges: .bottom)

            // ONE SHARED PERSISTENT FLOATING BOTTOM DOCK across Kỷ niệm <-> Camera <-> Tin nhắn!
            if !isEditingCapture && (selectedTab != 1 || activePageID == "camera") {
                VStack {
                    Spacer()
                    sharedFloatingBottomDock
                        .padding(.bottom, 10)
                }
                .zIndex(5)
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }

            // STICKY LOCKET-STYLE HISTORY HEADER + FILTER DROPDOWN + STICKY BOTTOM BAR!
            if isViewingHistoryFeed {
                VStack(spacing: 0) {
                    stickyHistoryTopBar
                        .frame(height: 44)
                        .padding(.horizontal, 16)
                        .padding(.top, 4)

                    Spacer()

                    if let post = currentActiveFeedPost {
                        stickyHistoryBottomArea(for: post)
                            .animation(.easeOut(duration: 0.18), value: post.id)
                    } else {
                        stickyHistoryDockRow(for: nil)
                            .padding(.bottom, 10)
                    }
                }
                .zIndex(6)

                if showHistoryFilterMenu {
                    ZStack(alignment: .top) {
                        Color.black.opacity(0.45)
                            .ignoresSafeArea()
                            .onTapGesture {
                                withAnimation(.easeOut(duration: 0.18)) {
                                    showHistoryFilterMenu = false
                                }
                            }

                        historyFilterDropdownCard
                            .padding(.top, 58)
                            .padding(.horizontal, 44)
                            .transition(.scale(scale: 0.94, anchor: .top).combined(with: .opacity))
                    }
                    .zIndex(8)
                }
            }

            if isEditingCapture {
                captureEditorOverlay
                    .zIndex(10)
                    .transition(.opacity.combined(with: .scale(scale: 0.97)))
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
            rebuildFeedCaches()
            SharedStore.shared.syncWidgetSnapshot(posts: posts)
            SharedStore.shared.prefetchThumbnails(fileNames: posts.prefix(30).map { $0.imageFileName })
            syncCameraSessionState()
            Task {
                if cloud.isCloudReady {
                    await cloud.refreshAll()
                    posts = SharedStore.shared.loadPosts()
                    SharedStore.shared.prefetchThumbnails(fileNames: posts.prefix(30).map { $0.imageFileName })
                }
            }
        }
        .onChange(of: shouldCameraSessionRun) { _, _ in
            syncCameraSessionState()
        }
        .onChange(of: posts) { _, _ in rebuildFeedCaches() }
        .onChange(of: selectedFriendFilterID) { _, _ in rebuildFeedCaches() }
        .onChange(of: seenPostIDs) { _, _ in rebuildFeedCaches() }
        .onChange(of: cloud.friends) { _, _ in rebuildFeedCaches() }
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
        .sheet(isPresented: $showEditorPlusSheet) {
            editorPlusSheet
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $showCaptionSheet) {
            editorPlusSheet
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
        }
        .sheet(item: $activityPostForSheet) { post in
            postActivitySheet(for: post)
                .presentationDetents([.medium])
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

    // MARK: - TAB 1: NATIVE UIKIT VERTICAL PAGING (Exact Same 120Hz Engine as Horizontal TabView!)
    private var verticalPageIDs: [String] {
        if filteredPosts.isEmpty {
            return ["camera", "empty_feed"]
        }
        return ["camera"] + filteredPosts.map { $0.id.uuidString }
    }

    private var verticalCameraAndFeedTab: some View {
        let cardSide = max(260, UIScreen.main.bounds.width - 12)
        let friendsByID = cachedFriendsByID
        let postsByID = Dictionary(uniqueKeysWithValues: filteredPosts.map { ($0.id.uuidString, $0) })
        let pageIDs = verticalPageIDs

        return NativeVerticalPager(
            pageIDs: pageIDs,
            activePageID: $activePageID,
            pageBuilder: { pageID in
                if pageID == "camera" {
                    return AnyView(cameraPage)
                } else if pageID == "empty_feed" {
                    return AnyView(emptyFeedPage)
                } else if let post = postsByID[pageID] {
                    let isMine = SharedStore.shared.isMyOwnPost(post)
                    let resolvedBadge: ProfileBadge = {
                        if isMine { return currentProfileBadge }
                        if let bid = post.authorBadgeID, let b = ProfileBadge(rawValue: bid) { return b }
                        return .none
                    }()
                    let friend = post.authorID.flatMap { friendsByID[$0] }
                    let isVisible = (selectedTab == 1 && activePageID == pageID && !isEditingCapture)
                    let isAudioPlaying = (audio.isPlaying && audio.playingPostID == post.id)
                    return AnyView(
                        FeedPostPageCard(
                            post: post,
                            cardSide: cardSide,
                            isMine: isMine,
                            resolvedBadge: resolvedBadge,
                            friendEmoji: friend?.avatarEmoji,
                            friendDisplayName: friend?.displayName,
                            accentColor: accentColor,
                            isThisPageVisible: isVisible,
                            isVideoMuted: isVideoMuted,
                            isAudioPlaying: isAudioPlaying,
                            onToggleVideoMute: {
                                isVideoMuted.toggle()
                                HapticEngine.shared.light()
                            },
                            onPlayVoice: { voiceName in
                                let url = SharedStore.shared.audioURL(fileName: voiceName)
                                audio.play(url: url, postID: post.id)
                            }
                        )
                    )
                } else {
                    return AnyView(emptyFeedPage)
                }
            }
        )
        .onChange(of: activePageID) { _, newID in
            if let idStr = newID, let uuid = UUID(uuidString: idStr) {
                markPostSeen(uuid)
                prefetchSurroundingPosts(around: uuid)
            } else if newID == "camera" {
                prefetchInitialFeedPosts()
            }
        }
        .onAppear {
            prefetchInitialFeedPosts()
        }
        .ignoresSafeArea(edges: .bottom)
    }

    private func prefetchInitialFeedPosts() {
        let names = filteredPosts.prefix(5).map { $0.imageFileName }
        SharedStore.shared.prefetchImages(fileNames: names)
    }

    private func prefetchSurroundingPosts(around postID: UUID) {
        let list = filteredPosts
        guard let idx = list.firstIndex(where: { $0.id == postID }) else { return }
        let start = max(0, idx - 2)
        let end = min(list.count - 1, idx + 3)
        let names = (start...end).map { list[$0].imageFileName }
        SharedStore.shared.prefetchImages(fileNames: names)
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
                        .gesture(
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
                } else if let errMsg = camera.errorMessage {
                    VStack(spacing: 10) {
                        Image(systemName: "camera.fill").font(.system(size: 34)).foregroundColor(.gray)
                        Text(errMsg)
                            .font(.system(size: 14, design: .rounded))
                            .foregroundColor(.gray)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal)
                    }
                    .frame(width: side, height: side)
                    .background(Color(hex: "#161618"))
                } else {
                    Color.black.opacity(0.45)
                        .frame(width: side, height: side)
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

                Color.white
                    .opacity(shutterFlashOpacity)
                    .allowsHitTesting(false)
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
                if let latest = posts.first {
                    AsyncThumbImageView(fileName: latest.imageFileName)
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
                                HapticEngine.shared.heavy()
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
                            HapticEngine.shared.medium()
                            shutterFlashOpacity = 0.72
                            withAnimation(.easeOut(duration: 0.16)) {
                                shutterFlashOpacity = 0.0
                            }
                            camera.capturePhoto()
                        }
                    }
            )

            Spacer()

            Button {
                HapticEngine.shared.light()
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
        .background(Color.black.opacity(0.46))
        .clipShape(Capsule())
        .overlay(
            Capsule()
                .stroke(Color.white.opacity(0.12), lineWidth: 1)
        )
    }

    @ViewBuilder
    private func dockButton(tab: Int, systemName: String, badge: Int) -> some View {
        let isActive = (selectedTab == tab)
        Button {
            HapticEngine.shared.light()
            withAnimation(.snappy(duration: 0.22)) {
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
        .buttonStyle(CrispTapButtonStyle())
    }

    // MARK: - INSTANT CAPTURE EDITOR OVERLAY (Locket-Style: Top-Right Save, Swipe Filter, Dots Caption, +✨ Sheet, Circular Recipients)
    private var captureEditorOverlay: some View {
        let cardSide = max(260, UIScreen.main.bounds.width - 12)
        return ZStack {
            LinearGradient(
                colors: currentTheme.bgHexColors.map { Color(hex: $0) },
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            VStack(spacing: 0) {
                // 1. Top Bar: "Gửi đến..." centered + Save/Download button top-right
                HStack {
                    if previewVideoURL != nil {
                        Text(String(format: "%.1fs", previewVideoDuration))
                            .font(.system(size: 13, weight: .bold, design: .monospaced))
                            .foregroundColor(.black)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(accentColor)
                            .clipShape(Capsule())
                    } else {
                        Color.clear.frame(width: 44, height: 44)
                    }

                    Spacer()

                    Text(previewVideoURL != nil ? "Xem lại Video" : "Gửi đến...")
                        .font(.system(size: 19, weight: .bold, design: .rounded))
                        .foregroundColor(.white)

                    Spacer()

                    Button {
                        HapticEngine.shared.light()
                        saveCurrentCaptureToPhotos()
                    } label: {
                        Image(systemName: "arrow.down.to.line")
                            .font(.system(size: 21, weight: .semibold))
                            .foregroundColor(.white)
                            .frame(width: 44, height: 44)
                    }
                }
                .frame(height: 44)
                .padding(.horizontal, 16)
                .padding(.top, 4)

                Spacer().frame(height: 24)

                // 2. Square Photo/Video Frame (Swipe Left/Right on Photo = Change Filter!)
                ZStack {
                    if let vidURL = previewVideoURL {
                        VideoLoopPlayerView(url: vidURL, isMuted: isVideoMuted, isPlaying: true)
                            .frame(width: cardSide, height: cardSide)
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
                            .frame(width: cardSide, height: cardSide)
                            .clipped()
                            .animation(.easeOut(duration: 0.16), value: selectedFilter)
                            .contentShape(Rectangle())
                            .gesture(
                                DragGesture(minimumDistance: 24)
                                    .onEnded { value in
                                        if abs(value.translation.width) > abs(value.translation.height) {
                                            cycleFilterAsync(forward: value.translation.width < 0)
                                        }
                                    }
                            )
                    }

                    // Brief Filter Name Pill when swiping filters
                    if let filterName = filterIndicatorText {
                        VStack {
                            Text(filterName)
                                .font(.system(size: 13, weight: .bold, design: .rounded))
                                .foregroundColor(.white)
                                .padding(.horizontal, 14)
                                .padding(.vertical, 6)
                                .background(Color.black.opacity(0.55))
                                .clipShape(Capsule())
                                .padding(.top, 16)
                            Spacer()
                        }
                        .transition(.opacity)
                        .allowsHitTesting(false)
                    }

                    // Optional Sticker Badge
                    if !selectedSticker.emoji.isEmpty {
                        VStack {
                            HStack {
                                Spacer()
                                Text(selectedSticker.emoji).font(.system(size: 46)).padding(18)
                            }
                            Spacer()
                        }
                        .allowsHitTesting(false)
                    }

                    // REAL Horizontal Sliding Caption Carousel (Slides smoothly with finger like Locket!)
                    VStack {
                        Spacer()
                        TabView(selection: $quickCaptionIndex) {
                            ForEach(Array(quickCaptionPresets.enumerated()), id: \.offset) { idx, style in
                                editorCaptionPill(for: style)
                                    .tag(idx)
                            }
                        }
                        .tabViewStyle(.page(indexDisplayMode: .never))
                        .frame(height: 62)
                        .padding(.bottom, 12)
                        .onChange(of: quickCaptionIndex) { _, newIdx in
                            let presets = quickCaptionPresets
                            guard newIdx >= 0 && newIdx < presets.count else { return }
                            let targetStyle = presets[newIdx]
                            if selectedStyle.id != targetStyle.id {
                                applyCaptionStyleSelection(targetStyle, updateIndex: false)
                                HapticEngine.shared.selection()
                            }
                        }
                    }
                }
                .frame(width: cardSide, height: cardSide)
                .clipShape(RoundedRectangle(cornerRadius: 48, style: .continuous))
                .padding(.horizontal, 6)

                // 3. Animated Pagination Dots directly below photo (Tap or Swipe to smoothly slide Captions!)
                HStack(spacing: 9) {
                    ForEach(Array(quickCaptionPresets.enumerated()), id: \.offset) { idx, _ in
                        let isActive = (quickCaptionIndex == idx)
                        let dist = abs(idx - quickCaptionIndex)
                        let dotSize: CGFloat = isActive ? 8.0 : (dist >= 4 ? 4.5 : 6.5)
                        Circle()
                            .fill(isActive ? Color.white : Color.white.opacity(0.38))
                            .frame(width: dotSize, height: dotSize)
                            .animation(.interactiveSpring(response: 0.25, dampingFraction: 0.78), value: quickCaptionIndex)
                            .onTapGesture {
                                withAnimation(.snappy(duration: 0.26)) {
                                    quickCaptionIndex = idx
                                }
                            }
                    }
                }
                .padding(.vertical, 14)
                .padding(.horizontal, 28)
                .contentShape(Rectangle())
                .gesture(
                    DragGesture(minimumDistance: 16)
                        .onEnded { value in
                            if abs(value.translation.width) > abs(value.translation.height) {
                                cycleQuickCaption(forward: value.translation.width < 0)
                            }
                        }
                )

                Spacer(minLength: 4)

                // 4. Middle Action Row: [✕]   [Send Paperplane Circle]   [+✨ Captions & Filters]
                HStack {
                    Button {
                        HapticEngine.shared.light()
                        resetEditorInstantly()
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 28, weight: .semibold))
                            .foregroundColor(.white)
                            .frame(width: 60, height: 60)
                    }

                    Spacer()

                    Button {
                        postCurrentCapture()
                    } label: {
                        ZStack {
                            Circle()
                                .fill(Color.white.opacity(0.2))
                                .frame(width: 82, height: 82)
                            Image(systemName: "paperplane")
                                .font(.system(size: 32, weight: .semibold))
                                .foregroundColor(.white)
                                .offset(x: -1, y: 1)
                        }
                    }

                    Spacer()

                    Button {
                        HapticEngine.shared.light()
                        editorSheetTab = 0
                        showEditorPlusSheet = true
                    } label: {
                        ZStack(alignment: .topTrailing) {
                            Image(systemName: "plus.circle")
                                .font(.system(size: 30, weight: .semibold))
                                .foregroundColor(.white)
                            Image(systemName: "sparkles")
                                .font(.system(size: 13, weight: .bold))
                                .foregroundColor(.white)
                                .offset(x: 6, y: -5)
                        }
                        .frame(width: 60, height: 60)
                    }
                }
                .padding(.horizontal, 36)

                Spacer(minLength: 8)

                // 5. Bottom Circular Recipient Row: [Riêng tư] | [Tất cả] [Bạn bè...]
                editorCircularRecipientBar
                    .padding(.bottom, 16)
            }
        }
        .buttonStyle(CrispTapButtonStyle())
    }

    private var editorCircularRecipientBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 16) {
                // Riêng tư (Private — only save to your own Locket/Widget)
                Button {
                    HapticEngine.shared.light()
                    isPrivatePost = true
                    selectedRecipientIDs.removeAll()
                } label: {
                    VStack(spacing: 6) {
                        ZStack {
                            Circle()
                                .fill(Color.white.opacity(0.14))
                                .frame(width: 48, height: 48)
                            Image(systemName: "lock.fill")
                                .font(.system(size: 18, weight: .semibold))
                                .foregroundColor(.white.opacity(0.9))
                        }
                        .overlay(
                            Circle()
                                .stroke(isPrivatePost ? accentColor : Color.clear, lineWidth: 2.5)
                        )
                        Text("Riêng tư")
                            .font(.system(size: 12, weight: isPrivatePost ? .bold : .medium, design: .rounded))
                            .foregroundColor(isPrivatePost ? accentColor : .white.opacity(0.75))
                    }
                }
                .buttonStyle(.plain)

                // Subtle vertical divider between Riêng tư and Tất cả
                Rectangle()
                    .fill(Color.white.opacity(0.18))
                    .frame(width: 1, height: 28)
                    .padding(.bottom, 18)

                // Tất cả (All Friends)
                let isAllSelected = (!isPrivatePost && selectedRecipientIDs.isEmpty)
                Button {
                    HapticEngine.shared.light()
                    isPrivatePost = false
                    selectedRecipientIDs.removeAll()
                } label: {
                    VStack(spacing: 6) {
                        ZStack {
                            Circle()
                                .fill(Color.white.opacity(0.16))
                                .frame(width: 48, height: 48)
                            Image(systemName: "person.2.fill")
                                .font(.system(size: 18, weight: .semibold))
                                .foregroundColor(.white)
                        }
                        .overlay(
                            Circle()
                                .stroke(isAllSelected ? accentColor : Color.clear, lineWidth: 2.5)
                        )
                        Text("Tất cả")
                            .font(.system(size: 12, weight: isAllSelected ? .bold : .medium, design: .rounded))
                            .foregroundColor(isAllSelected ? accentColor : .white.opacity(0.75))
                    }
                }
                .buttonStyle(.plain)

                // Individual Friends
                ForEach(cloud.friends) { friend in
                    let isSelected = (!isPrivatePost && selectedRecipientIDs.contains(friend.id))
                    Button {
                        HapticEngine.shared.light()
                        isPrivatePost = false
                        if isSelected { selectedRecipientIDs.remove(friend.id) }
                        else { selectedRecipientIDs.insert(friend.id) }
                    } label: {
                        VStack(spacing: 6) {
                            ZStack {
                                Circle()
                                    .fill(Color.white.opacity(0.14))
                                    .frame(width: 48, height: 48)
                                Text(friend.avatarEmoji)
                                    .font(.system(size: 22))
                            }
                            .overlay(
                                Circle()
                                    .stroke(isSelected ? accentColor : Color.clear, lineWidth: 2.5)
                            )
                            Text(friend.displayName)
                                .font(.system(size: 12, weight: isSelected ? .bold : .medium, design: .rounded))
                                .foregroundColor(isSelected ? accentColor : .white.opacity(0.75))
                                .lineLimit(1)
                                .frame(maxWidth: 64)
                        }
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 4)
        }
    }

    @ViewBuilder
    private func editorCaptionPill(for style: CaptionStyle) -> some View {
        let isVoicePill = (style.id == "voice_caption")
        HStack(spacing: 8) {
            if isVoicePill && previewVideoURL == nil {
                Button {
                    HapticEngine.shared.medium()
                    audio.toggleRecording()
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: audio.isRecording ? "stop.circle.fill" : "mic.fill")
                            .font(.system(size: 14, weight: .bold))
                        if audio.isRecording {
                            Text(String(format: "%.0fs", audio.recordedDuration))
                                .font(.system(size: 12, weight: .bold, design: .monospaced))
                        } else if audio.recordedURL == nil {
                            Text("Ghi âm")
                                .font(.system(size: 13, weight: .bold, design: .rounded))
                        }
                    }
                    .foregroundColor(.white)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(audio.isRecording ? Color.red : Color.white.opacity(0.2))
                    .clipShape(Capsule())
                }

                if let recURL = audio.recordedURL, !audio.isRecording {
                    Button {
                        audio.play(url: recURL)
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: audio.isPlaying ? "speaker.wave.3.fill" : "play.fill")
                                .font(.system(size: 12, weight: .bold))
                            Text(String(format: "%.0fs", max(1, audio.recordedDuration)))
                                .font(.system(size: 12, weight: .bold, design: .rounded))
                        }
                        .foregroundColor(.black)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 5)
                        .background(accentColor)
                        .clipShape(Capsule())
                    }
                }
            } else if !style.emoji.isEmpty {
                Text(style.emoji).font(.system(size: 16))
            }

            if selectedStyle.id == style.id {
                TextField(
                    isVoicePill ? "Ghi chú thêm..." : "Thêm một tin nhắn",
                    text: $captionText
                )
                .font(.system(size: 15, weight: .semibold, design: .rounded))
                .foregroundColor(Color(hex: style.textHexColor))
                .multilineTextAlignment(.center)
                .submitLabel(.done)
                .fixedSize(horizontal: false, vertical: true)
            } else {
                Text(style.defaultText.isEmpty ? (isVoicePill ? "Ghi âm Voice" : style.name) : style.defaultText)
                    .font(.system(size: 15, weight: .semibold, design: .rounded))
                    .foregroundColor(Color(hex: style.textHexColor))
                    .lineLimit(1)
            }
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 11)
        .background(
            LinearGradient(
                colors: style.bgHexColors.map { Color(hex: $0) },
                startPoint: .leading,
                endPoint: .trailing
            )
        )
        .clipShape(Capsule())
        .padding(.horizontal, 28)
    }

    private func cycleQuickCaption(forward: Bool) {
        let count = quickCaptionPresets.count
        guard count > 0 else { return }
        let next = forward ? min(count - 1, quickCaptionIndex + 1) : max(0, quickCaptionIndex - 1)
        withAnimation(.snappy(duration: 0.26)) {
            quickCaptionIndex = next
        }
    }

    private func applyCaptionStyleSelection(_ style: CaptionStyle, updateIndex: Bool = true) {
        selectedStyle = style
        if updateIndex {
            if let idx = quickCaptionPresets.firstIndex(where: { $0.id == style.id }) {
                withAnimation(.snappy(duration: 0.26)) { quickCaptionIndex = idx }
            } else {
                extraCarouselStyle = style
                DispatchQueue.main.async {
                    if let idx = self.quickCaptionPresets.firstIndex(where: { $0.id == style.id }) {
                        withAnimation(.snappy(duration: 0.26)) { self.quickCaptionIndex = idx }
                    }
                }
            }
        }
        if style.id == "time_now" {
            captionText = Date().formattedHourMinute()
        } else if style.id == "locket_count" {
            captionText = "Locket thứ \(posts.count + 1) 📸"
        } else if style.id == "quote" {
            captionText = CaptionStyle.quotePool.randomElement() ?? style.defaultText
        } else if style.id == "breaking_news" {
            captionText = CaptionStyle.breakingNewsPool.randomElement() ?? style.defaultText
        } else if style.id == "classic" || style.id == "voice_caption" {
            // Keep user's typed text or empty
        } else if !style.defaultText.isEmpty {
            captionText = style.defaultText
        }
    }

    private var emptyFeedPage: some View {
        VStack(spacing: 16) {
            Spacer()

            Image(systemName: "sparkles").font(.system(size: 46)).foregroundColor(accentColor)
            Text("Chưa có ảnh hay video nào")
                .font(.system(size: 19, weight: .bold, design: .rounded))
                .foregroundColor(.white)
            Text("Vuốt xuống hoặc chạm nút tròn bên dưới để về Camera chụp ảnh!")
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
        .padding(.top, 56)
        .padding(.bottom, 90)
    }

    // MARK: - STICKY HISTORY HEADER (Fixed while scrolling posts!)
    private var stickyHistoryTopBar: some View {
        HStack {
            Button {
                showSettingsSheet = true
            } label: {
                Image(systemName: "megaphone.fill")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(.white)
                    .frame(width: 44, height: 44)
                    .background(Color.black.opacity(0.32))
                    .clipShape(Circle())
            }

            Spacer()

            Button {
                HapticEngine.shared.light()
                withAnimation(.spring(response: 0.24, dampingFraction: 0.85)) {
                    showHistoryFilterMenu.toggle()
                }
            } label: {
                HStack(spacing: 6) {
                    Text(selectedFriendName)
                        .font(.system(size: 15, weight: .bold, design: .rounded))
                    Image(systemName: showHistoryFilterMenu ? "chevron.up" : "chevron.down")
                        .font(.system(size: 11, weight: .bold))
                }
                .foregroundColor(.white)
                .padding(.horizontal, 18)
                .padding(.vertical, 11)
                .background(Color.black.opacity(0.32))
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

    // MARK: - LOCKET-STYLE HISTORY FILTER DROPDOWN (Mọi người / Bạn / Từng bạn bè)
    private var historyFilterDropdownCard: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 0) {
                // Option 1: Mọi người
                historyFilterRow(
                    title: "Mọi người",
                    isSelected: selectedFriendFilterID == nil
                ) {
                    ZStack {
                        Circle()
                            .fill(Color.white.opacity(0.14))
                            .frame(width: 34, height: 34)
                        Image(systemName: "person.2.fill")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundColor(.white)
                    }
                } action: {
                    selectHistoryFilter(nil)
                }

                Divider().background(Color.white.opacity(0.1))

                // Option 2: Bạn (Only your own captured photos!)
                historyFilterRow(
                    title: "Bạn",
                    isSelected: selectedFriendFilterID == "__me__"
                ) {
                    UserAvatarView(
                        image: myAvatarImage,
                        initial: String(SharedStore.shared.displayName.prefix(1)).uppercased(),
                        frameStyle: avatarFrame,
                        accentColor: accentColor,
                        size: 34
                    )
                } action: {
                    selectHistoryFilter("__me__")
                }

                // Option 3+: Individual Friends
                ForEach(cloud.friends) { friend in
                    Divider().background(Color.white.opacity(0.1))
                    historyFilterRow(
                        title: friend.displayName,
                        isSelected: selectedFriendFilterID == friend.id
                    ) {
                        ZStack {
                            Circle()
                                .fill(Color.white.opacity(0.14))
                                .frame(width: 34, height: 34)
                            Text(friend.avatarEmoji)
                                .font(.system(size: 18))
                        }
                    } action: {
                        selectHistoryFilter(friend.id)
                    }
                }
            }
        }
        .frame(maxHeight: 360)
        .background(Color(hex: "#181A1E").opacity(0.95))
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .stroke(Color.white.opacity(0.14), lineWidth: 1)
        )
    }

    @ViewBuilder
    private func historyFilterRow<Leading: View>(
        title: String,
        isSelected: Bool,
        @ViewBuilder leading: () -> Leading,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 12) {
                leading()
                Text(title)
                    .font(.system(size: 16, weight: .bold, design: .rounded))
                    .foregroundColor(isSelected ? accentColor : .white)
                    .lineLimit(1)
                Spacer()
                Image(systemName: isSelected ? "checkmark" : "chevron.right")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundColor(isSelected ? accentColor : .white.opacity(0.45))
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func selectHistoryFilter(_ filterID: String?) {
        selectedFriendFilterID = filterID
        withAnimation(.easeOut(duration: 0.18)) {
            showHistoryFilterMenu = false
        }
        DispatchQueue.main.async {
            activePageID = filteredPosts.first?.id.uuidString ?? "empty_feed"
        }
    }

    // MARK: - STICKY HISTORY BOTTOM AREA (Own Post -> "✨ Hoạt động" | Friend Post -> "Tin nhắn..." + Emojis)
    @ViewBuilder
    private func stickyHistoryBottomArea(for post: LocketPost) -> some View {
        let isMine = SharedStore.shared.isMyOwnPost(post)
        let totalReactions = post.reactions.values.reduce(0, +)

        VStack(spacing: 14) {
            if isMine && post.isPrivate {
                // Private post: Locket-style "🔒 Riêng tư" pill
                HStack(spacing: 7) {
                    Image(systemName: "lock.fill")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(.white.opacity(0.65))
                    Text("Riêng tư")
                        .font(.system(size: 15, weight: .bold, design: .rounded))
                        .foregroundColor(.white.opacity(0.65))
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 11)
                .background(Color.white.opacity(0.14))
                .clipShape(Capsule())
            } else if isMine {
                // Own post: "✨ Hoạt động" pill with mini viewer/reactor circles
                Button {
                    HapticEngine.shared.light()
                    activityPostForSheet = post
                } label: {
                    HStack(spacing: 10) {
                        HStack(spacing: 5) {
                            Image(systemName: "sparkles")
                                .font(.system(size: 15, weight: .bold))
                                .foregroundColor(.white)
                            Text("Hoạt động")
                                .font(.system(size: 15, weight: .bold, design: .rounded))
                                .foregroundColor(.white)
                        }

                        if !cloud.friends.isEmpty || totalReactions > 0 {
                            HStack(spacing: -6) {
                                ForEach(Array(cloud.friends.prefix(4))) { f in
                                    Text(f.avatarEmoji)
                                        .font(.system(size: 13))
                                        .frame(width: 26, height: 26)
                                        .background(Color.black.opacity(0.55))
                                        .clipShape(Circle())
                                        .overlay(Circle().stroke(Color.white.opacity(0.35), lineWidth: 1))
                                }
                                if totalReactions > 0 {
                                    Text("+\(totalReactions)")
                                        .font(.system(size: 11, weight: .heavy, design: .rounded))
                                        .foregroundColor(.black)
                                        .frame(width: 26, height: 26)
                                        .background(accentColor)
                                        .clipShape(Circle())
                                }
                            }
                        } else {
                            Text("Chưa có lượt xem")
                                .font(.system(size: 12, weight: .medium, design: .rounded))
                                .foregroundColor(.white.opacity(0.6))
                        }
                    }
                    .padding(.horizontal, 18)
                    .padding(.vertical, 10)
                    .background(Color.black.opacity(0.48))
                    .clipShape(Capsule())
                    .overlay(Capsule().stroke(Color.white.opacity(0.14), lineWidth: 1))
                }
            } else {
                // Friend's post: Locket-style "Tin nhắn..." pill + quick reaction emojis
                HStack(spacing: 8) {
                    TextField("Tin nhắn...", text: $historyReplyText)
                        .font(.system(size: 15, weight: .medium, design: .rounded))
                        .foregroundColor(.white)
                        .submitLabel(.send)
                        .onSubmit {
                            sendQuickReply(to: post)
                        }

                    if !historyReplyText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                        Button {
                            sendQuickReply(to: post)
                        } label: {
                            Image(systemName: "paperplane.fill")
                                .font(.system(size: 14, weight: .bold))
                                .foregroundColor(.black)
                                .frame(width: 32, height: 32)
                                .background(accentColor)
                                .clipShape(Circle())
                        }
                    } else {
                        HStack(spacing: 8) {
                            ForEach(["❤️", "😂", "🔥", "😍"], id: \.self) { emoji in
                                Button {
                                    reactToPost(post, emoji: emoji)
                                } label: {
                                    Text(emoji).font(.system(size: 22))
                                }
                            }
                        }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .background(Color.black.opacity(0.48))
                .clipShape(Capsule())
                .overlay(Capsule().stroke(Color.white.opacity(0.14), lineWidth: 1))
                .padding(.horizontal, 16)
            }

            stickyHistoryDockRow(for: post)
                .padding(.bottom, 10)
        }
    }

    @ViewBuilder
    private func stickyHistoryDockRow(for post: LocketPost?) -> some View {
        HStack {
            // Left: Grid 2x2 -> Memories tab
            Button {
                HapticEngine.shared.light()
                withAnimation(.snappy(duration: 0.22)) {
                    selectedTab = 0
                }
            } label: {
                Image(systemName: "square.grid.2x2")
                    .font(.system(size: 21, weight: .semibold))
                    .foregroundColor(.white)
                    .frame(width: 48, height: 48)
                    .background(Color.black.opacity(0.32))
                    .clipShape(Circle())
            }

            Spacer()

            // Center Locket-style glass dock: [Calendar] (Camera Shutter) [Chat]
            HStack(spacing: 16) {
                Button {
                    HapticEngine.shared.light()
                    withAnimation(.snappy(duration: 0.22)) {
                        selectedTab = 0
                    }
                } label: {
                    Image(systemName: "calendar")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundColor(.white.opacity(0.7))
                        .frame(width: 40, height: 40)
                }

                Button {
                    HapticEngine.shared.medium()
                    withAnimation(.snappy(duration: 0.22)) {
                        activePageID = "camera"
                    }
                } label: {
                    ZStack {
                        Circle()
                            .stroke(accentColor, lineWidth: 3.5)
                            .frame(width: 48, height: 48)
                        Circle()
                            .fill(Color.white)
                            .frame(width: 38, height: 38)
                    }
                }

                Button {
                    HapticEngine.shared.light()
                    withAnimation(.snappy(duration: 0.22)) {
                        selectedTab = 2
                    }
                } label: {
                    ZStack(alignment: .topTrailing) {
                        Image(systemName: "message.fill")
                            .font(.system(size: 18, weight: .semibold))
                            .foregroundColor(.white.opacity(0.7))
                        if cloud.incomingRequests.count > 0 {
                            Text("\(cloud.incomingRequests.count)")
                                .font(.system(size: 10, weight: .heavy))
                                .foregroundColor(.black)
                                .frame(width: 17, height: 17)
                                .background(accentColor)
                                .clipShape(Circle())
                                .offset(x: 9, y: -7)
                        }
                    }
                    .frame(width: 40, height: 40)
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 6)
            .background(Color.black.opacity(0.46))
            .clipShape(Capsule())
            .overlay(Capsule().stroke(Color.white.opacity(0.14), lineWidth: 1))

            Spacer()

            // Right: Share / Action menu
            if let post {
                Menu {
                    Button {
                        SharedStore.shared.pinToWidget(post)
                        posts = SharedStore.shared.loadPosts()
                        showToast("Đã đặt làm ảnh Widget ✨")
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
                        if filteredPosts.isEmpty { activePageID = "camera" }
                    } label: { Label("Xóa bài này", systemImage: "trash") }
                } label: {
                    Image(systemName: "square.and.arrow.up")
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundColor(.white)
                        .frame(width: 48, height: 48)
                        .background(Color.black.opacity(0.32))
                        .clipShape(Circle())
                }
            } else {
                Color.clear.frame(width: 48, height: 48)
            }
        }
        .padding(.horizontal, 18)
    }

    private func reactToPost(_ post: LocketPost, emoji: String) {
        HapticEngine.shared.light()
        SharedStore.shared.addReaction(emoji: emoji, to: post.id)
        posts = SharedStore.shared.loadPosts()
        showToast("Đã thả \(emoji)")
        if let updated = posts.first(where: { $0.id == post.id }) {
            Task { await cloud.syncReaction(postID: post.id, reactions: updated.reactions) }
        }
    }

    private func sendQuickReply(to post: LocketPost) {
        let trimmed = historyReplyText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        historyReplyText = ""
        HapticEngine.shared.medium()
        if let friendID = post.authorID, friendID != "local_me" {
            Task {
                _ = await cloud.sendMessage(to: friendID, text: trimmed)
                showToast("Đã gửi tin nhắn 💌")
            }
        } else {
            showToast("Đã gửi phản hồi 💬")
        }
    }

    // MARK: - ACTIVITY SHEET FOR OWN POST (Ai đã xem & tương tác)
    @ViewBuilder
    private func postActivitySheet(for post: LocketPost) -> some View {
        let totalReactions = post.reactions.values.reduce(0, +)
        NavigationView {
            List {
                Section("Tương tác cảm xúc (\(totalReactions))") {
                    if post.reactions.isEmpty {
                        Text("Chưa có ai thả cảm xúc cho ảnh này.")
                            .font(.footnote)
                            .foregroundColor(.white.opacity(0.7))
                    } else {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 10) {
                                ForEach(post.reactions.sorted(by: { $0.value > $1.value }), id: \.key) { emoji, count in
                                    HStack(spacing: 5) {
                                        Text(emoji).font(.system(size: 20))
                                        Text("\(count)")
                                            .font(.system(size: 14, weight: .bold, design: .rounded))
                                            .foregroundColor(.white)
                                    }
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 7)
                                    .background(Color.white.opacity(0.12))
                                    .clipShape(Capsule())
                                }
                            }
                            .padding(.vertical, 4)
                        }
                    }
                }
                .listRowBackground(Color.black.opacity(0.28))

                Section("Đã gửi đến (\(post.recipientIDs.isEmpty ? cloud.friends.count : post.recipientIDs.count) bạn bè)") {
                    if cloud.friends.isEmpty {
                        Text("Chỉ mình bạn xem (chưa kết bạn trên Locket O).")
                            .font(.footnote)
                            .foregroundColor(.white.opacity(0.7))
                    } else {
                        let visibleFriends = post.recipientIDs.isEmpty
                            ? cloud.friends
                            : cloud.friends.filter { post.recipientIDs.contains($0.id) }
                        ForEach(visibleFriends) { f in
                            HStack(spacing: 12) {
                                Text(f.avatarEmoji)
                                    .font(.title3)
                                    .frame(width: 36, height: 36)
                                    .background(Color.white.opacity(0.1))
                                    .clipShape(Circle())
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(f.displayName).fontWeight(.semibold).foregroundColor(.white)
                                    Text("@\(f.friendCode)").font(.caption).foregroundColor(.white.opacity(0.65))
                                }
                                Spacer()
                                Image(systemName: "eye.fill")
                                    .font(.caption)
                                    .foregroundColor(accentColor)
                            }
                        }
                    }
                }
                .listRowBackground(Color.black.opacity(0.28))
            }
            .listStyle(.insetGrouped)
            .scrollContentBackground(.hidden)
            .background(
                LinearGradient(colors: currentTheme.bgHexColors.map { Color(hex: $0) }, startPoint: .top, endPoint: .bottom)
                    .ignoresSafeArea()
            )
            .navigationTitle("Hoạt động")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Đóng") { activityPostForSheet = nil }
                        .foregroundColor(accentColor)
                        .fontWeight(.bold)
                }
            }
        }
        .preferredColorScheme(.dark)
    }

    private var selectedFriendName: String {
        guard let fid = selectedFriendFilterID else { return "Mọi người" }
        if fid == "__me__" { return "Bạn" }
        if let f = cloud.friends.first(where: { $0.id == fid }) {
            return f.displayName
        }
        return "Mọi người"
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
                                    HapticEngine.shared.light()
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
                                            CachedPTBThumbView(frame: frame)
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
                                    HapticEngine.shared.light()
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
    // MARK: - UNIFIED 2-TAB "+✨" SHEET (Bên Chú thích + Voice | Bên Bộ lọc)
    private var editorPlusSheet: some View {
        NavigationView {
            VStack(spacing: 12) {
                Picker("Mục chỉnh sửa", selection: $editorSheetTab) {
                    Text("💬 Chú thích & Voice").tag(0)
                    Text("🎞️ Bộ lọc (\(CameraFilterType.allCases.count))").tag(1)
                }
                .pickerStyle(.segmented)
                .padding(.horizontal)
                .padding(.top, 6)

                if editorSheetTab == 0 {
                    ScrollView(showsIndicators: false) {
                        VStack(alignment: .leading, spacing: 18) {
                            // Dedicated Voice Caption card at top!
                            if previewVideoURL == nil {
                                VStack(alignment: .leading, spacing: 10) {
                                    Text("🎙️ Caption Ghi âm (Voice)")
                                        .font(.system(size: 15, weight: .bold, design: .rounded))
                                        .foregroundColor(.white)

                                    HStack(spacing: 10) {
                                        Button {
                                            selectedStyle = CaptionStyle.find(by: "voice_caption")
                                            if let vIdx = quickCaptionPresets.firstIndex(where: { $0.id == "voice_caption" }) {
                                                quickCaptionIndex = vIdx
                                            }
                                            audio.toggleRecording()
                                        } label: {
                                            Label(
                                                audio.isRecording ? String(format: "Dừng ghi %.0fs", audio.recordedDuration) : (audio.recordedURL != nil ? "Ghi âm lại" : "Bắt đầu ghi âm"),
                                                systemImage: audio.isRecording ? "stop.circle.fill" : "mic.fill"
                                            )
                                            .font(.system(size: 14, weight: .bold, design: .rounded))
                                            .foregroundColor(audio.isRecording ? .white : .black)
                                            .padding(.horizontal, 16)
                                            .padding(.vertical, 10)
                                            .background(audio.isRecording ? Color.red : accentColor)
                                            .clipShape(Capsule())
                                        }

                                        if let recURL = audio.recordedURL, !audio.isRecording {
                                            Button {
                                                audio.play(url: recURL)
                                            } label: {
                                                Label(
                                                    audio.isPlaying ? "Đang phát" : String(format: "Nghe %.0fs", max(1, audio.recordedDuration)),
                                                    systemImage: audio.isPlaying ? "speaker.wave.3.fill" : "play.fill"
                                                )
                                                .font(.system(size: 13, weight: .bold, design: .rounded))
                                                .foregroundColor(.white)
                                                .padding(.horizontal, 14)
                                                .padding(.vertical, 10)
                                                .background(Color.white.opacity(0.16))
                                                .clipShape(Capsule())
                                            }

                                            Button {
                                                audio.clearRecording()
                                            } label: {
                                                Image(systemName: "trash")
                                                    .font(.system(size: 14, weight: .semibold))
                                                    .foregroundColor(.red.opacity(0.9))
                                                    .frame(width: 38, height: 38)
                                                    .background(Color.white.opacity(0.12))
                                                    .clipShape(Circle())
                                            }
                                        }
                                    }
                                }
                                .padding(14)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(Color.black.opacity(0.26))
                                .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                            }

                            // Compact Sticker Strip
                            VStack(alignment: .leading, spacing: 8) {
                                Text("✨ Nhãn dán góc ảnh")
                                    .font(.system(size: 14, weight: .bold, design: .rounded))
                                    .foregroundColor(.white)
                                ScrollView(.horizontal, showsIndicators: false) {
                                    HStack(spacing: 10) {
                                        ForEach(StickerBadge.presets) { sticker in
                                            Button {
                                                selectedSticker = sticker
                                                HapticEngine.shared.light()
                                            } label: {
                                                Text(sticker.emoji.isEmpty ? "✕" : sticker.emoji)
                                                    .font(.system(size: 22))
                                                    .frame(width: 42, height: 42)
                                                    .background(selectedSticker.id == sticker.id ? accentColor.opacity(0.35) : Color.black.opacity(0.28))
                                                    .clipShape(Circle())
                                                    .overlay(
                                                        Circle().stroke(selectedSticker.id == sticker.id ? accentColor : Color.clear, lineWidth: 2)
                                                    )
                                            }
                                        }
                                    }
                                }
                            }

                            // All CamTu Caption Sections
                            ForEach(CaptionStyle.sections, id: \.self) { sec in
                                let items = CaptionStyle.presets.filter { $0.section == sec }
                                if !items.isEmpty {
                                    VStack(alignment: .leading, spacing: 10) {
                                        Text(sec).font(.system(size: 15, weight: .bold, design: .rounded)).foregroundColor(.white)

                                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 145), spacing: 10)], spacing: 10) {
                                            ForEach(items) { style in
                                                Button {
                                                    applyCaptionStyleSelection(style)
                                                    if style.id == "voice_caption" && previewVideoURL == nil {
                                                        // Keep sheet open or let user record immediately
                                                        showEditorPlusSheet = false
                                                    } else {
                                                        showEditorPlusSheet = false
                                                    }
                                                } label: {
                                                    CaptionPillView(
                                                        text: style.defaultText.isEmpty ? style.name : style.defaultText,
                                                        style: style,
                                                        hasVoice: style.id == "voice_caption",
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
                } else {
                    // Tab 1: Filters Grid (19 Filters)
                    ScrollView(showsIndicators: false) {
                        VStack(spacing: 12) {
                            Text("Mẹo: Bạn cũng có thể vuốt trái / phải trực tiếp trên ảnh để đổi bộ lọc nhanh.")
                                .font(.system(size: 12, design: .rounded))
                                .foregroundColor(.white.opacity(0.68))
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(.horizontal)

                            LazyVGrid(
                                columns: Array(repeating: GridItem(.flexible(), spacing: 12), count: 4),
                                spacing: 16
                            ) {
                                ForEach(CameraFilterType.allCases) { filter in
                                    Button {
                                        selectedFilter = filter
                                        HapticEngine.shared.light()
                                        if let base = editorPreviewBaseImage ?? rawCapturedImage {
                                            applyFilterAsync(filter: filter, to: base)
                                        }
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
                            .padding(.horizontal)
                            .padding(.bottom, 20)
                        }
                    }
                }
            }
            .background(
                LinearGradient(colors: currentTheme.bgHexColors.map { Color(hex: $0) }, startPoint: .top, endPoint: .bottom)
                    .ignoresSafeArea()
            )
            .navigationTitle(editorSheetTab == 0 ? "Chú thích" : "Bộ lọc màu")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Xong") {
                        showEditorPlusSheet = false
                        showCaptionSheet = false
                    }
                    .foregroundColor(accentColor)
                    .fontWeight(.bold)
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
        guard let idx = all.firstIndex(of: selectedFilter),
              let base = editorPreviewBaseImage ?? rawCapturedImage else { return }
        let nextIdx = forward ? (idx + 1) % all.count : (idx - 1 + all.count) % all.count
        let nextFilter = all[nextIdx]
        selectedFilter = nextFilter
        HapticEngine.shared.light()
        withAnimation(.easeOut(duration: 0.15)) {
            filterIndicatorText = nextFilter.rawValue
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.1) {
            if filterIndicatorText == nextFilter.rawValue {
                withAnimation(.easeOut(duration: 0.2)) { filterIndicatorText = nil }
            }
        }
        applyFilterAsync(filter: nextFilter, to: base)
    }

    private func handleCapturedShot(_ image: UIImage) {
        let currentFilter = selectedFilter
        let currentLayout = ptbLayout
        let currentTheme = ptbTheme
        let remotePTB = selectedRemotePTB

        DispatchQueue.global(qos: .userInteractive).async {
            let previewBase = image.resized(maxDimension: 720)
            let filtered = (currentFilter == .original) ? image : FilterEngine.shared.apply(filter: currentFilter, to: previewBase)
            DispatchQueue.main.async {
                if currentLayout == .single && currentTheme == .none && remotePTB == nil {
                    self.rawCapturedImage = image
                    self.editorPreviewBaseImage = previewBase
                    withAnimation(.snappy(duration: 0.22)) {
                        self.previewImage = filtered
                        self.previewVideoURL = nil
                    }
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
                                self.editorPreviewBaseImage = composed.resized(maxDimension: 720)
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
        HapticEngine.shared.heavy()

        let vidURL = previewVideoURL
        let vidDur = previewVideoDuration
        let cap = captionText
        let style = selectedStyle
        let audURL = audio.recordedURL
        let audDur = audio.recordedDuration
        let stick = selectedSticker.emoji
        let filt = selectedFilter == .original ? nil : selectedFilter.rawValue
        let recipients = Array(selectedRecipientIDs)
        let sendPrivateOnly = isPrivatePost
        let finalFilter = selectedFilter
        let fullRaw = rawCapturedImage

        resetEditorInstantly(keepTempFilesForSave: true)

        DispatchQueue.global(qos: .userInitiated).async {
            let highResImg: UIImage = {
                if let fullRaw, finalFilter != .original, vidURL == nil {
                    return FilterEngine.shared.apply(filter: finalFilter, to: fullRaw)
                }
                return fullRaw ?? img
            }()
            let added = SharedStore.shared.addPost(
                image: highResImg,
                tempVideoURL: vidURL,
                videoDuration: vidDur,
                caption: cap,
                style: style,
                tempAudioURL: audURL,
                voiceDuration: audDur,
                stickerEmoji: stick,
                filterName: filt,
                recipientIDs: recipients,
                isPrivate: sendPrivateOnly
            )
            if let vidURL { try? FileManager.default.removeItem(at: vidURL) }
            if let audURL { try? FileManager.default.removeItem(at: audURL) }

            DispatchQueue.main.async {
                self.posts = SharedStore.shared.loadPosts()
                if let added {
                    self.showToast(sendPrivateOnly ? "Đã lưu riêng tư lên Widget 🔒" : (added.isVideo ? "Đã đăng Video! 🎬" : "Đã gửi lên Widget! 💛"))
                    if !sendPrivateOnly && self.cloud.isCloudReady {
                        Task { await self.cloud.uploadPostToCloud(post: added, image: highResImg) }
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
        editorPreviewBaseImage = nil
        previewImage = nil
        previewVideoURL = nil
        previewVideoDuration = 0
        captionText = ""
        selectedStyle = CaptionStyle.presets[0]
        quickCaptionIndex = 0
        extraCarouselStyle = nil
        selectedSticker = StickerBadge.presets[0]
        selectedRecipientIDs.removeAll()
        isPrivatePost = false
        showStickerBar = false
        filterIndicatorText = nil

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

// MARK: - Instant Memory + Disk Cached Photobooth Thumbnail View (Zero Re-download!)
struct CachedPTBThumbView: View {
    let frame: RemotePTBFrame
    @State private var uiImage: UIImage? = nil

    var body: some View {
        Group {
            if let img = uiImage ?? SharedStore.shared.loadCachedPTBThumb(id: frame.id) {
                Image(uiImage: img)
                    .resizable()
                    .scaledToFill()
            } else {
                ProgressView()
                    .tint(.white.opacity(0.65))
            }
        }
        .task(id: frame.id) {
            if uiImage == nil {
                uiImage = await SharedStore.shared.loadOrDownloadPTBThumb(frame: frame)
            }
        }
    }
}

// MARK: - Zero-Stutter Async Pre-Decoded Feed Image View (Instant NSCache Init)
struct AsyncPostImageView: View {
    let fileName: String
    @State private var uiImage: UIImage?

    init(fileName: String) {
        self.fileName = fileName
        _uiImage = State(initialValue: SharedStore.shared.loadCachedImage(fileName: fileName))
    }

    var body: some View {
        Group {
            if let img = uiImage {
                Image(uiImage: img)
                    .resizable()
                    .scaledToFill()
            } else {
                Color(hex: "#1C1C1E")
            }
        }
        .task(id: fileName) {
            if uiImage == nil {
                uiImage = await SharedStore.shared.loadImageAsync(fileName: fileName)
            }
        }
    }
}

// MARK: - Isolated Equatable History Card (Zero GeometryReader, Zero Re-render Mid-Swipe!)
struct FeedPostPageCard: View, Equatable {
    let post: LocketPost
    let cardSide: CGFloat
    let isMine: Bool
    let resolvedBadge: ProfileBadge
    let friendEmoji: String?
    let friendDisplayName: String?
    let accentColor: Color
    let isThisPageVisible: Bool
    let isVideoMuted: Bool
    let isAudioPlaying: Bool
    let onToggleVideoMute: () -> Void
    let onPlayVoice: (String) -> Void

    static func == (lhs: FeedPostPageCard, rhs: FeedPostPageCard) -> Bool {
        lhs.post == rhs.post &&
        lhs.cardSide == rhs.cardSide &&
        lhs.isMine == rhs.isMine &&
        lhs.resolvedBadge == rhs.resolvedBadge &&
        lhs.friendEmoji == rhs.friendEmoji &&
        lhs.friendDisplayName == rhs.friendDisplayName &&
        lhs.isThisPageVisible == rhs.isThisPageVisible &&
        lhs.isVideoMuted == rhs.isVideoMuted &&
        lhs.isAudioPlaying == rhs.isAudioPlaying
    }

    var body: some View {
        VStack(spacing: 0) {
            Spacer(minLength: 0)

            ZStack {
                if let vidName = post.videoFileName {
                    let vidURL = SharedStore.shared.videoURL(fileName: vidName)
                    VideoLoopPlayerView(url: vidURL, isMuted: isVideoMuted, isPlaying: isThisPageVisible)
                        .frame(width: cardSide, height: cardSide)
                        .clipped()

                    VStack {
                        HStack {
                            Button(action: onToggleVideoMute) {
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
                } else {
                    AsyncPostImageView(fileName: post.imageFileName)
                        .frame(width: cardSide, height: cardSide)
                        .clipped()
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
                            onPlayVoice(voiceName)
                        } label: {
                            HStack(spacing: 8) {
                                Image(systemName: isAudioPlaying ? "speaker.wave.3.fill" : "speaker.wave.2.fill")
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
            .frame(width: cardSide, height: cardSide)
            .clipShape(RoundedRectangle(cornerRadius: 48, style: .continuous))
            .padding(.horizontal, 6)

            // Author & Time row directly beneath the photo (matching Locket!)
            HStack(spacing: 7) {
                if isMine {
                    Text("Bạn")
                        .font(.system(size: 16, weight: .bold, design: .rounded))
                        .foregroundColor(.white)
                    if resolvedBadge != .none {
                        ProfileBadgeView(badge: resolvedBadge, size: 15)
                    }
                    Text(post.createdAt.compactTimeAgo())
                        .font(.system(size: 15, weight: .semibold, design: .rounded))
                        .foregroundColor(.white.opacity(0.6))
                } else {
                    ZStack {
                        Circle()
                            .fill(Color.white.opacity(0.14))
                            .frame(width: 28, height: 28)
                        Text(friendEmoji ?? String(post.authorName.prefix(1)).uppercased())
                            .font(.system(size: 14, weight: .bold))
                    }
                    .overlay(Circle().stroke(accentColor.opacity(0.7), lineWidth: 1))

                    Text(friendDisplayName ?? post.authorName)
                        .font(.system(size: 16, weight: .bold, design: .rounded))
                        .foregroundColor(.white)
                    if resolvedBadge != .none {
                        ProfileBadgeView(badge: resolvedBadge, size: 14)
                    }
                    Text(post.createdAt.compactTimeAgo())
                        .font(.system(size: 15, weight: .semibold, design: .rounded))
                        .foregroundColor(.white.opacity(0.6))
                }
            }
            .padding(.top, 16)

            Spacer(minLength: 0)
        }
        .padding(.top, 56)
        .padding(.bottom, 148)
    }
}

// MARK: - Native UIKit 120Hz Vertical Pager (Same Engine as Horizontal TabView(.page)!)
struct NativeVerticalPager: UIViewControllerRepresentable {
    let pageIDs: [String]
    @Binding var activePageID: String?
    let pageBuilder: (String) -> AnyView

    func makeCoordinator() -> Coordinator {
        Coordinator(parent: self)
    }

    func makeUIViewController(context: Context) -> UIPageViewController {
        let pvc = UIPageViewController(
            transitionStyle: .scroll,
            navigationOrientation: .vertical,
            options: [.interPageSpacing: 0]
        )
        pvc.view.backgroundColor = .clear
        pvc.dataSource = context.coordinator
        pvc.delegate = context.coordinator

        let initialID = activePageID ?? pageIDs.first ?? "camera"
        let firstVC = context.coordinator.viewController(for: initialID)
        pvc.setViewControllers([firstVC], direction: .forward, animated: false)
        context.coordinator.currentID = initialID
        return pvc
    }

    func updateUIViewController(_ pvc: UIPageViewController, context: Context) {
        let coord = context.coordinator
        coord.parent = self

        let targetID: String = {
            if let a = activePageID, pageIDs.contains(a) { return a }
            return pageIDs.first ?? "camera"
        }()

        // Keep visible & cached hosting controllers up-to-date
        if let visible = pvc.viewControllers?.first as? IdentifiedHostingController {
            if visible.pageID == targetID {
                visible.rootView = pageBuilder(targetID)
                coord.currentID = targetID
                coord.pruneCache(keepingAround: targetID)
                return
            }
        }

        // Programmatic page jump (e.g. tapped "Lịch sử", tapped Camera button, picked from Kỷ niệm, or changed filter)
        let oldIdx = coord.currentID.flatMap { pageIDs.firstIndex(of: $0) } ?? 0
        let newIdx = pageIDs.firstIndex(of: targetID) ?? 0
        let direction: UIPageViewController.NavigationDirection = (newIdx >= oldIdx) ? .forward : .reverse
        let targetVC = coord.viewController(for: targetID)
        targetVC.rootView = pageBuilder(targetID)
        coord.currentID = targetID
        pvc.setViewControllers([targetVC], direction: direction, animated: true)
        coord.pruneCache(keepingAround: targetID)
    }

    final class IdentifiedHostingController: UIHostingController<AnyView> {
        let pageID: String
        init(pageID: String, rootView: AnyView) {
            self.pageID = pageID
            super.init(rootView: rootView)
            self.view.backgroundColor = .clear
        }
        @objc required dynamic init?(coder aDecoder: NSCoder) {
            fatalError("init(coder:) has not been implemented")
        }
    }

    final class Coordinator: NSObject, UIPageViewControllerDataSource, UIPageViewControllerDelegate {
        var parent: NativeVerticalPager
        var currentID: String?
        private var cache: [String: IdentifiedHostingController] = [:]

        init(parent: NativeVerticalPager) {
            self.parent = parent
        }

        func viewController(for pageID: String) -> IdentifiedHostingController {
            if let existing = cache[pageID] {
                existing.rootView = parent.pageBuilder(pageID)
                return existing
            }
            let vc = IdentifiedHostingController(pageID: pageID, rootView: parent.pageBuilder(pageID))
            cache[pageID] = vc
            return vc
        }

        func pruneCache(keepingAround centerID: String) {
            guard cache.count > 10 else { return }
            let ids = parent.pageIDs
            let idx = ids.firstIndex(of: centerID) ?? 0
            let low = max(0, idx - 3)
            let high = min(ids.count - 1, idx + 3)
            var keep = Set<String>(["camera"])
            if low <= high {
                for i in low...high { keep.insert(ids[i]) }
            }
            for key in Array(cache.keys) where !keep.contains(key) {
                cache.removeValue(forKey: key)
            }
        }

        func pageViewController(_ pageViewController: UIPageViewController, viewControllerBefore viewController: UIViewController) -> UIViewController? {
            guard let idVC = viewController as? IdentifiedHostingController,
                  let idx = parent.pageIDs.firstIndex(of: idVC.pageID),
                  idx > 0 else { return nil }
            return self.viewController(for: parent.pageIDs[idx - 1])
        }

        func pageViewController(_ pageViewController: UIPageViewController, viewControllerAfter viewController: UIViewController) -> UIViewController? {
            guard let idVC = viewController as? IdentifiedHostingController,
                  let idx = parent.pageIDs.firstIndex(of: idVC.pageID),
                  idx + 1 < parent.pageIDs.count else { return nil }
            return self.viewController(for: parent.pageIDs[idx + 1])
        }

        func pageViewController(
            _ pageViewController: UIPageViewController,
            didFinishAnimating finished: Bool,
            previousViewControllers: [UIViewController],
            transitionCompleted completed: Bool
        ) {
            guard completed,
                  let currentVC = pageViewController.viewControllers?.first as? IdentifiedHostingController else { return }
            let landedID = currentVC.pageID
            currentID = landedID
            if parent.activePageID != landedID {
                parent.activePageID = landedID
            }
        }
    }
}
