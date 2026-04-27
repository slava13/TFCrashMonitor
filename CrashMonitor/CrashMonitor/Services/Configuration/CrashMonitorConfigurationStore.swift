import Foundation

@MainActor
protocol CrashMonitorConfigurationRepository {
    func load() -> CrashMonitorConfiguration
    func save(_ configuration: CrashMonitorConfiguration)
}

@MainActor
final class UserDefaultsCrashMonitorConfigurationRepository: CrashMonitorConfigurationRepository {
    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    func load() -> CrashMonitorConfiguration {
        let defaultConfiguration = CrashMonitorConfiguration.default
        let storedAppID = Base64ObfuscatedValueCoder.decode(defaults.string(forKey: DefaultsKey.appID))

        return CrashMonitorConfiguration(
            appID: storedAppID ?? defaultConfiguration.appID,
            buildVersion: defaults.string(forKey: DefaultsKey.buildVersion) ?? defaultConfiguration.buildVersion,
            pollingIntervalMinutes: CrashMonitorConfiguration.normalizedPollingInterval(
                for: defaults.integer(forKey: DefaultsKey.pollingIntervalMinutes) == 0
                    ? defaultConfiguration.pollingIntervalMinutes
                    : defaults.integer(forKey: DefaultsKey.pollingIntervalMinutes)
            ),
            notificationsEnabled: defaults.object(forKey: DefaultsKey.notificationsEnabled) as? Bool ?? defaultConfiguration.notificationsEnabled,
            resolvedBuildID: defaults.string(forKey: DefaultsKey.resolvedBuildID)
        )
        .normalized()
    }

    func save(_ configuration: CrashMonitorConfiguration) {
        let normalizedConfiguration = configuration.normalized()

        defaults.set(Base64ObfuscatedValueCoder.encode(normalizedConfiguration.appID), forKey: DefaultsKey.appID)
        defaults.set(normalizedConfiguration.buildVersion, forKey: DefaultsKey.buildVersion)
        defaults.set(normalizedConfiguration.pollingIntervalMinutes, forKey: DefaultsKey.pollingIntervalMinutes)
        defaults.set(normalizedConfiguration.notificationsEnabled, forKey: DefaultsKey.notificationsEnabled)

        if let resolvedBuildID = normalizedConfiguration.resolvedBuildID {
            defaults.set(resolvedBuildID, forKey: DefaultsKey.resolvedBuildID)
        } else {
            defaults.removeObject(forKey: DefaultsKey.resolvedBuildID)
        }
    }

    private enum DefaultsKey {
        static let appID = "appStoreConnect.appID"
        static let buildVersion = "appStoreConnect.buildVersion"
        static let pollingIntervalMinutes = "appStoreConnect.pollingIntervalMinutes"
        static let notificationsEnabled = "appStoreConnect.notificationsEnabled"
        static let resolvedBuildID = "appStoreConnect.resolvedBuildID"
    }
}
