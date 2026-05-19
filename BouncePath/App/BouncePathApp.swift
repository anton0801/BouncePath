import SwiftUI

@main
struct BouncePathApp: App {
    @StateObject private var appState = AppState()
    @StateObject private var authViewModel = AuthViewModel()
    @StateObject private var simulationStore = SimulationStore()
    @StateObject private var projectStore = ProjectStore()
    
    @UIApplicationDelegateAdaptor(AppDelegate.self) var delegateApplication

    var body: some Scene {
        WindowGroup {
            SplashView()
                .environmentObject(appState)
                .environmentObject(authViewModel)
                .environmentObject(simulationStore)
                .environmentObject(projectStore)
        }
    }
}
