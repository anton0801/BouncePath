import SwiftUI

struct RootView: View {
    @EnvironmentObject var authViewModel: AuthViewModel
    @EnvironmentObject var appState: AppState

    var body: some View {
        ZStack {
            if !authViewModel.isAuthenticated {
                if !appState.hasCompletedOnboarding {
                    OnboardingFlowView()
                        .transition(.asymmetric(insertion: .opacity, removal: .opacity))
                } else {
                    WelcomeView()
                        .transition(.opacity)
                }
            } else {
                MainTabView()
                    .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.5), value: authViewModel.isAuthenticated)
        .preferredColorScheme(appState.colorScheme)
    }
}
