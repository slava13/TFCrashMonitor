import Foundation

enum StoredAppStoreConnectJWTTokenProviderError: Error, LocalizedError {
    case onboardingRequired

    var errorDescription: String? {
        switch self {
        case .onboardingRequired:
            return "Complete onboarding to configure App Store Connect credentials."
        }
    }
}

/// Loads credentials from the repository and delegates JWT signing to `AppStoreConnectJWTTokenProvider`.
///
/// Conforms to `JWTTokenProviding` so it can be injected into the API client without
/// the client knowing where credentials come from.
final class StoredAppStoreConnectJWTTokenProvider: JWTTokenProviding {
    private let credentialsRepository: AppStoreConnectCredentialsRepository

    init(credentialsRepository: AppStoreConnectCredentialsRepository) {
        self.credentialsRepository = credentialsRepository
    }

    func token() throws -> String {
        guard let credentials = credentialsRepository.load() else {
            throw StoredAppStoreConnectJWTTokenProviderError.onboardingRequired
        }

        let provider = AppStoreConnectJWTTokenProvider(
            configuration: AppStoreConnectJWTScriptConfiguration(
                keyID: credentials.keyID,
                issuerID: credentials.issuerID,
                privateKeyURL: credentials.privateKeyURL
            )
        )

        return try provider.token()
    }
}
