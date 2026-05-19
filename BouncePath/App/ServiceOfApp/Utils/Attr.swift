import Foundation

final class AppsFlyerAttributionFetcher: AttributionFetcher {
    
    private let session: URLSession
    
    init() {
        let config = URLSessionConfiguration.ephemeral
        config.timeoutIntervalForRequest = 30
        config.timeoutIntervalForResource = 90
        config.requestCachePolicy = .reloadIgnoringLocalAndRemoteCacheData
        config.urlCache = nil
        self.session = URLSession(configuration: config)
    }
    
    func fetch(deviceID: String) async throws -> [String: Any] {
        var components = URLComponents(string: "https://gcdsdk.appsflyer.com/install_data/v4.0/id\(ArenaConstants.appCode)")
        components?.queryItems = [
            URLQueryItem(name: "devkey", value: ArenaConstants.trackerKey),
            URLQueryItem(name: "device_id", value: deviceID)
        ]
        
        guard let url = components?.url else {
            throw BounceError(.payloadShattered, trail: ["attribution.url_build"])
        }
        
        var request = URLRequest(url: url)
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        
        let (data, response) = try await session.data(for: request)
        
        guard let http = response as? HTTPURLResponse,
              (200...299).contains(http.statusCode) else {
            throw BounceError(.wireBouncedOff, trail: ["attribution.http"], httpCode: (response as? HTTPURLResponse)?.statusCode)
        }
        
        guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            throw BounceError(.payloadShattered, trail: ["attribution.json"])
        }
        
        return json
    }
}

