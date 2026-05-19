import Foundation

protocol CourtVault {
    func stash(_ record: CourtRecord)
    func stashCourt(url: String, mode: String)
    func markPrimed()
    func defrost() -> CourtRecord
}

final class FileSystemCourtVault: CourtVault {
    
    private let fm = FileManager.default
    private let dataDir: URL
    private let homeVault: UserDefaults
    private let suiteVault: UserDefaults
    
    init() {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
        self.dataDir = docs.appendingPathComponent("BouncePathCourt", isDirectory: true)
        if !fm.fileExists(atPath: dataDir.path) {
            try? fm.createDirectory(at: dataDir, withIntermediateDirectories: true)
        }
        self.homeVault = UserDefaults.standard
        self.suiteVault = UserDefaults(suiteName: ArenaConstants.suiteArena) ?? .standard
    }
    
    private var dataPath: URL {
        dataDir.appendingPathComponent(ArenaConstants.dataFile)
    }
    
    private var headerPath: URL {
        dataDir.appendingPathComponent(ArenaConstants.headerFile)
    }
    
    func stash(_ record: CourtRecord) {
        var data: [String: Any] = [
            CourtField.pellets: record.pellets,
            CourtField.serves: veilDict(record.serves),
            CourtField.consentLocked: record.consentLocked,
            CourtField.consentBlocked: record.consentBlocked
        ]
        if let when = record.consentSignedAt {
            data[CourtField.consentSignedAt] = when.timeIntervalSince1970 * 1000
        }
        
        writeBlob(to: dataPath, dict: data)
        
        var header: [String: Any] = [
            CourtField.firstServe: record.firstServe
        ]
        if let url = record.courtURL {
            header[CourtField.courtURL] = url
        }
        if let mode = record.courtMode {
            header[CourtField.courtMode] = mode
        }
        writeBlob(to: headerPath, dict: header)
    }
    
    func stashCourt(url: String, mode: String) {
        var header = readBlob(from: headerPath) ?? [:]
        header[CourtField.courtURL] = url
        header[CourtField.courtMode] = mode
        writeBlob(to: headerPath, dict: header)
        
        homeVault.set(url, forKey: CourtLegacy.courtURLMirror)
        suiteVault.set(url, forKey: CourtLegacy.courtURLMirror)
    }
    
    func markPrimed() {
        var header = readBlob(from: headerPath) ?? [:]
        header[CourtField.firstServe] = false
        writeBlob(to: headerPath, dict: header)
        
        homeVault.set(true, forKey: CourtLegacy.primedMirror)
        suiteVault.set(true, forKey: CourtLegacy.primedMirror)
    }
    
    func defrost() -> CourtRecord {
        let data = readBlob(from: dataPath) ?? [:]
        let header = readBlob(from: headerPath) ?? [:]
        
        let pellets = (data[CourtField.pellets] as? [String: String]) ?? [:]
        let servesVeiled = (data[CourtField.serves] as? [String: String]) ?? [:]
        let serves = unveilDict(servesVeiled)
        
        let courtURL = (header[CourtField.courtURL] as? String)
            ?? homeVault.string(forKey: CourtLegacy.courtURLMirror)
        let courtMode = header[CourtField.courtMode] as? String
        let firstServe = (header[CourtField.firstServe] as? Bool) ?? !suiteVault.bool(forKey: CourtLegacy.primedMirror)
        
        let consentLocked = (data[CourtField.consentLocked] as? Bool) ?? false
        let consentBlocked = (data[CourtField.consentBlocked] as? Bool) ?? false
        let consentSignedAtMs = (data[CourtField.consentSignedAt] as? Double) ?? 0
        let consentSignedAt = consentSignedAtMs > 0 ? Date(timeIntervalSince1970: consentSignedAtMs / 1000) : nil
        
        return CourtRecord(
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
    
    private func writeBlob(to url: URL, dict: [String: Any]) {
        do {
            let data = try PropertyListSerialization.data(
                fromPropertyList: dict,
                format: .binary,
                options: 0
            )
            try data.write(to: url, options: .atomic)
        } catch {
        }
    }
    
    private func readBlob(from url: URL) -> [String: Any]? {
        guard fm.fileExists(atPath: url.path) else { return nil }
        do {
            let data = try Data(contentsOf: url)
            let plist = try PropertyListSerialization.propertyList(
                from: data, options: [], format: nil
            )
            return plist as? [String: Any]
        } catch {
            return nil
        }
    }
    
    private func veilDict(_ dict: [String: String]) -> [String: String] {
        var result: [String: String] = [:]
        for (k, v) in dict {
            result[k] = veil(v)
        }
        return result
    }
    
    private func unveilDict(_ dict: [String: String]) -> [String: String] {
        var result: [String: String] = [:]
        for (k, v) in dict {
            result[k] = unveil(v) ?? v
        }
        return result
    }
    
    private func veil(_ input: String) -> String {
        let b64 = Data(input.utf8).base64EncodedString()
        return b64
            .replacingOccurrences(of: "=", with: "!")
            .replacingOccurrences(of: "/", with: "@")
    }
    
    private func unveil(_ input: String) -> String? {
        let b64 = input
            .replacingOccurrences(of: "!", with: "=")
            .replacingOccurrences(of: "@", with: "/")
        guard let data = Data(base64Encoded: b64),
              let text = String(data: data, encoding: .utf8) else { return nil }
        return text
    }
}
