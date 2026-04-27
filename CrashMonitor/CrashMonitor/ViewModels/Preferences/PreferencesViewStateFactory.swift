import Foundation
import UserNotifications

@MainActor
struct PreferencesViewStateFactory {
    private let credentialsRepository: AppStoreConnectCredentialsRepository

    init(credentialsRepository: AppStoreConnectCredentialsRepository) {
        self.credentialsRepository = credentialsRepository
    }

    func make(session: CrashMonitorSession) -> PreferencesViewState {
        PreferencesViewState(
            appStoreConnect: PreferencesAppStoreConnectViewState(
                resolvedBuildSummary: session.configuration.resolvedBuildSummary,
                helperText: session.isOnboardingRequired
                    ? "Finish onboarding before running the first live refresh. Leave build version empty to fetch all crash reports for the app."
                    : "Leave build version empty to fetch all crash reports for the app."
            ),
            polling: PreferencesPollingViewState(
                availableIntervals: CrashMonitorConfiguration.availablePollingIntervals,
                selectedInterval: session.configuration.pollingIntervalMinutes
            ),
            notifications: PreferencesNotificationsViewState(
                isEnabled: session.configuration.notificationsEnabled,
                permissionSummary: Self.notificationDescription(for: session.notificationStatus)
            ),
            credentials: credentialsState(for: session)
        )
    }

    private func credentialsState(for session: CrashMonitorSession) -> PreferencesCredentialsViewState {
        let credentials = credentialsRepository.load()

        return PreferencesCredentialsViewState(
            statusText: session.isOnboardingRequired ? "Onboarding required" : "Configured",
            keyIDText: credentials?.keyID ?? "Not configured",
            issuerIDText: credentials?.issuerID ?? "Not configured",
            privateKeyPath: credentials?.privateKeyPath ?? "No private key selected",
            storageFootnote: AppStoreConnectRuntimeConfiguration.credentialsStorageFootnote,
            actionTitle: session.isOnboardingRequired ? "Continue Setup..." : "Edit Credentials..."
        )
    }

    private static func notificationDescription(for status: UNAuthorizationStatus) -> String {
        switch status {
        case .notDetermined:
            return "Not requested"
        case .denied:
            return "Denied in System Settings"
        case .authorized:
            return "Authorized"
        case .provisional:
            return "Provisional"
        case .ephemeral:
            return "Ephemeral"
        @unknown default:
            return "Unknown"
        }
    }
}
