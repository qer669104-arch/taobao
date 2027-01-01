# 清淘 PureTao — Apple 原生风去广告轻量淘宝

一个基于 SwiftUI + WebKit 的 iOS 轻量淘宝客户端：保留苹果原生交互质感与弹性动效，同时屏蔽开屏广告、下载引导横幅、悬浮红包挂件与自动跳出。

## 核心特性
- **Apple 原生悬浮毛玻璃交互**：`.ultraThinMaterial` 悬浮胶囊底栏 + `matchedGeometryEffect` 丝滑滑块切换 + SF Symbols 弹性微动效 + 触觉反馈（Haptics）
- **滚动自适应沉浸画布**：下滑自动收起顶栏与底栏，上滑回弹呼出，支持原生边缘右滑返回
- **多 Tab 保活秒切**：首页、逛逛、购物车、我的各自独立 WebView 实例，共享官方登录态 Cookie，切换零重载
- **三层去广告净化引擎**：
  1. WebKit 原生 `WKContentRuleList` 底层拦截广告与埋点请求
  2. `atDocumentStart` 样式注入 + 节流 `MutationObserver` 实时清理“打开淘宝 App”横幅与悬浮挂件
  3. 协议拦截器阻止浏览时自动跳出，同时自动放行支付宝付款，并支持右上角一键跳转官方淘宝
- **App 内实时调优**：内置原生设置面板，支持各项开关即时生效，并可自定义注入 CSS 应对网页改版

## 云端编译（GitHub Actions）
1. 将整个文件夹推送到你的 GitHub 仓库。
2. 打开仓库的 **Actions** 页面，触发 **Build PureTao Unsigned IPA** 工作流（或推送到 `main` 分支自动运行）。
3. 构建完成后在 Artifacts 中下载 `PureTao-Unsigned-IPA`，解压得到 `PureTao-Unsigned.ipa`。
4. 使用你的证书签名并安装到 iPhone。
