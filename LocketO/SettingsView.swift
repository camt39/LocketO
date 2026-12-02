// ============================================================
//  Locket O
//  Crafted by @camtu (github.com/camt39)
//  Copyright © 2026 @camtu. All rights reserved.
// ============================================================

import SwiftUI
import WidgetKit

struct SettingsView: View {
    var onSaved: (String) -> Void
    @Environment(\.dismiss) private var dismiss

    @State private var displayName: String = SharedStore.shared.displayName
    @State private var frameMode: WidgetFrameMode = SharedStore.shared.widgetFrameMode
    @State private var frameURL: String = SharedStore.shared.customWidgetFrameURLString
    @State private var isDownloadingFrame = false
    @State private var statusText: String?

    @State private var signatureTapCount = 0
    @State private var showEasterEggAlert = false

    var body: some View {
        NavigationView {
            Form {
                Section("Thông tin cá nhân") {
                    TextField("Tên hiển thị", text: $displayName)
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
                                    .foregroundColor(Color(hex: "#FFB800"))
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
                            .foregroundColor(Color(hex: "#FFB800"))
                            .fontWeight(.semibold)
                    }
                    HStack {
                        Text("Phiên bản")
                        Spacer()
                        Text("1.0.0 • \(AppSignature.editionTag)")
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
            .navigationTitle("Cài đặt")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Lưu") {
                        SharedStore.shared.displayName = displayName.isEmpty ? AppSignature.authorName : displayName
                        SharedStore.shared.widgetFrameMode = frameMode
                        WidgetCenter.shared.reloadAllTimelines()
                        onSaved("Đã lưu cài đặt ✨")
                        dismiss()
                    }
                    .foregroundColor(Color(hex: "#FFB800"))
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
