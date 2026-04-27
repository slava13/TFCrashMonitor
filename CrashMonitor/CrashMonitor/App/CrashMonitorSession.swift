import Foundation
import UserNotifications

struct CrashMonitorSession {
    var configuration: CrashMonitorConfiguration
    var snapshot: CrashMonitorSnapshot?
    var isOnboardingRequired: Bool
    var notificationStatus: UNAuthorizationStatus
    var statusMessage: String
    var errorMessage: String?
    var isRefreshing: Bool

    static func initial(configuration: CrashMonitorConfiguration, isOnboardingRequired: Bool) -> CrashMonitorSession {
        CrashMonitorSession(
            configuration: configuration,
            snapshot: nil,
            isOnboardingRequired: isOnboardingRequired,
            notificationStatus: .notDetermined,
            statusMessage: isOnboardingRequired ? "Complete onboarding to start monitoring." : "Waiting for the first refresh.",
            errorMessage: nil,
            isRefreshing: false
        )
    }
}
