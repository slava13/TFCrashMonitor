import Foundation

struct PreferencesViewState {
    let appStoreConnect: PreferencesAppStoreConnectViewState
    let polling: PreferencesPollingViewState
    let notifications: PreferencesNotificationsViewState
    let credentials: PreferencesCredentialsViewState
}

struct PreferencesAppStoreConnectViewState {
    let resolvedBuildSummary: String
    let helperText: String
}

struct PreferencesPollingViewState {
    let availableIntervals: [Int]
    let selectedInterval: Int
}

struct PreferencesNotificationsViewState {
    let isEnabled: Bool
    let permissionSummary: String
}

struct PreferencesCredentialsViewState {
    let statusText: String
    let keyIDText: String
    let issuerIDText: String
    let privateKeyPath: String
    let storageFootnote: String
    let actionTitle: String
}
