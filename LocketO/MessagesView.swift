// ============================================================
//  Locket O — V19 Native UIKit Vertical Paging, Instant Shutter & Sliding Captions
//  Crafted by @camtu (github.com/camt39)
//  Copyright © 2026 @camtu. All rights reserved.
// ============================================================

import SwiftUI

struct MessagesView: View {
    @ObservedObject var cloud: CloudSyncManager
    var theme: CameraTheme
    var accentColor: Color
    var myAvatarImage: UIImage?
    var avatarFrame: AvatarFrameStyle
    var onBackToCamera: (() -> Void)? = nil
    var onOpenFriendsAccount: (() -> Void)? = nil

    @State private var activeChatFriend: FriendProfile? = nil
    @State private var lastMessagesByFriend: [String: ChatMessage] = [:]

    private func refreshLastMessagesCache() {
        let friendIDs = cloud.friends.map { $0.id }
        Task.detached(priority: .utility) {
            var map: [String: ChatMessage] = [:]
            for fid in friendIDs {
                if let last = SharedStore.shared.loadMessages(with: fid).last {
                    map[fid] = last
                }
            }
            await MainActor.run {
                lastMessagesByFriend = map
            }
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            // Transparent Header — ZStack keeps "Tin nhắn" dead-center & clear of status bar
            ZStack {
                Text("Tin nhắn")
                    .font(.system(size: 20, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity, alignment: .center)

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
                            .padding(.vertical, 9)
                            .background(Color.black.opacity(0.28))
                            .clipShape(Capsule())
                        }
                    }

                    Spacer()

                    Button {
                        onOpenFriendsAccount?()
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
            .frame(height: 44)
            .padding(.horizontal, 16)
            .padding(.top, 14)
            .padding(.bottom, 12)

            if cloud.friends.isEmpty {
                Spacer()
                VStack(spacing: 14) {
                    Image(systemName: "bubble.left.and.bubble.right.fill")
                        .font(.system(size: 46))
                        .foregroundColor(accentColor)
                    Text("Chưa có cuộc trò chuyện nào")
                        .font(.system(size: 18, weight: .bold, design: .rounded))
                        .foregroundColor(.white)
                    Text("Kết bạn bằng @username trong mục Tài khoản để bắt đầu nhắn tin với nhau nhé!")
                        .font(.system(size: 14, design: .rounded))
                        .foregroundColor(.white.opacity(0.75))
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 34)

                    Button {
                        onOpenFriendsAccount?()
                    } label: {
                        Text("Thêm bạn bè ngay")
                            .font(.system(size: 14, weight: .bold, design: .rounded))
                            .foregroundColor(.black)
                            .padding(.horizontal, 22)
                            .padding(.vertical, 11)
                            .background(accentColor)
                            .clipShape(Capsule())
                    }
                    .padding(.top, 4)
                }
                Spacer()
                Spacer().frame(height: 60)
            } else {
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 10) {
                        ForEach(cloud.friends) { friend in
                            let lastMsg = lastMessagesByFriend[friend.id]
                            Button {
                                activeChatFriend = friend
                            } label: {
                                HStack(spacing: 14) {
                                    ZStack {
                                        Circle()
                                            .fill(Color.white.opacity(0.12))
                                            .frame(width: 52, height: 52)
                                        Text(friend.avatarEmoji)
                                            .font(.system(size: 26))
                                    }
                                    .overlay(Circle().stroke(accentColor.opacity(0.7), lineWidth: 1.5))

                                    VStack(alignment: .leading, spacing: 4) {
                                        HStack(spacing: 5) {
                                            Text(friend.displayName)
                                                .font(.system(size: 16, weight: .bold, design: .rounded))
                                                .foregroundColor(.white)
                                            if friend.isGold {
                                                Image(systemName: "crown.fill")
                                                    .font(.system(size: 11))
                                                    .foregroundColor(accentColor)
                                            }
                                            Spacer()
                                            if let lastMsg {
                                                Text(lastMsg.createdAt.shortTimeAgo())
                                                    .font(.system(size: 11, design: .rounded))
                                                    .foregroundColor(.white.opacity(0.55))
                                            }
                                        }

                                        Text(lastMsg?.content ?? "Nhấn để bắt đầu trò chuyện...")
                                            .font(.system(size: 13, design: .rounded))
                                            .foregroundColor(lastMsg == nil ? .white.opacity(0.5) : .white.opacity(0.8))
                                            .lineLimit(1)
                                    }

                                    Image(systemName: "chevron.right")
                                        .font(.system(size: 12, weight: .semibold))
                                        .foregroundColor(.white.opacity(0.4))
                                }
                                .padding(14)
                                .background(Color.black.opacity(0.24))
                                .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 4)
                    .padding(.bottom, 90)
                }
            }
        }
        .background(Color.clear)
        .onAppear { refreshLastMessagesCache() }
        .onChange(of: cloud.friends.count) { _, _ in refreshLastMessagesCache() }
        .sheet(item: $activeChatFriend, onDismiss: { refreshLastMessagesCache() }) { friend in
            ChatDetailView(
                cloud: cloud,
                friend: friend,
                theme: theme,
                accentColor: accentColor
            )
        }
        .preferredColorScheme(.dark)
    }
}

struct ChatDetailView: View {
    @ObservedObject var cloud: CloudSyncManager
    let friend: FriendProfile
    let theme: CameraTheme
    let accentColor: Color

    @Environment(\.dismiss) private var dismiss
    @State private var messages: [ChatMessage] = []
    @State private var inputText: String = ""
    @State private var isSending: Bool = false

    private let quickEmojis = ["❤️", "😂", "🔥", "🥺", "🫶", "👀"]

    private var myID: String {
        SharedStore.shared.authUserID ?? "local_me"
    }

    var body: some View {
        ZStack {
            LinearGradient(
                colors: theme.bgHexColors.map { Color(hex: $0) },
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            VStack(spacing: 0) {
                // Chat Header
                HStack(spacing: 12) {
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "chevron.down")
                            .font(.system(size: 15, weight: .bold))
                            .foregroundColor(.white)
                            .frame(width: 38, height: 38)
                            .background(Color.black.opacity(0.28))
                            .clipShape(Circle())
                    }

                    Text(friend.avatarEmoji)
                        .font(.system(size: 24))
                        .frame(width: 38, height: 38)
                        .background(Color.white.opacity(0.12))
                        .clipShape(Circle())

                    VStack(alignment: .leading, spacing: 1) {
                        Text(friend.displayName)
                            .font(.system(size: 16, weight: .bold, design: .rounded))
                            .foregroundColor(.white)
                        Text("@\(friend.friendCode)")
                            .font(.system(size: 12, design: .rounded))
                            .foregroundColor(.white.opacity(0.65))
                    }

                    Spacer()

                    Button {
                        Task { messages = await cloud.fetchMessages(with: friend.id) }
                    } label: {
                        Image(systemName: "arrow.clockwise")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundColor(.white.opacity(0.85))
                            .frame(width: 36, height: 36)
                            .background(Color.black.opacity(0.28))
                            .clipShape(Circle())
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 14)
                .padding(.bottom, 10)

                Divider().background(Color.white.opacity(0.12))

                // Messages ScrollView
                ScrollViewReader { proxy in
                    ScrollView(showsIndicators: false) {
                        LazyVStack(spacing: 10) {
                            if messages.isEmpty {
                                Text("Hãy gửi lời chào đến \(friend.displayName) 👋")
                                    .font(.system(size: 14, design: .rounded))
                                    .foregroundColor(.white.opacity(0.65))
                                    .padding(.top, 60)
                            } else {
                                ForEach(messages) { msg in
                                    let isMine = (msg.senderID == myID || msg.senderID == "local_me")
                                    HStack {
                                        if isMine { Spacer(minLength: 50) }
                                        VStack(alignment: isMine ? .trailing : .leading, spacing: 3) {
                                            Text(msg.content)
                                                .font(.system(size: 15, design: .rounded))
                                                .foregroundColor(isMine ? .black : .white)
                                                .padding(.horizontal, 14)
                                                .padding(.vertical, 10)
                                                .background(isMine ? accentColor : Color.black.opacity(0.32))
                                                .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                                            Text(msg.createdAt.shortTimeAgo())
                                                .font(.system(size: 10, design: .rounded))
                                                .foregroundColor(.white.opacity(0.5))
                                                .padding(.horizontal, 4)
                                        }
                                        if !isMine { Spacer(minLength: 50) }
                                    }
                                    .id(msg.id)
                                }
                            }
                        }
                        .padding(16)
                    }
                    .onChange(of: messages.count) { _, _ in
                        if let last = messages.last {
                            withAnimation(.easeOut(duration: 0.2)) {
                                proxy.scrollTo(last.id, anchor: .bottom)
                            }
                        }
                    }
                }

                // Quick Emoji Bar
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 10) {
                        ForEach(quickEmojis, id: \.self) { emoji in
                            Button {
                                sendText(emoji)
                            } label: {
                                Text(emoji)
                                    .font(.system(size: 20))
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 5)
                                    .background(Color.black.opacity(0.25))
                                    .clipShape(Capsule())
                            }
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.bottom, 8)
                }

                // Input Bar
                HStack(spacing: 10) {
                    TextField("Nhắn tin cho \(friend.displayName)...", text: $inputText)
                        .font(.system(size: 15, design: .rounded))
                        .foregroundColor(.white)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 11)
                        .background(Color.black.opacity(0.32))
                        .clipShape(Capsule())
                        .submitLabel(.send)
                        .onSubmit { sendText(inputText) }

                    Button {
                        sendText(inputText)
                    } label: {
                        Image(systemName: "paperplane.fill")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundColor(.black)
                            .frame(width: 42, height: 42)
                            .background(inputText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? accentColor.opacity(0.4) : accentColor)
                            .clipShape(Circle())
                    }
                    .disabled(inputText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || isSending)
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 16)
            }
        }
        .task {
            messages = await cloud.fetchMessages(with: friend.id)
        }
        .preferredColorScheme(.dark)
    }

    private func sendText(_ text: String) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        inputText = ""
        HapticEngine.shared.light()
        Task {
            isSending = true
            let sent = await cloud.sendMessage(to: friend.id, text: trimmed)
            if !messages.contains(where: { $0.id == sent.id }) {
                messages.append(sent)
            }
            isSending = false
        }
    }
}
