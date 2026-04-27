//
//  CrashMonitorTests.swift
//  CrashMonitorTests
//
//  Created by Iaroslav on 25/03/2026.
//

import Foundation
import Testing
import UserNotifications
@testable import CrashMonitor

@MainActor
struct CrashMonitorTests {
    @Test
    func buildsEndpointIncludesVersionAndLimit() {
        let url = AppStoreConnectEndpoint.builds(version: "1.0", limit: 1).url()

        #expect(url.absoluteString == "https://api.appstoreconnect.apple.com/v1/builds?filter%5Bversion%5D=1.0&limit=1")
    }

    @Test
    func crashSubmissionsEndpointIncludesBuildFilterAndLimit() {
        let url = AppStoreConnectEndpoint.betaFeedbackCrashSubmissions(
            appID: "1234567890",
            buildID: "12345678-90ab-cdef-1234-567890abcdef",
            limit: 50
        ).url()

        #expect(
            url.absoluteString == "https://api.appstoreconnect.apple.com/v1/apps/1234567890/betaFeedbackCrashSubmissions?filter%5Bbuild%5D=12345678-90ab-cdef-1234-567890abcdef&limit=50"
        )
    }

    @Test
    func mockClientReturnsBuildSpecificCrashList() async throws {
        let client = FixtureAppStoreConnectClient()

        let buildID = try await client.fetchBuildID(forVersion: "1.0")
        let crashes = try await client.fetchCrashSubmissions(
            appID: "1234567890",
            buildID: buildID,
            limit: 50
        )

        #expect(buildID == "12345678-90ab-cdef-1234-567890abcdef")
        #expect(crashes.count == 50)
        #expect(crashes.first?.email == "tester@example.com")
        #expect(crashes.first?.deviceModel == "iPhone16,2")
    }

    @Test
    func refreshUseCasePersistsResolvedBuildIdentifier() async throws {
        let repository = InMemoryCrashMonitorConfigurationRepository()
        let useCase = DefaultRefreshCrashFeedUseCase(
            monitoringService: CrashMonitoringService(client: FixtureAppStoreConnectClient()),
            configurationRepository: repository
        )
        let configuration = CrashMonitorConfiguration(
            appID: "1234567890",
            buildVersion: "1.0",
            pollingIntervalMinutes: 15,
            notificationsEnabled: false,
            resolvedBuildID: nil
        )

        let result = try await useCase.execute(configuration: configuration)

        #expect(result.snapshot.resolvedBuildID == "12345678-90ab-cdef-1234-567890abcdef")
        #expect(repository.savedConfiguration?.resolvedBuildID == "12345678-90ab-cdef-1234-567890abcdef")
    }

    @Test
    func menuBarViewStateFactoryShowsConfiguredCrashList() {
        let configuration = CrashMonitorConfiguration(
            appID: "4827319056",
            buildVersion: "",
            pollingIntervalMinutes: 15,
            notificationsEnabled: false,
            resolvedBuildID: nil
        )
        let snapshot = CrashMonitorSnapshot(
            crashes: [CrashReport(submission: .fixture(email: "qa@example.com"))],
            resolvedBuildID: "build-id",
            lastRefreshDate: Date(timeIntervalSince1970: 0),
            newCrashes: []
        )
        let session = CrashMonitorSession(
            configuration: configuration,
            snapshot: snapshot,
            isOnboardingRequired: false,
            notificationStatus: .authorized,
            statusMessage: "Loaded",
            errorMessage: nil,
            isRefreshing: false
        )

        let viewState = MenuBarViewStateFactory().make(session: session)

        #expect(viewState.footer.resolvedBuildSummary == "Resolved build ID: build-id")
        if case let .list(rows) = viewState.content {
            #expect(rows.count == 1)
            #expect(rows.first?.email == "qa@example.com")
        } else {
            Issue.record("Expected list content state")
        }
    }

    @Test
    func menuBarViewStateFactoryBuildFilterReflectsAppliedBuildVersion() {
        let configuration = CrashMonitorConfiguration(
            appID: "4827319056",
            buildVersion: "1012470",
            pollingIntervalMinutes: 15,
            notificationsEnabled: false,
            resolvedBuildID: "build-id"
        )
        let session = CrashMonitorSession(
            configuration: configuration,
            snapshot: nil,
            isOnboardingRequired: false,
            notificationStatus: .authorized,
            statusMessage: "Loaded",
            errorMessage: nil,
            isRefreshing: false
        )

        let viewState = MenuBarViewStateFactory().make(session: session)

        #expect(viewState.tabs.items.count == 2)
        #expect(viewState.buildFilter.appIDText == "4827319056")
        #expect(viewState.buildFilter.currentFilterSummary == "Filtering crash submissions for build 1012470.")
        #expect(viewState.buildFilter.resolvedBuildSummary == "Resolved build ID: build-id")
        #expect(viewState.buildFilter.canClearFilter)
    }

    @Test
    func menuBarViewModelForwardsBuildFilterActions() async {
        let viewModel = MenuBarViewModel(
            configuration: .default,
            viewState: .initial(configuration: .default)
        )
        var iterator = viewModel.actions.makeAsyncIterator()

        viewModel.buildVersionDraft = "1012470"
        viewModel.applyBuildFilter()
        let firstAction = await iterator.next()

        viewModel.clearBuildFilter()
        let secondAction = await iterator.next()

        #expect(viewModel.buildVersionDraft.isEmpty)

        if case let .buildFilterApplyRequested(buildVersion)? = firstAction {
            #expect(buildVersion == "1012470")
        } else {
            Issue.record("Expected build filter apply action")
        }

        if case .buildFilterClearRequested? = secondAction {
            #expect(true)
        } else {
            Issue.record("Expected build filter clear action")
        }
    }

    @Test
    func menuBarViewModelReplaysUnreadCountAndClearsItWhenSeen() async {
        let viewModel = MenuBarViewModel(
            configuration: .default,
            viewState: .initial(configuration: .default)
        )
        var iterator = viewModel.unseenCountUpdates.makeAsyncIterator()

        let initialCount = await iterator.next()
        viewModel.addUnseenCrashes([
            CrashReport(submission: .fixture(email: "first@example.com")),
            CrashReport(submission: .fixture(email: "second@example.com")),
        ])
        let unreadCount = await iterator.next()
        viewModel.markCrashesAsSeen()
        let clearedCount = await iterator.next()

        #expect(initialCount == 0)
        #expect(viewModel.unseenCrashCount == 0)
        #expect(unreadCount == 2)
        #expect(clearedCount == 0)
    }

    @Test
    func jwtScriptConfigurationParsesPythonConstants() throws {
        let configuration = try AppStoreConnectJWTScriptConfiguration.parse(
            scriptContents: """
            KEY_ID = "A1B2C3D4E5"
            ISSUER_ID = "11111111-2222-3333-4444-555555555555"
            P8 = "/tmp/AuthKey_A1B2C3D4E5.p8"
            """
        )

        #expect(configuration.keyID == "A1B2C3D4E5")
        #expect(configuration.issuerID == "11111111-2222-3333-4444-555555555555")
        #expect(configuration.privateKeyURL.path == "/tmp/AuthKey_A1B2C3D4E5.p8")
    }

    @Test
    func appStoreConnectDateParserHandlesFractionalAndWholeSecondTimestamps() {
        #expect(AppStoreConnectDateFormatter.parse("2026-03-30T08:10:07.507Z") != nil)
        #expect(AppStoreConnectDateFormatter.parse("2026-03-24T09:41:12Z") != nil)
    }

    @Test
    func credentialsRepositoryStoresBase64ObfuscatedValues() {
        let defaults = makeTestDefaults()
        let repository = UserDefaultsAppStoreConnectCredentialsRepository(defaults: defaults)
        let credentials = AppStoreConnectCredentials(
            keyID: "A1B2C3D4E5",
            issuerID: "11111111-2222-3333-4444-555555555555",
            privateKeyPath: "/tmp/AuthKey_A1B2C3D4E5.p8"
        )

        repository.save(credentials)

        #expect(defaults.string(forKey: "appStoreConnect.credentials.keyID") != credentials.keyID)
        #expect(defaults.string(forKey: "appStoreConnect.credentials.issuerID") != credentials.issuerID)
        #expect(defaults.string(forKey: "appStoreConnect.credentials.privateKeyPath") != credentials.privateKeyPath)
        #expect(repository.load() == credentials)
        #expect(repository.needsOnboarding == false)
    }

    @Test
    func configurationRepositoryStoresBase64ObfuscatedAppID() {
        let defaults = makeTestDefaults()
        let repository = UserDefaultsCrashMonitorConfigurationRepository(defaults: defaults)
        let configuration = CrashMonitorConfiguration(
            appID: "4827319056",
            buildVersion: "",
            pollingIntervalMinutes: 15,
            notificationsEnabled: false,
            resolvedBuildID: nil
        )

        repository.save(configuration)

        #expect(defaults.string(forKey: "appStoreConnect.appID") != configuration.appID)
        #expect(repository.load().appID == "4827319056")
    }

    @Test
    func pollingConfigurationSupportsOneMinuteForTesting() {
        #expect(CrashMonitorConfiguration.availablePollingIntervals.contains(1))
        #expect(CrashMonitorConfiguration.normalizedPollingInterval(for: 1) == 1)
    }

    @Test
    func crashNotificationManagerFormatsSingleCrashAsIndividualAlert() async throws {
        let notificationService = NotificationServiceSpy()
        let manager = CrashNotificationManager(notificationService: notificationService)
        let crash = CrashReport(submission: .fixture(email: "solo@example.com"))

        try await manager.sendNewCrashNotification(for: [crash], appID: "4827319056")

        #expect(notificationService.sentNotifications.count == 1)
        #expect(notificationService.sentNotifications[0].title == "New crash report")
        #expect(notificationService.sentNotifications[0].subtitle == "")
        #expect(notificationService.sentNotifications[0].body == "From: solo@example.com\nComment: Crash comment")
    }

    @Test
    func crashNotificationManagerKeepsMultipleCrashesGrouped() async throws {
        let notificationService = NotificationServiceSpy()
        let manager = CrashNotificationManager(notificationService: notificationService)
        let crashes = [
            CrashReport(submission: .fixture(email: "first@example.com")),
            CrashReport(submission: .fixture(email: "second@example.com")),
        ]

        try await manager.sendNewCrashNotification(for: crashes, appID: "4827319056")

        #expect(notificationService.sentNotifications.count == 1)
        #expect(notificationService.sentNotifications[0].title == "2 new crash reports")
        #expect(notificationService.sentNotifications[0].body == "Open Crash Monitor to review.")
    }

    @Test
    func crashNotificationManagerAddsAlarmEmojiForPriorityEmail() async throws {
        let notificationService = NotificationServiceSpy()
        let manager = CrashNotificationManager(
            notificationService: notificationService,
            priorityEmail: "priority@example.com"
        )
        let crash = CrashReport(submission: .fixture(email: "priority@example.com"))

        try await manager.sendNewCrashNotification(for: [crash], appID: "4827319056")

        #expect(notificationService.sentNotifications.count == 1)
        #expect(notificationService.sentNotifications[0].title == "🚨 New crash report")
    }

    @Test
    func crashNotificationManagerAddsAlarmEmojiWhenGroupedBatchContainsPriorityEmail() async throws {
        let notificationService = NotificationServiceSpy()
        let manager = CrashNotificationManager(
            notificationService: notificationService,
            priorityEmail: "priority@example.com"
        )
        let crashes = [
            CrashReport(submission: .fixture(email: "first@example.com")),
            CrashReport(submission: .fixture(email: "priority@example.com")),
        ]

        try await manager.sendNewCrashNotification(for: crashes, appID: "4827319056")

        #expect(notificationService.sentNotifications.count == 1)
        #expect(notificationService.sentNotifications[0].title == "🚨 2 new crash reports")
    }

    @Test
    func menuBarViewStateFactoryShowsSetupRequiredState() {
        let session = CrashMonitorSession(
            configuration: .default,
            snapshot: nil,
            isOnboardingRequired: true,
            notificationStatus: .notDetermined,
            statusMessage: "Complete onboarding to start monitoring.",
            errorMessage: nil,
            isRefreshing: false
        )

        let viewState = MenuBarViewStateFactory().make(session: session)

        #expect(viewState.header.statusText == "Setup required")
        if case let .empty(title, _) = viewState.content {
            #expect(title == "Finish setup to start monitoring")
        } else {
            Issue.record("Expected setup-required empty state")
        }
    }

    @Test
    func crashMonitoringServiceResetsNewCrashBaselineWhenBuildScopeChanges() async throws {
        let service = CrashMonitoringService(client: ScopeAwareAppStoreConnectClient())
        let configurationA = CrashMonitorConfiguration(
            appID: "4827319056",
            buildVersion: "1012470",
            pollingIntervalMinutes: 15,
            notificationsEnabled: false,
            resolvedBuildID: nil
        )
        let configurationB = CrashMonitorConfiguration(
            appID: "4827319056",
            buildVersion: "1012471",
            pollingIntervalMinutes: 15,
            notificationsEnabled: false,
            resolvedBuildID: nil
        )

        let firstSnapshot = try await service.refresh(using: configurationA)
        let secondSnapshot = try await service.refresh(using: configurationB)

        #expect(firstSnapshot.newCrashes.isEmpty)
        #expect(secondSnapshot.newCrashes.isEmpty)
        #expect(secondSnapshot.crashes.count == 1)
        #expect(secondSnapshot.crashes.first?.email == "build-b@example.com")
    }
}

@MainActor
private final class InMemoryCrashMonitorConfigurationRepository: CrashMonitorConfigurationRepository {
    private(set) var savedConfiguration: CrashMonitorConfiguration?

    func load() -> CrashMonitorConfiguration {
        savedConfiguration ?? .default
    }

    func save(_ configuration: CrashMonitorConfiguration) {
        savedConfiguration = configuration
    }
}

private func makeTestDefaults() -> UserDefaults {
    let suiteName = "CrashMonitorTests.\(UUID().uuidString)"
    let defaults = UserDefaults(suiteName: suiteName)!
    defaults.removePersistentDomain(forName: suiteName)
    return defaults
}

// MARK: - Fixture client (replaces MockAppStoreConnectClient)

private final class FixtureAppStoreConnectClient: AppStoreConnectClient {
    func fetchBuildID(forVersion version: String) async throws -> String? {
        switch version {
        case "1.0": return "12345678-90ab-cdef-1234-567890abcdef"
        default:    return nil
        }
    }

    func fetchCrashSubmissions(appID _: String, buildID: String?, limit: Int) async throws -> [BetaFeedbackCrashSubmission] {
        guard buildID == "12345678-90ab-cdef-1234-567890abcdef" else { return [] }
        return (0..<limit).map { index in
            .fixture(email: index % 5 == 0 ? "tester@example.com" : "qa@example.com")
        }
    }

    func fetchCrashLog(submissionID: String) async throws -> CrashLogResponse {
        CrashLogResponse(
            data: CrashLogData(
                id: submissionID,
                type: "crashLogs",
                attributes: CrashLogAttributes(logText: "Mock crash log for \(submissionID)")
            )
        )
    }
}

// MARK: - Helpers

private extension BetaFeedbackCrashSubmission {
    static func fixture(email: String) -> BetaFeedbackCrashSubmission {
        BetaFeedbackCrashSubmission(
            id: UUID().uuidString,
            type: "betaFeedbackCrashSubmissions",
            attributes: BetaFeedbackCrashSubmissionAttributes(
                createdDate: Date(timeIntervalSince1970: 0),
                deviceModel: "iPhone16,2",
                osVersion: "18.3.1",
                email: email,
                comment: "Crash comment"
            ),
            relationships: nil,
            links: nil
        )
    }
}

private final class ScopeAwareAppStoreConnectClient: AppStoreConnectClient {
    func fetchBuildID(forVersion version: String) async throws -> String? {
        switch version {
        case "1012470":
            return "build-a"
        case "1012471":
            return "build-b"
        default:
            return nil
        }
    }

    func fetchCrashSubmissions(appID _: String, buildID: String?, limit _: Int) async throws -> [BetaFeedbackCrashSubmission] {
        switch buildID {
        case "build-a":
            return [.fixture(email: "build-a@example.com")]
        case "build-b":
            return [.fixture(email: "build-b@example.com")]
        default:
            return [.fixture(email: "all-builds@example.com")]
        }
    }

    func fetchCrashLog(submissionID: String) async throws -> CrashLogResponse {
        CrashLogResponse(
            data: CrashLogData(
                id: submissionID,
                type: "crashLogs",
                attributes: CrashLogAttributes(logText: "Mock crash log for \(submissionID)")
            )
        )
    }
}

@MainActor
private final class NotificationServiceSpy: NotificationServicing {
    struct SentNotification {
        let title: String
        let body: String
        let subtitle: String?
        let identifier: String
    }

    private(set) var sentNotifications: [SentNotification] = []

    func requestAuthorization(options _: UNAuthorizationOptions) async throws -> Bool {
        true
    }

    func authorizationStatus() async -> UNAuthorizationStatus {
        .authorized
    }

    func sendNotification(
        title: String,
        body: String,
        subtitle: String?,
        identifier: String
    ) async throws {
        sentNotifications.append(
            SentNotification(
                title: title,
                body: body,
                subtitle: subtitle,
                identifier: identifier
            )
        )
    }
}
