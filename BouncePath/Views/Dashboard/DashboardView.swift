import SwiftUI

struct DashboardView: View {
    @EnvironmentObject var simulationStore: SimulationStore
    @EnvironmentObject var projectStore: ProjectStore
    @EnvironmentObject var authViewModel: AuthViewModel
    @State private var showNotifications = false
    @State private var showSimCreate = false
    @State private var appeared = false

    var body: some View {
        NavigationView {
            ZStack {
                LinearGradient.bgGradient.ignoresSafeArea()
                GlowCircle(color: .accentSoft, size: 300, opacity: 0.12).offset(x: 120, y: -100)

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 20) {
                        // Greeting
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Hello, \(authViewModel.currentUser?.name.components(separatedBy: " ").first ?? "there") 👋")
                                    .font(BPFont.heading(22))
                                    .foregroundColor(.textPrimary)
                                Text("Ready to simulate?")
                                    .font(BPFont.body(14))
                                    .foregroundColor(.textSecond)
                            }
                            Spacer()
                            Button(action: { showNotifications = true }) {
                                ZStack(alignment: .topTrailing) {
                                    Image(systemName: "bell.fill")
                                        .font(.system(size: 20))
                                        .foregroundColor(.textSecond)
                                        .padding(10)
                                        .background(Circle().fill(Color.cardDark))
                                    if projectStore.unreadCount > 0 {
                                        Circle().fill(Color.danger).frame(width: 10, height: 10)
                                            .offset(x: 2, y: -2)
                                    }
                                }
                            }
                        }
                        .padding(.horizontal)
                        .opacity(appeared ? 1 : 0)
                        .offset(y: appeared ? 0 : 20)

                        // Stats Row
                        HStack(spacing: 12) {
                            StatCard(value: "\(simulationStore.simulations.count)", label: "Simulations", icon: "waveform.path.ecg", color: .accentSoft)
                            StatCard(value: "\(projectStore.projects.count)", label: "Projects", icon: "folder.fill", color: .ballTeal)
                        }
                        .padding(.horizontal)
                        .opacity(appeared ? 1 : 0)
                        .offset(y: appeared ? 0 : 20)

                        // Quick Start
                        VStack(alignment: .leading, spacing: 12) {
                            SectionHeader(title: "Quick Start")
                                .padding(.horizontal)

                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 12) {
                                    ForEach(SimulationType.allCases, id: \.self) { type in
                                        QuickStartCard(type: type) { showSimCreate = true }
                                    }
                                }
                                .padding(.horizontal)
                            }
                        }
                        .opacity(appeared ? 1 : 0)
                        .offset(y: appeared ? 0 : 20)

                        // Recent Simulations
                        VStack(alignment: .leading, spacing: 12) {
                            SectionHeader(title: "Recent Simulations")
                                .padding(.horizontal)

                            if simulationStore.recentSimulations.isEmpty {
                                EmptyStateCard(message: "No simulations yet. Create your first one!", icon: "waveform.path.ecg")
                                    .padding(.horizontal)
                            } else {
                                ForEach(simulationStore.recentSimulations) { sim in
                                    NavigationLink(destination: SimulationResultView(simulation: sim)) {
                                        SimulationRowCard(simulation: sim)
                                    }
                                    .padding(.horizontal)
                                }
                            }
                        }
                        .opacity(appeared ? 1 : 0)
                        .offset(y: appeared ? 0 : 20)

                        // Projects
                        VStack(alignment: .leading, spacing: 12) {
                            SectionHeader(title: "Projects")
                                .padding(.horizontal)

                            if projectStore.projects.isEmpty {
                                EmptyStateCard(message: "No projects yet.", icon: "folder.fill")
                                    .padding(.horizontal)
                            } else {
                                ScrollView(.horizontal, showsIndicators: false) {
                                    HStack(spacing: 12) {
                                        ForEach(projectStore.projects.prefix(4)) { project in
                                            NavigationLink(destination: ProjectDetailView(project: project)) {
                                                ProjectMiniCard(project: project)
                                            }
                                        }
                                    }
                                    .padding(.horizontal)
                                }
                            }
                        }
                        .opacity(appeared ? 1 : 0)
                        .offset(y: appeared ? 0 : 20)

                        Spacer(minLength: 100)
                    }
                    .padding(.top, 16)
                }
            }
            .navigationBarHidden(true)
        }
        .onAppear {
            withAnimation(.spring(response: 0.6, dampingFraction: 0.8).delay(0.1)) { appeared = true }
        }
        .sheet(isPresented: $showNotifications) { NotificationsView() }
        .sheet(isPresented: $showSimCreate) { CreateSimulationView() }
    }
}

struct StatCard: View {
    let value: String
    let label: String
    let icon: String
    let color: Color

    var body: some View {
        BPCard {
            HStack(spacing: 12) {
                Image(systemName: icon)
                    .font(.system(size: 22))
                    .foregroundColor(color)
                    .padding(10)
                    .background(RoundedRectangle(cornerRadius: 10).fill(color.opacity(0.15)))
                VStack(alignment: .leading, spacing: 2) {
                    Text(value).font(BPFont.display(24)).foregroundColor(.textPrimary)
                    Text(label).font(BPFont.caption(12)).foregroundColor(.textMuted)
                }
                Spacer()
            }
        }
        .frame(maxWidth: .infinity)
    }
}

struct QuickStartCard: View {
    let type: SimulationType
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 10) {
                Image(systemName: type.icon)
                    .font(.system(size: 28))
                    .foregroundColor(type.color)
                    .padding(14)
                    .background(Circle().fill(type.color.opacity(0.15)))
                Text(type.rawValue)
                    .font(BPFont.caption(13))
                    .foregroundColor(.textSecond)
            }
            .padding(.vertical, 16)
            .padding(.horizontal, 20)
            .background(RoundedRectangle(cornerRadius: 16).fill(Color.cardDark)
                .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.divider, lineWidth: 1)))
        }
        .buttonStyle(PlainButtonStyle())
    }
}

struct SimulationRowCard: View {
    let simulation: Simulation

    var body: some View {
        BPCard {
            HStack(spacing: 12) {
                Image(systemName: simulation.type.icon)
                    .font(.system(size: 20))
                    .foregroundColor(simulation.type.color)
                    .padding(10)
                    .background(RoundedRectangle(cornerRadius: 10).fill(simulation.type.color.opacity(0.15)))

                VStack(alignment: .leading, spacing: 4) {
                    Text(simulation.name).font(BPFont.heading(15)).foregroundColor(.textPrimary)
                    HStack(spacing: 6) {
                        BPBadge(text: simulation.type.rawValue, color: simulation.type.color)
                        Text("\(simulation.totalBalls) balls")
                            .font(BPFont.caption(11)).foregroundColor(.textMuted)
                    }
                }

                Spacer()

                // Mini distribution bars
                VStack(alignment: .trailing, spacing: 3) {
                    ForEach(simulation.results.prefix(3)) { r in
                        HStack(spacing: 4) {
                            RoundedRectangle(cornerRadius: 2)
                                .fill(Color(hex: r.colorHex))
                                .frame(width: CGFloat(r.percentage) * 0.5, height: 6)
                            Text("\(Int(r.percentage))%")
                                .font(.system(size: 9, weight: .medium))
                                .foregroundColor(.textMuted)
                        }
                    }
                }

                Image(systemName: "chevron.right")
                    .font(.system(size: 12))
                    .foregroundColor(.textMuted)
            }
        }
    }
}

struct ProjectMiniCard: View {
    let project: BPProject

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Circle()
                .fill(project.color.opacity(0.2))
                .frame(width: 40, height: 40)
                .overlay(Image(systemName: "folder.fill").foregroundColor(project.color).font(.system(size: 18)))
            Text(project.name)
                .font(BPFont.heading(14))
                .foregroundColor(.textPrimary)
                .lineLimit(1)
            Text(project.description)
                .font(BPFont.caption(11))
                .foregroundColor(.textMuted)
                .lineLimit(2)
        }
        .padding(14)
        .frame(width: 140)
        .background(RoundedRectangle(cornerRadius: 14).fill(Color.cardDark)
            .overlay(RoundedRectangle(cornerRadius: 14).stroke(project.color.opacity(0.3), lineWidth: 1)))
    }
}

struct EmptyStateCard: View {
    let message: String
    let icon: String

    var body: some View {
        BPCard {
            VStack(spacing: 10) {
                Image(systemName: icon)
                    .font(.system(size: 30))
                    .foregroundColor(.textMuted)
                Text(message)
                    .font(BPFont.body(14))
                    .foregroundColor(.textMuted)
                    .multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
        }
    }
}
