import Foundation

protocol AppStoreConnectCredentialsRepository {
    var hasCompletedOnboarding: Bool { get }
    var needsOnboarding: Bool { get }

    func load() -> AppStoreConnectCredentials?
    func save(_ credentials: AppStoreConnectCredentials)
    func clear()
}

final class UserDefaultsAppStoreConnectCredentialsRepository: AppStoreConnectCredentialsRepository {
    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    var hasCompletedOnboarding: Bool {
        defaults.bool(forKey: DefaultsKey.hasCompletedOnboarding)
    }

    var needsOnboarding: Bool {
        !hasCompletedOnboarding || load() == nil
    }

    func load() -> AppStoreConnectCredentials? {
        guard
            let keyID = Base64ObfuscatedValueCoder.decode(defaults.string(forKey: DefaultsKey.keyID)),
            let issuerID = Base64ObfuscatedValueCoder.decode(defaults.string(forKey: DefaultsKey.issuerID)),
            let privateKeyPath = Base64ObfuscatedValueCoder.decode(defaults.string(forKey: DefaultsKey.privateKeyPath))
        else {
            return nil
        }

        let credentials = AppStoreConnectCredentials(
            keyID: keyID,
            issuerID: issuerID,
            privateKeyPath: privateKeyPath
        )
        .normalized()

        return credentials.isComplete ? credentials : nil
    }

    func save(_ credentials: AppStoreConnectCredentials) {
        let normalizedCredentials = credentials.normalized()

        defaults.set(Base64ObfuscatedValueCoder.encode(normalizedCredentials.keyID), forKey: DefaultsKey.keyID)
        defaults.set(Base64ObfuscatedValueCoder.encode(normalizedCredentials.issuerID), forKey: DefaultsKey.issuerID)
        defaults.set(Base64ObfuscatedValueCoder.encode(normalizedCredentials.privateKeyPath), forKey: DefaultsKey.privateKeyPath)
        defaults.set(true, forKey: DefaultsKey.hasCompletedOnboarding)
    }

    func clear() {
        defaults.removeObject(forKey: DefaultsKey.keyID)
        defaults.removeObject(forKey: DefaultsKey.issuerID)
        defaults.removeObject(forKey: DefaultsKey.privateKeyPath)
        defaults.removeObject(forKey: DefaultsKey.hasCompletedOnboarding)
    }

    private enum DefaultsKey {
        static let keyID = "appStoreConnect.credentials.keyID"
        static let issuerID = "appStoreConnect.credentials.issuerID"
        static let privateKeyPath = "appStoreConnect.credentials.privateKeyPath"
        static let hasCompletedOnboarding = "appStoreConnect.credentials.hasCompletedOnboarding"
    }
}
