// ============================================================
//  Locket O
//  Crafted by @camtu (github.com/camt39)
//  Copyright © 2026 @camtu. All rights reserved.
// ============================================================

import Foundation

/// Dấu ấn cá nhân được nhúng trực tiếp vào mã máy (binary) của Locket O.
/// Bạn có thể đổi nội dung bên dưới thành chữ ký, biệt danh hoặc câu quote riêng của mình.
enum AppSignature {
    static let appName = "Locket O"
    static let authorHandle = "@camtu"
    static let authorName = "CamTu"
    static let githubRepo = "github.com/camt39"
    static let editionTag = "Locket O • Original Edition"
    static let secretMessage = "Locket O — Made with 💛 by @camtu"
    static let watermarkID = "SIG::LOCKET_O::CAMTU::2026"
}
