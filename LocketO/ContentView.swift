// ============================================================
//  Locket O — V3 Gold & Friends Edition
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

    // Vertical Paging State ("camera" or post.id.uuidString)
    @State private var activePageID: String? = "camera"
    @State private var selectedFriendFilterID: String? = nil // nil = Tất cả bạn bè
    @State private var selectedRecipientIDs: Set<String> = [] // empty = gửi tất cả bạn bè

    // Gold Theme State
    @State private var accentColor: Color = Color(hex: SharedStore.shared.cameraTheme.accentHex)
    @State private var isGoldBadge: Bool = SharedStore.shared.isGoldBadgeEnabled

    // Capture & Editing State
    @State private var selectedPhotoItem: PhotosPickerItem?
    @State private var rawCapturedImage: UIImage?
    @State private var previewImage: UIImage?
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
    @State private var showGridSheet = false
    @State private var showFriendsSheet = false
    @State private var showSettingsSheet = false
    @State private var showFilterPTBSheet = false
    @State private var showCaptionSheet = false
    @State private var showStickerBar = false
    @State private var toastMessage: String?

    private let reactionEmojis = ["❤️", "😂", "🔥", "😍", "🥺"]

    private var filteredPosts: [LocketPost] {
        guard let filterID = selectedFriendFilterID else { return posts }
        return posts.filter { $0.authorID == filterID || $0.recipientIDs.contains(filterID) }
    }

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            // Authentic Locket Vertical Paging: Page 0 = Camera, Pages 1..N = Full-screen Feed Posts
            ScrollView(.vertical, showsIndicators: false) {
                LazyVStack(spacing: 0) {
                    cameraPage
                        .containerRelativeFrame([.horizontal, .vertical])
                        .id("camera")

                    ForEach(filteredPosts) { post in
                        feedPostPage(post)
                            .containerRelativeFrame([.horizontal, .vertical])
                            .id(post.id.uuidString)
                    }
                }
                .scrollTargetLayout()
            }
            .scrollTargetBehavior(.paging)
            .scrollPosition(id: $activePageID)
            .scrollDisabled(previewImage != nil) // Lock vertical swipe while editing a captured photo
            .ignoresSafeArea(edges: .bottom)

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
        .sheet(isPresented: $showGridSheet) {
            HistoryView(posts: $posts, accentColor: accentColor) { postID in
                withAnimation(.spring()) {
                    activePageID = postID.uuidString
                }
            }
        }
        .sheet(isPresented: $showFriendsSheet) {
            FriendsView(cloud: cloud, accentColor: accentColor) { msg in
                showToast(msg)
                posts = SharedStore.shared.loadPosts()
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

    // MARK: - PAGE 0: CAMERA SCREEN
    private var cameraPage: some View {
        VStack(spacing: 12) {
            topBar

            Spacer(minLength: 2)

            viewfinderCard

            if previewImage != nil {
                editingQuickBar
                recipientPickerBar
            } else if ptbLayout != .single {
                ptbProgressBar
            }

            Spacer(minLength: 2)

            bottomControls

            swipeUpHistoryHint
        }
        .padding(.horizontal, 16)
        .padding(.bottom, 22)
    }

    // MARK: - PAGE 1..N: FULL-SCREEN FEED POST (Locket Vertical Feed)
    @ViewBuilder
    private func feedPostPage(_ post: LocketPost) -> some View {
        VStack(spacing: 14) {
            // Feed Top Bar: Back to Camera + Friend Filter Menu + Grid Button
            HStack {
                Button {
                    withAnimation(.spring()) {
                        activePageID = "camera"
                    }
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
                    showGridSheet = true
                } label: {
                    Image(systemName: "square.grid.2x2.fill")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundColor(.white)
                        .frame(width: 42, height: 42)
                        .background(Color.white.opacity(0.14))
                        .clipShape(Circle())
                }
            }
            .padding(.top, 4)

            Spacer(minLength: 4)

            // Post Square Card
            ZStack {
                if let img = SharedStore.shared.loadImage(fileName: post.imageFileName) {
                    Image(uiImage: img)
                        .resizable()
                        .scaledToFill()
                        .aspectRatio(1, contentMode: .fit)
                        .clipShape(RoundedRectangle(cornerRadius: 46, style: .continuous))
                } else {
                    RoundedRectangle(cornerRadius: 46, style: .continuous)
                        .fill(Color(hex: "#1C1C1E"))
                        .aspectRatio(1, contentMode: .fit)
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
                            CaptionPillView(
                                text: post.caption,
                                style: post.captionStyle,
                                hasVoice: true,
                                voiceDuration: post.voiceDuration
                            )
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

            // Author & Timestamp Pill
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

            // Quick Reaction Bar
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
                            Text(emoji)
                                .font(.system(size: 18))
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

            // Bottom Feed Action Bar (Grid, Camera Shutter shortcut, Pin/Delete)
            HStack {
                Button {
                    showGridSheet = true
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
                    withAnimation(.spring()) {
                        activePageID = "camera"
                    }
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
                        if let img = SharedStore.shared.loadImage(fileName: post.imageFileName) {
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
                        Label("Xóa ảnh này", systemImage: "trash")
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
            .padding(.bottom, 22)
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

    // MARK: - Top Bar (Camera Page)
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

            // Friends Button (Locket Center Pill)
            Button {
                showFriendsSheet = true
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
                    Text(cloud.friends.isEmpty ? "Thêm bạn bè" : "\(cloud.friends.count) Bạn bè")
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

            Button {
                showGridSheet = true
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
        .padding(.top, 4)
    }

    // MARK: - Square Viewfinder (with Pinch Zoom, Double-Tap Flip, and Swipe Filter!)
    private var viewfinderCard: some View {
        GeometryReader { geo in
            let side = geo.size.width
            ZStack {
                if let image = previewImage {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                        .frame(width: side, height: side)
                        .clipped()
                        // Swipe Left / Right on captured photo to switch Filter!
                        .gesture(
                            DragGesture(minimumDistance: 30)
                                .onEnded { value in
                                    if abs(value.translation.width) > abs(value.translation.height) {
                                        cycleFilter(forward: value.translation.width < 0)
                                    }
                                }
                        )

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

                    if let recURL = audio.recordedURL, !audio.isRecording {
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
                } else {
                    if camera.isAuthorized {
                        CameraPreviewView(session: camera.session)
                            .frame(width: side, height: side)
                            // Double-tap to flip camera
                            .onTapGesture(count: 2) {
                                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                                camera.flipCamera()
                            }
                            // Pinch to zoom smoothly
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
                                    showToast(camera.isMicEnabled ? "Đã bật Mic 🎙️" : "Đã tắt Mic 🔇")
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

                            if selectedFilter != .original || ptbLayout != .single || ptbTheme != .none {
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
                            Button {
                                audio.toggleSpeaker()
                                showToast(audio.isSpeakerEnabled ? "Loa: Bật 🔊" : "Loa: Tắt 🔇")
                            } label: {
                                Image(systemName: audio.isSpeakerEnabled ? "speaker.wave.2.fill" : "speaker.slash.fill")
                                    .font(.system(size: 15, weight: .semibold))
                                    .foregroundColor(.white)
                                    .frame(width: 36, height: 36)
                                    .background(Color.black.opacity(0.5))
                                    .clipShape(Circle())
                            }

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
            }
            .frame(width: side, height: side)
            .clipShape(RoundedRectangle(cornerRadius: 46, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 46, style: .continuous)
                    .stroke(Color.white.opacity(0.14), lineWidth: 1.5)
            )
        }
        .aspectRatio(1, contentMode: .fit)
    }

    // MARK: - Recipient Picker Bar (Send to All or Specific Friends)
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
                Button("Chụp lại") {
                    ptbShots.removeAll()
                }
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

    private var bottomControls: some View {
        HStack {
            if previewImage != nil {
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
                    postCurrentPhoto()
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
                    if let img = previewImage {
                        UIImageWriteToSavedPhotosAlbum(img, nil, nil, nil)
                        showToast("Đã lưu ảnh vào Thư viện 📸")
                    }
                } label: {
                    Image(systemName: "arrow.down.to.line")
                        .font(.system(size: 22, weight: .bold))
                        .foregroundColor(.white)
                        .frame(width: 56, height: 56)
                        .background(Color.white.opacity(0.14))
                        .clipShape(Circle())
                }
            } else {
                PhotosPicker(selection: $selectedPhotoItem, matching: .images) {
                    Image(systemName: "photo.on.rectangle.angled")
                        .font(.system(size: 22, weight: .semibold))
                        .foregroundColor(.white)
                        .frame(width: 56, height: 56)
                        .background(Color.white.opacity(0.14))
                        .clipShape(Circle())
                }

                Spacer()

                Button {
                    UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                    camera.capturePhoto()
                } label: {
                    ZStack {
                        Circle()
                            .stroke(accentColor, lineWidth: 5)
                            .frame(width: 84, height: 84)
                        Circle()
                            .fill(Color.white)
                            .frame(width: 68, height: 68)
                    }
                }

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
            }
        }
        .padding(.horizontal, 14)
    }

    private var swipeUpHistoryHint: some View {
        Button {
            if let first = filteredPosts.first {
                withAnimation(.spring()) {
                    activePageID = first.id.uuidString
                }
            } else {
                showGridSheet = true
            }
        } label: {
            VStack(spacing: 2) {
                Text(filteredPosts.isEmpty ? "Lịch sử" : "Vuốt lên xem lịch sử (\(filteredPosts.count))")
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                    .foregroundColor(.white.opacity(0.85))
                Image(systemName: "chevron.down")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(.white.opacity(0.6))
            }
            .padding(.top, 2)
        }
    }

    // MARK: - Filter & Photobooth Sheet
    private var filterAndPTBSheet: some View {
        NavigationView {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    Text("🎞️ Bộ lọc màu (Vuốt trái/phải ảnh để đổi nhanh)")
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
                ptbShots.removeAll()
                showToast("Đã ghép xong Photobooth! 📸")
            } else {
                showToast("Đã chụp \(ptbShots.count)/\(ptbLayout.shotCount) ảnh")
            }
        }
    }

    private func postCurrentPhoto() {
        guard let img = previewImage else { return }
        audio.stopRecording()
        UIImpactFeedbackGenerator(style: .heavy).impactOccurred()

        let recipients = Array(selectedRecipientIDs)
        if let added = SharedStore.shared.addPost(
            image: img,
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
            showToast(cloud.isCloudReady ? "Đã gửi cho bạn bè & Widget! 💛" : "Đã gửi lên Widget! 💛")
        }
    }

    private func resetEditor() {
        withAnimation {
            rawCapturedImage = nil
            previewImage = nil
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
