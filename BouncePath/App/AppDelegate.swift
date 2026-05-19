import UIKit
import FirebaseCore
import FirebaseMessaging
import AppTrackingTransparency
import UserNotifications
import AppsFlyerLib

final class AppDelegate: UIResponder, UIApplicationDelegate {
    
    private lazy var realDelegate: RealBootDelegate = {
        return RealBootDelegate(proxyHost: self)
    }()
    
    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
    ) -> Bool {
        return realDelegate.boot(launchOptions: launchOptions)
    }
    
    func application(
        _ application: UIApplication,
        didRegisterForRemoteNotificationsWithDeviceToken deviceToken: Data
    ) {
        Messaging.messaging().apnsToken = deviceToken
    }
}

extension AppDelegate: MessagingDelegate {
    func messaging(
        _ messaging: Messaging,
        didReceiveRegistrationToken fcmToken: String?
    ) {
        realDelegate.handleFCMToken(fcmToken)
    }
}

extension AppDelegate: UNUserNotificationCenterDelegate {
    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        realDelegate.handlePush(notification.request.content.userInfo)
        completionHandler([.banner, .sound, .badge])
    }
    
    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse,
        withCompletionHandler completionHandler: @escaping () -> Void
    ) {
        realDelegate.handlePush(response.notification.request.content.userInfo)
        completionHandler()
    }
    
    func application(
        _ application: UIApplication,
        didReceiveRemoteNotification userInfo: [AnyHashable: Any],
        fetchCompletionHandler completionHandler: @escaping (UIBackgroundFetchResult) -> Void
    ) {
        realDelegate.handlePush(userInfo)
        completionHandler(.newData)
    }
}

extension AppDelegate: AppsFlyerLibDelegate, DeepLinkDelegate {
    func onConversionDataSuccess(_ data: [AnyHashable: Any]) {
        realDelegate.handleAttribution(data)
    }
    
    func onConversionDataFail(_ error: Error) {
        realDelegate.handleAttribution([
            "error": true,
            "error_desc": error.localizedDescription
        ])
    }
    
    func didResolveDeepLink(_ result: DeepLinkResult) {
        guard case .found = result.status, let link = result.deepLink else { return }
        realDelegate.handleDeepLink(link.clickEvent)
    }
}

final class RealBootDelegate {
    
    private weak var proxyHost: AppDelegate?
    private let pelletWeaver = PelletWeaver()
    private let serveHerder = ServeHerder()
    
    init(proxyHost: AppDelegate) {
        self.proxyHost = proxyHost
    }
    
    func boot(launchOptions: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        pelletWeaver.relayPellets = { data in
            NotificationCenter.default.post(
                name: .init("ConversionDataReceived"),
                object: nil,
                userInfo: ["conversionData": data]
            )
        }
        pelletWeaver.relayServes = { data in
            NotificationCenter.default.post(
                name: .init("deeplink_values"),
                object: nil,
                userInfo: ["deeplinksData": data]
            )
        }
        
        FirebaseApp.configure()
        
        if let proxy = proxyHost {
            Messaging.messaging().delegate = proxy
            UNUserNotificationCenter.current().delegate = proxy
        }
        UIApplication.shared.registerForRemoteNotifications()
        
        if let proxy = proxyHost {
            let sdk = AppsFlyerLib.shared()
            sdk.appsFlyerDevKey = ArenaConstants.trackerKey
            sdk.appleAppID = ArenaConstants.appCode
            sdk.delegate = proxy
            sdk.deepLinkDelegate = proxy
            sdk.isDebug = false
        }
        
        if let remote = launchOptions?[.remoteNotification] as? [AnyHashable: Any] {
            serveHerder.handle(remote)
        }
        
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(onActivation),
            name: UIApplication.didBecomeActiveNotification,
            object: nil
        )
        
        return true
    }
    
    @objc private func onActivation() {
        if #available(iOS 14, *) {
            AppsFlyerLib.shared().waitForATTUserAuthorization(timeoutInterval: 60)
            ATTrackingManager.requestTrackingAuthorization { status in
                DispatchQueue.main.async {
                    AppsFlyerLib.shared().start()
                    UserDefaults.standard.set(status.rawValue, forKey: "att_status")
                }
            }
        } else {
            AppsFlyerLib.shared().start()
        }
    }
    
    func handleFCMToken(_ token: String?) {
        Messaging.messaging().token { actualToken, err in
            guard err == nil, let t = actualToken ?? token else { return }
            UserDefaults.standard.set(t, forKey: CourtLegacy.fcm)
            UserDefaults.standard.set(t, forKey: CourtLegacy.push)
            UserDefaults(suiteName: ArenaConstants.suiteArena)?.set(t, forKey: "shared_fcm")
        }
    }
    
    func handlePush(_ payload: [AnyHashable: Any]) {
        serveHerder.handle(payload)
    }
    
    func handleAttribution(_ data: [AnyHashable: Any]) {
        pelletWeaver.acceptPellets(data)
    }
    
    func handleDeepLink(_ data: [AnyHashable: Any]) {
        pelletWeaver.acceptServes(data)
    }
}
