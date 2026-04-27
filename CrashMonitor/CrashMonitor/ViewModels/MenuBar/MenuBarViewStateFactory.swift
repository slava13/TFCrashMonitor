import Foundation

@MainActor
struct MenuBarViewStateFactory {
    private let dataSourceLabel: String

    init(dataSourceLabel: String = "Mock transport") {
        self.dataSourceLabel = dataSourceLabel
    }

    func make(session: CrashMonitorSession, newCrashIDs: Set<String> = []) -> MenuBarViewState {
        MenuBarViewState(
            header: MenuBarHeaderViewState(
                title: "Crash Monitor",
                configurationSummary: session.configuration.configurationSummary,
                dataSourceLabel: dataSourceLabel,
                crashCountSummary: session.isOnboardingRequired
                    ? "Setup required"
                    : "\(session.snapshot?.crashes.count ?? 0) of \(CrashMonitorConstants.crashFetchLimit) shown",
                statusText: headerStatusText(for: session),
                isRefreshing: session.isRefreshing
            ),
            errorBanner: errorBannerState(for: session.errorMessage),
            tabs: .default,
            content: contentState(for: session, newCrashIDs: newCrashIDs),
            buildFilter: buildFilterState(for: session),
            footer: MenuBarFooterViewState(
                resolvedBuildSummary: resolvedBuildSummary(for: session)
            )
        )
    }

    private func errorBannerState(for errorMessage: String?) -> BannerViewState? {
        errorMessage.map {
            BannerViewState(title: "Refresh failed", message: $0, style: .error)
        }
    }

    private func contentState(for session: CrashMonitorSession, newCrashIDs: Set<String>) -> MenuBarContentViewState {
        if session.isOnboardingRequired {
            return .empty(
                title: "Finish setup to start monitoring",
                message: "Complete onboarding or open Preferences to provide your App Store Connect credentials."
            )
        }

        if session.isRefreshing, session.snapshot == nil {
            return .loading(session.statusMessage)
        }

        guard let snapshot = session.snapshot, !snapshot.crashes.isEmpty else {
            return .empty(
                title: "No crash reports loaded",
                message: "Refresh the live App Store Connect feed or adjust the app/build configuration in Preferences."
            )
        }

        return .list(snapshot.crashes.map { crash in
            CrashReportRowViewState(report: crash, isNew: newCrashIDs.contains(crash.id))
        })
    }

    private func headerStatusText(for session: CrashMonitorSession) -> String {
        if session.isOnboardingRequired {
            return "Setup required"
        }

        if let lastRefreshDate = session.snapshot?.lastRefreshDate {
            return "Updated \(lastRefreshDate.formatted(date: .abbreviated, time: .shortened))"
        }

        return session.statusMessage
    }

    private func buildFilterState(for session: CrashMonitorSession) -> MenuBarBuildFilterViewState {
        let normalizedConfiguration = session.configuration.normalized()
        let currentFilterSummary = normalizedConfiguration.sanitizedBuildVersion.isEmpty
            ? "Showing crash submissions for all builds."
            : "Filtering crash submissions for build \(normalizedConfiguration.sanitizedBuildVersion)."
        let helperText: String

        if session.isOnboardingRequired {
            helperText = "Complete onboarding first, then enter a build version such as 1012470 to resolve its build ID and filter the crash feed."
        } else {
            helperText = "Enter a build version such as 1012470. Crash Monitor resolves the build ID first, then requests crashes filtered to that build."
        }

        return MenuBarBuildFilterViewState(
            title: "Build Filter",
            message: "Limit the crash feed to a single App Store Connect build version.",
            appIDText: normalizedConfiguration.sanitizedAppID.isEmpty
                ? "App ID not configured yet"
                : normalizedConfiguration.sanitizedAppID,
            currentFilterSummary: currentFilterSummary,
            resolvedBuildSummary: resolvedBuildSummary(for: session),
            helperText: helperText,
            placeholder: CrashMonitorConstants.buildVersionPlaceholder,
            primaryActionTitle: "Apply Filter",
            clearActionTitle: "Show All Builds",
            isInputEnabled: !session.isOnboardingRequired && !normalizedConfiguration.sanitizedAppID.isEmpty,
            canClearFilter: !normalizedConfiguration.sanitizedBuildVersion.isEmpty
        )
    }

    private func resolvedBuildSummary(for session: CrashMonitorSession) -> String {
        if session.isOnboardingRequired {
            return "Credentials not configured"
        }

        if let resolvedBuildID = session.snapshot?.resolvedBuildID ?? session.configuration.resolvedBuildID {
            return "Resolved build ID: \(resolvedBuildID)"
        }

        return session.configuration.normalized().sanitizedBuildVersion.isEmpty
            ? "Build filter disabled"
            : "Build ID not resolved yet"
    }
}
