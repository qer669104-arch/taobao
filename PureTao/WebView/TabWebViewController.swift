import SwiftUI
import WebKit
import Combine

final class TabWebViewController: NSObject, ObservableObject {
    let tab: AppTab
    let webView: WKWebView

    @Published var canGoBack: Bool = false
    @Published var canGoForward: Bool = false
    @Published var isLoading: Bool = false
    @Published var progress: Double = 0.0
    @Published var pageTitle: String = ""
    @Published var currentURL: URL?

    var onScrollDirectionChange: ((Bool) -> Void)?
    var onBlockedAppRedirect: ((URL) -> Void)?

    private var settings: AppSettings
    private var observations: [NSKeyValueObservation] = []
    private var lastScrollOffsetY: CGFloat = 0
    private var hasLoadedInitialURL = false

    init(tab: AppTab, settings: AppSettings, contentRuleList: WKContentRuleList?) {
        self.tab = tab
        self.settings = settings

        let config = WKWebViewConfiguration()
        config.websiteDataStore = WKWebsiteDataStore.default()
        config.allowsInlineMediaPlayback = true
        config.mediaTypesRequiringUserActionForPlayback = [.all]

        let userContentController = WKUserContentController()
        let script = WKUserScript(
            source: AdBlockEngine.buildPurificationScript(settings: settings),
            injectionTime: .atDocumentStart,
            forMainFrameOnly: false
        )
        userContentController.addUserScript(script)

        if let ruleList = contentRuleList {
            userContentController.add(ruleList)
        }
        config.userContentController = userContentController

        let wv = WKWebView(frame: .zero, configuration: config)
        wv.customUserAgent = AdBlockEngine.safariUserAgent
        wv.allowsBackForwardNavigationGestures = true
        wv.scrollView.contentInsetAdjustmentBehavior = .automatic
        wv.scrollView.decelerationRate = .normal
        wv.isOpaque = false
        wv.backgroundColor = .systemBackground
        wv.scrollView.backgroundColor = .systemBackground

        self.webView = wv
        super.init()

        wv.navigationDelegate = self
        wv.uiDelegate = self
        wv.scrollView.delegate = self

        let refreshControl = UIRefreshControl()
        refreshControl.addTarget(self, action: #selector(handleRefresh(_:)), for: .valueChanged)
        wv.scrollView.refreshControl = refreshControl

        setupObservers()
    }

    func loadInitialIfNeeded() {
        guard !hasLoadedInitialURL else { return }
        hasLoadedInitialURL = true
        load(url: tab.initialURL)
    }

    func load(url: URL) {
        var request = URLRequest(url: url)
        request.timeoutInterval = 25
        webView.load(request)
    }

    func search(keyword: String) {
        let encoded = keyword.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? keyword
        if let url = URL(string: "https://s.m.taobao.com/h5?q=\(encoded)") {
            load(url: url)
        }
    }

    func goBack() {
        if webView.canGoBack {
            Haptics.light(settings.enableHaptics)
            webView.goBack()
        }
    }

    func reload() {
        Haptics.light(settings.enableHaptics)
        webView.reload()
    }

    func reapplyPurification() {
        let js = AdBlockEngine.buildPurificationScript(settings: settings)
        webView.evaluateJavaScript(js, completionHandler: nil)
    }

    func scrollToTop() {
        webView.scrollView.setContentOffset(
            CGPoint(x: 0, y: -webView.scrollView.adjustedContentInset.top),
            animated: true
        )
    }

    @objc private func handleRefresh(_ sender: UIRefreshControl) {
        Haptics.soft(settings.enableHaptics)
        webView.reload()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.65) {
            sender.endRefreshing()
        }
    }

    private func setupObservers() {
        observations = [
            webView.observe(\.canGoBack, options: [.new]) { [weak self] wv, _ in
                DispatchQueue.main.async { self?.canGoBack = wv.canGoBack }
            },
            webView.observe(\.canGoForward, options: [.new]) { [weak self] wv, _ in
                DispatchQueue.main.async { self?.canGoForward = wv.canGoForward }
            },
            webView.observe(\.isLoading, options: [.new]) { [weak self] wv, _ in
                DispatchQueue.main.async { self?.isLoading = wv.isLoading }
            },
            webView.observe(\.estimatedProgress, options: [.new]) { [weak self] wv, _ in
                DispatchQueue.main.async {
                    withAnimation(.easeOut(duration: 0.2)) {
                        self?.progress = wv.estimatedProgress
                    }
                }
            },
            webView.observe(\.title, options: [.new]) { [weak self] wv, _ in
                DispatchQueue.main.async { self?.pageTitle = wv.title ?? "" }
            },
            webView.observe(\.url, options: [.new]) { [weak self] wv, _ in
                DispatchQueue.main.async { self?.currentURL = wv.url }
            }
        ]
    }
}

extension TabWebViewController: WKNavigationDelegate {
    func webView(
        _ webView: WKWebView,
        decidePolicyFor navigationAction: WKNavigationAction,
        decisionHandler: @escaping (WKNavigationActionPolicy) -> Void
    ) {
        guard let url = navigationAction.request.url else {
            decisionHandler(.allow)
            return
        }

        let scheme = (url.scheme ?? "").lowercased()

        // Always allow Alipay payment handoff
        if scheme == "alipay" || scheme == "alipays" {
            UIApplication.shared.open(url, options: [:], completionHandler: nil)
            decisionHandler(.cancel)
            return
        }

        // Intercept aggressive Taobao / Tmall app jump schemes
        if scheme == "taobao" || scheme == "tbopen" || scheme == "tmall" {
            if settings.blockAutoAppJump {
                DispatchQueue.main.async {
                    self.onBlockedAppRedirect?(url)
                }
            } else {
                UIApplication.shared.open(url, options: [:], completionHandler: nil)
            }
            decisionHandler(.cancel)
            return
        }

        // Keep standard web links in-app
        if scheme == "http" || scheme == "https" || scheme == "about" {
            if navigationAction.targetFrame == nil {
                webView.load(navigationAction.request)
                decisionHandler(.cancel)
                return
            }
            decisionHandler(.allow)
            return
        }

        decisionHandler(.cancel)
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        reapplyPurification()
    }
}

extension TabWebViewController: WKUIDelegate {
    func webView(
        _ webView: WKWebView,
        createWebViewWith configuration: WKWebViewConfiguration,
        for navigationAction: WKNavigationAction,
        windowFeatures: WKWindowFeatures
    ) -> WKWebView? {
        if navigationAction.targetFrame == nil, let url = navigationAction.request.url {
            webView.load(URLRequest(url: url))
        }
        return nil
    }
}

extension TabWebViewController: UIScrollViewDelegate {
    func scrollViewDidScroll(_ scrollView: UIScrollView) {
        guard settings.autoHideChrome else { return }
        let currentY = scrollView.contentOffset.y
        let delta = currentY - lastScrollOffsetY

        // Always show chrome near top of page
        if currentY <= 20 {
            onScrollDirectionChange?(false)
            lastScrollOffsetY = currentY
            return
        }

        if delta > 14 {
            onScrollDirectionChange?(true)
            lastScrollOffsetY = currentY
        } else if delta < -14 {
            onScrollDirectionChange?(false)
            lastScrollOffsetY = currentY
        }
    }
}

struct PureWebViewContainer: UIViewRepresentable {
    let controller: TabWebViewController

    func makeUIView(context: Context) -> WKWebView {
        controller.webView
    }

    func updateUIView(_ uiView: WKWebView, context: Context) {}
}
