import UserNotifications

@MainActor
protocol NotificationServicing {
    func requestAuthorization(options: UNAuthorizationOptions) async throws -> Bool
    func authorizationStatus() async -> UNAuthorizationStatus
    func sendNotification(
        title: String,
        body: String,
        subtitle: String?,
        identifier: String
    ) async throws
}

extension NotificationServicing {
    func requestAuthorization() async throws -> Bool {
        try await requestAuthorization(options: [.alert, .badge, .sound])
    }
}

extension LocalNotificationService: NotificationServicing {}
