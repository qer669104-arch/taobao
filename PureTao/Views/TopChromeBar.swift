import SwiftUI

struct TopChromeBar: View {
    let title: String
    let canGoBack: Bool
    let isLoading: Bool
    let progress: Double
    let onBack: () -> Void
    let onReload: () -> Void
    let onOpenOfficial: () -> Void
    let onShare: () -> Void
    let onSettings: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 10) {
                if canGoBack {
                    Button(action: onBack) {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 15, weight: .semibold))
                            .frame(width: 34, height: 34)
                            .background(.ultraThinMaterial, in: Circle())
                            .overlay(Circle().strokeBorder(Color.primary.opacity(0.08), lineWidth: 0.5))
                    }
                    .buttonStyle(ScalePressButtonStyle())
                    .transition(.scale(scale: 0.75).combined(with: .opacity))
                }

                // Center capsule showing clean page title
                HStack(spacing: 6) {
                    Image(systemName: "sparkles")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(Color.accentColor)
                    Text(cleanTitle)
                        .font(.system(size: 13, weight: .semibold))
                        .lineLimit(1)
                        .truncationMode(.tail)
                }
                .padding(.horizontal, 14)
                .frame(height: 34)
                .frame(maxWidth: .infinity)
                .background(.ultraThinMaterial, in: Capsule())
                .overlay(Capsule().strokeBorder(Color.primary.opacity(0.08), lineWidth: 0.5))
                .shadow(color: .black.opacity(0.05), radius: 8, x: 0, y: 3)

                // Compact action menu
                Menu {
                    Button(action: onReload) {
                        Label("刷新页面", systemImage: "arrow.clockwise")
                    }
                    Button(action: onOpenOfficial) {
                        Label("在官方淘宝中打开", systemImage: "arrow.up.forward.app")
                    }
                    Button(action: onShare) {
                        Label("分享链接", systemImage: "square.and.arrow.up")
                    }
                    Divider()
                    Button(action: onSettings) {
                        Label("净化与外观设置", systemImage: "slider.horizontal.3")
                    }
                } label: {
                    Image(systemName: "ellipsis")
                        .font(.system(size: 15, weight: .semibold))
                        .frame(width: 34, height: 34)
                        .background(.ultraThinMaterial, in: Circle())
                        .overlay(Circle().strokeBorder(Color.primary.opacity(0.08), lineWidth: 0.5))
                }
                .buttonStyle(ScalePressButtonStyle())
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 6)

            // Ultra-thin animated loading bar
            GeometryReader { geo in
                if isLoading || progress > 0 && progress < 1.0 {
                    Rectangle()
                        .fill(
                            LinearGradient(
                                colors: [Color.accentColor, Color.orange],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(width: max(geo.size.width * CGFloat(progress), 12), height: 2)
                        .transition(.opacity)
                }
            }
            .frame(height: 2)
        }
        .animation(.spring(response: 0.34, dampingFraction: 0.82), value: canGoBack)
    }

    private var cleanTitle: String {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty { return "清淘" }
        return trimmed
            .replacingOccurrences(of: "-淘宝网", with: "")
            .replacingOccurrences(of: " - 淘宝网", with: "")
            .replacingOccurrences(of: "淘宝网 - 淘！我喜欢", with: "清淘")
    }
}
