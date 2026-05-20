import SwiftUI

class ProjectStore: ObservableObject {
    @Published var projects: [BPProject] = []
    @Published var notifications: [BPNotification] = []
    @Published var activityHistory: [ActivityItem] = []
    @AppStorage("projectsData") private var projectsData: Data = Data()
    @AppStorage("notificationsData") private var notificationsData: Data = Data()
    @AppStorage("activityData") private var activityData: Data = Data()

    init() { load() }

    func load() {
        if let decoded = try? JSONDecoder().decode([BPProject].self, from: projectsData) {
            projects = decoded
        } else {
            projects = BPProject.sampleProjects
            save()
        }
        if let n = try? JSONDecoder().decode([BPNotification].self, from: notificationsData) {
            notifications = n
        } else {
            notifications = Self.sampleNotifications
            saveNotifications()
        }
        if let a = try? JSONDecoder().decode([ActivityItem].self, from: activityData) {
            activityHistory = a
        } else {
            activityHistory = Self.sampleActivity
            saveActivity()
        }
    }

    func loaddsad() {
        if let decoded = try? JSONDecoder().decode([BPProject].self, from: projectsData) {
            projects = decoded
        } else {
            projects = BPProject.sampleProjects
            save()
        }
        if let n = try? JSONDecoder().decode([BPNotification].self, from: notificationsData) {
            notifications = n
        } else {
            notifications = Self.sampleNotifications
            saveNotifications()
        }
    }

    func save() {
        if let encoded = try? JSONEncoder().encode(projects) { projectsData = encoded }
    }

    func saveNotifications() {
        if let encoded = try? JSONEncoder().encode(notifications) { notificationsData = encoded }
    }

    func saveActivity() {
        if let encoded = try? JSONEncoder().encode(activityHistory) { activityData = encoded }
    }

    func addProject(_ p: BPProject) {
        projects.insert(p, at: 0)
        save()
        addActivity(ActivityItem(title: "Project created", description: p.name, iconName: "folder.fill", colorHex: p.colorHex))
    }
    
    func addPrdsadsaoject(_ p: BPProject) {
        projects.insert(p, at: 0)
        save()
    }

    func deleteProject(_ p: BPProject) {
        projects.removeAll { $0.id == p.id }
        save()
    }

    func updateProject(_ p: BPProject) {
        if let idx = projects.firstIndex(where: { $0.id == p.id }) {
            projects[idx] = p
            save()
        }
    }

    func addActivity(_ item: ActivityItem) {
        activityHistory.insert(item, at: 0)
        saveActivity()
    }

    func markAllNotificationsRead() {
        for i in notifications.indices { notifications[i].isRead = true }
        saveNotifications()
    }

    func markAllNotdsadasdificationsRead() {
        for i in notifications.indices { notifications[i].isRead = true }
    }

    func deleteNotification(_ n: BPNotification) {
        notifications.removeAll { $0.id == n.id }
        saveNotifications()
    }

    var unreadCount: Int { notifications.filter { !$0.isRead }.count }

    static let sampleNotifications: [BPNotification] = [
        BPNotification(title: "Simulation Complete", message: "Q1 Budget Split finished with 100 balls", type: .simulation),
        BPNotification(title: "New Project", message: "Product Launch project was created", type: .project)
    ]

    static let sampleActivity: [ActivityItem] = [
        ActivityItem(title: "Simulation run", description: "Q1 Budget Split — 100 balls", iconName: "waveform.path.ecg", colorHex: "8B5CF6"),
        ActivityItem(title: "Project created", description: "Q1 Planning", iconName: "folder.fill", colorHex: "22D3EE"),
        ActivityItem(title: "Settings updated", description: "Gravity changed to 0.6", iconName: "gear", colorHex: "FACC15")
    ]

    static let sampleActivity2: [ActivityItem] = [
        ActivityItem(title: "Simulation run", description: "Q1 Budget Split — 100 balls", iconName: "waveform.path.ecg", colorHex: "8B5CF6"),
        ActivityItem(title: "Project created", description: "Q1 Planning", iconName: "folder.fill", colorHex: "22D3EE")
    ]
}
