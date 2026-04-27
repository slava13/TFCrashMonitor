import Foundation

extension CrashMonitorConfiguration {
    var configurationSummary: String {
        let normalizedConfiguration = normalized()
        if normalizedConfiguration.sanitizedBuildVersion.isEmpty {
            return "App \(normalizedConfiguration.sanitizedAppID) - all builds"
        }

        return "App \(normalizedConfiguration.sanitizedAppID) - build \(normalizedConfiguration.sanitizedBuildVersion)"
    }

    var resolvedBuildSummary: String {
        let normalizedConfiguration = normalized()
        if let resolvedBuildID = normalizedConfiguration.resolvedBuildID {
            return "Resolved build ID: \(resolvedBuildID)"
        }

        return normalizedConfiguration.sanitizedBuildVersion.isEmpty
            ? "Build filter disabled"
            : "Build ID not resolved yet"
    }
}
