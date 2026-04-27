import Foundation
import UserNotifications

@MainActor
protocol CrashNotificationManaging {
    func authorizationStatus() async -> UNAuthorizationStatus
    @discardableResult
    func requestAuthorizationIfNeeded() async -> Bool
    func sendTestNotification(configurationSummary: String) async throws
    func sendNewCrashNotification(for crashes: [CrashReport], appID: String) async throws
}

@MainActor
final class CrashNotificationManager: CrashNotificationManaging {
    private let notificationService: NotificationServicing
    private let priorityEmail: String?

    init(
        notificationService: NotificationServicing,
        priorityEmail: String? = CrashMonitorConstants.priorityNotificationEmail
    ) {
        self.notificationService = notificationService
        let normalizedPriorityEmail = priorityEmail?.trimmingCharacters(in: .whitespacesAndNewlines)
        self.priorityEmail = normalizedPriorityEmail?.isEmpty == true ? nil : normalizedPriorityEmail
    }

    func authorizationStatus() async -> UNAuthorizationStatus {
        await notificationService.authorizationStatus()
    }

    @discardableResult
    func requestAuthorizationIfNeeded() async -> Bool {
        let currentStatus = await notificationService.authorizationStatus()
        switch currentStatus {
        case .authorized, .provisional:
            return true
        case .notDetermined:
            return (try? await notificationService.requestAuthorization()) ?? false
        default:
            return false
        }
    }

    func sendTestNotification(configurationSummary: String) async throws {
        try await notificationService.sendNotification(
            title: "Crash Monitor",
            body: "Notification delivery is configured.",
            subtitle: configurationSummary,
            identifier: UUID().uuidString
        )
    }

    func sendNewCrashNotification(for crashes: [CrashReport], appID: String) async throws {
        guard let first = crashes.first else { return }

        let body = notificationBody(for: crashes)
        let title = notificationTitle(
            for: crashes.count,
            firstCrash: first,
            isPriority: containsPriorityEmail(in: crashes)
        )

        try await notificationService.sendNotification(
            title: title,
            body: body,
            subtitle: "",
            identifier: UUID().uuidString
        )
    }

    private func notificationTitle(for crashCount: Int, firstCrash: CrashReport, isPriority: Bool) -> String {
        let baseTitle: String

        if crashCount == 1 {
            baseTitle = "New crash report"
        } else {
            baseTitle = "\(crashCount) new crash reports"
        }

        if isPriority {
            return "\(CrashMonitorConstants.priorityNotificationTitlePrefix)\(baseTitle)"
        }

        return baseTitle
    }

    private func notificationBody(for crashes: [CrashReport]) -> String {
        guard crashes.count == 1, let crash = crashes.first else {
            return "Open Crash Monitor to review."
        }

        var bodyLines = ["From: \(crash.email)"]

        if let comment = crash.comment, !comment.isEmpty {
            bodyLines.append("Comment: \(comment)")
        }

        return bodyLines.joined(separator: "\n")
    }

    private func containsPriorityEmail(in crashes: [CrashReport]) -> Bool {
        guard let priorityEmail else { return false }

        return crashes.contains {
            $0.email.range(
                of: priorityEmail,
                options: [.caseInsensitive, .diacriticInsensitive]
            ) != nil
        }
    }
}
