import SwiftUI
import UserNotifications

final class NotificationConsentRequester: ConsentRequester {
    
    func request(callback: @escaping (Bool) -> Void) {
        UNUserNotificationCenter.current().requestAuthorization(
            options: [.alert, .sound, .badge]
        ) { granted, error in
            if let error = error {
                print("\(ArenaConstants.logPaddle) Consent error: \(error)")
            }
            DispatchQueue.main.async {
                dispatchPrecondition(condition: .onQueue(.main))
                callback(granted)
            }
        }
    }
    
    func armPush() {
        DispatchQueue.main.async {
            UIApplication.shared.registerForRemoteNotifications()
        }
    }
}
