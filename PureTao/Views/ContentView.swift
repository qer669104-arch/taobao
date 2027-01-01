import SwiftUI
import WebKit

struct ContentView: View {
    @EnvironmentObject private var settings: AppSettings

    @State private var selectedTab: AppTab = .home
    @State private var controllers: [AppTab: TabWebViewController] = [:]
    @State private var contentRuleList: WKContentRuleList?
    @State private var isChromeHidden: Bool = false

    @State private var showSearchSheet: Bool = false
    @State private var showSettingsSheet: Bool = false
    @State private var shareItem: ShareItem?

    @State private var blockedRedirectURL: URL?
    @State private var showRedirectToast: Bool = false

    var body: some View {
        ZStack {
            Color(.systemBackground).ignoresSafeArea()

            // Persistent multi-tab WebView stack (instant tab switching, no reloads)
            ZStack {
                ForEach(AppTab.allCases) { tab in
                    if let controller = controllers[tab] {
                        PureWebViewContainer(controller: controller)
                            .ignoresSafeArea(edges: .bottom)
                            .opacity(selectedTab == tab ? 1 : 0)
                            .scaleEffect(selectedTab == tab ? 1 : 0.985)
                            .allowsHitTesting(selectedTab == tab)
                            .zIndex(selectedTab == tab ? 1 : 0)
                            .animation(.spring(response: 0.34, dampingFraction: 0.86), value: selectedTab)
                    }
                }
            }

            // Top & bottom Apple-native floating chrome
            VStack(spacing: 0) {
                if let active = controllers[selectedTab] {
                    TopChromeBarObserver(
                        controller: active,
                        onOpenOfficial: openCurrentInOfficialApp,
                        onShare: { shareItem = ShareItem(url: active.currentURL ?? selectedTab.initialURL) },
                        onSettings: { showSettingsSheet = true }
                    )
                    .offset(y: isChromeHidden ? -90 : 0)
                    .opacity(isChromeHidden ? 0 : 1)
                    .animation(.spring(response: 0.36, dampingFraction: 0.84), value: isChromeHidden)
                }

                Spacer()

                // Subtle native toast when an automatic Taobao app redirect is blocked
                if showRedirectToast, let pendingURL = blockedRedirectURL {
                    HStack(spacing: 10) {
                        Image(systemName: "shield.checkmark.fill")
                            .foregroundStyle(Color.accentColor)
                        Text("已拦截自动跳出淘宝")
                            .font(.footnote.weight(.medium))
                        Button("仍要打开") {
                            UIApplication.shared.open(pendingURL, options: [:], completionHandler: nil)
                            withAnimation { showRedirectToast = false }
                        }
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(Color.accentColor)
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 9)
                    .background(.ultraThinMaterial, in: Capsule())
                    .overlay(Capsule().strokeBorder(Color.primary.opacity(0.08), lineWidth: 0.5))
                    .shadow(color: .black.opacity(0.12), radius: 14, y: 6)
                    .padding(.bottom, 10)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                }

                FloatingTabBar(
                    selectedTab: $selectedTab,
                    onReselect: { tab in
                        controllers[tab]?.scrollToTop()
                    },
                    onSearchTap: {
                        showSearchSheet = true
                    },
                    enableHaptics: settings.enableHaptics
                )
                .padding(.bottom, 6)
                .offset(y: isChromeHidden ? 110 : 0)
                .opacity(isChromeHidden ? 0 : 1)
                .animation(.spring(response: 0.38, dampingFraction: 0.82), value: isChromeHidden)
            }
        }
        .onAppear {
            bootstrapIfNeeded()
        }
        .onChange(of: selectedTab) { _, newTab in
            withAnimation(.spring(response: 0.32, dampingFraction: 0.84)) {
                isChromeHidden = false
            }
            ensureController(for: newTab).loadInitialIfNeeded()
        }
        .sheet(isPresented: $showSearchSheet) {
            SearchSheetView { keyword in
                if selectedTab != .discover {
                    withAnimation(.spring(response: 0.36, dampingFraction: 0.8)) {
                        selectedTab = .discover
                    }
                }
                let ctrl = ensureController(for: .discover)
                ctrl.search(keyword: keyword)
            }
        }
        .sheet(isPresented: $showSettingsSheet) {
            SettingsSheetView {
                controllers.values.forEach { $0.reapplyPurification() }
            }
        }
        .sheet(item: $shareItem) { item in
            ShareSheet(items: [item.url])
        }
    }

    private func bootstrapIfNeeded() {
        guard controllers.isEmpty else { return }
        AdBlockEngine.compileContentRuleList { ruleList in
            self.contentRuleList = ruleList
            let homeCtrl = ensureController(for: .home)
            homeCtrl.loadInitialIfNeeded()
        }
    }

    @discardableResult
    private func ensureController(for tab: AppTab) -> TabWebViewController {
        if let existing = controllers[tab] {
            return existing
        }
        let ctrl = TabWebViewController(tab: tab, settings: settings, contentRuleList: contentRuleList)
        ctrl.onScrollDirectionChange = { hidden in
            if self.isChromeHidden != hidden {
                self.isChromeHidden = hidden
            }
        }
        ctrl.onBlockedAppRedirect = { url in
            self.blockedRedirectURL = url
            withAnimation(.spring(response: 0.34, dampingFraction: 0.82)) {
                self.showRedirectToast = true
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 3.0) {
                withAnimation(.easeOut(duration: 0.25)) {
                    self.showRedirectToast = false
                }
            }
        }
        controllers[tab] = ctrl
        return ctrl
    }

    private func openCurrentInOfficialApp() {
        guard let url = controllers[selectedTab]?.currentURL else { return }
        let raw = url.absoluteString
            .replacingOccurrences(of: "https://", with: "taobao://")
            .replacingOccurrences(of: "http://", with: "taobao://")
        if let deepLink = URL(string: raw), UIApplication.shared.canOpenURL(deepLink) {
            UIApplication.shared.open(deepLink, options: [:], completionHandler: nil)
        } else {
            UIApplication.shared.open(url, options: [:], completionHandler: nil)
        }
    }
}

private struct TopChromeBarObserver: View {
    @ObservedObject var controller: TabWebViewController
    let onOpenOfficial: () -> Void
    let onShare: () -> Void
    let onSettings: () -> Void

    var body: some View {
        TopChromeBar(
            title: controller.pageTitle,
            canGoBack: controller.canGoBack,
            isLoading: controller.isLoading,
            progress: controller.progress,
            onBack: { controller.goBack() },
            onReload: { controller.reload() },
            onOpenOfficial: onOpenOfficial,
            onShare: onShare,
            onSettings: onSettings
        )
    }
}

struct ShareItem: Identifiable {
    let id = UUID()
    let url: URL
}

struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}
