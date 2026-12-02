// ============================================================
//  Locket O — V6 Ultra-Smooth & Username Account Edition
//  Crafted by @camtu (github.com/camt39)
//  Copyright © 2026 @camtu. All rights reserved.
// ============================================================

import SwiftUI

struct FriendsView: View {
    @ObservedObject var cloud: CloudSyncManager
    var accentColor: Color
    var onBackToCamera: (() -> Void)? = nil
    var onToast: (String) -> Void

    @State private var friendUsernameInput: String = ""
    @State private var usernameInput: String = ""
    @State private var passwordInput: String = ""
    @State private var displayNameInput: String = SharedStore.shared.displayName
    @State private var isSignUpMode = false
    @State private var feedbackText: String?

    var body: some View {
        NavigationStack {
            List {
                // 1. Account Login / Multi-Device Sync Card (Username + Password)
                Section("Tài khoản Locket O (Đăng nhập nhiều máy)") {
                    if !SharedStore.shared.isCloudConfigured {
                        VStack(alignment: .leading, spacing: 6) {
                            Label("Chưa gắn máy chủ Supabase", systemImage: "server.rack")
                                .font(.subheadline.bold())
                                .foregroundColor(.orange)
                            Text("Bấm nút loa thông báo góc trên trái → Cài đặt → dán Project URL & Anon Key từ Supabase để bật đăng nhập @username trên nhiều máy.")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                        .padding(.vertical, 4)
                    } else if cloud.isSignedIn {
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("@\(cloud.currentUsername)")
                                    .font(.system(size: 20, weight: .heavy, design: .rounded))
                                    .foregroundColor(accentColor)
                                Text("Đã đồng bộ Server • Đăng nhập cùng @username này trên iPhone khác để dùng chung.")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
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
                        .foregroundColor(.secondary)
                    }
                }

                // 2. Add Friend by @username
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

                // 3. Incoming Friend Requests
                if !cloud.incomingRequests.isEmpty {
                    Section("Lời mời kết bạn (\(cloud.incomingRequests.count))") {
                        ForEach(cloud.incomingRequests) { req in
                            HStack {
                                Text(req.requesterEmoji).font(.title2)
                                VStack(alignment: .leading) {
                                    Text(req.requesterName).fontWeight(.semibold)
                                    Text(req.requesterCode).font(.caption).foregroundColor(.secondary)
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
                }

                // 4. Friends List
                Section("Danh sách bạn bè (\(cloud.friends.count))") {
                    if cloud.friends.isEmpty {
                        Text("Chưa có bạn bè nào. Hãy nhập @username bạn bè ở trên để kết nối!")
                            .font(.footnote)
                            .foregroundColor(.secondary)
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
                                    Text("@\(friend.friendCode)").font(.caption).foregroundColor(.secondary)
                                }
                                Spacer()
                                Button(role: .destructive) {
                                    Task { await cloud.removeFriend(friend) }
                                } label: {
                                    Image(systemName: "person.badge.minus").foregroundColor(.red.opacity(0.8))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }
            }
            .navigationTitle("Bạn bè & Tài khoản")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                if let onBackToCamera {
                    ToolbarItem(placement: .navigationBarLeading) {
                        Button {
                            onBackToCamera()
                        } label: {
                            HStack(spacing: 4) {
                                Image(systemName: "chevron.left")
                                Text("Camera")
                            }
                            .foregroundColor(accentColor)
                            .fontWeight(.semibold)
                        }
                    }
                }
            }
            .task {
                if cloud.isCloudReady {
                    await cloud.refreshFriends()
                }
            }
        }
        .preferredColorScheme(.dark)
    }
}
