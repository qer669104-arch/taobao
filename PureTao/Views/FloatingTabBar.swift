import SwiftUI

struct FloatingTabBar: View {
    @Binding var selectedTab: AppTab
    var onReselect: (AppTab) -> Void
    var onSearchTap: () -> Void
    var enableHaptics: Bool

    @Namespace private var pillNamespace

    var body: some View {
        HStack(spacing: 8) {
            // Main floating frosted-glass tab pill
            HStack(spacing: 4) {
                ForEach(AppTab.allCases) { tab in
                    let isSelected = (selectedTab == tab)
                    Button {
                        if isSelected {
                            Haptics.light(enableHaptics)
                            onReselect(tab)
                        } else {
                            Haptics.selection(enableHaptics)
                            withAnimation(.spring(response: 0.36, dampingFraction: 0.78)) {
                                selectedTab = tab
                            }
                        }
                    } label: {
                        VStack(spacing: 3) {
                            Image(systemName: isSelected ? tab.activeIcon : tab.icon)
                                .font(.system(size: 18, weight: isSelected ? .semibold : .regular))
                                .symbolEffect(.bounce, value: isSelected)
                            Text(tab.title)
                                .font(.system(size: 10, weight: isSelected ? .semibold : .medium))
                        }
                        .foregroundStyle(isSelected ? Color.accentColor : Color.primary.opacity(0.68))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 9)
                        .background {
                            if isSelected {
                                Capsule()
                                    .fill(Color.accentColor.opacity(0.13))
                                    .matchedGeometryEffect(id: "ActiveTabPill", in: pillNamespace)
                            }
                        }
                        .contentShape(Capsule())
                    }
                    .buttonStyle(ScalePressButtonStyle())
                }
            }
            .padding(5)
            .background(.ultraThinMaterial, in: Capsule())
            .overlay(
                Capsule()
                    .strokeBorder(Color.primary.opacity(0.08), lineWidth: 0.6)
            )
            .shadow(color: .black.opacity(0.12), radius: 18, x: 0, y: 8)

            // Detached Apple-style circular Search button
            Button {
                Haptics.soft(enableHaptics)
                onSearchTap()
            } label: {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(.primary)
                    .frame(width: 54, height: 54)
                    .background(.ultraThinMaterial, in: Circle())
                    .overlay(
                        Circle()
                            .strokeBorder(Color.primary.opacity(0.08), lineWidth: 0.6)
                    )
                    .shadow(color: .black.opacity(0.12), radius: 18, x: 0, y: 8)
            }
            .buttonStyle(ScalePressButtonStyle())
            .accessibilityLabel("搜索商品")
        }
        .padding(.horizontal, 18)
    }
}

struct ScalePressButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.92 : 1.0)
            .animation(.spring(response: 0.24, dampingFraction: 0.72), value: configuration.isPressed)
    }
}
