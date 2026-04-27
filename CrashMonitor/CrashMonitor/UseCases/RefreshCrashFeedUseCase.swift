import Foundation

struct RefreshCrashFeedResult {
    let configuration: CrashMonitorConfiguration
    let snapshot: CrashMonitorSnapshot
}

@MainActor
protocol RefreshCrashFeedUseCase {
    func execute(configuration: CrashMonitorConfiguration) async throws -> RefreshCrashFeedResult
}

@MainActor
final class DefaultRefreshCrashFeedUseCase: RefreshCrashFeedUseCase {
    private let monitoringService: CrashMonitoringServicing
    private let configurationRepository: CrashMonitorConfigurationRepository

    init(
        monitoringService: CrashMonitoringServicing,
        configurationRepository: CrashMonitorConfigurationRepository
    ) {
        self.monitoringService = monitoringService
        self.configurationRepository = configurationRepository
    }

    func execute(configuration: CrashMonitorConfiguration) async throws -> RefreshCrashFeedResult {
        let snapshot = try await monitoringService.refresh(using: configuration)

        var updatedConfiguration = configuration.normalized()
        updatedConfiguration.resolvedBuildID = snapshot.resolvedBuildID
        configurationRepository.save(updatedConfiguration)

        return RefreshCrashFeedResult(
            configuration: updatedConfiguration,
            snapshot: snapshot
        )
    }
}
