// ============================================================
//  Locket O — V3 Gold & Friends Edition
//  Crafted by @camtu (github.com/camt39)
//  Copyright © 2026 @camtu. All rights reserved.
// ============================================================

import Foundation
import UIKit

@MainActor
final class CloudSyncManager: ObservableObject {
    @Published var isSignedIn: Bool = false
    @Published var isLoading: Bool = false
    @Published var statusMessage: String?
    @Published var friends: [FriendProfile] = []
    @Published var incomingRequests: [FriendRequestItem] = []

    init() {
        self.friends = SharedStore.shared.loadFriends()
        self.isSignedIn = SharedStore.shared.authToken != nil && SharedStore.shared.authUserID != nil
    }

    var isCloudReady: Bool {
        SharedStore.shared.isCloudConfigured && isSignedIn
    }

    private var baseURL: String {
        SharedStore.shared.supabaseURL.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
    }

    private var anonKey: String {
        SharedStore.shared.supabaseAnon
    }

    private func makeRequest(path: String, method: String = "GET", body: Data? = nil, contentType: String = "application/json") -> URLRequest? {
        guard !baseURL.isEmpty, !anonKey.isEmpty, let url = URL(string: baseURL + path) else { return nil }
        var req = URLRequest(url: url)
        req.httpMethod = method
        req.setValue(anonKey, forHTTPHeaderField: "apikey")
        req.setValue(contentType, forHTTPHeaderField: "Content-Type")
        if let token = SharedStore.shared.authToken {
            req.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }
        req.httpBody = body
        return req
    }

    // MARK: - Auth (Sign Up / Sign In)
    func signUp(email: String, password: String, displayName: String) async -> String {
        guard SharedStore.shared.isCloudConfigured else {
            return "Chưa gắn link máy chủ Supabase trong Cài đặt."
        }
        isLoading = true
        defer { isLoading = false }

        let payload: [String: Any] = ["email": email, "password": password]
        guard let body = try? JSONSerialization.data(withJSONObject: payload),
              let req = makeRequest(path: "/auth/v1/signup", method: "POST", body: body) else {
            return "Link Supabase không hợp lệ."
        }

        do {
            let (data, resp) = try await URLSession.shared.data(for: req)
            let code = (resp as? HTTPURLResponse)?.statusCode ?? 0
            let json = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] ?? [:]

            if code >= 200 && code < 300 {
                if let token = json["access_token"] as? String,
                   let user = json["user"] as? [String: Any],
                   let uid = user["id"] as? String {
                    SharedStore.shared.authToken = token
                    SharedStore.shared.authUserID = uid
                    SharedStore.shared.authEmail = email
                    SharedStore.shared.displayName = displayName.isEmpty ? AppSignature.authorName : displayName
                    isSignedIn = true
                    await upsertMyProfile()
                    await refreshAll()
                    return "Đăng ký và đăng nhập thành công! 🎉"
                } else {
                    return "Đã tạo tài khoản! Nếu Supabase bật xác nhận email, hãy kiểm tra hộp thư rồi đăng nhập."
                }
            } else {
                let err = (json["msg"] as? String) ?? (json["error_description"] as? String) ?? "Đăng ký thất bại (mã \(code))."
                return err
            }
        } catch {
            return "Lỗi mạng: \(error.localizedDescription)"
        }
    }

    func signIn(email: String, password: String) async -> String {
        guard SharedStore.shared.isCloudConfigured else {
            return "Chưa gắn link máy chủ Supabase trong Cài đặt."
        }
        isLoading = true
        defer { isLoading = false }

        let payload: [String: Any] = ["email": email, "password": password]
        guard let body = try? JSONSerialization.data(withJSONObject: payload),
              let req = makeRequest(path: "/auth/v1/token?grant_type=password", method: "POST", body: body) else {
            return "Link Supabase không hợp lệ."
        }

        do {
            let (data, resp) = try await URLSession.shared.data(for: req)
            let code = (resp as? HTTPURLResponse)?.statusCode ?? 0
            let json = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] ?? [:]

            if code >= 200 && code < 300,
               let token = json["access_token"] as? String,
               let user = json["user"] as? [String: Any],
               let uid = user["id"] as? String {
                SharedStore.shared.authToken = token
                SharedStore.shared.authUserID = uid
                SharedStore.shared.authEmail = email
                isSignedIn = true
                await upsertMyProfile()
                await refreshAll()
                return "Đăng nhập thành công! 💛"
            } else {
                let err = (json["error_description"] as? String) ?? (json["msg"] as? String) ?? "Sai email hoặc mật khẩu."
                return err
            }
        } catch {
            return "Lỗi mạng: \(error.localizedDescription)"
        }
    }

    func signOut() {
        SharedStore.shared.authToken = nil
        SharedStore.shared.authUserID = nil
        SharedStore.shared.authEmail = nil
        isSignedIn = false
        incomingRequests = []
    }

    // MARK: - Profile Sync
    func upsertMyProfile() async {
        guard let uid = SharedStore.shared.authUserID else { return }
        let payload: [String: Any] = [
            "id": uid,
            "display_name": SharedStore.shared.displayName,
            "friend_code": SharedStore.shared.myFriendCode,
            "avatar_emoji": "💛",
            "is_gold": SharedStore.shared.isGoldBadgeEnabled
        ]
        guard let body = try? JSONSerialization.data(withJSONObject: payload),
              var req = makeRequest(path: "/rest/v1/profiles", method: "POST", body: body) else { return }
        req.setValue("resolution=merge-duplicates", forHTTPHeaderField: "Prefer")
        _ = try? await URLSession.shared.data(for: req)
    }

    // MARK: - Friendships (Add by Code, Accept, Decline, Remove)
    func addFriendByCode(_ rawCode: String) async -> String {
        let code = rawCode.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        guard !code.isEmpty else { return "Vui lòng nhập mã kết bạn." }
        guard code != SharedStore.shared.myFriendCode else { return "Đây là mã của chính bạn rồi!" }

        // Local Offline Demo Mode if Cloud isn't configured yet
        if !isCloudReady {
            if friends.contains(where: { $0.friendCode == code }) {
                return "Bạn đã thêm mã này rồi."
            }
            let localFriend = FriendProfile(
                displayName: "Bạn (\(code))",
                friendCode: code,
                avatarEmoji: ["🐰", "🐱", "🐻", "🦊", "🐼"].randomElement() ?? "💛"
            )
            friends.append(localFriend)
            SharedStore.shared.saveFriends(friends)
            return "Đã thêm bạn ở chế độ cục bộ! (Gắn Supabase trong Cài đặt để gửi ảnh online)"
        }

        isLoading = true
        defer { isLoading = false }

        let encoded = code.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? code
        guard let findReq = makeRequest(path: "/rest/v1/profiles?friend_code=eq.\(encoded)&select=*") else {
            return "Lỗi kết nối máy chủ."
        }

        do {
            let (data, _) = try await URLSession.shared.data(for: findReq)
            guard let arr = try? JSONSerialization.jsonObject(with: data) as? [[String: Any]],
                  let target = arr.first,
                  let targetID = target["id"] as? String,
                  let myID = SharedStore.shared.authUserID else {
                return "Không tìm thấy người dùng có mã \(code)."
            }

            let payload: [String: Any] = [
                "requester_id": myID,
                "addressee_id": targetID,
                "status": "pending"
            ]
            guard let body = try? JSONSerialization.data(withJSONObject: payload),
                  let req = makeRequest(path: "/rest/v1/friendships", method: "POST", body: body) else {
                return "Lỗi tạo lời mời."
            }
            let (_, resp) = try await URLSession.shared.data(for: req)
            let status = (resp as? HTTPURLResponse)?.statusCode ?? 0
            if status >= 200 && status < 300 {
                let targetName = target["display_name"] as? String ?? code
                return "Đã gửi lời mời kết bạn tới \(targetName)! 💌"
            } else {
                return "Đã gửi lời mời hoặc đã là bạn bè rồi."
            }
        } catch {
            return "Lỗi mạng: \(error.localizedDescription)"
        }
    }

    func respondToRequest(_ item: FriendRequestItem, accept: Bool) async {
        guard isCloudReady else { return }
        if accept {
            let payload: [String: Any] = ["status": "accepted"]
            guard let body = try? JSONSerialization.data(withJSONObject: payload),
                  let req = makeRequest(path: "/rest/v1/friendships?id=eq.\(item.id)", method: "PATCH", body: body) else { return }
            _ = try? await URLSession.shared.data(for: req)
        } else {
            guard let req = makeRequest(path: "/rest/v1/friendships?id=eq.\(item.id)", method: "DELETE") else { return }
            _ = try? await URLSession.shared.data(for: req)
        }
        await refreshFriends()
    }

    func removeFriend(_ friend: FriendProfile) async {
        friends.removeAll { $0.id == friend.id }
        SharedStore.shared.saveFriends(friends)
        if isCloudReady, let fid = friend.friendshipID,
           let req = makeRequest(path: "/rest/v1/friendships?id=eq.\(fid)", method: "DELETE") {
            _ = try? await URLSession.shared.data(for: req)
        }
    }

    // MARK: - Refresh Friends & Cloud Posts
    func refreshAll() async {
        guard isCloudReady else { return }
        await refreshFriends()
        await syncCloudPosts()
    }

    func refreshFriends() async {
        guard isCloudReady, let myID = SharedStore.shared.authUserID else { return }
        guard let req = makeRequest(path: "/rest/v1/friendships?or=(requester_id.eq.\(myID),addressee_id.eq.\(myID))&select=*") else { return }

        do {
            let (data, _) = try await URLSession.shared.data(for: req)
            guard let rows = try? JSONSerialization.jsonObject(with: data) as? [[String: Any]] else { return }

            var otherIDs = Set<String>()
            for r in rows {
                if let reqID = r["requester_id"] as? String, reqID != myID { otherIDs.insert(reqID) }
                if let addID = r["addressee_id"] as? String, addID != myID { otherIDs.insert(addID) }
            }

            guard !otherIDs.isEmpty else {
                self.friends = []
                self.incomingRequests = []
                SharedStore.shared.saveFriends([])
                return
            }

            let inClause = otherIDs.joined(separator: ",")
            guard let profReq = makeRequest(path: "/rest/v1/profiles?id=in.(\(inClause))&select=*") else { return }
            let (profData, _) = try await URLSession.shared.data(for: profReq)
            let profRows = (try? JSONSerialization.jsonObject(with: profData) as? [[String: Any]]) ?? []

            var profMap: [String: [String: Any]] = [:]
            for p in profRows {
                if let id = p["id"] as? String { profMap[id] = p }
            }

            var accepted: [FriendProfile] = []
            var pendingIn: [FriendRequestItem] = []

            for r in rows {
                let fid = r["id"] as? String ?? ""
                let reqID = r["requester_id"] as? String ?? ""
                let addID = r["addressee_id"] as? String ?? ""
                let status = r["status"] as? String ?? "pending"

                if status == "accepted" {
                    let otherID = (reqID == myID) ? addID : reqID
                    if let p = profMap[otherID] {
                        accepted.append(FriendProfile(
                            id: otherID,
                            displayName: p["display_name"] as? String ?? "Bạn bè",
                            friendCode: p["friend_code"] as? String ?? "",
                            avatarEmoji: p["avatar_emoji"] as? String ?? "💛",
                            isGold: p["is_gold"] as? Bool ?? true,
                            friendshipID: fid
                        ))
                    }
                } else if status == "pending" && addID == myID {
                    if let p = profMap[reqID] {
                        pendingIn.append(FriendRequestItem(
                            id: fid,
                            requesterID: reqID,
                            requesterName: p["display_name"] as? String ?? "Người lạ",
                            requesterCode: p["friend_code"] as? String ?? "",
                            requesterEmoji: p["avatar_emoji"] as? String ?? "✨"
                        ))
                    }
                }
            }

            self.friends = accepted
            self.incomingRequests = pendingIn
            SharedStore.shared.saveFriends(accepted)
        } catch {}
    }

    // MARK: - Upload Post to Supabase Storage & Table
    func uploadPostToCloud(post: LocketPost, image: UIImage) async {
        guard isCloudReady, let myID = SharedStore.shared.authUserID else { return }
        let squared = image.fixedOrientation().croppedToSquare().resized(maxDimension: 1080)
        guard let jpegData = squared.jpegData(compressionQuality: 0.8) else { return }

        let storagePath = "\(myID)/\(post.id.uuidString).jpg"
        guard let uploadReq = makeRequest(
            path: "/storage/v1/object/locket-photos/\(storagePath)",
            method: "POST",
            body: jpegData,
            contentType: "image/jpeg"
        ) else { return }

        do {
            let (_, resp) = try await URLSession.shared.data(for: uploadReq)
            let code = (resp as? HTTPURLResponse)?.statusCode ?? 0
            guard code >= 200 && code < 300 else { return }

            let publicURL = "\(baseURL)/storage/v1/object/public/locket-photos/\(storagePath)"
            let payload: [String: Any] = [
                "id": post.id.uuidString,
                "author_id": myID,
                "author_name": post.authorName,
                "image_url": publicURL,
                "caption": post.caption,
                "style_id": post.captionStyle.id,
                "sticker_emoji": post.stickerEmoji ?? "",
                "recipient_ids": post.recipientIDs,
                "reactions": post.reactions
            ]
            guard let body = try? JSONSerialization.data(withJSONObject: payload),
                  let postReq = makeRequest(path: "/rest/v1/posts", method: "POST", body: body) else { return }
            _ = try? await URLSession.shared.data(for: postReq)
        } catch {}
    }

    func syncCloudPosts() async {
        guard isCloudReady else { return }
        guard let req = makeRequest(path: "/rest/v1/posts?order=created_at.desc&limit=40") else { return }

        do {
            let (data, _) = try await URLSession.shared.data(for: req)
            guard let rows = try? JSONSerialization.jsonObject(with: data) as? [[String: Any]] else { return }

            var localPosts = SharedStore.shared.loadPosts()
            let iso = ISO8601DateFormatter()
            iso.formatOptions = [.withInternetDateTime, .withFractionalSeconds]

            for r in rows {
                guard let idStr = r["id"] as? String,
                      let uuid = UUID(uuidString: idStr),
                      let imgURLStr = r["image_url"] as? String else { continue }

                let fileName = "\(uuid.uuidString).jpg"
                if SharedStore.shared.loadImage(fileName: fileName) == nil,
                   let imgURL = URL(string: imgURLStr),
                   let (imgData, _) = try? await URLSession.shared.data(from: imgURL) {
                    SharedStore.shared.cacheRemoteImage(data: imgData, fileName: fileName)
                }

                let createdAt: Date = (r["created_at"] as? String).flatMap { iso.date(from: $0) } ?? Date()
                let style = CaptionStyle.find(by: r["style_id"] as? String ?? "classic")
                let reactions = (r["reactions"] as? [String: Int]) ?? [:]

                let cloudPost = LocketPost(
                    id: uuid,
                    imageFileName: fileName,
                    remoteImageURL: imgURLStr,
                    caption: r["caption"] as? String ?? "",
                    captionStyle: style,
                    stickerEmoji: (r["sticker_emoji"] as? String).flatMap { $0.isEmpty ? nil : $0 },
                    authorID: r["author_id"] as? String,
                    authorName: r["author_name"] as? String ?? "Bạn bè",
                    recipientIDs: (r["recipient_ids"] as? [String]) ?? [],
                    createdAt: createdAt,
                    reactions: reactions
                )

                if let idx = localPosts.firstIndex(where: { $0.id == uuid }) {
                    localPosts[idx].reactions = reactions
                } else {
                    localPosts.append(cloudPost)
                }
            }

            localPosts.sort { $0.createdAt > $1.createdAt }
            SharedStore.shared.savePosts(localPosts)
        } catch {}
    }

    func syncReaction(postID: UUID, reactions: [String: Int]) async {
        guard isCloudReady else { return }
        let payload: [String: Any] = ["reactions": reactions]
        guard let body = try? JSONSerialization.data(withJSONObject: payload),
              let req = makeRequest(path: "/rest/v1/posts?id=eq.\(postID.uuidString)", method: "PATCH", body: body) else { return }
        _ = try? await URLSession.shared.data(for: req)
    }
}
