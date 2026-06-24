import SwiftUI

@main
struct FinancesApp: App {
    @StateObject private var state = AppState()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(state)
        }
    }
}

struct RootView: View {
    @EnvironmentObject var state: AppState

    var body: some View {
        Group {
            if state.userId == nil {
                AuthView()
            } else {
                HomeView()
            }
        }
        .task { await state.bootstrap() }
    }
}
