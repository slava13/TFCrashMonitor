import Foundation

struct CrashMonitorConfiguration: Equatable {
    static let availablePollingIntervals = CrashMonitorConstants.availablePollingIntervals

    static let `default` = CrashMonitorConfiguration(
        appID: "",
        buildVersion: "",
        pollingIntervalMinutes: 60,
        notificationsEnabled: false,
        resolvedBuildID: nil
    )

    var appID: String
    var buildVersion: String
    var pollingIntervalMinutes: Int
    var notificationsEnabled: Bool
    var resolvedBuildID: String?

    var sanitizedAppID: String {
        appID.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var sanitizedBuildVersion: String {
        buildVersion.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    func normalized() -> CrashMonitorConfiguration {
        var configuration = self
        configuration.appID = sanitizedAppID
        configuration.buildVersion = sanitizedBuildVersion
        configuration.pollingIntervalMinutes = Self.normalizedPollingInterval(for: pollingIntervalMinutes)
        return configuration
    }

    var isConfiguredForRefresh: Bool {
        !sanitizedAppID.isEmpty
    }

    static func normalizedPollingInterval(for minutes: Int) -> Int {
        if availablePollingIntervals.contains(minutes) {
            return minutes
        }
        return availablePollingIntervals.min(by: { abs($0 - minutes) < abs($1 - minutes) }) ?? 1
    }
}
