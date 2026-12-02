// ============================================================
//  Locket O
//  Crafted by @camtu (github.com/camt39)
//  Copyright © 2026 @camtu. All rights reserved.
// ============================================================

import SwiftUI
import PhotosUI

struct ContentView: View {
    @StateObject private var camera = CameraManager()
    @State private var posts: [LocketPost] = SharedStore.shared.loadPosts()

    @State private var selectedPhotoItem: PhotosPickerItem?
    @State private var captionText: String = ""
    @State private var selectedStyle: CaptionStyle = CaptionStyle.presets[0]

    @State private var showHistorySheet = false
    @State private var showSettingsSheet = false
    @State private var toastMessage: String?

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            VStack(spacing: 16) {
                topBar

                Spacer(minLength: 4)

                viewfinderCard

                if camera.capturedImage != nil {
                    captionStylePicker
                }

                Spacer(minLength: 4)

                bottomControls

                historyTriggerButton
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 10)

            if let toast = toastMessage {
                VStack {
                    Text(toast)
                        .font(.system(size: 14, weight: .semibold, design: .rounded))
                        .foregroundColor(.black)
                        .padding(.horizontal, 18)
                        .padding(.vertical, 10)
                        .background(Color(hex: "#FFB800"))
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
            posts = SharedStore.shared.loadPosts()
        }
        .onChange(of: selectedPhotoItem) { _, newItem in
            guard let newItem else { return }
            Task {
                if let data = try? await newItem.loadTransferable(type: Data.self),
                   let img = UIImage(data: data) {
                    await MainActor.run {
                        camera.capturedImage = img.fixedOrientation().croppedToSquare()
                    }
                }
            }
        }
        .sheet(isPresented: $showHistorySheet) {
            HistoryView(posts: $posts) {
                showToast("Đã đặt làm ảnh Widget ✨")
            }
        }
        .sheet(isPresented: $showSettingsSheet) {
            SettingsView { msg in
                showToast(msg)
            }
        }
    }

    // MARK: - Top Bar
    private var topBar: some View {
        HStack {
            Button {
                showSettingsSheet = true
            } label: {
                Image(systemName: "gearshape.fill")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundColor(.white)
                    .frame(width: 42, height: 42)
                    .background(Color.white.opacity(0.14))
                    .clipShape(Circle())
            }

            Spacer()

            HStack(spacing: 6) {
                Image(systemName: "person.2.fill")
                    .font(.system(size: 14, weight: .semibold))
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
                    Image(systemName: "photo.stack.fill")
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
                            .background(Color(hex: "#FFB800"))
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
                if let image = camera.capturedImage {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                        .frame(width: side, height: side)
                        .clipped()

                    VStack {
                        Spacer()
                        HStack(spacing: 6) {
                            if !selectedStyle.emoji.isEmpty {
                                Text(selectedStyle.emoji)
                                    .font(.system(size: 16))
                            }
                            TextField(
                                "Thêm tin nhắn...",
                                text: $captionText
                            )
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
                        .padding(.horizontal, 24)
                        .padding(.bottom, 18)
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

                    VStack {
                        HStack {
                            Button {
                                camera.isFlashOn.toggle()
                            } label: {
                                Image(systemName: camera.isFlashOn ? "bolt.fill" : "bolt.slash.fill")
                                    .font(.system(size: 16, weight: .semibold))
                                    .foregroundColor(camera.isFlashOn ? Color(hex: "#FFB800") : .white)
                                    .frame(width: 38, height: 38)
                                    .background(Color.black.opacity(0.45))
                                    .clipShape(Circle())
                            }
                            Spacer()
                        }
                        .padding(16)

                        Spacer()

                        Button {
                            camera.toggleZoom()
                        } label: {
                            Text(String(format: "%.0fx", camera.zoomFactor))
                                .font(.system(size: 13, weight: .bold, design: .rounded))
                                .foregroundColor(.white)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 6)
                                .background(Color.black.opacity(0.5))
                                .clipShape(Capsule())
                        }
                        .padding(.bottom, 14)
                    }
                }
            }
            .frame(width: side, height: side)
            .clipShape(RoundedRectangle(cornerRadius: 46, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 46, style: .continuous)
                    .stroke(Color.white.opacity(0.12), lineWidth: 1.5)
            )
        }
        .aspectRatio(1, contentMode: .fit)
    }

    // MARK: - Caption Style Picker
    private var captionStylePicker: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 10) {
                ForEach(CaptionStyle.presets) { style in
                    Button {
                        selectedStyle = style
                        if captionText.isEmpty && !style.defaultText.isEmpty {
                            captionText = style.defaultText
                        }
                    } label: {
                        HStack(spacing: 5) {
                            if !style.emoji.isEmpty {
                                Text(style.emoji)
                            }
                            Text(style.name)
                                .font(.system(size: 13, weight: .semibold, design: .rounded))
                        }
                        .foregroundColor(Color(hex: style.textHexColor))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 7)
                        .background(
                            LinearGradient(
                                colors: style.bgHexColors.map { Color(hex: $0) },
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .clipShape(Capsule())
                        .overlay(
                            Capsule()
                                .stroke(selectedStyle.id == style.id ? Color.white : Color.clear, lineWidth: 2)
                        )
                    }
                }
            }
            .padding(.horizontal, 4)
        }
    }

    // MARK: - Bottom Controls
    private var bottomControls: some View {
        HStack {
            if camera.capturedImage != nil {
                Button {
                    withAnimation {
                        camera.capturedImage = nil
                        captionText = ""
                        selectedStyle = CaptionStyle.presets[0]
                    }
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
                        .background(Color(hex: "#FFB800"))
                        .clipShape(Circle())
                        .shadow(color: Color(hex: "#FFB800").opacity(0.45), radius: 12)
                }

                Spacer()

                Button {
                    if let img = camera.capturedImage {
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
                            .stroke(Color(hex: "#FFB800"), lineWidth: 5)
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
            VStack(spacing: 3) {
                Text("Lịch sử")
                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                    .foregroundColor(.white.opacity(0.85))
                Image(systemName: "chevron.down")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(.white.opacity(0.6))
            }
            .padding(.top, 4)
        }
    }

    private func postCurrentPhoto() {
        guard let img = camera.capturedImage else { return }
        UIImpactFeedbackGenerator(style: .heavy).impactOccurred()
        if SharedStore.shared.addPost(image: img, caption: captionText, style: selectedStyle) != nil {
            posts = SharedStore.shared.loadPosts()
            withAnimation {
                camera.capturedImage = nil
                captionText = ""
                selectedStyle = CaptionStyle.presets[0]
            }
            showToast("Đã gửi lên Widget! 💛")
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
