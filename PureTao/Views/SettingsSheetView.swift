import SwiftUI
import WebKit

struct SettingsSheetView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var settings: AppSettings

    let onApplyRules: () -> Void
    @State private var cacheCleared = false

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Toggle("屏蔽“打开淘宝 App”横幅与弹窗", isOn: $settings.blockAppBanners)
                    Toggle("屏蔽悬浮红包与推广挂件", isOn: $settings.blockFloatingAds)
                    Toggle("隐藏网页自带底部导航栏", isOn: $settings.hideWebBottomBar)
                    Toggle("拦截自动跳出官方 App", isOn: $settings.blockAutoAppJump)
                } header: {
                    Text("广告与弹窗净化")
                } footer: {
                    Text("拦截自动跳转后，浏览更连贯；结算付款时仍会自动放行支付宝，也可在右上角菜单手动在官方淘宝打开。")
                }

                Section("原生交互与视觉") {
                    Toggle("Apple 苹方字体与细节优化", isOn: $settings.appleTypography)
                    Toggle("向下滚动自动收起悬浮栏", isOn: $settings.autoHideChrome)
                    Toggle("细腻触觉反馈（Haptics）", isOn: $settings.enableHaptics)
                }

                Section {
                    TextEditor(text: $settings.customCSS)
                        .font(.system(.caption, design: .monospaced))
                        .frame(minHeight: 88)
                } header: {
                    Text("自定义注入 CSS（可选）")
                } footer: {
                    Text("如果淘宝页面改版出现新广告元素，可在此补充 CSS 选择器，无需重新编译 App。")
                }

                Section("缓存与数据") {
                    Button(role: .destructive) {
                        clearWebCache(keepCookies: true)
                    } label: {
                        Label("清理网页缓存（保留登录态）", systemImage: "sparkles.rectangle.stack")
                    }

                    Button(role: .destructive) {
                        clearWebCache(keepCookies: false)
                    } label: {
                        Label("彻底清除缓存与登录态", systemImage: "trash")
                    }
                }
            }
            .navigationTitle("净化与设置")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("完成") {
                        onApplyRules()
                        dismiss()
                    }
                    .fontWeight(.semibold)
                }
            }
            .overlay(alignment: .bottom) {
                if cacheCleared {
                    Text("已清理完成")
                        .font(.subheadline.weight(.medium))
                        .padding(.horizontal, 16)
                        .padding(.vertical, 10)
                        .background(.ultraThinMaterial, in: Capsule())
                        .shadow(color: .black.opacity(0.12), radius: 10, y: 4)
                        .padding(.bottom, 20)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
        }
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
        .presentationCornerRadius(28)
        .onChange(of: settings.blockAppBanners) { _, _ in onApplyRules() }
        .onChange(of: settings.blockFloatingAds) { _, _ in onApplyRules() }
        .onChange(of: settings.hideWebBottomBar) { _, _ in onApplyRules() }
        .onChange(of: settings.appleTypography) { _, _ in onApplyRules() }
    }

    private func clearWebCache(keepCookies: Bool) {
        var types = WKWebsiteDataStore.allWebsiteDataTypes()
        if keepCookies {
            types.remove(WKWebsiteDataTypeCookies)
            types.remove(WKWebsiteDataTypeLocalStorage)
        }
        WKWebsiteDataStore.default().removeData(ofTypes: types, modifiedSince: .distantPast) {
            DispatchQueue.main.async {
                Haptics.success(settings.enableHaptics)
                withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                    cacheCleared = true
                }
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.8) {
                    withAnimation(.easeOut(duration: 0.25)) {
                        cacheCleared = false
                    }
                }
            }
        }
    }
}
