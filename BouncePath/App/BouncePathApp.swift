import SwiftUI

@main
struct BouncePathApp: App {
    @StateObject private var appState = AppState()
    @StateObject private var authViewModel = AuthViewModel()
    @StateObject private var simulationStore = SimulationStore()
    @StateObject private var projectStore = ProjectStore()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(appState)
                .environmentObject(authViewModel)
                .environmentObject(simulationStore)
                .environmentObject(projectStore)
                .preferredColorScheme(appState.colorScheme)
        }
    }
}
