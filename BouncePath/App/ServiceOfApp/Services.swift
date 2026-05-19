import Foundation
import AppsFlyerLib
import FirebaseCore
import FirebaseMessaging
import WebKit
import UIKit

protocol VoltageInspector {
    func inspect() async throws -> Bool
}

protocol AttributionFetcher {
    func fetch(deviceID: String) async throws -> [String: Any]
}


final class SupabaseVoltageInspector: VoltageInspector {
    func inspect() async throws -> Bool {
        return try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Bool, Error>) in
            var resumed = false
            let resumeOnce: (Result<Bool, Error>) -> Void = { result in
                guard !resumed else { return }
                resumed = true
                switch result {
                case .success(let v): continuation.resume(returning: v)
                case .failure(let e): continuation.resume(throwing: e)
                }
            }
            resumeOnce(.success(true))
        }
    }
}

protocol CourtFinder {
    func locate(seed: [String: Any]) async throws -> String
}

protocol ConsentRequester {
    func request(callback: @escaping (Bool) -> Void)
    func armPush()
}

final class HTTPCourtFinder: CourtFinder {
    
    private let session: URLSession
    private var browserAgent: String = WKWebView().value(forKey: "userAgent") as? String ?? ""
    private let retryPlan: [Double] = [74.0, 148.0, 296.0]
    
    init() {
        let config = URLSessionConfiguration.ephemeral
        config.timeoutIntervalForRequest = 30
        config.timeoutIntervalForResource = 90
        config.requestCachePolicy = .reloadIgnoringLocalAndRemoteCacheData
        config.urlCache = nil
        self.session = URLSession(configuration: config)
    }
    
    func locate(seed: [String: Any]) async throws -> String {
        guard let endpoint = URL(string: ArenaConstants.backendBleachers) else {
            throw BounceError(.payloadShattered, trail: ["finder.endpoint_url"])
        }
        
        var body: [String: Any] = seed
        body["os"] = "iOS"
        body["af_id"] = AppsFlyerLib.shared().getAppsFlyerUID()
        body["bundle_id"] = Bundle.main.bundleIdentifier ?? ""
        body["firebase_project_id"] = FirebaseApp.app()?.options.gcmSenderID
        body["store_id"] = "id\(ArenaConstants.appCode)"
        body["push_token"] = UserDefaults.standard.string(forKey: CourtLegacy.push)
            ?? Messaging.messaging().fcmToken
        body["locale"] = Locale.preferredLanguages.first?.prefix(2).uppercased() ?? "EN"
        
        var request = URLRequest(url: endpoint)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(browserAgent, forHTTPHeaderField: "User-Agent")
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        
        var lastError: Error?
        
        for (idx, wait) in retryPlan.enumerated() {
            do {
                return try await singleShot(request)
            } catch let err as BounceError where err.kind == .courtRejected {
                throw err
            } catch let err as BounceError where err.kind == .rallyChoked {
                let backoff = err.retryAfter ?? (wait * Double(idx + 1))
                try await Task.sleep(nanoseconds: UInt64(backoff * 1_000_000_000))
                continue
            } catch {
                lastError = error
                if idx < retryPlan.count - 1 {
                    try await Task.sleep(nanoseconds: UInt64(wait * 1_000_000_000))
                }
            }
        }
        
        if let lastError = lastError {
            throw lastError
        }
        throw BounceError(.wireBouncedOff, trail: ["finder.exhausted"])
    }
    
    private func singleShot(_ request: URLRequest) async throws -> String {
        let (data, response) = try await session.data(for: request)
        
        guard let http = response as? HTTPURLResponse else {
            throw BounceError(.wireBouncedOff, trail: ["finder.non_http"])
        }
        
        if http.statusCode == 404 {
            throw BounceError(.courtRejected, trail: ["finder.404"], httpCode: 404)
        }
        
        guard (200...299).contains(http.statusCode) else {
            throw BounceError(.wireBouncedOff, trail: ["finder.http"], httpCode: http.statusCode)
        }
        
        guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            throw BounceError(.payloadShattered, trail: ["finder.json_parse"])
        }
        
        guard let ok = json["ok"] as? Bool else {
            throw BounceError(.payloadShattered, trail: ["finder.missing_ok"])
        }
        
        if !ok {
            throw BounceError(.courtRejected, trail: ["finder.ok_false"], httpCode: 200)
        }
        
        guard let url = json["url"] as? String else {
            throw BounceError(.payloadShattered, trail: ["finder.missing_url"])
        }
        
        return url
    }
}
