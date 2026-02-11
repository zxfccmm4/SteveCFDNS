import SwiftUI

// MARK: - Root Router View

struct ContentView: View {

    @Environment(AuthManager.self) private var authManager

    var body: some View {
        Group {
            if authManager.isAuthenticated {
                MainTabView()
            } else {
                LoginView()
            }
        }
        .animation(.smooth, value: authManager.isAuthenticated)
    }
}
