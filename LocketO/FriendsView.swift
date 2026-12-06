// ============================================================
//  Locket O — V11 Pro Layout, Multi-Month Calendar & Seamless Theme
//  Crafted by @camtu (github.com/camt39)
//  Copyright © 2026 @camtu. All rights reserved.
// ============================================================

import SwiftUI

struct FriendsView: View {
    @ObservedObject var cloud: CloudSyncManager
    var theme: CameraTheme
    var accentColor: Color
    var onBackToCamera: (() -> Void)? = nil
    var onOpenSettings: (() -> Void)? = nil
    var onToast: (String) -> Void

    @State private var friendUsernameInput: String = ""
    @State private var usernameInput: String = ""
    @State private var passwordInput: String = ""
    @State private var displayNameInput: String = SharedStore.shared.displayName
    @State private var isSignUpMode = false
    @State private var feedbackText: String?

    var body: some View {
        VStack(spacing: 0) {
            // Custom transparent header matching HistoryView & Camera topBar (eliminates opaque black NavigationStack bar!)
            HStack {
                if let onBackToCamera {
                    Button {
                        onBackToCamera()
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "chevron.left")
                                .font(.system(size: 14, weight: .bold))
                            Text("Camera")
                                .font(.system(size: 14, weight: .semibold, design: .rounded))
                        }
                        .foregroundColor(accentColor)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(Color.black.opacity(0.28))
                        .clipShape(Capsule())
                    }
                } else {
                    Color.clear.frame(width: 80, height: 36)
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
            .padding(.top, 6)
            .padding(.bottom, 8)

            List {
                Section("Tài khoản Locket O (Đăng nhập nhiều máy)") {
                    if !SharedStore.shared.isCloudConfigured {
                        VStack(alignment: .leading, spacing: 8) {
                            Label("Chưa nối máy chủ đăng nhập Online", systemImage: "server.rack")
                                .font(.subheadline.bold())
                                .foregroundColor(accentColor)
                            Text("App đang lưu cục bộ trên máy. Để tạo @username, đăng nhập nhiều iPhone và gửi ảnh online cho nhau, hãy dán link Supabase miễn phí trong Cài đặt.")
                                .font(.caption)
                                .foregroundColor(.white.opacity(0.8))
                            if let onOpenSettings {
                                Button {
                                    onOpenSettings()
                                } label: {
                                    Text("Mở Cài đặt gắn máy chủ ngay")
                                        .font(.system(size: 13, weight: .bold, design: .rounded))
                                        .foregroundColor(.black)
                                        .padding(.horizontal, 14)
                                        .padding(.vertical, 8)
                                        .background(accentColor)
                                        .clipShape(Capsule())
                                }
                                .padding(.top, 2)
                            }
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
            .safeAreaInset(edge: .bottom) {
                Color.clear.frame(height: 80)
            }
            .task {
                if cloud.isCloudReady { await cloud.refreshFriends() }
            }
        }
        .background(Color.clear)
        .preferredColorScheme(.dark)
    }
}
