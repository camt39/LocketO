// ============================================================
//  Locket O — V3 Gold & Friends Edition
//  Crafted by @camtu (github.com/camt39)
//  Copyright © 2026 @camtu. All rights reserved.
// ============================================================

import SwiftUI

struct FriendsView: View {
    @ObservedObject var cloud: CloudSyncManager
    var accentColor: Color
    var onToast: (String) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var friendCodeInput: String = ""
    @State private var emailInput: String = ""
    @State private var passwordInput: String = ""
    @State private var isSignUpMode = false
    @State private var feedbackText: String?

    var body: some View {
        NavigationView {
            List {
                // 1. My Friend Code Card
                Section("Mã kết bạn của bạn") {
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(SharedStore.shared.myFriendCode)
                                .font(.system(size: 22, weight: .heavy, design: .monospaced))
                                .foregroundColor(accentColor)
                            Text("Gửi mã này cho bạn bè cài Locket O để kết nối.")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                        Spacer()
                        Button {
                            UIPasteboard.general.string = SharedStore.shared.myFriendCode
                            onToast("Đã sao chép mã \(SharedStore.shared.myFriendCode) 📋")
                        } label: {
                            Image(systemName: "doc.on.doc.fill")
                                .foregroundColor(.black)
                                .padding(10)
                                .background(accentColor)
                                .clipShape(Circle())
                        }
                    }
                    .padding(.vertical, 4)
                }

                // 2. Add Friend by Code
                Section("Thêm bạn mới") {
                    HStack {
                        TextField("Nhập mã bạn bè (VD: CAMTU-1234)", text: $friendCodeInput)
                            .autocapitalization(.allCharacters)
                            .disableAutocorrection(true)
                        Button {
                            Task {
                                let msg = await cloud.addFriendByCode(friendCodeInput)
                                feedbackText = msg
                                friendCodeInput = ""
                            }
                        } label: {
                            Text("Thêm")
                                .font(.system(size: 14, weight: .bold))
                                .foregroundColor(.black)
                                .padding(.horizontal, 14)
                                .padding(.vertical, 7)
                                .background(accentColor)
                                .clipShape(Capsule())
                        }
                        .disabled(friendCodeInput.trimmingCharacters(in: .whitespaces).isEmpty || cloud.isLoading)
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
                                Text(req.requesterEmoji)
                                    .font(.title2)
                                VStack(alignment: .leading) {
                                    Text(req.requesterName)
                                        .fontWeight(.semibold)
                                    Text(req.requesterCode)
                                        .font(.caption)
                                        .foregroundColor(.secondary)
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
                                    Image(systemName: "xmark")
                                        .foregroundColor(.red)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }

                // 4. Friends List
                Section("Bạn bè (\(cloud.friends.count))") {
                    if cloud.friends.isEmpty {
                        Text("Chưa có bạn bè nào. Hãy nhập mã kết bạn ở trên hoặc chia sẻ mã của bạn!")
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
                                        Text(friend.displayName)
                                            .fontWeight(.semibold)
                                        if friend.isGold {
                                            Image(systemName: "crown.fill")
                                                .font(.caption2)
                                                .foregroundColor(accentColor)
                                        }
                                    }
                                    Text(friend.friendCode)
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                }
                                Spacer()
                                Button(role: .destructive) {
                                    Task { await cloud.removeFriend(friend) }
                                } label: {
                                    Image(systemName: "person.badge.minus")
                                        .foregroundColor(.red.opacity(0.8))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }

                // 5. Cloud Account Section (Supabase Online Sync)
                Section("Đồng bộ Online (Gửi ảnh giữa nhiều máy)") {
                    if !SharedStore.shared.isCloudConfigured {
                        VStack(alignment: .leading, spacing: 6) {
                            Label("Đang ở chế độ Cục bộ (Offline)", systemImage: "wifi.slash")
                                .font(.subheadline.bold())
                                .foregroundColor(.orange)
                            Text("Để kết bạn và gửi ảnh qua lại với iPhone khác, hãy vào Cài đặt ⚙️ → Máy chủ Supabase để dán URL và Anon Key miễn phí.")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                        .padding(.vertical, 4)
                    } else if cloud.isSignedIn {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Đã kết nối Online 🟢")
                                    .font(.subheadline.bold())
                                    .foregroundColor(.green)
                                Text(SharedStore.shared.authEmail ?? "")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                            Spacer()
                            Button("Đồng bộ") {
                                Task {
                                    await cloud.refreshAll()
                                    onToast("Đã đồng bộ bạn bè và ảnh ✨")
                                }
                            }
                            .foregroundColor(accentColor)
                        }
                        Button("Đăng xuất tài khoản Online", role: .destructive) {
                            cloud.signOut()
                        }
                    } else {
                        TextField("Email của bạn", text: $emailInput)
                            .keyboardType(.emailAddress)
                            .autocapitalization(.none)
                        SecureField("Mật khẩu (từ 6 ký tự)", text: $passwordInput)

                        Button {
                            Task {
                                if isSignUpMode {
                                    feedbackText = await cloud.signUp(
                                        email: emailInput,
                                        password: passwordInput,
                                        displayName: SharedStore.shared.displayName
                                    )
                                } else {
                                    feedbackText = await cloud.signIn(
                                        email: emailInput,
                                        password: passwordInput
                                    )
                                }
                            }
                        } label: {
                            HStack {
                                if cloud.isLoading { ProgressView().padding(.trailing, 6) }
                                Text(isSignUpMode ? "Tạo tài khoản Locket O" : "Đăng nhập Locket O")
                                    .fontWeight(.bold)
                                    .foregroundColor(accentColor)
                            }
                        }
                        .disabled(emailInput.isEmpty || passwordInput.count < 6 || cloud.isLoading)

                        Button(isSignUpMode ? "Đã có tài khoản? Chuyển sang Đăng nhập" : "Chưa có tài khoản? Tạo mới ngay") {
                            isSignUpMode.toggle()
                        }
                        .font(.footnote)
                        .foregroundColor(.secondary)
                    }
                }
            }
            .navigationTitle("Bạn bè")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Xong") { dismiss() }
                        .foregroundColor(accentColor)
                        .fontWeight(.bold)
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
