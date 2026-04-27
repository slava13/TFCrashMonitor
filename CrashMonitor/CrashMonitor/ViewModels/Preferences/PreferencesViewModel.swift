import Observation

@MainActor
@Observable
final class PreferencesViewModel {
    // MARK: - Action

    enum Action: Sendable {
        case applyConfiguration(appID: String, buildVersion: String)
        case refreshRequested
        case pollingIntervalSelected(minutes: Int)
        case notificationsEnabledChanged(isEnabled: Bool)
        case requestNotificationPermission
        case sendTestNotification
        case editCredentials
    }

    // MARK: - Published State

    var appIDDraft: String
    var buildVersionDraft: String
    var viewState: PreferencesViewState

    // MARK: - Action Stream

    let actions: AsyncStream<Action>
    private let actionContinuation: AsyncStream<Action>.Continuation

    // MARK: - Init

    init(configuration: CrashMonitorConfiguration, viewState: PreferencesViewState) {
        appIDDraft = configuration.appID
        buildVersionDraft = configuration.buildVersion
        self.viewState = viewState

        var continuation: AsyncStream<Action>.Continuation!
        actions = AsyncStream { continuation = $0 }
        actionContinuation = continuation
    }

    // MARK: - State Updates

    func render(_ viewState: PreferencesViewState) {
        self.viewState = viewState
    }

    func syncDrafts(with configuration: CrashMonitorConfiguration) {
        appIDDraft = configuration.appID
        buildVersionDraft = configuration.buildVersion
    }

    // MARK: - User Intents

    func applyConfiguration() {
        actionContinuation.yield(.applyConfiguration(appID: appIDDraft, buildVersion: buildVersionDraft))
    }

    func refreshNow() {
        actionContinuation.yield(.refreshRequested)
    }

    func selectPollingInterval(_ minutes: Int) {
        actionContinuation.yield(.pollingIntervalSelected(minutes: minutes))
    }

    func updateNotificationsEnabled(_ isEnabled: Bool) {
        actionContinuation.yield(.notificationsEnabledChanged(isEnabled: isEnabled))
    }

    func requestNotificationPermission() {
        actionContinuation.yield(.requestNotificationPermission)
    }

    func sendTestNotification() {
        actionContinuation.yield(.sendTestNotification)
    }

    func editCredentials() {
        actionContinuation.yield(.editCredentials)
    }
}
