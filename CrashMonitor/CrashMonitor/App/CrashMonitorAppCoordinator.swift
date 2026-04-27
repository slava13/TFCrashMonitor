import AppKit
import Foundation
import SwiftUI
import UniformTypeIdentifiers

/// Central orchestrator that connects ViewModels, services, and sub-coordinators.
///
/// The coordinator owns the application session state, listens for ViewModel actions via
/// `AsyncStream`, and delegates onboarding to `OnboardingFlowCoordinator`.
@MainActor
final class CrashMonitorAppCoordinator {
    let menuBarViewModel: MenuBarViewModel
    let preferencesViewModel: PreferencesViewModel
    let onboardingViewModel: OnboardingViewModel

    private let configurationRepository: CrashMonitorConfigurationRepository
    private let credentialsRepository: AppStoreConnectCredentialsRepository
    private let refreshCrashFeedUseCase: RefreshCrashFeedUseCase
    private let apiClient: AppStoreConnectClient
    private let notificationManager: CrashNotificationManaging
    private let pollingScheduler: CrashPollingScheduling
    private let menuBarViewStateFactory: MenuBarViewStateFactory
    private let preferencesViewStateFactory: PreferencesViewStateFactory
    private let onboardingCoordinator: OnboardingFlowCoordinator

    private var session: CrashMonitorSession
    private var hasStarted = false
    private var actionObservationTasks: [Task<Void, Never>] = []

    var launchesInForegroundSetupMode: Bool {
        session.isOnboardingRequired
    }

    // MARK: - Init

    init(
        menuBarViewModel: MenuBarViewModel,
        preferencesViewModel: PreferencesViewModel,
        onboardingViewModel: OnboardingViewModel,
        initialSession: CrashMonitorSession,
        configurationRepository: CrashMonitorConfigurationRepository,
        credentialsRepository: AppStoreConnectCredentialsRepository,
        refreshCrashFeedUseCase: RefreshCrashFeedUseCase,
        apiClient: AppStoreConnectClient,
        notificationManager: CrashNotificationManaging,
        pollingScheduler: CrashPollingScheduling,
        menuBarViewStateFactory: MenuBarViewStateFactory,
        preferencesViewStateFactory: PreferencesViewStateFactory,
        onboardingCoordinator: OnboardingFlowCoordinator
    ) {
        self.menuBarViewModel = menuBarViewModel
        self.preferencesViewModel = preferencesViewModel
        self.onboardingViewModel = onboardingViewModel
        self.configurationRepository = configurationRepository
        self.credentialsRepository = credentialsRepository
        self.refreshCrashFeedUseCase = refreshCrashFeedUseCase
        self.apiClient = apiClient
        self.notificationManager = notificationManager
        self.pollingScheduler = pollingScheduler
        self.menuBarViewStateFactory = menuBarViewStateFactory
        self.preferencesViewStateFactory = preferencesViewStateFactory
        self.onboardingCoordinator = onboardingCoordinator
        self.session = initialSession

        bindOnboardingCoordinator()
        observeViewModelActions()
        renderViewModels()
    }

    deinit {
        actionObservationTasks.forEach { $0.cancel() }
    }

    // MARK: - Application Lifecycle

    func handleApplicationLaunch() {
        guard !hasStarted else { return }
        hasStarted = true

        updateApplicationPresentation()

        Task {
            await refreshNotificationStatus()
        }

        guard !session.isOnboardingRequired else {
            session.statusMessage = "Complete onboarding to start monitoring."
            renderViewModels()
            presentOnboarding(mode: .firstLaunch)
            return
        }

        startMonitoring()
    }

    func handleApplicationReopen() {
        guard session.isOnboardingRequired else { return }
        presentOnboarding(mode: .firstLaunch)
    }

    // MARK: - Action Stream Observation

    private func observeViewModelActions() {
        observeMenuBarActions()
        observePreferencesActions()
    }

    private func observeMenuBarActions() {
        let task = Task { [weak self] in
            guard let self else { return }
            for await action in menuBarViewModel.actions {
                guard !Task.isCancelled else { break }
                switch action {
                case .refreshRequested:
                    self.refreshNow()
                case let .buildFilterApplyRequested(buildVersion):
                    self.applyBuildFilter(buildVersion)
                case .buildFilterClearRequested:
                    self.clearBuildFilter()
                case let .downloadCrashLogRequested(submissionID):
                    self.downloadCrashLog(submissionID: submissionID)
                case .crashesMarkedAsSeen:
                    self.renderViewModels()
                }
            }
        }
        actionObservationTasks.append(task)
    }

    private func observePreferencesActions() {
        let task = Task { [weak self] in
            guard let self else { return }
            for await action in preferencesViewModel.actions {
                guard !Task.isCancelled else { break }
                switch action {
                case let .applyConfiguration(appID, buildVersion):
                    self.applyConfiguration(appID: appID, buildVersion: buildVersion)
                case .refreshRequested:
                    self.refreshNow()
                case let .pollingIntervalSelected(minutes):
                    self.updatePollingInterval(minutes)
                case let .notificationsEnabledChanged(isEnabled):
                    self.updateNotificationsEnabled(isEnabled)
                case .requestNotificationPermission:
                    self.requestNotificationAuthorizationIfNeeded()
                case .sendTestNotification:
                    self.sendTestNotification()
                case .editCredentials:
                    self.presentOnboarding(
                        mode: session.isOnboardingRequired ? .firstLaunch : .editing
                    )
                }
            }
        }
        actionObservationTasks.append(task)
    }

    // MARK: - Onboarding Coordinator Binding

    private func bindOnboardingCoordinator() {
        onboardingCoordinator.onCompleted = { [weak self] configuration, _ in
            self?.handleOnboardingCompleted(with: configuration)
        }

        onboardingCoordinator.onDismissed = { [weak self] in
            self?.handleOnboardingDismissed()
        }
    }

    private func handleOnboardingCompleted(with configuration: CrashMonitorConfiguration) {
        let wasOnboardingRequired = session.isOnboardingRequired
        session.configuration.appID = configuration.appID
        if wasOnboardingRequired {
            session.configuration.notificationsEnabled = configuration.notificationsEnabled
        }
        session.configuration.resolvedBuildID = nil
        session.configuration = session.configuration.normalized()
        configurationRepository.save(session.configuration)
        session.isOnboardingRequired = false
        session.statusMessage = "Waiting for the first refresh."
        session.errorMessage = nil

        menuBarViewModel.syncDrafts(with: session.configuration)
        preferencesViewModel.syncDrafts(with: session.configuration)

        updateApplicationPresentation()
        renderViewModels()
        Task {
            await refreshNotificationStatus()
        }
        startMonitoring()
    }

    private func handleOnboardingDismissed() {
        if session.isOnboardingRequired {
            session.statusMessage = "Setup is required before Crash Monitor can fetch live data."
            renderViewModels()
        }
    }

    // MARK: - Configuration

    private func applyConfiguration(appID: String, buildVersion: String) {
        let normalizedAppID = appID.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !normalizedAppID.isEmpty else {
            session.errorMessage = "App ID is required."
            renderViewModels()
            return
        }

        session.configuration.appID = normalizedAppID
        session.configuration.buildVersion = buildVersion
        session.configuration.resolvedBuildID = nil
        session.configuration = session.configuration.normalized()
        configurationRepository.save(session.configuration)
        session.isOnboardingRequired = requiresOnboarding(for: session.configuration)
        menuBarViewModel.syncDrafts(with: session.configuration)
        preferencesViewModel.syncDrafts(with: session.configuration)
        renderViewModels()
        refreshNow(sendNotifications: false)
    }

    private func updatePollingInterval(_ minutes: Int) {
        session.configuration.pollingIntervalMinutes = CrashMonitorConfiguration.normalizedPollingInterval(for: minutes)
        configurationRepository.save(session.configuration)
        if !session.isOnboardingRequired {
            restartMonitoring()
        }
        renderViewModels()
    }

    private func updateNotificationsEnabled(_ isEnabled: Bool) {
        session.configuration.notificationsEnabled = isEnabled
        configurationRepository.save(session.configuration)
        renderViewModels()

        if isEnabled {
            requestNotificationAuthorizationIfNeeded()
        }
    }

    // MARK: - Build Filter

    private func applyBuildFilter(_ buildVersion: String) {
        menuBarViewModel.selectedTab = .crashFeed
        applyConfiguration(appID: session.configuration.appID, buildVersion: buildVersion)
    }

    private func clearBuildFilter() {
        menuBarViewModel.selectedTab = .crashFeed
        applyConfiguration(appID: session.configuration.appID, buildVersion: "")
    }

    // MARK: - Crash Log Download

    private func downloadCrashLog(submissionID: String) {
        menuBarViewModel.downloadingCrashLogID = submissionID

        Task {
            defer {
                menuBarViewModel.downloadingCrashLogID = nil
            }

            do {
                // Fetch and validate the log is actually reachable and contains data
                let response = try await apiClient.fetchCrashLog(submissionID: submissionID)
                let contents = try validatedContents(from: response, submissionID: submissionID)

                let formattedLog = CrashLogFormatter.format(contents, submissionID: submissionID)
                let fileName = "crash_\(submissionID.prefix(12)).crash"
                let tempURL = FileManager.default.temporaryDirectory.appendingPathComponent(fileName)

                try formattedLog.write(to: tempURL, atomically: true, encoding: .utf8)

                let savePanel = NSSavePanel()
                savePanel.nameFieldStringValue = fileName
                // Use the system UTType for .crash if available — this makes macOS
                // automatically append the extension and keep it locked in the field.
                savePanel.allowedContentTypes = [UTType(filenameExtension: "crash") ?? .plainText]
                savePanel.canCreateDirectories = true
                savePanel.title = "Save Crash Report"
                savePanel.message = "Choose where to save the crash report."

                let panelResult = savePanel.runModal()
                if panelResult == .OK, let rawURL = savePanel.url {
                    // Defensive: always ensure the .crash extension is present,
                    // in case the UTType lookup fell back to plain text.
                    let destinationURL = rawURL.pathExtension.lowercased() == "crash"
                        ? rawURL
                        : rawURL.appendingPathExtension("crash")
                    if FileManager.default.fileExists(atPath: destinationURL.path) {
                        try FileManager.default.removeItem(at: destinationURL)
                    }
                    try FileManager.default.copyItem(at: tempURL, to: destinationURL)
                    NSWorkspace.shared.activateFileViewerSelecting([destinationURL])
                }

                try? FileManager.default.removeItem(at: tempURL)
            } catch {
                // Download errors are independent of the refresh/session state —
                // show them in their own alert rather than the global error banner.
                showDownloadErrorAlert(error, submissionID: submissionID)
            }
        }
    }

    /// Extracts and validates the crash log text from the API response.
    /// Throws a descriptive error if the response came back empty.
    private func validatedContents(from response: CrashLogResponse, submissionID: String) throws -> String {
        if let logText = response.data.attributes.logText, !logText.isEmpty {
            return logText
        }
        throw CrashLogDownloadError.emptyResponse(submissionID: submissionID)
    }

    private func showDownloadErrorAlert(_ error: Error, submissionID: String) {
        let alert = NSAlert()
        alert.alertStyle = .warning
        alert.messageText = "Crash Report Unavailable"

        if error is CrashLogDownloadError {
            alert.informativeText = "The crash log for this submission is empty or hasn't been processed by Apple yet. Try again in a few minutes."
        } else if let clientError = error as? AppStoreConnectClientError {
            alert.informativeText = clientError.errorDescription ?? "An unknown API error occurred."
        } else {
            alert.informativeText = error.localizedDescription
        }

        alert.addButton(withTitle: "OK")
        alert.runModal()
    }

    // MARK: - Refresh

    private func refreshNow(sendNotifications: Bool? = nil) {
        guard ensureReadyForRefresh() else { return }
        let shouldSendNotifications = sendNotifications ?? (session.snapshot != nil)

        Task {
            await refresh(sendNotifications: shouldSendNotifications)
        }
    }

    private func refresh(sendNotifications: Bool) async {
        guard ensureReadyForRefresh() else { return }
        guard !session.isRefreshing else { return }

        session.isRefreshing = true
        session.errorMessage = nil
        renderViewModels()
        defer {
            session.isRefreshing = false
            renderViewModels()
        }

        do {
            let result = try await refreshCrashFeedUseCase.execute(configuration: session.configuration)
            session.configuration = result.configuration
            session.snapshot = result.snapshot
            let count = result.snapshot.crashes.count
            session.statusMessage = "Showing the latest \(count) crash report\(count == 1 ? "" : "s")."

            // Badge: newCrashes is empty on the first refresh by design, so this
            // naturally only fires for genuinely new crashes on subsequent polls.
            menuBarViewModel.addUnseenCrashes(result.snapshot.newCrashes)

            if sendNotifications, session.configuration.notificationsEnabled {
                try await notificationManager.sendNewCrashNotification(
                    for: result.snapshot.newCrashes,
                    appID: session.configuration.sanitizedAppID
                )
            }
        } catch {
            session.statusMessage = error.localizedDescription
            session.errorMessage = error.localizedDescription
        }

        renderViewModels()
    }

    private func ensureReadyForRefresh() -> Bool {
        session.isOnboardingRequired = requiresOnboarding(for: session.configuration)
        updateApplicationPresentation()

        guard !session.isOnboardingRequired else {
            session.statusMessage = "Complete onboarding to start monitoring."
            session.errorMessage = nil
            renderViewModels()
            presentOnboarding(mode: .firstLaunch)
            return false
        }

        return true
    }

    // MARK: - Notifications

    private func requestNotificationAuthorizationIfNeeded() {
        Task {
            await notificationManager.requestAuthorizationIfNeeded()
            await refreshNotificationStatus()
        }
    }

    private func sendTestNotification() {
        Task {
            do {
                try await notificationManager.sendTestNotification(
                    configurationSummary: session.configuration.configurationSummary
                )
            } catch {
                session.errorMessage = error.localizedDescription
                renderViewModels()
            }
        }
    }

    private func refreshNotificationStatus() async {
        session.notificationStatus = await notificationManager.authorizationStatus()
        renderViewModels()
    }

    // MARK: - Monitoring Lifecycle

    private func startMonitoring() {
        guard !session.isOnboardingRequired else { return }

        pollingScheduler.start(intervalMinutes: session.configuration.pollingIntervalMinutes) { [weak self] in
            guard let self else { return }
            await self.refresh(sendNotifications: self.session.snapshot != nil)
        }
    }

    private func restartMonitoring() {
        guard hasStarted else { return }
        startMonitoring()
    }

    // MARK: - Helpers

    private func requiresOnboarding(for configuration: CrashMonitorConfiguration) -> Bool {
        credentialsRepository.needsOnboarding || !configuration.isConfiguredForRefresh
    }

    private func presentOnboarding(mode: OnboardingPresentationMode) {
        updateApplicationPresentation()
        onboardingCoordinator.present(mode: mode, appID: session.configuration.appID)
    }

    private func updateApplicationPresentation() {
        if session.isOnboardingRequired {
            NSApp.setActivationPolicy(.regular)
            NSApp.activate(ignoringOtherApps: true)
        } else {
            NSApp.setActivationPolicy(.accessory)
        }
    }

    private func renderViewModels() {
        menuBarViewModel.render(menuBarViewStateFactory.make(session: session, newCrashIDs: menuBarViewModel.newCrashIDs))
        preferencesViewModel.render(preferencesViewStateFactory.make(session: session))
        onboardingCoordinator.renderViewState()
    }
}
