import SwiftUI
import Combine

final class AppSettings: ObservableObject {
    @AppStorage("blockAppBanners") var blockAppBanners: Bool = true
    @AppStorage("blockFloatingAds") var blockFloatingAds: Bool = true
    @AppStorage("hideWebBottomBar") var hideWebBottomBar: Bool = true
    @AppStorage("blockAutoAppJump") var blockAutoAppJump: Bool = true
    @AppStorage("appleTypography") var appleTypography: Bool = true
    @AppStorage("autoHideChrome") var autoHideChrome: Bool = true
    @AppStorage("enableHaptics") var enableHaptics: Bool = true
    @AppStorage("customCSS") var customCSS: String = ""
    @AppStorage("searchHistoryData") private var searchHistoryData: Data = Data()

    @Published var searchHistory: [String] = []

    init() {
        loadSearchHistory()
    }

    func addSearchTerm(_ term: String) {
        let trimmed = term.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        searchHistory.removeAll { $0 == trimmed }
        searchHistory.insert(trimmed, at: 0)
        if searchHistory.count > 12 {
            searchHistory = Array(searchHistory.prefix(12))
        }
        saveSearchHistory()
    }

    func removeSearchTerm(_ term: String) {
        searchHistory.removeAll { $0 == term }
        saveSearchHistory()
    }

    func clearSearchHistory() {
        searchHistory.removeAll()
        saveSearchHistory()
    }

    private func loadSearchHistory() {
        if let decoded = try? JSONDecoder().decode([String].self, from: searchHistoryData) {
            searchHistory = decoded
        }
    }

    private func saveSearchHistory() {
        if let encoded = try? JSONEncoder().encode(searchHistory) {
            searchHistoryData = encoded
        }
    }
}
