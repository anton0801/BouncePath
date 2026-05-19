import Foundation

final class Box<T> {
    var value: T
    
    init(_ value: T) {
        self.value = value
    }
}

struct CourtSnapshot {
    var pellets: [String: String] = [:]
    var serves: [String: String] = [:]
    var courtURL: String? = nil
    var courtMode: String? = nil
    var firstServe: Bool = true
    var primed: Bool = false
    var organicVisited: Bool = false
    var consentLocked: Bool = false
    var consentBlocked: Bool = false
    var consentSignedAt: Date? = nil
    
    var pelletsReady: Bool { !pellets.isEmpty }
    var organicLane: Bool { pellets["af_status"] == "Organic" }
    
    var consentRipe: Bool {
        guard !consentLocked && !consentBlocked else { return false }
        if let date = consentSignedAt {
            let elapsed = Date().timeIntervalSince(date) / 86400
            return elapsed >= 3
        }
        return true
    }
    
    static func hydrate(from record: CourtRecord) -> CourtSnapshot {
        var snap = CourtSnapshot()
        snap.pellets = record.pellets
        snap.serves = record.serves
        snap.courtURL = record.courtURL
        snap.courtMode = record.courtMode
        snap.firstServe = record.firstServe
        snap.consentLocked = record.consentLocked
        snap.consentBlocked = record.consentBlocked
        snap.consentSignedAt = record.consentSignedAt
        return snap
    }
    
    func toRecord() -> CourtRecord {
        CourtRecord(
            pellets: pellets,
            serves: serves,
            courtURL: courtURL,
            courtMode: courtMode,
            firstServe: firstServe,
            consentLocked: consentLocked,
            consentBlocked: consentBlocked,
            consentSignedAt: consentSignedAt
        )
    }
}

typealias CourtStateHolder = Box<CourtSnapshot>
