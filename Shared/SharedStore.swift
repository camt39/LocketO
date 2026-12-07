// ============================================================
//  Locket O — V19 Native UIKit Vertical Paging, Instant Shutter & Sliding Captions
//  Crafted by @camtu (github.com/camt39)
//  Copyright © 2026 @camtu. All rights reserved.
// ============================================================

import Foundation
import UIKit
import WidgetKit

final class SharedStore {
    static let shared = SharedStore()

    private let imageCache = NSCache<NSString, UIImage>()
    private let thumbCache = NSCache<NSString, UIImage>()

    private let postsKey = "locketo_posts_v3"
    private let legacyPostsKey = "locketo_posts_v2"
    private let friendsKey = "locketo_friends_v3"
    private let widgetFrameModeKey = "locketo_widget_frame_mode"
    private let widgetFrameURLKey = "locketo_widget_frame_url"
    private let displayNameKey = "locketo_display_name"
    private let localFriendCodeKey = "locketo_local_friend_code"
    private let goldBadgeEnabledKey = "locketo_gold_badge_enabled"
    private let goldSinceYearKey = "locketo_gold_since_year"
    private let profileBadgeKey = "locketo_profile_badge_v12"
    private let cameraThemeKey = "locketo_camera_theme"
    private let avatarFrameKey = "locketo_avatar_frame_v13"
    private let pinnedWidgetPostKey = "locketo_pinned_widget_post_v13"
    private let messagesPrefixKey = "locketo_chat_messages_v13_"

    private let supabaseURLKey = "locketo_supabase_url"
    private let supabaseAnonKey = "locketo_supabase_anon_key"
    private let authTokenKey = "locketo_auth_access_token"
    private let authUserIDKey = "locketo_auth_user_id"
    private let authEmailKey = "locketo_auth_email"
    private let authUsernameKey = "locketo_auth_username"

    init() {
        imageCache.countLimit = 60
        thumbCache.countLimit = 120
    }

    private let seenPostsKey = "locketo_seen_post_ids_v10"

    func loadSeenPostIDs() -> Set<String> {
        let arr = userDefaults.stringArray(forKey: seenPostsKey) ?? []
        return Set(arr)
    }

    private let seenQueue = DispatchQueue(label: "com.camtu.locketo.seen.queue", qos: .utility)

    func markPostAsSeen(_ postID: UUID) {
        let key = postID.uuidString
        seenQueue.async { [weak self] in
            guard let self else { return }
            var current = self.loadSeenPostIDs()
            if !current.contains(key) {
                current.insert(key)
                let trimmed = Array(current.prefix(500))
                self.userDefaults.set(trimmed, forKey: self.seenPostsKey)
            }
        }
    }

    func isMyOwnPost(_ post: LocketPost) -> Bool {
        guard let author = post.authorID else { return true }
        if author == "local_me" { return true }
        if let myUID = authUserID, author == myUID { return true }
        return false
    }

    private let popupSeenKey = "locketo_popup_seen_v8"

    var hasSeenWelcomePopup: Bool {
        get { userDefaults.bool(forKey: popupSeenKey) }
        set { userDefaults.set(newValue, forKey: popupSeenKey) }
    }

    lazy var ptbFramesFolderURL: URL = {
        let dir = containerURL.appendingPathComponent("LocketOPTBFrames", isDirectory: true)
        if !FileManager.default.fileExists(atPath: dir.path) {
            try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        }
        return dir
    }()

    private let ptbMemoryCache: NSCache<NSString, UIImage> = {
        let c = NSCache<NSString, UIImage>()
        c.countLimit = 80
        return c
    }()

    private let ptbThumbCache: NSCache<NSString, UIImage> = {
        let c = NSCache<NSString, UIImage>()
        c.countLimit = 180
        return c
    }()

    private lazy var ptbSession: URLSession = {
        let cfg = URLSessionConfiguration.default
        cfg.httpMaximumConnectionsPerHost = 6
        cfg.requestCachePolicy = .reloadIgnoringLocalCacheData
        cfg.urlCache = URLCache(memoryCapacity: 8 * 1024 * 1024, diskCapacity: 0, diskPath: nil)
        return URLSession(configuration: cfg)
    }()

    /// Only downloads & caches full-res PNG when the user actually selects a frame (keeps max 6 full PNGs on disk!)
    func loadOrDownloadPTBFrame(frame: RemotePTBFrame) async -> UIImage? {
        if let mem = ptbMemoryCache.object(forKey: frame.id as NSString) {
            return mem
        }
        let fileURL = ptbFramesFolderURL.appendingPathComponent("\(frame.id).png")
        if let data = try? Data(contentsOf: fileURL), let img = UIImage(data: data) {
            ptbMemoryCache.setObject(img, forKey: frame.id as NSString)
            return img
        }
        guard let url = URL(string: frame.imageURL) else { return nil }
        do {
            var req = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData)
            req.timeoutInterval = 20
            let (data, resp) = try await ptbSession.data(for: req)
            let code = (resp as? HTTPURLResponse)?.statusCode ?? 0
            guard code >= 200 && code < 300, let img = UIImage(data: data) else { return nil }
            try? data.write(to: fileURL, options: .atomic)
            ptbMemoryCache.setObject(img, forKey: frame.id as NSString)
            pruneOldFullPTBFrames(maxKeep: 6)
            return img
        } catch {
            return nil
        }
    }

    private func pruneOldFullPTBFrames(maxKeep: Int) {
        let fm = FileManager.default
        guard let urls = try? fm.contentsOfDirectory(
            at: ptbFramesFolderURL,
            includingPropertiesForKeys: [.contentModificationDateKey],
            options: [.skipsHiddenFiles]
        ) else { return }
        let fullPNGs = urls.filter { !$0.lastPathComponent.hasSuffix("_thumb.png") && $0.pathExtension.lowercased() == "png" }
        guard fullPNGs.count > maxKeep else { return }
        let sorted = fullPNGs.sorted { a, b in
            let dA = (try? a.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate) ?? .distantPast
            let dB = (try? b.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate) ?? .distantPast
            return dA > dB
        }
        for oldURL in sorted.dropFirst(maxKeep) {
            try? fm.removeItem(at: oldURL)
        }
    }

    func loadCachedPTBThumb(id: String) -> UIImage? {
        if let mem = ptbThumbCache.object(forKey: id as NSString) {
            return mem
        }
        return nil
    }

    /// Downloads thumbnail preview WITHOUT saving the 1-4MB full-res PNG to disk!
    func loadOrDownloadPTBThumb(frame: RemotePTBFrame) async -> UIImage? {
        if let mem = ptbThumbCache.object(forKey: frame.id as NSString) {
            return mem
        }
        let thumbURL = ptbFramesFolderURL.appendingPathComponent("\(frame.id)_thumb.png")
        if let data = try? Data(contentsOf: thumbURL), let img = UIImage(data: data) {
            ptbThumbCache.setObject(img, forKey: frame.id as NSString)
            return img
        }
        // If full PNG already exists locally, make thumb from it without hitting network
        if let existingFull = loadCachedPTBFrame(id: frame.id) {
            let thumb = existingFull.resized(maxDimension: 200)
            if let pngData = thumb.pngData() {
                try? pngData.write(to: thumbURL, options: .atomic)
            }
            ptbThumbCache.setObject(thumb, forKey: frame.id as NSString)
            return thumb
        }
        guard let url = URL(string: frame.imageURL) else { return nil }
        do {
            var req = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData)
            req.timeoutInterval = 20
            let (data, resp) = try await ptbSession.data(for: req)
            let code = (resp as? HTTPURLResponse)?.statusCode ?? 0
            guard code >= 200 && code < 300, let full = UIImage(data: data) else { return nil }
            let thumb = full.resized(maxDimension: 200)
            if let pngData = thumb.pngData() {
                try? pngData.write(to: thumbURL, options: .atomic)
            }
            ptbThumbCache.setObject(thumb, forKey: frame.id as NSString)
            return thumb
        } catch {
            return nil
        }
    }

    // MARK: - Storage Inspection & Cache Cleanup (Zero Data Loss for User Media)
    private func folderByteSize(at url: URL) -> Int64 {
        let fm = FileManager.default
        guard let enumerator = fm.enumerator(
            at: url,
            includingPropertiesForKeys: [.fileSizeKey],
            options: [.skipsHiddenFiles]
        ) else { return 0 }
        var total: Int64 = 0
        for case let fileURL as URL in enumerator {
            if let sz = try? fileURL.resourceValues(forKeys: [.fileSizeKey]).fileSize {
                total += Int64(sz)
            }
        }
        return total
    }

    func calculateStorageBreakdown() -> (ptbCacheBytes: Int64, mediaBytes: Int64) {
        let fm = FileManager.default
        var cacheBytes = folderByteSize(at: ptbFramesFolderURL)

        // Include legacy locketo_ptb_urlcache folder in Caches if present
        if let cachesDir = fm.urls(for: .cachesDirectory, in: .userDomainMask).first {
            let legacyURLCache = cachesDir.appendingPathComponent("locketo_ptb_urlcache", isDirectory: true)
            cacheBytes += folderByteSize(at: legacyURLCache)
        }
        cacheBytes += Int64(URLCache.shared.currentDiskUsage)

        // Include leftover temp camera/voice files
        if let tmpFiles = try? fm.contentsOfDirectory(at: fm.temporaryDirectory, includingPropertiesForKeys: [.fileSizeKey]) {
            for f in tmpFiles where f.lastPathComponent.hasPrefix("locketo_") {
                if let sz = try? f.resourceValues(forKeys: [.fileSizeKey]).fileSize {
                    cacheBytes += Int64(sz)
                }
            }
        }

        let mediaBytes = folderByteSize(at: imagesFolderURL)
            + folderByteSize(at: videosFolderURL)
            + folderByteSize(at: audioFolderURL)

        return (cacheBytes, mediaBytes)
    }

    @discardableResult
    func clearPTBAndTempCache() -> Int64 {
        let before = calculateStorageBreakdown().ptbCacheBytes
        let fm = FileManager.default

        ptbMemoryCache.removeAllObjects()
        ptbThumbCache.removeAllObjects()

        if let urls = try? fm.contentsOfDirectory(at: ptbFramesFolderURL, includingPropertiesForKeys: nil) {
            for u in urls { try? fm.removeItem(at: u) }
        }
        if let cachesDir = fm.urls(for: .cachesDirectory, in: .userDomainMask).first {
            let legacyURLCache = cachesDir.appendingPathComponent("locketo_ptb_urlcache", isDirectory: true)
            try? fm.removeItem(at: legacyURLCache)
        }
        URLCache.shared.removeAllCachedResponses()

        if let tmpFiles = try? fm.contentsOfDirectory(at: fm.temporaryDirectory, includingPropertiesForKeys: nil) {
            for f in tmpFiles where f.lastPathComponent.hasPrefix("locketo_") {
                try? fm.removeItem(at: f)
            }
        }

        let after = calculateStorageBreakdown().ptbCacheBytes
        return max(0, before - after)
    }

    static func formatByteSize(_ bytes: Int64) -> String {
        let mb = Double(bytes) / (1024.0 * 1024.0)
        if mb < 0.1 { return "0 MB" }
        if mb < 10.0 { return String(format: "%.1f MB", mb) }
        return String(format: "%.0f MB", mb)
    }

    func loadCachedPTBFrame(id: String) -> UIImage? {
        if let mem = ptbMemoryCache.object(forKey: id as NSString) {
            return mem
        }
        let fileURL = ptbFramesFolderURL.appendingPathComponent("\(id).png")
        guard let data = try? Data(contentsOf: fileURL), let img = UIImage(data: data) else { return nil }
        ptbMemoryCache.setObject(img, forKey: id as NSString)
        return img
    }

    private static func extractAppGroups(fromProvisionAt url: URL) -> [String] {
        guard let data = try? Data(contentsOf: url),
              let rawStr = String(data: data, encoding: .isoLatin1),
              let startRange = rawStr.range(of: "<?xml"),
              let endRange = rawStr.range(of: "</plist>") else {
            return []
        }
        let xmlSlice = String(rawStr[startRange.lowerBound..<endRange.upperBound])
        guard let plistData = xmlSlice.data(using: .utf8),
              let plist = try? PropertyListSerialization.propertyList(from: plistData, options: [], format: nil) as? [String: Any],
              let entitlements = plist["Entitlements"] as? [String: Any],
              let groups = entitlements["com.apple.security.application-groups"] as? [String] else {
            return []
        }
        return groups.filter { !$0.isEmpty }
    }

    private lazy var resolvedAppGroupID: String = {
        var candidates: [String] = []

        // 1. Read EXACT signed App Group directly from embedded.mobileprovision (100% accurate on SideStore/AltStore/ESign!)
        if let provURL = Bundle.main.url(forResource: "embedded", withExtension: "mobileprovision") {
            candidates.append(contentsOf: Self.extractAppGroups(fromProvisionAt: provURL))
        }

        // 2. If running inside Widget Extension (.appex), also inspect parent LocketO.app/embedded.mobileprovision & Info.plist
        if Bundle.main.bundleURL.pathExtension == "appex" {
            let parentAppURL = Bundle.main.bundleURL
                .deletingLastPathComponent() // PlugIns
                .deletingLastPathComponent() // LocketO.app
            let parentProvURL = parentAppURL.appendingPathComponent("embedded.mobileprovision")
            candidates.append(contentsOf: Self.extractAppGroups(fromProvisionAt: parentProvURL))
            let parentPlistURL = parentAppURL.appendingPathComponent("Info.plist")
            if let dict = NSDictionary(contentsOf: parentPlistURL),
               let parentAlt = dict["ALTAppGroups"] as? [String] {
                candidates.append(contentsOf: parentAlt.filter { !$0.isEmpty })
            }
        }

        // 3. ALTAppGroups in current bundle Info.plist
        if let altGroups = Bundle.main.object(forInfoDictionaryKey: "ALTAppGroups") as? [String] {
            candidates.append(contentsOf: altGroups.filter { !$0.isEmpty })
        }

        // 4. Derive SideStore/AltStore Team-suffixed group from Bundle Identifier
        //    Handles BOTH `com.camtu.locketo.TEAMID.widget` AND `com.camtu.locketo.widget.TEAMID`!
        if let bid = Bundle.main.bundleIdentifier {
            let cleanBID = bid.replacingOccurrences(of: ".widget", with: "")
            candidates.append("group.\(cleanBID)")
            let parts = cleanBID.split(separator: ".")
            if let lastPart = parts.last, lastPart != "locketo" && lastPart != "widget" {
                candidates.append("group.com.camtu.locketo.\(lastPart)")
            }
        }

        // 5. Default base group
        candidates.append("group.com.camtu.locketo")

        // Pick the FIRST group ID that iOS actually grants a shared container URL for!
        var seen = Set<String>()
        for gid in candidates where !seen.contains(gid) {
            seen.insert(gid)
            if FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: gid) != nil {
                return gid
            }
        }
        return candidates.first ?? "group.com.camtu.locketo"
    }()

    var appGroupID: String { resolvedAppGroupID }

    lazy var containerURL: URL = {
        if let groupURL = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: appGroupID) {
            return groupURL
        }
        return FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
    }()

    lazy var userDefaults: UserDefaults = {
        UserDefaults(suiteName: appGroupID) ?? .standard
    }()

    lazy var imagesFolderURL: URL = {
        let dir = containerURL.appendingPathComponent("LocketOPhotos", isDirectory: true)
        if !FileManager.default.fileExists(atPath: dir.path) {
            try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        }
        return dir
    }()

    lazy var videosFolderURL: URL = {
        let dir = containerURL.appendingPathComponent("LocketOVideos", isDirectory: true)
        if !FileManager.default.fileExists(atPath: dir.path) {
            try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        }
        return dir
    }()

    lazy var audioFolderURL: URL = {
        let dir = containerURL.appendingPathComponent("LocketOAudio", isDirectory: true)
        if !FileManager.default.fileExists(atPath: dir.path) {
            try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        }
        return dir
    }()

    var supabaseURL: String {
        get {
            let saved = userDefaults.string(forKey: supabaseURLKey) ?? ""
            return saved.isEmpty ? SupabaseConfig.defaultProjectURL : saved
        }
        set { userDefaults.set(newValue.trimmingCharacters(in: .whitespacesAndNewlines), forKey: supabaseURLKey) }
    }

    var supabaseAnon: String {
        get {
            let saved = userDefaults.string(forKey: supabaseAnonKey) ?? ""
            return saved.isEmpty ? SupabaseConfig.defaultAnonKey : saved
        }
        set { userDefaults.set(newValue.trimmingCharacters(in: .whitespacesAndNewlines), forKey: supabaseAnonKey) }
    }

    var isCloudConfigured: Bool {
        !supabaseURL.isEmpty && !supabaseAnon.isEmpty
    }

    var authToken: String? {
        get { userDefaults.string(forKey: authTokenKey) }
        set { userDefaults.set(newValue, forKey: authTokenKey) }
    }

    private var cachedAuthUserIDLoaded = false
    private var cachedAuthUserID: String?

    var authUserID: String? {
        get {
            if !cachedAuthUserIDLoaded {
                cachedAuthUserID = userDefaults.string(forKey: authUserIDKey)
                cachedAuthUserIDLoaded = true
            }
            return cachedAuthUserID
        }
        set {
            cachedAuthUserID = newValue
            cachedAuthUserIDLoaded = true
            userDefaults.set(newValue, forKey: authUserIDKey)
        }
    }

    var authEmail: String? {
        get { userDefaults.string(forKey: authEmailKey) }
        set { userDefaults.set(newValue, forKey: authEmailKey) }
    }

    var authUsername: String {
        get { userDefaults.string(forKey: authUsernameKey) ?? "" }
        set { userDefaults.set(newValue.lowercased(), forKey: authUsernameKey) }
    }

    private var cachedDisplayName: String?

    var displayName: String {
        get {
            if let cached = cachedDisplayName { return cached }
            let val = userDefaults.string(forKey: displayNameKey) ?? AppSignature.authorName
            cachedDisplayName = val
            return val
        }
        set {
            cachedDisplayName = newValue
            userDefaults.set(newValue, forKey: displayNameKey)
        }
    }

    var myFriendCode: String {
        get {
            if let saved = userDefaults.string(forKey: localFriendCodeKey), !saved.isEmpty {
                return saved
            }
            let digits = String(format: "%04d", Int.random(in: 1000...9999))
            let prefix = displayName.uppercased().filter { $0.isLetter }.prefix(5)
            let code = "\(prefix.isEmpty ? "LOCKO" : String(prefix))-\(digits)"
            userDefaults.set(code, forKey: localFriendCodeKey)
            return code
        }
        set {
            userDefaults.set(newValue.uppercased(), forKey: localFriendCodeKey)
        }
    }

    var isGoldBadgeEnabled: Bool {
        get {
            if userDefaults.object(forKey: goldBadgeEnabledKey) == nil { return true }
            return userDefaults.bool(forKey: goldBadgeEnabledKey)
        }
        set { userDefaults.set(newValue, forKey: goldBadgeEnabledKey) }
    }

    var goldSinceYear: String {
        get { userDefaults.string(forKey: goldSinceYearKey) ?? "2005" }
        set { userDefaults.set(newValue, forKey: goldSinceYearKey) }
    }

    var profileBadge: ProfileBadge {
        get {
            if let raw = userDefaults.string(forKey: profileBadgeKey),
               let badge = ProfileBadge(rawValue: raw) {
                return badge
            }
            return isGoldBadgeEnabled ? .goldCrown : .none
        }
        set {
            userDefaults.set(newValue.rawValue, forKey: profileBadgeKey)
            isGoldBadgeEnabled = (newValue != .none)
        }
    }

    var cameraTheme: CameraTheme {
        get {
            if let raw = userDefaults.string(forKey: cameraThemeKey) {
                if let exact = CameraTheme(rawValue: raw) { return exact }
                switch raw {
                case "Locket Gold": return .gold
                case "Tím Neon": return .cyber
                case "Tối Giản": return .mono
                default: return .skyBlue
                }
            }
            return .skyBlue
        }
        set { userDefaults.set(newValue.rawValue, forKey: cameraThemeKey) }
    }

    var avatarFrameStyle: AvatarFrameStyle {
        get {
            if let raw = userDefaults.string(forKey: avatarFrameKey),
               let style = AvatarFrameStyle(rawValue: raw) {
                return style
            }
            return .theme
        }
        set { userDefaults.set(newValue.rawValue, forKey: avatarFrameKey) }
    }

    var myAvatarFileName: String { "my_profile_avatar.jpg" }

    func saveMyAvatar(_ image: UIImage) {
        let squared = image.fixedOrientation().croppedToSquare().resized(maxDimension: 400)
        guard let data = squared.jpegData(compressionQuality: 0.85) else { return }
        let fileURL = imagesFolderURL.appendingPathComponent(myAvatarFileName)
        try? data.write(to: fileURL, options: .atomic)
        imageCache.setObject(squared, forKey: myAvatarFileName as NSString)
    }

    func loadMyAvatar() -> UIImage? {
        if let cached = imageCache.object(forKey: myAvatarFileName as NSString) {
            return cached
        }
        let fileURL = imagesFolderURL.appendingPathComponent(myAvatarFileName)
        guard let data = try? Data(contentsOf: fileURL),
              let img = UIImage(data: data) else { return nil }
        imageCache.setObject(img, forKey: myAvatarFileName as NSString)
        return img
    }

    func clearMyAvatar() {
        imageCache.removeObject(forKey: myAvatarFileName as NSString)
        let fileURL = imagesFolderURL.appendingPathComponent(myAvatarFileName)
        try? FileManager.default.removeItem(at: fileURL)
    }

    var pinnedWidgetPostID: String? {
        get { userDefaults.string(forKey: pinnedWidgetPostKey) }
        set {
            userDefaults.set(newValue, forKey: pinnedWidgetPostKey)
            syncWidgetSnapshot()
        }
    }

    func loadMessages(with friendID: String) -> [ChatMessage] {
        guard let data = userDefaults.data(forKey: messagesPrefixKey + friendID),
              let decoded = try? JSONDecoder().decode([ChatMessage].self, from: data) else {
            return []
        }
        return decoded.sorted { $0.createdAt < $1.createdAt }
    }

    func saveMessages(_ messages: [ChatMessage], with friendID: String) {
        if let data = try? JSONEncoder().encode(messages) {
            userDefaults.set(data, forKey: messagesPrefixKey + friendID)
        }
    }

    var widgetFrameMode: WidgetFrameMode {
        get {
            if let raw = userDefaults.string(forKey: widgetFrameModeKey),
               let mode = WidgetFrameMode(rawValue: raw) {
                return mode
            }
            return .none
        }
        set {
            userDefaults.set(newValue.rawValue, forKey: widgetFrameModeKey)
            syncWidgetSnapshot()
        }
    }

    var customWidgetFrameFileName: String { "custom_widget_frame.png" }

    var customWidgetFrameURLString: String {
        get { userDefaults.string(forKey: widgetFrameURLKey) ?? "" }
        set { userDefaults.set(newValue, forKey: widgetFrameURLKey) }
    }

    func loadFriends() -> [FriendProfile] {
        guard let data = userDefaults.data(forKey: friendsKey),
              let decoded = try? JSONDecoder().decode([FriendProfile].self, from: data) else {
            return []
        }
        return decoded
    }

    func saveFriends(_ friends: [FriendProfile]) {
        if let data = try? JSONEncoder().encode(friends) {
            userDefaults.set(data, forKey: friendsKey)
        }
    }

    func loadPosts() -> [LocketPost] {
        if let data = userDefaults.data(forKey: postsKey),
           let decoded = try? JSONDecoder().decode([LocketPost].self, from: data),
           !decoded.isEmpty {
            return decoded.sorted { $0.createdAt > $1.createdAt }
        }
        if let fileData = try? Data(contentsOf: postsBackupFileURL),
           let decoded = try? JSONDecoder().decode([LocketPost].self, from: fileData) {
            return decoded.sorted { $0.createdAt > $1.createdAt }
        }
        if let legacy = userDefaults.data(forKey: legacyPostsKey),
           let decoded = try? JSONDecoder().decode([LocketPost].self, from: legacy) {
            return decoded.sorted { $0.createdAt > $1.createdAt }
        }
        return []
    }

    var widgetSnapshotFileURL: URL {
        containerURL.appendingPathComponent("locketo_widget_snapshot.json")
    }

    var postsBackupFileURL: URL {
        containerURL.appendingPathComponent("locketo_posts_shared.json")
    }

    func savePosts(_ posts: [LocketPost]) {
        if let data = try? JSONEncoder().encode(posts) {
            userDefaults.set(data, forKey: postsKey)
            try? data.write(to: postsBackupFileURL, options: .atomic)
        }
        syncWidgetSnapshot(posts: posts)
    }

    func syncWidgetSnapshot(posts: [LocketPost]? = nil) {
        let allPosts = posts ?? loadPosts()
        let chosen: LocketPost?
        if let pinnedID = pinnedWidgetPostID,
           let matched = allPosts.first(where: { $0.id.uuidString == pinnedID }) {
            chosen = matched
        } else {
            chosen = allPosts.first
        }
        let snapshot = WidgetSharedSnapshot(
            post: chosen,
            frameMode: widgetFrameMode,
            updatedAt: Date()
        )
        if let data = try? JSONEncoder().encode(snapshot) {
            try? data.write(to: widgetSnapshotFileURL, options: .atomic)
        }
        WidgetCenter.shared.reloadAllTimelines()
    }

    func loadWidgetSnapshot() -> WidgetSharedSnapshot? {
        if let data = try? Data(contentsOf: widgetSnapshotFileURL),
           let snap = try? JSONDecoder().decode(WidgetSharedSnapshot.self, from: data) {
            return snap
        }
        return nil
    }

    @discardableResult
    func addPost(
        id: UUID = UUID(),
        image: UIImage,
        tempVideoURL: URL? = nil,
        videoDuration: Double = 0,
        remoteImageURL: String? = nil,
        caption: String,
        style: CaptionStyle,
        tempAudioURL: URL? = nil,
        voiceDuration: Double = 0,
        stickerEmoji: String? = nil,
        filterName: String? = nil,
        recipientIDs: [String] = [],
        isPrivate: Bool = false
    ) -> LocketPost? {
        let fileName = "\(id.uuidString).jpg"
        let fileURL = imagesFolderURL.appendingPathComponent(fileName)

        let squared = image.fixedOrientation().croppedToSquare().resized(maxDimension: 1080)
        guard let jpegData = squared.jpegData(compressionQuality: 0.85) else { return nil }

        do {
            try jpegData.write(to: fileURL, options: .atomic)
            imageCache.setObject(squared, forKey: fileName as NSString)
            thumbCache.setObject(squared.resized(maxDimension: 320), forKey: fileName as NSString)
        } catch {
            return nil
        }

        var savedVideoName: String? = nil
        if let tempVideoURL, FileManager.default.fileExists(atPath: tempVideoURL.path) {
            let vidName = "\(id.uuidString).mov"
            let destURL = videosFolderURL.appendingPathComponent(vidName)
            try? FileManager.default.removeItem(at: destURL)
            if (try? FileManager.default.copyItem(at: tempVideoURL, to: destURL)) != nil {
                savedVideoName = vidName
            }
        }

        var savedAudioName: String? = nil
        if let tempAudioURL, FileManager.default.fileExists(atPath: tempAudioURL.path) {
            let audioName = "\(id.uuidString).m4a"
            let destURL = audioFolderURL.appendingPathComponent(audioName)
            try? FileManager.default.removeItem(at: destURL)
            if (try? FileManager.default.copyItem(at: tempAudioURL, to: destURL)) != nil {
                savedAudioName = audioName
            }
        }

        let post = LocketPost(
            id: id,
            imageFileName: fileName,
            videoFileName: savedVideoName,
            videoDuration: videoDuration,
            remoteImageURL: remoteImageURL,
            caption: caption.trimmingCharacters(in: .whitespacesAndNewlines),
            captionStyle: style,
            voiceFileName: savedAudioName,
            voiceDuration: voiceDuration,
            stickerEmoji: (stickerEmoji?.isEmpty == false) ? stickerEmoji : nil,
            filterName: filterName,
            authorID: authUserID ?? "local_me",
            authorName: displayName,
            authorBadgeID: profileBadge.rawValue,
            recipientIDs: recipientIDs,
            isPrivate: isPrivate,
            createdAt: Date()
        )

        var posts = loadPosts()
        posts.removeAll { $0.id == id }
        posts.insert(post, at: 0)
        savePosts(posts)
        return post
    }

    func cacheRemoteImage(data: Data, fileName: String) {
        let fileURL = imagesFolderURL.appendingPathComponent(fileName)
        if !FileManager.default.fileExists(atPath: fileURL.path) {
            try? data.write(to: fileURL, options: .atomic)
        }
    }

    func deletePost(_ post: LocketPost) {
        imageCache.removeObject(forKey: post.imageFileName as NSString)
        thumbCache.removeObject(forKey: post.imageFileName as NSString)
        let fileURL = imagesFolderURL.appendingPathComponent(post.imageFileName)
        try? FileManager.default.removeItem(at: fileURL)
        if let vid = post.videoFileName {
            let vidURL = videosFolderURL.appendingPathComponent(vid)
            try? FileManager.default.removeItem(at: vidURL)
        }
        if let voice = post.voiceFileName {
            let audioURL = audioFolderURL.appendingPathComponent(voice)
            try? FileManager.default.removeItem(at: audioURL)
        }
        var posts = loadPosts()
        posts.removeAll { $0.id == post.id }
        savePosts(posts)
    }

    func addReaction(emoji: String, to postID: UUID) {
        var posts = loadPosts()
        guard let idx = posts.firstIndex(where: { $0.id == postID }) else { return }
        posts[idx].reactions[emoji, default: 0] += 1
        savePosts(posts)
    }

    func pinToWidget(_ post: LocketPost) {
        pinnedWidgetPostID = post.id.uuidString
        WidgetCenter.shared.reloadAllTimelines()
    }

    func clearPinnedWidgetPost() {
        pinnedWidgetPostID = nil
        WidgetCenter.shared.reloadAllTimelines()
    }

    func loadCachedImage(fileName: String) -> UIImage? {
        imageCache.object(forKey: fileName as NSString)
    }

    func loadImage(fileName: String) -> UIImage? {
        if let cached = imageCache.object(forKey: fileName as NSString) {
            return cached
        }
        let fileURL = imagesFolderURL.appendingPathComponent(fileName)
        guard let data = try? Data(contentsOf: fileURL),
              let img = UIImage(data: data) else { return nil }
        let decoded = img.preparingForDisplay() ?? img
        imageCache.setObject(decoded, forKey: fileName as NSString)
        return decoded
    }

    func loadImageAsync(fileName: String) async -> UIImage? {
        if let cached = imageCache.object(forKey: fileName as NSString) {
            return cached
        }
        let fileURL = imagesFolderURL.appendingPathComponent(fileName)
        return await Task.detached(priority: .userInitiated) { [weak self] () -> UIImage? in
            guard let data = try? Data(contentsOf: fileURL),
                  let raw = UIImage(data: data) else { return nil }
            let decoded = raw.preparingForDisplay() ?? raw
            self?.imageCache.setObject(decoded, forKey: fileName as NSString)
            return decoded
        }.value
    }

    func prefetchImages(fileNames: [String]) {
        for name in fileNames where imageCache.object(forKey: name as NSString) == nil {
            let fileURL = imagesFolderURL.appendingPathComponent(name)
            Task.detached(priority: .utility) { [weak self] in
                guard let data = try? Data(contentsOf: fileURL),
                      let raw = UIImage(data: data) else { return }
                let decoded = raw.preparingForDisplay() ?? raw
                self?.imageCache.setObject(decoded, forKey: name as NSString)
            }
        }
    }

    func loadCachedThumbnail(fileName: String) -> UIImage? {
        thumbCache.object(forKey: fileName as NSString)
    }

    func loadThumbnail(fileName: String) -> UIImage? {
        if let cached = thumbCache.object(forKey: fileName as NSString) {
            return cached
        }
        guard let full = loadImage(fileName: fileName) else { return nil }
        let thumb = full.resized(maxDimension: 280)
        let decoded = thumb.preparingForDisplay() ?? thumb
        thumbCache.setObject(decoded, forKey: fileName as NSString)
        return decoded
    }

    func loadThumbnailAsync(fileName: String) async -> UIImage? {
        if let cached = thumbCache.object(forKey: fileName as NSString) {
            return cached
        }
        let fileURL = imagesFolderURL.appendingPathComponent(fileName)
        return await Task.detached(priority: .userInitiated) { [weak self] () -> UIImage? in
            guard let data = try? Data(contentsOf: fileURL),
                  let raw = UIImage(data: data) else { return nil }
            let thumb = raw.resized(maxDimension: 280)
            let decoded = thumb.preparingForDisplay() ?? thumb
            self?.thumbCache.setObject(decoded, forKey: fileName as NSString)
            return decoded
        }.value
    }

    func prefetchThumbnails(fileNames: [String]) {
        for name in fileNames where thumbCache.object(forKey: name as NSString) == nil {
            let fileURL = imagesFolderURL.appendingPathComponent(name)
            Task.detached(priority: .utility) { [weak self] in
                guard let data = try? Data(contentsOf: fileURL),
                      let raw = UIImage(data: data) else { return }
                let thumb = raw.resized(maxDimension: 280)
                let decoded = thumb.preparingForDisplay() ?? thumb
                self?.thumbCache.setObject(decoded, forKey: name as NSString)
            }
        }
    }

    func videoURL(fileName: String) -> URL {
        videosFolderURL.appendingPathComponent(fileName)
    }

    func audioURL(fileName: String) -> URL {
        audioFolderURL.appendingPathComponent(fileName)
    }

    func loadCustomFrameImage() -> UIImage? {
        let fileURL = imagesFolderURL.appendingPathComponent(customWidgetFrameFileName)
        guard let data = try? Data(contentsOf: fileURL) else { return nil }
        return UIImage(data: data)
    }

    func downloadAndSaveCustomFrame(from urlString: String) async -> Bool {
        guard let url = URL(string: urlString.trimmingCharacters(in: .whitespacesAndNewlines)) else {
            return false
        }
        do {
            let (data, _) = try await URLSession.shared.data(from: url)
            guard UIImage(data: data) != nil else { return false }
            let fileURL = imagesFolderURL.appendingPathComponent(customWidgetFrameFileName)
            try data.write(to: fileURL, options: .atomic)
            customWidgetFrameURLString = urlString
            widgetFrameMode = .customPNG
            syncWidgetSnapshot()
            return true
        } catch {
            return false
        }
    }
}

extension UIImage {
    func fixedOrientation() -> UIImage {
        if imageOrientation == .up { return self }
        UIGraphicsBeginImageContextWithOptions(size, false, scale)
        draw(in: CGRect(origin: .zero, size: size))
        let normalized = UIGraphicsGetImageFromCurrentImageContext()
        UIGraphicsEndImageContext()
        return normalized ?? self
    }

    func croppedToSquare() -> UIImage {
        let side = min(size.width, size.height)
        let originX = (size.width - side) / 2.0
        let originY = (size.height - side) / 2.0
        let cropRect = CGRect(x: originX * scale, y: originY * scale, width: side * scale, height: side * scale)
        guard let cg = cgImage?.cropping(to: cropRect) else { return self }
        return UIImage(cgImage: cg, scale: scale, orientation: .up)
    }

    func resized(maxDimension: CGFloat) -> UIImage {
        let longest = max(size.width, size.height)
        guard longest > maxDimension else { return self }
        let ratio = maxDimension / longest
        let newSize = CGSize(width: size.width * ratio, height: size.height * ratio)
        let renderer = UIGraphicsImageRenderer(size: newSize)
        return renderer.image { _ in
            self.draw(in: CGRect(origin: .zero, size: newSize))
        }
    }
}

// MARK: - Zero-Latency Pre-Warmed Haptic Engine (Eliminates 15-40ms Cold Taptic Freeze on Tap)
final class HapticEngine {
    static let shared = HapticEngine()
    private let lightGen = UIImpactFeedbackGenerator(style: .light)
    private let mediumGen = UIImpactFeedbackGenerator(style: .medium)
    private let heavyGen = UIImpactFeedbackGenerator(style: .heavy)
    private let selectionGen = UISelectionFeedbackGenerator()

    private init() {
        lightGen.prepare()
        mediumGen.prepare()
        selectionGen.prepare()
    }

    func light() {
        lightGen.impactOccurred()
        lightGen.prepare()
    }

    func medium() {
        mediumGen.impactOccurred()
        mediumGen.prepare()
    }

    func heavy() {
        heavyGen.impactOccurred()
        heavyGen.prepare()
    }

    func selection() {
        selectionGen.selectionChanged()
        selectionGen.prepare()
    }
}

struct WidgetSharedSnapshot: Codable {
    let post: LocketPost?
    let frameMode: WidgetFrameMode
    let updatedAt: Date
}
