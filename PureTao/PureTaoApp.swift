import SwiftUI

@main
struct PureTaoApp: App {
    @StateObject private var settings = AppSettings()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(settings)
                .tint(Color(red: 1.0, green: 0.36, blue: 0.22))
        }
    }
}
