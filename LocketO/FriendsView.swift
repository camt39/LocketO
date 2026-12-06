// ============================================================
//  Locket O — V13 Chat, Avatar Frames, Gradient Themes & Widget Picker
//  Crafted by @camtu (github.com/camt39)
//  Copyright © 2026 @camtu. All rights reserved.
// ============================================================

import SwiftUI
import PhotosUI

struct FriendsView: View {
    @ObservedObject var cloud: CloudSyncManager
    var theme: CameraTheme
    var accentColor: Color
    var onClose: (() -> Void)? = nil
    var onOpenSettings: (() -> Void)? = nil
    var onAvatarUpdated: (() -> Void)? = nil
    var onToast: (String) -> Void

    @State private var friendUsernameInput: String = ""
    @State private var usernameInput: String = ""
    @State private var passwordInput: String = ""
    @State private var displayNameInput: String = SharedStore.shared.displayName
    @State private var isSignUpMode = false
    @State private var feedbackText: String?

    // Avatar & Frame customization state
    @State private var selectedAvatarItem: PhotosPickerItem?
    @State private var myAvatarImage: UIImage? = SharedStore.shared.loadMyAvatar()
    @State private var avatarFrame: AvatarFrameStyle = SharedStore.shared.avatarFrameStyle

    var body: some View {
        ZStack {
            LinearGradient(
                colors: theme.bgHexColors.map { Color(hex: $0) },
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            VStack(spacing: 0) {
                HStack {
                    if let onClose {
                        Button {
                            onClose()
                        } label: {
                            HStack(spacing: 4) {
                                Image(systemName: "chevron.left")
                                    .font(.system(size: 14, weight: .bold))
                                Text("Đóng")
                                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                            }
                            .foregroundColor(accentColor)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(Color.black.opacity(0.28))
                            .clipShape(Capsule())
                        }
                    } else {
                        Color.clear.frame(width: 72, height: 36)
                    }

                    Spacer()

                    Text("Bạn bè & Tài khoản")
                        .font(.system(size: 18, weight: .bold, design: .rounded))
                        .foregroundColor(.white)

                    Spacer()

                    if let onOpenSettings {
                        Button {
                            onOpenSettings()
                        } label: {
                            Image(systemName: "gearshape.fill")
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundColor(.white)
                                .frame(width: 40, height: 40)
                                .background(Color.black.opacity(0.28))
                                .clipShape(Circle())
                        }
                    } else {
                        Color.clear.frame(width: 40, height: 40)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 12)
                .padding(.bottom, 8)

                List {
                    // NEW: Avatar & Avatar Frame Customization Section
                    Section("Ảnh đại diện & Khung Avatar") {
                        VStack(spacing: 14) {
                            HStack(spacing: 16) {
                                UserAvatarView(
                                    image: myAvatarImage,
                                    initial: String(SharedStore.shared.displayName.prefix(1)).uppercased(),
                                    frameStyle: avatarFrame,
                                    accentColor: accentColor,
                                    size: 68
                                )

                                VStack(alignment: .leading, spacing: 8) {
                                    Text(SharedStore.shared.displayName)
                                        .font(.system(size: 17, weight: .bold, design: .rounded))
                                        .foregroundColor(.white)

                                    HStack(spacing: 8) {
                                        PhotosPicker(selection: $selectedAvatarItem, matching: .images) {
                                            Text("Đổi ảnh Avatar")
                                                .font(.system(size: 12, weight: .bold, design: .rounded))
                                                .foregroundColor(.black)
                                                .padding(.horizontal, 12)
                                                .padding(.vertical, 7)
                                                .background(accentColor)
                                                .clipShape(Capsule())
                                        }

                                        if myAvatarImage != nil {
                                            Button {
                                                SharedStore.shared.clearMyAvatar()
                                                myAvatarImage = nil
                                                onAvatarUpdated?()
                                                onToast("Đã gỡ ảnh đại diện")
                                            } label: {
                                                Text("Xóa ảnh")
                                                    .font(.system(size: 12, weight: .semibold, design: .rounded))
                                                    .foregroundColor(.white.opacity(0.8))
                                                    .padding(.horizontal, 10)
                                                    .padding(.vertical, 7)
                                                    .background(Color.white.opacity(0.14))
                                                    .clipShape(Capsule())
                                            }
                                            .buttonStyle(.plain)
                                        }
                                    }
                                }
                                Spacer()
                            }

                            VStack(alignment: .leading, spacing: 8) {
                                Text("Khung Avatar")
                                    .font(.caption.bold())
                                    .foregroundColor(.white.opacity(0.75))

                                ScrollView(.horizontal, showsIndicators: false) {
                                    HStack(spacing: 12) {
                                        ForEach(AvatarFrameStyle.allCases) { style in
                                            let isChosen = (avatarFrame == style)
                                            Button {
                                                withAnimation(.easeInOut(duration: 0.18)) {
                                                    avatarFrame = style
                                                    SharedStore.shared.avatarFrameStyle = style
                                                }
                                                onAvatarUpdated?()
                                                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                                            } label: {
                                                VStack(spacing: 5) {
                                                    UserAvatarView(
                                                        image: myAvatarImage,
                                                        initial: String(SharedStore.shared.displayName.prefix(1)).uppercased(),
                                                        frameStyle: style,
                                                        accentColor: accentColor,
                                                        size: 44
                                                    )
                                                    .padding(4)
                                                    .background(isChosen ? accentColor.opacity(0.22) : Color.clear)
                                                    .clipShape(Circle())

                                                    Text(style.rawValue)
                                                        .font(.system(size: 10, weight: .semibold, design: .rounded))
                                                        .foregroundColor(isChosen ? accentColor : .white.opacity(0.8))
                                                        .lineLimit(1)
                                                }
                                                .frame(width: 58)
                                            }
                                            .buttonStyle(.plain)
                                        }
                                    }
                                    .padding(.vertical, 4)
                                }
                            }
                        }
                        .padding(.vertical, 4)
                    }
                    .listRowBackground(Color.black.opacity(0.24))

                    Section("Tài khoản Locket O") {
                        if !SharedStore.shared.isCloudConfigured {
                            VStack(alignment: .leading, spacing: 8) {
                                Label("Chưa nối máy chủ đăng nhập Online", systemImage: "server.rack")
                                    .font(.subheadline.bold())
                                    .foregroundColor(accentColor)
                                Text("App đang lưu cục bộ trên máy. Hãy gắn SupabaseConfig.swift trên GitHub để bật đăng nhập @username và đồng bộ nhiều máy.")
                                    .font(.caption)
                                    .foregroundColor(.white.opacity(0.8))
                            }
                            .padding(.vertical, 4)
                        } else if cloud.isSignedIn {
                            HStack {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text("@\(cloud.currentUsername)")
                                        .font(.system(size: 20, weight: .heavy, design: .rounded))
                                        .foregroundColor(accentColor)
                                    Text("Đã đồng bộ Server • Dùng cùng @username này để đăng nhập trên máy khác.")
                                        .font(.caption)
                                        .foregroundColor(.white.opacity(0.75))
                                }
                                Spacer()
                                Button {
                                    UIPasteboard.general.string = cloud.currentUsername
                                    onToast("Đã chép @\(cloud.currentUsername) 📋")
                                } label: {
                                    Image(systemName: "doc.on.doc.fill")
                                        .foregroundColor(.black)
                                        .padding(9)
                                        .background(accentColor)
                                        .clipShape(Circle())
                                }
                            }
                            .padding(.vertical, 2)

                            Button("Đồng bộ bạn bè & ảnh ngay") {
                                Task {
                                    await cloud.refreshAll()
                                    onToast("Đã đồng bộ xong ✨")
                                }
                            }
                            .foregroundColor(accentColor)

                            Button("Đăng xuất tài khoản", role: .destructive) {
                                cloud.signOut()
                                onToast("Đã đăng xuất")
                            }
                        } else {
                            TextField("Username (VD: camtu)", text: $usernameInput)
                                .autocapitalization(.none)
                                .disableAutocorrection(true)

                            if isSignUpMode {
                                TextField("Tên hiển thị (VD: Cẩm Tú)", text: $displayNameInput)
                            }

                            SecureField("Mật khẩu (từ 6 ký tự)", text: $passwordInput)

                            Button {
                                Task {
                                    if isSignUpMode {
                                        feedbackText = await cloud.signUpWithUsername(
                                            rawUsername: usernameInput,
                                            password: passwordInput,
                                            displayName: displayNameInput
                                        )
                                    } else {
                                        feedbackText = await cloud.signInWithUsername(
                                            rawUsername: usernameInput,
                                            password: passwordInput
                                        )
                                    }
                                }
                            } label: {
                                HStack {
                                    if cloud.isLoading { ProgressView().padding(.trailing, 6) }
                                    Text(isSignUpMode ? "Tạo tài khoản mới" : "Đăng nhập")
                                        .fontWeight(.bold)
                                        .foregroundColor(accentColor)
                                }
                            }
                            .disabled(usernameInput.trimmingCharacters(in: .whitespaces).count < 3 || passwordInput.count < 6 || cloud.isLoading)

                            Button(isSignUpMode ? "Đã có tài khoản? Chuyển sang Đăng nhập" : "Chưa có tài khoản? Đăng ký @username mới") {
                                isSignUpMode.toggle()
                            }
                            .font(.footnote)
                            .foregroundColor(.white.opacity(0.75))
                        }
                    }
                    .listRowBackground(Color.black.opacity(0.24))

                    Section("Kết bạn bằng @username") {
                        HStack {
                            TextField("Nhập @username bạn bè...", text: $friendUsernameInput)
                                .autocapitalization(.none)
                                .disableAutocorrection(true)
                            Button {
                                Task {
                                    let msg = await cloud.addFriendByUsername(friendUsernameInput)
                                    feedbackText = msg
                                    friendUsernameInput = ""
                                }
                            } label: {
                                Text("Kết bạn")
                                    .font(.system(size: 13, weight: .bold))
                                    .foregroundColor(.black)
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 7)
                                    .background(accentColor)
                                    .clipShape(Capsule())
                            }
                            .disabled(friendUsernameInput.trimmingCharacters(in: .whitespaces).isEmpty || cloud.isLoading)
                        }

                        if let feedbackText {
                            Text(feedbackText)
                                .font(.footnote)
                                .foregroundColor(accentColor)
                        }
                    }
                    .listRowBackground(Color.black.opacity(0.24))

                    if !cloud.incomingRequests.isEmpty {
                        Section("Lời mời kết bạn (\(cloud.incomingRequests.count))") {
                            ForEach(cloud.incomingRequests) { req in
                                HStack {
                                    Text(req.requesterEmoji).font(.title2)
                                    VStack(alignment: .leading) {
                                        Text(req.requesterName).fontWeight(.semibold)
                                        Text(req.requesterCode).font(.caption).foregroundColor(.white.opacity(0.7))
                                    }
                                    Spacer()
                                    Button("Chấp nhận") {
                                        Task { await cloud.respondToRequest(req, accept: true) }
                                    }
                                    .buttonStyle(.borderedProminent)
                                    .tint(accentColor)
                                    .foregroundColor(.black)

                                    Button {
                                        Task { await cloud.respondToRequest(req, accept: false) }
                                    } label: {
                                        Image(systemName: "xmark").foregroundColor(.red)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                        .listRowBackground(Color.black.opacity(0.24))
                    }

                    Section("Danh sách bạn bè (\(cloud.friends.count))") {
                        if cloud.friends.isEmpty {
                            Text("Chưa có bạn bè nào. Hãy nhập @username bạn bè ở trên để kết nối!")
                                .font(.footnote)
                                .foregroundColor(.white.opacity(0.7))
                        } else {
                            ForEach(cloud.friends) { friend in
                                HStack(spacing: 12) {
                                    Text(friend.avatarEmoji)
                                        .font(.title2)
                                        .frame(width: 40, height: 40)
                                        .background(Color.white.opacity(0.1))
                                        .clipShape(Circle())
                                    VStack(alignment: .leading, spacing: 2) {
                                        HStack(spacing: 4) {
                                            Text(friend.displayName).fontWeight(.semibold)
                                            if friend.isGold {
                                                Image(systemName: "crown.fill")
                                                    .font(.caption2)
                                                    .foregroundColor(accentColor)
                                            }
                                        }
                                        Text("@\(friend.friendCode)").font(.caption).foregroundColor(.white.opacity(0.7))
                                    }
                                    Spacer()
                                    Button(role: .destructive) {
                                        Task { await cloud.removeFriend(friend) }
                                    } label: {
                                        Image(systemName: "person.badge.minus").foregroundColor(.red.opacity(0.85))
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                    }
                    .listRowBackground(Color.black.opacity(0.24))
                }
                .listStyle(.insetGrouped)
                .scrollContentBackground(.hidden)
                .background(Color.clear)
                .task {
                    if cloud.isCloudReady { await cloud.refreshFriends() }
                }
            }
        }
        .onChange(of: selectedAvatarItem) { _, newItem in
            guard let newItem else { return }
            Task.detached(priority: .userInitiated) {
                if let data = try? await newItem.loadTransferable(type: Data.self),
                   let img = UIImage(data: data) {
                    SharedStore.shared.saveMyAvatar(img)
                    let saved = SharedStore.shared.loadMyAvatar()
                    await MainActor.run {
                        myAvatarImage = saved
                        selectedAvatarItem = nil
                        onAvatarUpdated?()
                        onToast("Đã cập nhật ảnh đại diện ✨")
                    }
                }
            }
        }
        .preferredColorScheme(.dark)
    }
}
