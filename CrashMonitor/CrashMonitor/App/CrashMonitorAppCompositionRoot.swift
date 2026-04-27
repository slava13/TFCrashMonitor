import Foundation
import UserNotifications

/// Application-level dependency container and factory.
///
/// Creates all services, repositories, ViewModels, and coordinators, then wires them together.
/// The singleton pattern is kept because SwiftUI `@main` requires a stable reference
/// accessible from both the `App` struct and the `NSApplicationDelegate`.
@MainActor
final class CrashMonitorAppCompositionRoot {
    static let shared = CrashMonitorAppCompositionRoot()

    let coordinator: CrashMonitorAppCoordinator
    let menuBarViewModel: MenuBarViewModel
    let preferencesViewModel: PreferencesViewModel

    private init() {
        // -- Repositories --
        let credentialsRepository = UserDefaultsAppStoreConnectCredentialsRepository()
        let configurationRepository = UserDefaultsCrashMonitorConfigurationRepository()

        // -- API Client --
        let jwtTokenProvider = StoredAppStoreConnectJWTTokenProvider(credentialsRepository: credentialsRepository)
        let apiClient = AppStoreConnectLiveClient(jwtTokenProvider: jwtTokenProvider)
        let dataSourceLabel = "Live App Store Connect"

        // -- Initial State --
        let initialConfiguration = configurationRepository.load()
        let isOnboardingRequired = credentialsRepository.needsOnboarding || !initialConfiguration.isConfiguredForRefresh

        // -- ViewState Factories --
        let menuBarViewStateFactory = MenuBarViewStateFactory(dataSourceLabel: dataSourceLabel)
        let preferencesViewStateFactory = PreferencesViewStateFactory(credentialsRepository: credentialsRepository)
        let onboardingViewStateFactory = OnboardingViewStateFactory()

        // -- Session --
        let initialSession = CrashMonitorSession.initial(
            configuration: initialConfiguration,
            isOnboardingRequired: isOnboardingRequired
        )

        // -- ViewModels --
        let menuBarViewModel = MenuBarViewModel(
            configuration: initialConfiguration,
            viewState: menuBarViewStateFactory.make(session: initialSession)
        )
        let preferencesViewModel = PreferencesViewModel(
            configuration: initialConfiguration,
            viewState: preferencesViewStateFactory.make(session: initialSession)
        )
        let onboardingViewModel = OnboardingViewModel(
            appIDDraft: initialConfiguration.appID,
            viewState: onboardingViewStateFactory.make(
                mode: isOnboardingRequired ? .firstLaunch : .editing,
                appID: initialConfiguration.appID,
                keyID: "",
                issuerID: "",
                privateKeyPath: "",
                errorMessage: nil,
                isSaving: false
            )
        )

        // -- Services --
        let monitoringService = CrashMonitoringService(client: apiClient)
        let refreshCrashFeedUseCase = DefaultRefreshCrashFeedUseCase(
            monitoringService: monitoringService,
            configurationRepository: configurationRepository
        )
        let notificationManager = CrashNotificationManager(notificationService: LocalNotificationService.shared)
        let pollingScheduler = CrashPollingScheduler()

        // -- Onboarding Sub-Coordinator --
        let onboardingCoordinator = OnboardingFlowCoordinator(
            viewModel: onboardingViewModel,
            credentialsRepository: credentialsRepository,
            privateKeySelectionService: AppStoreConnectPrivateKeySelectionService(),
            notificationManager: notificationManager,
            viewStateFactory: onboardingViewStateFactory,
            initialMode: isOnboardingRequired ? .firstLaunch : .editing
        )

        // -- Main Coordinator --
        self.menuBarViewModel = menuBarViewModel
        self.preferencesViewModel = preferencesViewModel
        coordinator = CrashMonitorAppCoordinator(
            menuBarViewModel: menuBarViewModel,
            preferencesViewModel: preferencesViewModel,
            onboardingViewModel: onboardingViewModel,
            initialSession: initialSession,
            configurationRepository: configurationRepository,
            credentialsRepository: credentialsRepository,
            refreshCrashFeedUseCase: refreshCrashFeedUseCase,
            apiClient: apiClient,
            notificationManager: notificationManager,
            pollingScheduler: pollingScheduler,
            menuBarViewStateFactory: menuBarViewStateFactory,
            preferencesViewStateFactory: preferencesViewStateFactory,
            onboardingCoordinator: onboardingCoordinator
        )
    }
}
