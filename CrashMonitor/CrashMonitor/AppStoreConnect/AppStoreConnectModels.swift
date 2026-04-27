import Foundation

/// Unified response type for all App Store Connect list endpoints.
/// Replaces the previous separate `BuildLookupResponse` type.
struct AppStoreConnectListResponse<Item: Codable & Hashable>: Codable, Hashable {
    let data: [Item]
    let links: AppStoreConnectPagingLinks?
    let meta: AppStoreConnectPagingMeta?
}

struct AppStoreConnectPagingLinks: Codable, Hashable {
    let `self`: String?
    let next: String?
}

struct AppStoreConnectPagingMeta: Codable, Hashable {
    let paging: AppStoreConnectPagingMetadata?
}

struct AppStoreConnectPagingMetadata: Codable, Hashable {
    let total: Int?
    let limit: Int?
}

struct BuildLookupItem: Codable, Identifiable, Hashable {
    let id: String
    let type: String
    let attributes: BuildLookupAttributes?
    let links: AppStoreConnectEntityLinks?

    var version: String? {
        attributes?.version
    }
}

struct BuildLookupAttributes: Codable, Hashable {
    let version: String?
    let uploadedDate: Date?
    let expirationDate: Date?
}

struct BetaFeedbackCrashSubmission: Codable, Identifiable, Hashable {
    let id: String
    let type: String
    let attributes: BetaFeedbackCrashSubmissionAttributes
    let relationships: BetaFeedbackCrashSubmissionRelationships?
    let links: AppStoreConnectEntityLinks?

    var email: String {
        attributes.email ?? "Unknown"
    }

    var createdDate: Date? {
        attributes.createdDate
    }

    var deviceModel: String {
        attributes.deviceModel ?? "Unknown"
    }

    var osVersion: String {
        attributes.osVersion ?? "Unknown"
    }

    var comment: String? {
        attributes.comment
    }
}

struct BetaFeedbackCrashSubmissionAttributes: Codable, Hashable {
    let createdDate: Date?
    let deviceModel: String?
    let osVersion: String?
    let email: String?
    let comment: String?
}

struct BetaFeedbackCrashSubmissionRelationships: Codable, Hashable {
    let crashLog: AppStoreConnectRelationshipLinks?
}

struct AppStoreConnectRelationshipLinks: Codable, Hashable {
    let links: AppStoreConnectEntityLinks?
}

struct AppStoreConnectEntityLinks: Codable, Hashable {
    let `self`: String?
    let related: String?
}

// MARK: - Crash Log Models

struct CrashLogResponse: Codable, Hashable {
    let data: CrashLogData
}

struct CrashLogData: Codable, Identifiable, Hashable {
    let id: String
    let type: String
    let attributes: CrashLogAttributes
}

struct CrashLogAttributes: Codable, Hashable {
    let logText: String?
}

// MARK: - Date Formatting

enum AppStoreConnectDateFormatter {
    private static let iso8601WithFractionalSeconds: ISO8601DateFormatter = {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return formatter
    }()

    private static let iso8601WithoutFractionalSeconds: ISO8601DateFormatter = {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime]
        return formatter
    }()

    static let display: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        formatter.locale = .current
        return formatter
    }()

    static func parse(_ rawValue: String) -> Date? {
        iso8601WithFractionalSeconds.date(from: rawValue) ??
            iso8601WithoutFractionalSeconds.date(from: rawValue)
    }
}

