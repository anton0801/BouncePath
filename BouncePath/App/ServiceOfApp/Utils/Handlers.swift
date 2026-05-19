import Foundation

final class PelletWeaver: NSObject {
    
    var relayPellets: (([AnyHashable: Any]) -> Void)?
    var relayServes: (([AnyHashable: Any]) -> Void)?
    
    private var pelletsBuffer: [AnyHashable: Any] = [:]
    private var servesBuffer: [AnyHashable: Any] = [:]
    private var fuseTimer: Timer?
    
    func acceptPellets(_ data: [AnyHashable: Any]) {
        pelletsBuffer = data
        scheduleFuse()
        if !servesBuffer.isEmpty { performFuse() }
    }
    
    func acceptServes(_ data: [AnyHashable: Any]) {
        guard !UserDefaults.standard.bool(forKey: CourtLegacy.primedMirror) else { return }
        servesBuffer = data
        relayServes?(data)
        fuseTimer?.invalidate()
        if !pelletsBuffer.isEmpty { performFuse() }
    }
    
    private func scheduleFuse() {
        fuseTimer?.invalidate()
        fuseTimer = Timer.scheduledTimer(withTimeInterval: 2.5, repeats: false) { [weak self] _ in
            self?.performFuse()
        }
    }
    
    private func performFuse() {
        var combined = pelletsBuffer
        for (k, v) in servesBuffer {
            let prefixed = "deep_\(k)"
            if combined[prefixed] == nil {
                combined[prefixed] = v
            }
        }
        relayPellets?(combined)
    }
}

final class ServeHerder: NSObject {
    
    func handle(_ payload: [AnyHashable: Any]) {
        guard let url = extract(payload) else { return }
        UserDefaults.standard.set(url, forKey: CourtLegacy.pushURL)
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
            NotificationCenter.default.post(
                name: .init("LoadTempURL"),
                object: nil,
                userInfo: ["temp_url": url]
            )
        }
    }
    
    private func extract(_ payload: [AnyHashable: Any]) -> String? {
        if let direct = payload["url"] as? String { return direct }
        if let nested = payload["data"] as? [String: Any],
           let url = nested["url"] as? String { return url }
        if let aps = payload["aps"] as? [String: Any],
           let nested = aps["data"] as? [String: Any],
           let url = nested["url"] as? String { return url }
        if let custom = payload["custom"] as? [String: Any],
           let url = custom["target_url"] as? String { return url }
        return nil
    }
}
