import Foundation
import WebKit

enum AdBlockEngine {
    static let safariUserAgent = "Mozilla/5.0 (iPhone; CPU iPhone OS 17_6 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.6 Mobile/15E148 Safari/604.1"

    /// Native WebKit Content Blocker rules for ad/telemetry domains
    static let contentRuleJSON: String = """
    [
      {
        "trigger": { "url-filter": ".*(atanx\\.alicdn\\.com|acjs\\.aliyun\\.com|gm\\.mmstat\\.com|log\\.mmstat\\.com|wgo\\.mmstat\\.com|adash\\.man\\.aliyuncs\\.com|sjarvis\\.taobao\\.com).*" },
        "action": { "type": "block" }
      },
      {
        "trigger": { "url-filter": ".*(alilog|aplus_wap|spm_aplus|retcode|arms-retcode).*" },
        "action": { "type": "block" }
      },
      {
        "trigger": { "url-filter": ".*(smartbanner|callapp|applink|wakeup).*(js|css).*" },
        "action": { "type": "block" }
      }
    ]
    """

    static func compileContentRuleList(completion: @escaping (WKContentRuleList?) -> Void) {
        WKContentRuleListStore.default().compileContentRuleList(
            forIdentifier: "PureTaoContentBlocker",
            encodedContentRuleList: contentRuleJSON
        ) { ruleList, _ in
            DispatchQueue.main.async {
                completion(ruleList)
            }
        }
    }

    static func buildInjectionCSS(settings: AppSettings) -> String {
        var rules: [String] = []

        if settings.blockAppBanners {
            rules.append("""
            [id*="smartbanner"],
            [class*="smartbanner"],
            [class*="SmartBanner"],
            [class*="callapp"],
            [class*="CallApp"],
            [class*="download-bar"],
            [class*="DownloadBar"],
            [class*="app-download"],
            [class*="open-app"],
            [class*="openApp"],
            [class*="guide-download"],
            [class*="top-banner"],
            .smartbanner,
            .J_smartbanner,
            #J_smartbanner,
            .tb-app-banner,
            .rax-view[data-spm*="download"],
            a[href^="tbopen://"],
            a[href^="taobao://"] {
                display: none !important;
                visibility: hidden !important;
                height: 0 !important;
                min-height: 0 !important;
                opacity: 0 !important;
                pointer-events: none !important;
            }
            """)
        }

        if settings.blockFloatingAds {
            rules.append("""
            [class*="float-ad"],
            [class*="floating-ad"],
            [class*="redpacket"],
            [class*="red-packet"],
            [class*="hongbao"],
            [class*="promo-float"],
            [class*="pendant"],
            [class*="splash-ad"],
            [class*="ad-popup"],
            [data-spm*="ad_"],
            [data-spm*="float"] {
                display: none !important;
                visibility: hidden !important;
                pointer-events: none !important;
            }
            """)
        }

        if settings.hideWebBottomBar {
            rules.append("""
            [class*="tabbar"],
            [class*="tab-bar"],
            [class*="TabBar"],
            [class*="bottom-nav"],
            [class*="footer-nav"],
            #J_TabBar {
                display: none !important;
            }
            body {
                padding-bottom: 84px !important;
            }
            """)
        }

        if settings.appleTypography {
            rules.append("""
            html, body {
                font-family: -apple-system, BlinkMacSystemFont, "SF Pro Text", "PingFang SC", "Helvetica Neue", sans-serif !important;
                -webkit-font-smoothing: antialiased !important;
                -webkit-tap-highlight-color: rgba(0, 0, 0, 0.04) !important;
            }
            """)
        }

        let trimmedCustom = settings.customCSS.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmedCustom.isEmpty {
            rules.append(trimmedCustom)
        }

        return rules.joined(separator: "\n")
    }

    static func buildPurificationScript(settings: AppSettings) -> String {
        let css = buildInjectionCSS(settings: settings)
        let escapedCSS = css
            .replacingOccurrences(of: "\\", with: "\\\\")
            .replacingOccurrences(of: "`", with: "\\`")
            .replacingOccurrences(of: "$", with: "\\$")

        let blockBanners = settings.blockAppBanners ? "true" : "false"
        let blockFloating = settings.blockFloatingAds ? "true" : "false"

        return """
        (function() {
            if (window.__pureTaoInstalled) {
                const existing = document.getElementById('puretao-style');
                if (existing) existing.textContent = `\(escapedCSS)`;
                return;
            }
            window.__pureTaoInstalled = true;

            function injectStyle() {
                let style = document.getElementById('puretao-style');
                if (!style) {
                    style = document.createElement('style');
                    style.id = 'puretao-style';
                    (document.head || document.documentElement).appendChild(style);
                }
                style.textContent = `\(escapedCSS)`;
            }

            injectStyle();

            const BANNER_KEYWORDS = [
                '打开淘宝', '打开App', '打开APP', '去App查看', '去APP查看',
                '下载淘宝', '立即打开', 'App内打开', 'APP内打开', '打开手机淘宝'
            ];

            function shouldHideNode(el) {
                if (!el || el.nodeType !== 1) return false;
                if (el.dataset && el.dataset.puretaoChecked === 'keep') return false;

                const tag = el.tagName;
                if (tag === 'BODY' || tag === 'HTML' || tag === 'MAIN' || tag === 'INPUT' || tag === 'TEXTAREA') {
                    return false;
                }

                const style = window.getComputedStyle(el);
                const pos = style.position;
                const isOverlay = (pos === 'fixed' || pos === 'sticky');
                const rect = el.getBoundingClientRect();

                if (\(blockBanners) && isOverlay) {
                    const text = (el.innerText || '').trim();
                    if (text.length > 0 && text.length < 48) {
                        for (let i = 0; i < BANNER_KEYWORDS.length; i++) {
                            if (text.includes(BANNER_KEYWORDS[i])) {
                                // Avoid hiding actual login or checkout sheets
                                if (!text.includes('登录') && !text.includes('结算') && !text.includes('付款')) {
                                    return true;
                                }
                            }
                        }
                    }
                }

                if (\(blockFloating) && pos === 'fixed') {
                    // Small floating corner widgets (red packets, promo badges)
                    const isSmallFloating = rect.width > 24 && rect.width <= 110 && rect.height > 24 && rect.height <= 120;
                    const nearEdge = rect.right > window.innerWidth - 24 || rect.left < 24;
                    const midVertical = rect.top > 120 && rect.bottom < window.innerHeight - 100;
                    if (isSmallFloating && nearEdge && midVertical) {
                        const text = (el.innerText || '').trim();
                        if (!text.includes('顶') && !text.includes('客服') && !text.includes('购物车')) {
                            return true;
                        }
                    }
                }

                return false;
            }

            let pending = false;
            function sweepDOM() {
                if (pending) return;
                pending = true;
                requestAnimationFrame(() => {
                    pending = false;
                    if (!document.body) return;
                    const candidates = document.querySelectorAll('div, section, aside, a, header, footer');
                    for (let i = 0; i < candidates.length; i++) {
                        const el = candidates[i];
                        if (el.style.display === 'none') continue;
                        if (shouldHideNode(el)) {
                            el.style.setProperty('display', 'none', 'important');
                            el.style.setProperty('visibility', 'hidden', 'important');
                        }
                    }
                });
            }

            if (document.readyState === 'loading') {
                document.addEventListener('DOMContentLoaded', () => {
                    injectStyle();
                    sweepDOM();
                });
            } else {
                sweepDOM();
            }

            const observer = new MutationObserver(() => {
                sweepDOM();
            });
            observer.observe(document.documentElement, { childList: true, subtree: true });
        })();
        """
    }
}
