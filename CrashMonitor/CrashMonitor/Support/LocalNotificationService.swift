import Foundation
import UserNotifications

public enum LocalNotificationServiceError: Error {
    case authorizationDenied
}

public final class LocalNotificationService: NSObject {
    public static let shared = LocalNotificationService()

    private let center: UNUserNotificationCenter

    public override init() {
        self.center = .current()
        super.init()
        self.center.delegate = self
    }

    public func requestAuthorization(
        options: UNAuthorizationOptions = [.alert, .badge, .sound]
    ) async throws -> Bool {
        try await center.requestAuthorization(options: options)
    }

    public func authorizationStatus() async -> UNAuthorizationStatus {
        await center.notificationSettings().authorizationStatus
    }

    public func sendNotification(
        title: String,
        body: String,
        subtitle: String? = nil,
        identifier: String = UUID().uuidString
    ) async throws {
        let status = await authorizationStatus()
        guard status == .authorized || status == .provisional else {
            throw LocalNotificationServiceError.authorizationDenied
        }

        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.subtitle = subtitle ?? ""
        content.sound = .default

        let request = UNNotificationRequest(
            identifier: identifier,
            content: content,
            trigger: nil
        )

        try await center.add(request)
    }
}

extension LocalNotificationService: UNUserNotificationCenterDelegate {
    public func userNotificationCenter(
        _: UNUserNotificationCenter,
        willPresent _: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        completionHandler([.banner, .sound, .list])
    }
}
