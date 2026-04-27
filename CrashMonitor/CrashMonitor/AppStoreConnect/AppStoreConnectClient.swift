import Foundation

// MARK: - Client Protocol

protocol AppStoreConnectClient {
    func fetchBuildID(forVersion version: String) async throws -> String?
    func fetchCrashSubmissions(appID: String, buildID: String?, limit: Int) async throws -> [BetaFeedbackCrashSubmission]
    func fetchCrashLog(submissionID: String) async throws -> CrashLogResponse
}

// MARK: - Crash Log Download Errors

enum CrashLogDownloadError: Error, LocalizedError, Equatable {
    case emptyResponse(submissionID: String)

    var errorDescription: String? {
        switch self {
        case let .emptyResponse(id):
            return "The crash log for submission \(id) is empty or not yet available."
        }
    }
}

// MARK: - JWT Token Providing Protocol

/// Abstracts JWT token generation for testability.
/// Implementations include `StoredAppStoreConnectJWTTokenProvider` (credentials from repository)
/// and `AppStoreConnectJWTTokenProvider` (direct key-based signing).
protocol JWTTokenProviding {
    func token() throws -> String
}

// MARK: - Client Errors

enum AppStoreConnectClientError: Error, LocalizedError, Equatable {
    case invalidResponse
    case invalidStatusCode(Int)
    case missingJWTToken
    case jwtTokenProviderFailed(String)
    case noBuildFound(version: String)
    case requestTimedOut

    var errorDescription: String? {
        switch self {
        case .invalidResponse:
            return "The App Store Connect API returned an invalid response."
        case let .invalidStatusCode(statusCode):
            return "The App Store Connect API returned HTTP \(statusCode)."
        case .missingJWTToken:
            return "A JWT token is required to call the App Store Connect API."
        case let .jwtTokenProviderFailed(message):
            return "Unable to generate an App Store Connect JWT. \(message)"
        case let .noBuildFound(version):
            return "No build was found for version \(version)."
        case .requestTimedOut:
            return "The request timed out. Check your internet connection and try again."
        }
    }
}

// MARK: - Live Client

final class AppStoreConnectLiveClient: AppStoreConnectClient {
    private let session: URLSession
    private let baseURL: URL
    private let jwtTokenProvider: JWTTokenProviding
    private let decoder: JSONDecoder

    /// Transient URLError codes that are safe to retry.
    private static let retryableURLErrorCodes: Set<Int> = [
        NSURLErrorTimedOut,             // -1001
        NSURLErrorNetworkConnectionLost, // -1005
        NSURLErrorCannotConnectToHost,  // -1004
        NSURLErrorNotConnectedToInternet // -1009
    ]

    private static let maxRetries = 3
    private static let retryDelay: TimeInterval = 2

    init(
        baseURL: URL = URL(string: "https://api.appstoreconnect.apple.com")!,
        jwtTokenProvider: JWTTokenProviding
    ) {
        // Use a dedicated session with a longer timeout than URLSession.shared's default 60s.
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 30   // per-request connect + first-byte timeout
        config.timeoutIntervalForResource = 120 // total resource download timeout
        config.waitsForConnectivity = true      // wait briefly for connectivity before failing

        self.session = URLSession(configuration: config)
        self.baseURL = baseURL
        self.jwtTokenProvider = jwtTokenProvider
        self.decoder = JSONDecoder.appStoreConnectDecoder
    }

    func fetchBuildID(forVersion version: String) async throws -> String? {
        let response: AppStoreConnectListResponse<BuildLookupItem> = try await send(.builds(version: version, limit: 1))
        return response.data.first?.id
    }

    func fetchCrashSubmissions(appID: String, buildID: String?, limit: Int) async throws -> [BetaFeedbackCrashSubmission] {
        let response: AppStoreConnectListResponse<BetaFeedbackCrashSubmission> = try await send(
            .betaFeedbackCrashSubmissions(appID: appID, buildID: buildID, limit: limit)
        )
        return response.data
    }

    func fetchCrashLog(submissionID: String) async throws -> CrashLogResponse {
        try await withRetry {
            let request = try self.makeAuthenticatedRequest(for: .crashLog(submissionID: submissionID))
            let (data, response) = try await self.session.data(for: request)

            guard let httpResponse = response as? HTTPURLResponse else {
                throw AppStoreConnectClientError.invalidResponse
            }

            guard (200 ..< 300).contains(httpResponse.statusCode) else {
                throw AppStoreConnectClientError.invalidStatusCode(httpResponse.statusCode)
            }

            return try self.decoder.decode(CrashLogResponse.self, from: data)
        }
    }

    // MARK: - Private

    private func send<T: Codable & Hashable>(_ endpoint: AppStoreConnectEndpoint) async throws -> AppStoreConnectListResponse<T> {
        try await withRetry {
            let request = try self.makeAuthenticatedRequest(for: endpoint)
            let (data, response) = try await self.session.data(for: request)

            guard let httpResponse = response as? HTTPURLResponse else {
                throw AppStoreConnectClientError.invalidResponse
            }

            guard (200 ..< 300).contains(httpResponse.statusCode) else {
                throw AppStoreConnectClientError.invalidStatusCode(httpResponse.statusCode)
            }

            return try self.decoder.decode(AppStoreConnectListResponse<T>.self, from: data)
        }
    }

    /// Retries `operation` up to `maxRetries` times when a transient network error occurs.
    /// Non-transient errors (auth failures, 4xx, bad token) are thrown immediately.
    private func withRetry<T>(operation: () async throws -> T) async throws -> T {
        var lastError: Error?

        for attempt in 0 ..< Self.maxRetries {
            do {
                return try await operation()
            } catch let urlError as URLError where Self.retryableURLErrorCodes.contains(urlError.errorCode) {
                lastError = urlError
                if attempt < Self.maxRetries - 1 {
                    let delay = Self.retryDelay * Double(attempt + 1)
                    try await Task.sleep(nanoseconds: UInt64(delay * 1_000_000_000))
                }
            } catch {
                // Non-transient — propagate immediately without retrying
                throw error
            }
        }

        // All attempts exhausted — surface a clean timeout error
        throw AppStoreConnectClientError.requestTimedOut
    }

    private func makeAuthenticatedRequest(for endpoint: AppStoreConnectEndpoint) throws -> URLRequest {
        let token: String
        do {
            token = try jwtTokenProvider.token()
        } catch {
            throw AppStoreConnectClientError.jwtTokenProviderFailed(error.localizedDescription)
        }

        guard !token.isEmpty else {
            throw AppStoreConnectClientError.missingJWTToken
        }

        var request = URLRequest(url: endpoint.url(baseURL: baseURL))
        request.httpMethod = "GET"
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        return request
    }
}

// MARK: - JSON Decoder

private extension JSONDecoder {
    static var appStoreConnectDecoder: JSONDecoder {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .custom { decoder in
            let container = try decoder.singleValueContainer()
            let rawValue = try container.decode(String.self)

            if let date = AppStoreConnectDateFormatter.parse(rawValue) {
                return date
            }

            throw DecodingError.dataCorruptedError(
                in: container,
                debugDescription: "Invalid ISO-8601 date: \(rawValue)"
            )
        }
        return decoder
    }
}
