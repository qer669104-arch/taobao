import SwiftUI

struct SearchSheetView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var settings: AppSettings

    @State private var query: String = ""
    @FocusState private var isFieldFocused: Bool

    let onSubmit: (String) -> Void

    private let quickSuggestions = [
        "AirPods 保护壳", "机械键盘", "咖啡豆", "显示器支架", "MagSafe 充电宝", "极简台灯"
    ]

    var body: some View {
        NavigationStack {
            VStack(spacing: 18) {
                // Apple-native frosted search field
                HStack(spacing: 10) {
                    Image(systemName: "magnifyingglass")
                        .foregroundStyle(.secondary)
                    TextField("搜索商品、店铺或粘贴链接", text: $query)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .submitLabel(.search)
                        .focused($isFieldFocused)
                        .onSubmit {
                            submitSearch(query)
                        }
                    if !query.isEmpty {
                        Button {
                            withAnimation(.easeInOut(duration: 0.15)) {
                                query = ""
                            }
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .foregroundStyle(.tertiary)
                        }
                    }
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 12)
                .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                .padding(.horizontal)

                ScrollView {
                    VStack(alignment: .leading, spacing: 22) {
                        if !settings.searchHistory.isEmpty {
                            VStack(alignment: .leading, spacing: 10) {
                                HStack {
                                    Text("最近搜索")
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(.secondary)
                                    Spacer()
                                    Button("清空") {
                                        Haptics.light(settings.enableHaptics)
                                        withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                                            settings.clearSearchHistory()
                                        }
                                    }
                                    .font(.caption.weight(.medium))
                                    .foregroundStyle(.secondary)
                                }
                                .padding(.horizontal)

                                FlowChipLayout(spacing: 8) {
                                    ForEach(settings.searchHistory, id: \.self) { item in
                                        Button {
                                            submitSearch(item)
                                        } label: {
                                            Text(item)
                                                .font(.subheadline)
                                                .padding(.horizontal, 13)
                                                .padding(.vertical, 8)
                                                .background(Color(.secondarySystemGroupedBackground), in: Capsule())
                                                .foregroundStyle(.primary)
                                        }
                                        .buttonStyle(ScalePressButtonStyle())
                                    }
                                }
                                .padding(.horizontal)
                            }
                        }

                        VStack(alignment: .leading, spacing: 10) {
                            Text("快捷直达")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(.secondary)
                                .padding(.horizontal)

                            FlowChipLayout(spacing: 8) {
                                ForEach(quickSuggestions, id: \.self) { item in
                                    Button {
                                        submitSearch(item)
                                    } label: {
                                        Label(item, systemImage: "sparkle.magnifyingglass")
                                            .font(.subheadline)
                                            .padding(.horizontal, 13)
                                            .padding(.vertical, 8)
                                            .background(Color.accentColor.opacity(0.10), in: Capsule())
                                            .foregroundStyle(Color.accentColor)
                                    }
                                    .buttonStyle(ScalePressButtonStyle())
                                }
                            }
                            .padding(.horizontal)
                        }
                    }
                    .padding(.top, 4)
                }
            }
            .padding(.top, 12)
            .background(Color(.systemGroupedBackground).ignoresSafeArea())
            .navigationTitle("搜索")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("完成") {
                        dismiss()
                    }
                    .fontWeight(.semibold)
                }
            }
            .onAppear {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                    isFieldFocused = true
                }
            }
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
        .presentationCornerRadius(28)
    }

    private func submitSearch(_ text: String) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        Haptics.soft(settings.enableHaptics)
        settings.addSearchTerm(trimmed)
        dismiss()
        onSubmit(trimmed)
    }
}

struct FlowChipLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let maxWidth = proposal.width ?? .infinity
        var x: CGFloat = 0
        var y: CGFloat = 0
        var rowHeight: CGFloat = 0

        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x + size.width > maxWidth, x > 0 {
                x = 0
                y += rowHeight + spacing
                rowHeight = 0
            }
            rowHeight = max(rowHeight, size.height)
            x += size.width + spacing
        }
        return CGSize(width: maxWidth, height: y + rowHeight)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX
        var y = bounds.minY
        var rowHeight: CGFloat = 0

        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x + size.width > bounds.maxX, x > bounds.minX {
                x = bounds.minX
                y += rowHeight + spacing
                rowHeight = 0
            }
            subview.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(size))
            rowHeight = max(rowHeight, size.height)
            x += size.width + spacing
        }
    }
}
