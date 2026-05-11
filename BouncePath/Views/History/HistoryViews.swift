import SwiftUI

// MARK: - Notifications View
struct NotificationsView: View {
    @EnvironmentObject var projectStore: ProjectStore
    @Environment(\.dismiss) var dismiss

    var body: some View {
        ZStack {
            LinearGradient.bgGradient.ignoresSafeArea()
            VStack(spacing: 0) {
                HStack {
                    Button(action: { dismiss() }) {
                        Image(systemName: "xmark").foregroundColor(.textMuted).padding(10).background(Circle().fill(Color.cardDark))
                    }
                    Spacer()
                    Text("Notifications").font(BPFont.heading(17)).foregroundColor(.textPrimary)
                    Spacer()
                    Button("Mark All Read") {
                        projectStore.markAllNotificationsRead()
                    }
                    .font(BPFont.caption(13)).foregroundColor(.accentLight)
                }
                .padding()

                if projectStore.notifications.isEmpty {
                    Spacer()
                    EmptyStateCard(message: "No notifications", icon: "bell.slash").padding()
                    Spacer()
                } else {
                    ScrollView(showsIndicators: false) {
                        LazyVStack(spacing: 10) {
                            ForEach(projectStore.notifications) { notif in
                                NotificationRow(notification: notif) {
                                    projectStore.deleteNotification(notif)
                                }
                                .padding(.horizontal)
                            }
                        }
                        .padding(.top, 8)
                        Spacer(minLength: 40)
                    }
                }
            }
        }
    }
}

struct NotificationRow: View {
    let notification: BPNotification
    let onDelete: () -> Void

    var body: some View {
        BPCard(padding: 14) {
            HStack(spacing: 12) {
                Image(systemName: notification.type.icon)
                    .font(.system(size: 18))
                    .foregroundColor(notification.type.color)
                    .padding(10)
                    .background(Circle().fill(notification.type.color.opacity(0.15)))

                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text(notification.title).font(BPFont.heading(14)).foregroundColor(.textPrimary)
                        if !notification.isRead {
                            Circle().fill(Color.accentSoft).frame(width: 6, height: 6)
                        }
                    }
                    Text(notification.message).font(BPFont.body(12)).foregroundColor(.textSecond).lineLimit(2)
                    Text(notification.date, style: .relative).font(BPFont.caption(11)).foregroundColor(.textMuted)
                }

                Spacer()

                Button(action: onDelete) {
                    Image(systemName: "xmark").font(.system(size: 11)).foregroundColor(.textMuted)
                        .padding(6).background(Circle().fill(Color.bgMain))
                }
            }
        }
    }
}

// MARK: - History View (accessible from Analytics)
struct HistoryView: View {
    @EnvironmentObject var simulationStore: SimulationStore
    @EnvironmentObject var projectStore: ProjectStore
    @State private var selectedTab = 0

    var body: some View {
        ZStack {
            LinearGradient.bgGradient.ignoresSafeArea()
            VStack(spacing: 0) {
                Text("History").font(BPFont.display(28)).foregroundColor(.textPrimary).padding()
                    .frame(maxWidth: .infinity, alignment: .leading)

                // Tabs
                HStack(spacing: 4) {
                    ForEach(["Simulations", "Activity"].indices, id: \.self) { i in
                        let labels = ["Simulations", "Activity"]
                        Button(action: { withAnimation { selectedTab = i } }) {
                            Text(labels[i]).font(BPFont.caption(13))
                                .foregroundColor(selectedTab == i ? .white : .textMuted)
                                .padding(.vertical, 8).frame(maxWidth: .infinity)
                                .background(RoundedRectangle(cornerRadius: 8).fill(selectedTab == i ? Color.accentMain : Color.clear))
                        }
                        .buttonStyle(PlainButtonStyle())
                    }
                }
                .padding(4).background(RoundedRectangle(cornerRadius: 10).fill(Color.cardDark))
                .padding(.horizontal).padding(.bottom, 8)

                if selectedTab == 0 {
                    SimulationHistoryList()
                } else {
                    ActivityHistoryList()
                }
            }
        }
        .navigationTitle("History")
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct SimulationHistoryList: View {
    @EnvironmentObject var simulationStore: SimulationStore

    var body: some View {
        if simulationStore.simulations.isEmpty {
            Spacer()
            EmptyStateCard(message: "No simulation history", icon: "clock").padding()
            Spacer()
        } else {
            ScrollView(showsIndicators: false) {
                LazyVStack(spacing: 10) {
                    ForEach(simulationStore.simulations) { sim in
                        NavigationLink(destination: SimulationResultView(simulation: sim)) {
                            HStack(spacing: 12) {
                                Image(systemName: sim.type.icon).foregroundColor(sim.type.color)
                                    .font(.system(size: 18)).padding(8)
                                    .background(Circle().fill(sim.type.color.opacity(0.15)))
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(sim.name).font(BPFont.heading(14)).foregroundColor(.textPrimary)
                                    Text(sim.createdAt, style: .date).font(BPFont.caption(11)).foregroundColor(.textMuted)
                                }
                                Spacer()
                                Image(systemName: "chevron.right").font(.system(size: 12)).foregroundColor(.textMuted)
                            }
                            .padding(14)
                            .background(RoundedRectangle(cornerRadius: 14).fill(Color.cardDark))
                        }
                        .padding(.horizontal)
                    }
                }
                .padding(.top, 8)
                Spacer(minLength: 100)
            }
        }
    }
}

struct ActivityHistoryList: View {
    @EnvironmentObject var projectStore: ProjectStore

    var body: some View {
        if projectStore.activityHistory.isEmpty {
            Spacer()
            EmptyStateCard(message: "No activity yet", icon: "clock.badge.checkmark").padding()
            Spacer()
        } else {
            ScrollView(showsIndicators: false) {
                LazyVStack(spacing: 10) {
                    ForEach(projectStore.activityHistory) { item in
                        HStack(spacing: 12) {
                            Image(systemName: item.iconName).foregroundColor(item.color)
                                .font(.system(size: 16)).padding(8)
                                .background(Circle().fill(item.color.opacity(0.15)))
                            VStack(alignment: .leading, spacing: 4) {
                                Text(item.title).font(BPFont.heading(13)).foregroundColor(.textPrimary)
                                Text(item.description).font(BPFont.body(12)).foregroundColor(.textSecond)
                                Text(item.date, style: .relative).font(BPFont.caption(11)).foregroundColor(.textMuted)
                            }
                            Spacer()
                        }
                        .padding(14)
                        .background(RoundedRectangle(cornerRadius: 14).fill(Color.cardDark))
                        .padding(.horizontal)
                    }
                }
                .padding(.top, 8)
                Spacer(minLength: 100)
            }
        }
    }
}
