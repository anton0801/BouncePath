import SwiftUI
import Foundation


struct BounceError: Error {
    
    enum Kind: String {
        case emptyPellets
        case courtRejected
        case verificationBlunted
        case payloadShattered
        case wireBouncedOff
        case rallyChoked
        case netFell
        case handlerStumped
    }
    
    let kind: Kind
   
    let trail: [String]
    let httpCode: Int?
    let retryAfter: TimeInterval?
    
    init(_ kind: Kind, trail: [String] = [], httpCode: Int? = nil, retryAfter: TimeInterval? = nil) {
        self.kind = kind
        self.trail = trail
        self.httpCode = httpCode
        self.retryAfter = retryAfter
    }
    
    /// Возвращает новый error с добавленным breadcrumb в trail
    func appending(_ crumb: String) -> BounceError {
        BounceError(kind, trail: trail + [crumb], httpCode: httpCode, retryAfter: retryAfter)
    }
    
    var humanReadable: String {
        let trailStr = trail.isEmpty ? "" : " [trail: \(trail.joined(separator: " → "))]"
        let httpStr = httpCode.map { " httpCode=\($0)" } ?? ""
        return "\(kind.rawValue)\(httpStr)\(trailStr)"
    }
}

struct SimulationCategory: Identifiable, Codable, Equatable {
    var id = UUID()
    var name: String
    var weight: Double // 0.0 - 1.0
    var colorHex: String
    var ballCount: Int = 0

    var color: Color { Color(hex: colorHex) }
    var percentage: Double { weight * 100 }

    static let defaults: [SimulationCategory] = [
        SimulationCategory(name: "Design", weight: 0.3, colorHex: "8B5CF6"),
        SimulationCategory(name: "Development", weight: 0.4, colorHex: "22D3EE"),
        SimulationCategory(name: "Testing", weight: 0.2, colorHex: "2DD4BF"),
        SimulationCategory(name: "Marketing", weight: 0.1, colorHex: "FACC15")
    ]
}

struct CourtField {
    static let pellets = "pellets"
    static let serves = "serves"
    static let courtURL = "courtURL"
    static let courtMode = "courtMode"
    static let firstServe = "firstServe"
    static let consentLocked = "consentLocked"
    static let consentBlocked = "consentBlocked"
    static let consentSignedAt = "consentSignedAt"
}

enum SimulationType: String, CaseIterable, Codable {
    case tasks = "Tasks"
    case budget = "Budget"
    case time = "Time"
    case custom = "Custom"

    var icon: String {
        switch self {
        case .tasks: return "checkmark.circle.fill"
        case .budget: return "dollarsign.circle.fill"
        case .time: return "clock.fill"
        case .custom: return "slider.horizontal.3"
        }
    }
    var color: Color {
        switch self {
        case .tasks: return .ballTeal
        case .budget: return .ballYellow
        case .time: return .ballBlue
        case .custom: return .accentSoft
        }
    }
}

struct PhysicsSettings: Codable {
    var gravity: Double = 0.5
    var bounce: Double = 0.7
    var spread: Double = 0.4

    static let `default` = PhysicsSettings()
}

struct SimulationResult: Identifiable, Codable {
    var id = UUID()
    var categoryId: UUID
    var categoryName: String
    var ballCount: Int
    var percentage: Double
    var colorHex: String
}

struct Simulation: Identifiable, Codable {
    var id = UUID()
    var name: String
    var type: SimulationType
    var categories: [SimulationCategory]
    var physics: PhysicsSettings
    var totalBalls: Int
    var results: [SimulationResult]
    var createdAt: Date = Date()
    var runCount: Int = 1
    var projectId: UUID? = nil

    var isCompleted: Bool { !results.isEmpty }
}

// MARK: - Project Model
struct BPProject: Identifiable, Codable {
    var id = UUID()
    var name: String
    var description: String
    var colorHex: String
    var createdAt: Date = Date()
    var simulationIds: [UUID] = []

    var color: Color { Color(hex: colorHex) }

    static let sampleProjects: [BPProject] = [
        BPProject(name: "Q1 Planning", description: "Resource allocation for Q1", colorHex: "8B5CF6"),
        BPProject(name: "Product Launch", description: "Launch budget distribution", colorHex: "22D3EE")
    ]
}

// MARK: - User Model
struct BPUser: Codable {
    var id: UUID = UUID()
    var name: String
    var email: String
    var avatarColorHex: String = "7C3AED"
    var joinedAt: Date = Date()
    var totalSimulations: Int = 0
    var totalProjects: Int = 0
}

// MARK: - Notification Model
struct BPNotification: Identifiable, Codable {
    var id = UUID()
    var title: String
    var message: String
    var type: NotificationType
    var date: Date = Date()
    var isRead: Bool = false
}

enum NotificationType: String, Codable {
    case simulation, project, system, reminder
    var icon: String {
        switch self {
        case .simulation: return "waveform.path.ecg"
        case .project: return "folder.fill"
        case .system: return "bell.fill"
        case .reminder: return "alarm.fill"
        }
    }
    var color: Color {
        switch self {
        case .simulation: return .accentSoft
        case .project: return .ballTeal
        case .system: return .ballYellow
        case .reminder: return .ballPink
        }
    }
}

struct ArenaConstants {
    static let appCode = "6768325749"
    static let trackerKey = "2LCvGaFZhJvbbGHFBsQTwe"
    static let suiteArena = "group.bouncepath.arena"
    static let backendBleachers = "https://bouncepatth.com/config.php"
    static let cookieCourt = "bouncepath_court"
    static let logPaddle = "🏓 [BouncePath]"
    static let dataFile = "bp_court_data.bin"
    static let headerFile = "bp_court_header.bin"
}

struct ActivityItem: Identifiable, Codable {
    var id = UUID()
    var title: String
    var description: String
    var iconName: String
    var colorHex: String
    var date: Date = Date()

    var color: Color { Color(hex: colorHex) }
}

// MARK: - Ball Physics Model
struct SimBall: Identifiable {
    let id = UUID()
    var position: CGPoint
    var velocity: CGVector
    var color: Color
    var categoryIndex: Int
    var radius: CGFloat = 7
    var landed: Bool = false
}

struct Pin {
    var position: CGPoint
    var isActive: Bool = false
}

struct CourtRecord {
    let pellets: [String: String]
    let serves: [String: String]
    let courtURL: String?
    let courtMode: String?
    let firstServe: Bool
    let consentLocked: Bool
    let consentBlocked: Bool
    let consentSignedAt: Date?
}

enum BounceOutcome {
    case stationary
    case requestConsent
    case enterCourt
    case returnToLobby
}

struct CourtLegacy {
    static let pushURL = "temp_url"
    static let fcm = "fcm_token"
    static let push = "push_token"
    static let courtURLMirror = "bp_court_url"
    static let primedMirror = "bp_primed"
}
