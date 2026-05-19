import Foundation

struct DependencyContainer {
    
    let vault: CourtVault
    let inspector: VoltageInspector
    let attribution: AttributionFetcher
    let finder: CourtFinder
    let consenter: ConsentRequester
    
    // MARK: - Default production container
    
    static func production() -> DependencyContainer {
        DependencyContainer(
            vault: FileSystemCourtVault(),
            inspector: SupabaseVoltageInspector(),
            attribution: AppsFlyerAttributionFetcher(),
            finder: HTTPCourtFinder(),
            consenter: NotificationConsentRequester()
        )
    }
}
