import SwiftUI

struct MainTabView: View {
    @State private var selectedTab: AppTab = .dashboard
    @EnvironmentObject var projectStore: ProjectStore

    var body: some View {
        ZStack(alignment: .bottom) {
            // Content
            Group {
                switch selectedTab {
                case .dashboard:   DashboardView()
                case .simulator:  SimulatorHomeView()
                case .projects:   ProjectsView()
                case .analytics:  AnalyticsView()
                case .settings:   SettingsView()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            // Custom Tab Bar
            CustomTabBar(selectedTab: $selectedTab, unreadCount: projectStore.unreadCount)
        }
        .ignoresSafeArea(.keyboard)
    }
}

enum AppTab: CaseIterable {
    case dashboard, simulator, projects, analytics, settings

    var icon: String {
        switch self {
        case .dashboard: return "square.grid.2x2.fill"
        case .simulator: return "waveform.path.ecg"
        case .projects:  return "folder.fill"
        case .analytics: return "chart.bar.fill"
        case .settings:  return "gear"
        }
    }
    var label: String {
        switch self {
        case .dashboard: return "Home"
        case .simulator: return "Simulate"
        case .projects:  return "Projects"
        case .analytics: return "Analytics"
        case .settings:  return "Settings"
        }
    }
}

struct CustomTabBar: View {
    @Binding var selectedTab: AppTab
    var unreadCount: Int = 0

    var body: some View {
        HStack(spacing: 0) {
            ForEach(AppTab.allCases, id: \.self) { tab in
                TabBarItem(tab: tab, isSelected: selectedTab == tab, badge: tab == .analytics ? unreadCount : 0) {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                        selectedTab = tab
                    }
                }
            }
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 10)
        .background(
            RoundedRectangle(cornerRadius: 26)
                .fill(Color.cardDark)
                .overlay(RoundedRectangle(cornerRadius: 26).stroke(Color.divider, lineWidth: 1))
                .shadow(color: .black.opacity(0.4), radius: 20, y: 4)
        )
        .padding(.horizontal, 20)
        .padding(.bottom, 8)
    }
}

struct TabBarItem: View {
    let tab: AppTab
    let isSelected: Bool
    var badge: Int = 0
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 4) {
                ZStack(alignment: .topTrailing) {
                    Image(systemName: tab.icon)
                        .font(.system(size: 22, weight: isSelected ? .semibold : .regular))
                        .foregroundColor(isSelected ? .accentSoft : .textMuted)
                        .scaleEffect(isSelected ? 1.1 : 1.0)
                        .animation(.spring(response: 0.3, dampingFraction: 0.6), value: isSelected)

                    if badge > 0 {
                        Text("\(badge)")
                            .font(.system(size: 9, weight: .bold))
                            .foregroundColor(.white)
                            .padding(.horizontal, 4)
                            .padding(.vertical, 2)
                            .background(Capsule().fill(Color.danger))
                            .offset(x: 8, y: -4)
                    }
                }

                Text(tab.label)
                    .font(.system(size: 10, weight: isSelected ? .semibold : .regular, design: .rounded))
                    .foregroundColor(isSelected ? .accentSoft : .textMuted)
            }
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(PlainButtonStyle())
    }
}
