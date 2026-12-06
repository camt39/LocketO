// ============================================================
//  Locket O — V11 Pro Layout, Multi-Month Calendar & Seamless Theme
//  Crafted by @camtu (github.com/camt39)
//  Copyright © 2026 @camtu. All rights reserved.
// ============================================================

import SwiftUI
import WidgetKit

struct SettingsView: View {
    var onShowPopup: (() -> Void)? = nil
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
                Section("Hồ sơ & Giao diện toàn ứng dụng") {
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

                    VStack(alignment: .leading, spacing: 10) {
                        Text("Chủ đề màu toàn ứng dụng (Theme)")
                            .font(.subheadline)
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 12) {
                                ForEach(CameraTheme.allCases) { theme in
                                    Button {
                                        withAnimation(.easeInOut(duration: 0.2)) {
                                            cameraTheme = theme
                                        }
                                    } label: {
                                        VStack(spacing: 6) {
                                            ZStack {
                                                Circle()
                                                    .fill(
                                                        LinearGradient(
                                                            colors: theme.bgHexColors.map { Color(hex: $0) },
                                                            startPoint: .topLeading,
                                                            endPoint: .bottomTrailing
                                                        )
                                                    )
                                                    .frame(width: 48, height: 48)
                                                Circle()
                                                    .fill(Color(hex: theme.accentHex))
                                                    .frame(width: 18, height: 18)
                                            }
                                            .overlay(
                                                Circle()
                                                    .stroke(cameraTheme == theme ? Color(hex: theme.accentHex) : Color.white.opacity(0.25), lineWidth: cameraTheme == theme ? 3 : 1)
                                            )
                                            Text(theme.rawValue)
                                                .font(.system(size: 11, weight: .semibold, design: .rounded))
                                                .foregroundColor(cameraTheme == theme ? Color(hex: theme.accentHex) : .white)
                                        }
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            .padding(.vertical, 4)
                        }
                    }
                }
                .listRowBackground(Color(hex: cameraTheme.surfaceHex).opacity(0.85))

                Section("Máy chủ kết bạn Online (Supabase miễn phí)") {
                    TextField("Project URL (https://xxx.supabase.co)", text: $supabaseURL)
                        .keyboardType(.URL)
                        .autocapitalization(.none)
                        .disableAutocorrection(true)
                    TextField("Anon Public Key", text: $supabaseAnon)
                        .autocapitalization(.none)
                        .disableAutocorrection(true)
                    Text(supabaseURL.isEmpty || supabaseAnon.isEmpty ? "Chưa gắn máy chủ — App đang chạy cục bộ." : "Đã gắn máy chủ — Sang tab Bạn bè để Đăng nhập @username.")
                        .font(.caption)
                        .foregroundColor(supabaseURL.isEmpty ? .white.opacity(0.7) : .green)
                }
                .listRowBackground(Color(hex: cameraTheme.surfaceHex).opacity(0.85))

                Section("Khung viền Widget màn hình chính") {
                    Picker("Kiểu viền", selection: $frameMode) {
                        ForEach(WidgetFrameMode.allCases) { mode in
                            Text(mode.rawValue).tag(mode)
                        }
                    }

                    if frameMode == .customPNG {
                        HStack(spacing: 8) {
                            Button("🌌 Starry Night") {
                                frameURL = AppSignature.defaultWidgetStarryURL
                            }
                            .buttonStyle(.bordered)
                            .tint(Color(hex: cameraTheme.accentHex))

                            Button("🖍️ Shin-chan") {
                                frameURL = AppSignature.defaultWidgetShinURL
                            }
                            .buttonStyle(.bordered)
                            .tint(Color(hex: cameraTheme.accentHex))
                        }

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
                                if isDownloadingFrame { ProgressView().padding(.trailing, 6) }
                                Text("Tải & Áp dụng viền PNG lên Widget")
                                    .foregroundColor(Color(hex: cameraTheme.accentHex))
                            }
                        }
                        .disabled(frameURL.isEmpty || isDownloadingFrame)
                    }

                    if let statusText {
                        Text(statusText).font(.footnote).foregroundColor(.white.opacity(0.75))
                    }
                }
                .listRowBackground(Color(hex: cameraTheme.surfaceHex).opacity(0.85))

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
                        Text("GOLD • SINCE \(goldSinceYear) (\(AppSignature.defaultSinceDate))")
                            .font(.caption.bold())
                            .foregroundColor(Color(hex: cameraTheme.accentHex))
                    }
                    if let onShowPopup {
                        Button("Xem lại bảng chào mừng Locket Gold 👑") {
                            dismiss()
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                                onShowPopup()
                            }
                        }
                        .foregroundColor(Color(hex: cameraTheme.accentHex))
                    }
                    HStack {
                        Text("Phiên bản")
                        Spacer()
                        Text("11.0.0 • \(AppSignature.editionTag)")
                            .font(.caption)
                            .foregroundColor(.white.opacity(0.7))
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
                .listRowBackground(Color(hex: cameraTheme.surfaceHex).opacity(0.85))
            }
            .scrollContentBackground(.hidden)
            .background(
                LinearGradient(
                    colors: cameraTheme.bgHexColors.map { Color(hex: $0) },
                    startPoint: .top,
                    endPoint: .bottom
                )
                .ignoresSafeArea()
            )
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
                        onSaved("Đã đổi giao diện \(cameraTheme.rawValue) ✨")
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
