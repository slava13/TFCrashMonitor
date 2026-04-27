import Foundation

public enum JWTTokenFileBookmarkStoreError: Error, LocalizedError {
    case bookmarkCreationFailed
    case bookmarkResolutionFailed

    public var errorDescription: String? {
        switch self {
        case .bookmarkCreationFailed:
            return "Unable to create a bookmark for the selected JWT token file."
        case .bookmarkResolutionFailed:
            return "Unable to resolve the stored JWT token file bookmark."
        }
    }
}

public final class JWTTokenFileBookmarkStore {
    private let defaults: UserDefaults
    private let bookmarkKey = "com.crashmonitor.jwtTokenFileBookmark"

    public init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    public var isConfigured: Bool {
        defaults.data(forKey: bookmarkKey) != nil
    }

    public func saveSelectedURL(_ url: URL) throws {
        let bookmarkData = try url.bookmarkData(
            options: [.withSecurityScope],
            includingResourceValuesForKeys: nil,
            relativeTo: nil
        )

        defaults.set(bookmarkData, forKey: bookmarkKey)
    }

    public func clear() {
        defaults.removeObject(forKey: bookmarkKey)
    }

    public func resolveUsableURL() throws -> URL? {
        guard let bookmarkData = defaults.data(forKey: bookmarkKey) else {
            return nil
        }

        var isStale = false
        let resolvedURL = try URL(
            resolvingBookmarkData: bookmarkData,
            options: [.withSecurityScope],
            relativeTo: nil,
            bookmarkDataIsStale: &isStale
        )

        if isStale {
            try saveSelectedURL(resolvedURL)
        }

        return resolvedURL
    }

    public func withResolvedUsableURL<T>(_ body: (URL) throws -> T) throws -> T? {
        guard let url = try resolveUsableURL() else {
            return nil
        }

        let didStartAccessing = url.startAccessingSecurityScopedResource()
        defer {
            if didStartAccessing {
                url.stopAccessingSecurityScopedResource()
            }
        }

        return try body(url)
    }
}

public typealias JWTTokenFileStore = JWTTokenFileBookmarkStore
public typealias JWTTokenFileStoreError = JWTTokenFileBookmarkStoreError
