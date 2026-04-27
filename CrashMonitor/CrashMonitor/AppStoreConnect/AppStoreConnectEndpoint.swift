import Foundation

enum AppStoreConnectEndpoint: Hashable {
    case builds(version: String, limit: Int? = nil)
    case betaFeedbackCrashSubmissions(appID: String, buildID: String? = nil, limit: Int? = nil)
    case crashLog(submissionID: String)

    private static let apiBaseURL = URL(string: "https://api.appstoreconnect.apple.com")!

    var path: String {
        switch self {
        case .builds:
            return "/v1/builds"
        case let .betaFeedbackCrashSubmissions(appID, _, _):
            return "/v1/apps/\(appID.urlPathEncoded)/betaFeedbackCrashSubmissions"
        case let .crashLog(submissionID):
            return "/v1/betaFeedbackCrashSubmissions/\(submissionID.urlPathEncoded)/crashLog"
        }
    }

    func url(baseURL: URL = Self.apiBaseURL) -> URL {
        var components = URLComponents(url: baseURL, resolvingAgainstBaseURL: false)!
        components.path = path

        let queryItems = queryItems
        if !queryItems.isEmpty {
            components.queryItems = queryItems
        }

        return components.url!
    }

    var queryItems: [URLQueryItem] {
        var items: [URLQueryItem]

        switch self {
        case let .builds(version, _):
            items = [URLQueryItem(name: "filter[version]", value: version)]
        case let .betaFeedbackCrashSubmissions(_, buildID, _):
            items = buildID.map { [URLQueryItem(name: "filter[build]", value: $0)] } ?? []
        case .crashLog:
            items = []
        }

        if let limit {
            items.append(URLQueryItem(name: "limit", value: String(limit)))
        }

        return items
    }

    var limit: Int? {
        switch self {
        case let .builds(_, limit), let .betaFeedbackCrashSubmissions(_, _, limit):
            return limit
        case .crashLog:
            return nil
        }
    }
}

private extension String {
    var urlPathEncoded: String {
        addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? self
    }
}
