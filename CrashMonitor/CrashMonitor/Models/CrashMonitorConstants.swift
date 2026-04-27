import Foundation

/// Centralizes magic numbers and string literals used across the app.
///
/// Previously scattered as hardcoded values in ViewStateFactories, services, and models.
enum CrashMonitorConstants {
    /// Maximum number of crash submissions fetched per refresh.
    nonisolated static let crashFetchLimit = 50

    /// JWT token validity duration in seconds (10 minutes).
    nonisolated static let jwtExpirationSeconds = 600

    /// Default polling intervals available in Preferences (in minutes).
    nonisolated static let availablePollingIntervals = [1, 15, 20, 25, 30]

    /// Placeholder build version shown in the filter UI.
    nonisolated static let buildVersionPlaceholder = "1012470"

    /// Exact tester email that should mark a crash notification as high priority.
    /// Leave empty to disable the special title prefix.
    nonisolated static let priorityNotificationEmail = ""

    /// Prefix applied to notification titles for high-priority crashes.
    nonisolated static let priorityNotificationTitlePrefix = "🚨 "
}
