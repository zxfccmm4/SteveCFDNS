import SwiftUI

// MARK: - Root Router View

struct ContentView: View {

    @Environment(AuthManager.self) private var authManager
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Group {
            if authManager.isAuthenticated {
                MainTabView()
            } else {
                LoginView()
            }
        }
        .animation(reduceMotion ? nil : .smooth, value: authManager.isAuthenticated)
        .adaptiveActiveWindowTracking()
    }
}
