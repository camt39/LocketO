// ============================================================
//  Locket O — V2 Gold Edition
//  Crafted by @camtu (github.com/camt39)
//  Copyright © 2026 @camtu. All rights reserved.
// ============================================================

import SwiftUI
import PhotosUI

struct ContentView: View {
    @StateObject private var camera = CameraManager()
    @StateObject private var audio = AudioManager()
    @State private var posts: [LocketPost] = SharedStore.shared.loadPosts()

    // Gold Theme State
    @State private var accentColor: Color = Color(hex: SharedStore.shared.cameraTheme.accentHex)
    @State private var isGoldBadge: Bool = SharedStore.shared.isGoldBadgeEnabled

    // Capture & Editing State
    @State private var selectedPhotoItem: PhotosPickerItem?
    @State private var rawCapturedImage: UIImage?
    @State private var previewImage: UIImage?
    @State private var selectedFilter: CameraFilterType = .original

    // Photobooth State
    @State private var ptbLayout: PhotoboothLayout = .single
    @State private var ptbTheme: PhotoboothFrameTheme = .none
    @State private var ptbShots: [UIImage] = []

    // Caption & Sticker State
    @State private var captionText: String = ""
    @State private var selectedStyle: CaptionStyle = CaptionStyle.presets[0]
    @State private var selectedSticker: StickerBadge = StickerBadge.presets[0]

    // Sheets
    @State private var showHistorySheet = false
    @State private var showSettingsSheet = false
    @State private var showFilterPTBSheet = false
    @State private var showCaptionSheet = false
    @State private var showStickerBar = false
    @State private var toastMessage: String?

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            VStack(spacing: 14) {
                topBar

                Spacer(minLength: 2)

                viewfinderCard

                if previewImage != nil {
                    editingQuickBar
                } else if ptbLayout != .single {
                    ptbProgressBar
                }

                Spacer(minLength: 2)

                bottomControls

                historyTriggerButton
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 8)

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
        .sheet(isPresented: $showHistorySheet) {
            HistoryView(posts: $posts, audio: audio, accentColor: accentColor) {
                showToast("Đã đặt làm ảnh Widget ✨")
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

    // MARK: - Top Bar (Locket Style)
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

            HStack(spacing: 6) {
                if isGoldBadge {
                    Image(systemName: "crown.fill")
                        .font(.system(size: 13))
                        .foregroundColor(accentColor)
                } else {
                    Image(systemName: "person.2.fill")
                        .font(.system(size: 13))
                }
                Text(AppSignature.appName)
                    .font(.system(size: 15, weight: .bold, design: .rounded))
            }
            .foregroundColor(.white)
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .background(Color.white.opacity(0.14))
            .clipShape(Capsule())

            Spacer()

            Button {
                showHistorySheet = true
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

    // MARK: - Square Viewfinder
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

                    // Optional Sticker Badge in top-right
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

                    // Speaker / Voice Preview button in top-left if voice recorded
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

                    // Live Caption Overlay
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

                    // Locket Camera HUD: Flash + Mic (top-left), Zoom (bottom-center), Filter/PTB (bottom-right)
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
                            // Speaker quick mute toggle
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
                            } label: {
                                Text(String(format: "%.0fx", camera.zoomFactor))
                                    .font(.system(size: 13, weight: .bold, design: .rounded))
                                    .foregroundColor(.white)
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 6)
                                    .background(Color.black.opacity(0.55))
                                    .clipShape(Capsule())
                            }

                            Spacer()

                            // Filter & Photobooth button (Locket bottom-right style)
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

    // MARK: - Photobooth Multi-shot Progress Bar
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

    // MARK: - Editing Quick Bar (Caption, Voice Mic, Stickers, Filter)
    private var editingQuickBar: some View {
        VStack(spacing: 10) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    Button {
                        showCaptionSheet = true
                    } label: {
                        Label("Chú thích", systemImage: "text.bubble.fill")
                            .font(.system(size: 13, weight: .semibold, design: .rounded))
                            .foregroundColor(.black)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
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
                        .padding(.vertical, 8)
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
                            .padding(.vertical, 8)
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
                            .padding(.vertical, 8)
                            .background(Color.white.opacity(0.16))
                            .clipShape(Capsule())
                    }
                }
                .padding(.horizontal, 2)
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
                                    .frame(width: 40, height: 40)
                                    .background(selectedSticker.id == sticker.id ? accentColor.opacity(0.35) : Color.white.opacity(0.12))
                                    .clipShape(Circle())
                            }
                        }
                    }
                }
            }
        }
    }

    // MARK: - Bottom Controls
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

    private var historyTriggerButton: some View {
        Button {
            showHistorySheet = true
        } label: {
            VStack(spacing: 2) {
                Text("Lịch sử")
                    .font(.system(size: 14, weight: .semibold, design: .rounded))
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
                    Text("🎞️ Bộ lọc màu (Camera Filter)")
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

                    Text("📸 Photobooth Cục Bộ (Không qua máy chủ)")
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

    // MARK: - Categorized Caption Sheet (Locket_Popup_Camtu Style)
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

    // MARK: - Actions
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

        let added = SharedStore.shared.addPost(
            image: img,
            caption: captionText,
            style: selectedStyle,
            tempAudioURL: audio.recordedURL,
            voiceDuration: audio.recordedDuration,
            stickerEmoji: selectedSticker.emoji,
            filterName: selectedFilter == .original ? nil : selectedFilter.rawValue
        )

        if added != nil {
            posts = SharedStore.shared.loadPosts()
            resetEditor()
            showToast("Đã gửi lên Widget! 💛")
        }
    }

    private func resetEditor() {
        withAnimation {
            rawCapturedImage = nil
            previewImage = nil
            captionText = ""
            selectedStyle = CaptionStyle.presets[0]
            selectedSticker = StickerBadge.presets[0]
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
