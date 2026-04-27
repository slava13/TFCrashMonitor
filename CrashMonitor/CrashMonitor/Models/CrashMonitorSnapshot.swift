import Foundation

struct CrashMonitorSnapshot: Equatable {
    let crashes: [CrashReport]
    let resolvedBuildID: String?
    let lastRefreshDate: Date
    let newCrashes: [CrashReport]
}
