import Foundation

@MainActor
protocol CrashPollingScheduling {
    func start(intervalMinutes: Int, action: @escaping @Sendable () async -> Void)
    func stop()
}

/// Periodically executes an async action at a configurable interval.
///
/// Uses structured concurrency with `Task.sleep(for:)` and `Duration` instead
/// of the raw nanosecond API for clarity and correctness.
@MainActor
final class CrashPollingScheduler: CrashPollingScheduling {
    private var task: Task<Void, Never>?

    func start(intervalMinutes: Int, action: @escaping @Sendable () async -> Void) {
        stop()

        let normalizedMinutes = CrashMonitorConfiguration.normalizedPollingInterval(for: intervalMinutes)
        let interval: Duration = .seconds(normalizedMinutes * 60)

        task = Task {
            await action()

            while !Task.isCancelled {
                try? await Task.sleep(for: interval)

                guard !Task.isCancelled else { break }

                await action()
            }
        }
    }

    func stop() {
        task?.cancel()
        task = nil
    }

    deinit {
        task?.cancel()
    }
}
