// ============================================================
//  Locket O — V2 Gold Edition
//  Crafted by @camtu (github.com/camt39)
//  Copyright © 2026 @camtu. All rights reserved.
// ============================================================

import Foundation
import UIKit
import WidgetKit

final class SharedStore {
    static let shared = SharedStore()

    private let postsKey = "locketo_posts_v2"
    private let widgetFrameModeKey = "locketo_widget_frame_mode"
    private let widgetFrameURLKey = "locketo_widget_frame_url"
    private let displayNameKey = "locketo_display_name"
    private let goldBadgeEnabledKey = "locketo_gold_badge_enabled"
    private let goldSinceYearKey = "locketo_gold_since_year"
    private let cameraThemeKey = "locketo_camera_theme"

    var appGroupID: String {
        if let altGroups = Bundle.main.object(forInfoDictionaryKey: "ALTAppGroups") as? [String],
           let first = altGroups.first, !first.isEmpty {
            return first
        }
        return "group.com.camtu.locketo"
    }

    var containerURL: URL {
        if let groupURL = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: appGroupID) {
            return groupURL
        }
        return FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
    }

    var userDefaults: UserDefaults {
        UserDefaults(suiteName: appGroupID) ?? .standard
    }

    private var imagesFolderURL: URL {
        let dir = containerURL.appendingPathComponent("LocketOPhotos", isDirectory: true)
        if !FileManager.default.fileExists(atPath: dir.path) {
            try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        }
        return dir
    }

    var audioFolderURL: URL {
        let dir = containerURL.appendingPathComponent("LocketOAudio", isDirectory: true)
        if !FileManager.default.fileExists(atPath: dir.path) {
            try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        }
        return dir
    }

    // MARK: - Gold & Personalization Settings
    var displayName: String {
        get { userDefaults.string(forKey: displayNameKey) ?? AppSignature.authorName }
        set { userDefaults.set(newValue, forKey: displayNameKey) }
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

    var cameraTheme: CameraTheme {
        get {
            if let raw = userDefaults.string(forKey: cameraThemeKey),
               let theme = CameraTheme(rawValue: raw) {
                return theme
            }
            return .gold
        }
        set { userDefaults.set(newValue.rawValue, forKey: cameraThemeKey) }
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
            WidgetCenter.shared.reloadAllTimelines()
        }
    }

    var customWidgetFrameFileName: String { "custom_widget_frame.png" }

    var customWidgetFrameURLString: String {
        get { userDefaults.string(forKey: widgetFrameURLKey) ?? "" }
        set { userDefaults.set(newValue, forKey: widgetFrameURLKey) }
    }

    // MARK: - Posts CRUD
    func loadPosts() -> [LocketPost] {
        guard let data = userDefaults.data(forKey: postsKey),
              let decoded = try? JSONDecoder().decode([LocketPost].self, from: data) else {
            return []
        }
        return decoded.sorted { $0.createdAt > $1.createdAt }
    }

    func savePosts(_ posts: [LocketPost]) {
        if let data = try? JSONEncoder().encode(posts) {
            userDefaults.set(data, forKey: postsKey)
        }
        WidgetCenter.shared.reloadAllTimelines()
    }

    @discardableResult
    func addPost(
        image: UIImage,
        caption: String,
        style: CaptionStyle,
        tempAudioURL: URL? = nil,
        voiceDuration: Double = 0,
        stickerEmoji: String? = nil,
        filterName: String? = nil
    ) -> LocketPost? {
        let id = UUID()
        let fileName = "\(id.uuidString).jpg"
        let fileURL = imagesFolderURL.appendingPathComponent(fileName)

        let squared = image.fixedOrientation().croppedToSquare().resized(maxDimension: 1080)
        guard let jpegData = squared.jpegData(compressionQuality: 0.86) else { return nil }

        do {
            try jpegData.write(to: fileURL, options: .atomic)
        } catch {
            return nil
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
            caption: caption.trimmingCharacters(in: .whitespacesAndNewlines),
            captionStyle: style,
            voiceFileName: savedAudioName,
            voiceDuration: voiceDuration,
            stickerEmoji: (stickerEmoji?.isEmpty == false) ? stickerEmoji : nil,
            filterName: filterName,
            authorName: displayName,
            createdAt: Date()
        )

        var posts = loadPosts()
        posts.insert(post, at: 0)
        savePosts(posts)
        return post
    }

    func deletePost(_ post: LocketPost) {
        let fileURL = imagesFolderURL.appendingPathComponent(post.imageFileName)
        try? FileManager.default.removeItem(at: fileURL)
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
        var posts = loadPosts()
        posts.removeAll { $0.id == post.id }
        var updated = post
        updated.createdAt = Date()
        posts.insert(updated, at: 0)
        savePosts(posts)
    }

    func loadImage(fileName: String) -> UIImage? {
        let fileURL = imagesFolderURL.appendingPathComponent(fileName)
        guard let data = try? Data(contentsOf: fileURL) else { return nil }
        return UIImage(data: data)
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
            WidgetCenter.shared.reloadAllTimelines()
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
