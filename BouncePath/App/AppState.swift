import SwiftUI
import Combine

class AppState: ObservableObject {
    @AppStorage("themeMode") var themeMode: ThemeMode = .dark {
        didSet { objectWillChange.send() }
    }
    @AppStorage("animationsEnabled") var animationsEnabled: Bool = true
    @AppStorage("hapticEnabled") var hapticEnabled: Bool = true
    @AppStorage("gravityStrength") var gravityStrength: Double = 0.5
    @AppStorage("bounceStrength") var bounceStrength: Double = 0.7
    @AppStorage("spreadStrength") var spreadStrength: Double = 0.4
    @AppStorage("ballCount") var ballCount: Int = 20
    @AppStorage("showProbabilityMap") var showProbabilityMap: Bool = true
    @AppStorage("notificationsEnabled") var notificationsEnabled: Bool = false
    @AppStorage("hasCompletedOnboarding") var hasCompletedOnboarding: Bool = false

    var colorScheme: ColorScheme? {
        switch themeMode {
        case .dark: return .dark
        case .light: return .light
        case .system: return nil
        }
    }
}

enum ThemeMode: String, CaseIterable {
    case dark, light, system
    var label: String {
        switch self {
        case .dark: return "Dark"
        case .light: return "Light"
        case .system: return "System"
        }
    }
}
