import Foundation

@MainActor
protocol CrashMonitoringServicing {
    func refresh(using configuration: CrashMonitorConfiguration) async throws -> CrashMonitorSnapshot
}

enum CrashMonitoringServiceError: Error, LocalizedError {
    case missingAppID

    var errorDescription: String? {
        switch self {
        case .missingAppID:
            return "Enter an App ID in Preferences to load crashes."
        }
    }
}

@MainActor
final class CrashMonitoringService: CrashMonitoringServicing {
    private let client: AppStoreConnectClient
    private var knownCrashIDs: Set<String> = []
    private var hasCompletedInitialRefresh = false
    private var lastRefreshScope: RefreshScope?

    init(client: AppStoreConnectClient) {
        self.client = client
    }

    func refresh(using configuration: CrashMonitorConfiguration) async throws -> CrashMonitorSnapshot {
        let normalizedConfiguration = configuration.normalized()
        guard !normalizedConfiguration.sanitizedAppID.isEmpty else {
            throw CrashMonitoringServiceError.missingAppID
        }

        let refreshScope = RefreshScope(
            appID: normalizedConfiguration.sanitizedAppID,
            buildVersion: normalizedConfiguration.sanitizedBuildVersion
        )

        if lastRefreshScope != refreshScope {
            knownCrashIDs = []
            hasCompletedInitialRefresh = false
            lastRefreshScope = refreshScope
        }

        let resolvedBuildID: String?
        if normalizedConfiguration.sanitizedBuildVersion.isEmpty {
            resolvedBuildID = nil
        } else {
            guard let buildID = try await client.fetchBuildID(forVersion: normalizedConfiguration.sanitizedBuildVersion) else {
                throw AppStoreConnectClientError.noBuildFound(version: normalizedConfiguration.sanitizedBuildVersion)
            }

            resolvedBuildID = buildID
        }

        let crashes = try await client.fetchCrashSubmissions(
            appID: normalizedConfiguration.sanitizedAppID,
            buildID: resolvedBuildID,
            limit: CrashMonitorConstants.crashFetchLimit
        )
        .sorted(by: Self.sortCrashSubmissions)
        .map(CrashReport.init)

        let latestCrashIDs = Set(crashes.map(\.id))
        let newCrashes = hasCompletedInitialRefresh
            ? crashes.filter { !knownCrashIDs.contains($0.id) }
            : []

        knownCrashIDs = latestCrashIDs
        hasCompletedInitialRefresh = true

        return CrashMonitorSnapshot(
            crashes: crashes,
            resolvedBuildID: resolvedBuildID,
            lastRefreshDate: Date(),
            newCrashes: newCrashes
        )
    }

    private static func sortCrashSubmissions(_ lhs: BetaFeedbackCrashSubmission, _ rhs: BetaFeedbackCrashSubmission) -> Bool {
        switch (lhs.createdDate, rhs.createdDate) {
        case let (lhsDate?, rhsDate?):
            return lhsDate > rhsDate
        case (.some, nil):
            return true
        case (nil, .some):
            return false
        case (nil, nil):
            return lhs.id > rhs.id
        }
    }
}

private struct RefreshScope: Equatable {
    let appID: String
    let buildVersion: String
}
