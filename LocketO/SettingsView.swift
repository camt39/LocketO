// ============================================================
//  Locket O — V6 Ultra-Smooth & Username Account Edition
//  Crafted by @camtu (github.com/camt39)
//  Copyright © 2026 @camtu. All rights reserved.
// ============================================================

import SwiftUI
import WidgetKit

struct SettingsView: View {
    var onSaved: (String) -> Void
    @Environment(\.dismiss) private var dismiss

    @State private var displayName: String = SharedStore.shared.displayName
    @State private var isGoldBadge: Bool = SharedStore.shared.isGoldBadgeEnabled
    @State private var goldSinceYear: String = SharedStore.shared.goldSinceYear
    @State private var cameraTheme: CameraTheme = SharedStore.shared.cameraTheme
    @State private var frameMode: WidgetFrameMode = SharedStore.shared.widgetFrameMode
    @State private var frameURL: String = SharedStore.shared.customWidgetFrameURLString
    @State private var supabaseURL: String = SharedStore.shared.supabaseURL
    @State private var supabaseAnon: String = SharedStore.shared.supabaseAnon
    @State private var isDownloadingFrame = false
    @State private var statusText: String?

    @State private var signatureTapCount = 0
    @State private var showEasterEggAlert = false

    var body: some View {
        NavigationView {
            Form {
                Section("Hồ sơ & Locket Gold") {
                    TextField("Tên hiển thị", text: $displayName)
                    Toggle("Bật huy hiệu Locket Gold 👑", isOn: $isGoldBadge)
                    HStack {
                        Text("Thành viên từ năm (SINCE)")
                        Spacer()
                        TextField("2005", text: $goldSinceYear)
                            .multilineTextAlignment(.trailing)
                            .keyboardType(.numberPad)
                            .frame(width: 70)
                    }
                    Picker("Chủ đề máy ảnh (Theme)", selection: $cameraTheme) {
                        ForEach(CameraTheme.allCases) { theme in
                            Text(theme.rawValue).tag(theme)
                        }
                    }
                }

                Section("Máy chủ kết bạn Online (Supabase miễn phí)") {
                    TextField("Project URL (https://xxx.supabase.co)", text: $supabaseURL)
                        .keyboardType(.URL)
                        .autocapitalization(.none)
                        .disableAutocorrection(true)
                    TextField("Anon Public Key", text: $supabaseAnon)
                        .autocapitalization(.none)
                        .disableAutocorrection(true)
                    Text(supabaseURL.isEmpty || supabaseAnon.isEmpty ? "Chưa cấu hình — App đang chạy cục bộ." : "Đã cấu hình — Mở mục Bạn bè để Đăng nhập/Đăng ký.")
                        .font(.caption)
                        .foregroundColor(supabaseURL.isEmpty ? .secondary : .green)
                }

                Section("Khung viền Widget màn hình chính") {
                    Picker("Kiểu viền", selection: $frameMode) {
                        ForEach(WidgetFrameMode.allCases) { mode in
                            Text(mode.rawValue).tag(mode)
                        }
                    }

                    if frameMode == .customPNG {
                        TextField("Dán link ảnh PNG nền trong suốt...", text: $frameURL)
                            .keyboardType(.URL)
                            .autocapitalization(.none)
                            .disableAutocorrection(true)

                        Button {
                            Task {
                                isDownloadingFrame = true
                                let ok = await SharedStore.shared.downloadAndSaveCustomFrame(from: frameURL)
                                isDownloadingFrame = false
                                statusText = ok ? "Đã tải và áp dụng viền PNG!" : "Link ảnh không hợp lệ hoặc lỗi mạng."
                            }
                        } label: {
                            HStack {
                                if isDownloadingFrame {
                                    ProgressView()
                                        .padding(.trailing, 6)
                                }
                                Text("Tải & Áp dụng viền PNG lên Widget")
                                    .foregroundColor(Color(hex: cameraTheme.accentHex))
                            }
                        }
                        .disabled(frameURL.isEmpty || isDownloadingFrame)
                    }

                    if let statusText {
                        Text(statusText)
                            .font(.footnote)
                            .foregroundColor(.secondary)
                    }
                }

                Section("Thông tin kỹ thuật") {
                    HStack {
                        Text("App Group")
                        Spacer()
                        Text(SharedStore.shared.appGroupID)
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    Button("Làm mới Widget ngay") {
                        WidgetCenter.shared.reloadAllTimelines()
                        onSaved("Đã làm mới Widget ✨")
                        dismiss()
                    }
                }

                Section("Về Locket O") {
                    HStack {
                        Text("Tác giả")
                        Spacer()
                        Text(AppSignature.authorHandle)
                            .foregroundColor(Color(hex: cameraTheme.accentHex))
                            .fontWeight(.semibold)
                    }
                    HStack {
                        Text("Huy hiệu")
                        Spacer()
                        Text("GOLD • SINCE \(goldSinceYear)")
                            .font(.caption.bold())
                            .foregroundColor(Color(hex: cameraTheme.accentHex))
                    }
                    HStack {
                        Text("Phiên bản")
                        Spacer()
                        Text("6.0.0 • \(AppSignature.editionTag)")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    .contentShape(Rectangle())
                    .onTapGesture {
                        signatureTapCount += 1
                        if signatureTapCount >= 5 {
                            signatureTapCount = 0
                            UIImpactFeedbackGenerator(style: .heavy).impactOccurred()
                            showEasterEggAlert = true
                        }
                    }
                }
            }
            .navigationTitle("Cài đặt Gold")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Lưu") {
                        SharedStore.shared.displayName = displayName.isEmpty ? AppSignature.authorName : displayName
                        SharedStore.shared.isGoldBadgeEnabled = isGoldBadge
                        SharedStore.shared.goldSinceYear = goldSinceYear.isEmpty ? "2005" : goldSinceYear
                        SharedStore.shared.cameraTheme = cameraTheme
                        SharedStore.shared.widgetFrameMode = frameMode
                        SharedStore.shared.supabaseURL = supabaseURL
                        SharedStore.shared.supabaseAnon = supabaseAnon
                        WidgetCenter.shared.reloadAllTimelines()
                        onSaved("Đã lưu cài đặt ✨")
                        dismiss()
                    }
                    .foregroundColor(Color(hex: cameraTheme.accentHex))
                    .fontWeight(.bold)
                }
            }
            .alert("✨ Dấu ấn Locket O", isPresented: $showEasterEggAlert) {
                Button("Đóng", role: .cancel) {}
            } message: {
                Text("\(AppSignature.secretMessage)\nMã chữ ký: \(AppSignature.watermarkID)")
            }
        }
        .preferredColorScheme(.dark)
    }
}
