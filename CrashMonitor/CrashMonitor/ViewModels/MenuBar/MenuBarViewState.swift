import Foundation

struct MenuBarViewState {
    let header: MenuBarHeaderViewState
    let errorBanner: BannerViewState?
    let tabs: MenuBarTabBarViewState
    let content: MenuBarContentViewState
    let buildFilter: MenuBarBuildFilterViewState
    let footer: MenuBarFooterViewState

    static func initial(
        configuration: CrashMonitorConfiguration,
        dataSourceLabel: String = "Mock transport",
        isOnboardingRequired: Bool = false
    ) -> MenuBarViewState {
        MenuBarViewState(
            header: MenuBarHeaderViewState(
                title: "Crash Monitor",
                configurationSummary: configuration.configurationSummary,
                dataSourceLabel: dataSourceLabel,
                crashCountSummary: isOnboardingRequired ? "Setup required" : "0 of \(CrashMonitorConstants.crashFetchLimit) shown",
                statusText: isOnboardingRequired ? "Complete onboarding to start monitoring." : "Waiting for the first refresh.",
                isRefreshing: false
            ),
            errorBanner: nil,
            tabs: MenuBarTabBarViewState.default,
            content: .loading("Waiting for the first refresh."),
            buildFilter: MenuBarBuildFilterViewState.initial(configuration: configuration),
            footer: MenuBarFooterViewState(resolvedBuildSummary: configuration.resolvedBuildSummary)
        )
    }
}

enum MenuBarTab: String, CaseIterable, Hashable, Identifiable {
    case crashFeed
    case buildFilter

    var id: Self { self }
}

struct MenuBarTabBarViewState {
    let items: [MenuBarTabItemViewState]

    static let `default` = MenuBarTabBarViewState(
        items: [
            MenuBarTabItemViewState(id: .crashFeed, title: "Crashes"),
            MenuBarTabItemViewState(id: .buildFilter, title: "Build")
        ]
    )
}

struct MenuBarTabItemViewState: Identifiable, Hashable {
    let id: MenuBarTab
    let title: String
}

struct MenuBarHeaderViewState {
    let title: String
    let configurationSummary: String
    let dataSourceLabel: String
    let crashCountSummary: String
    let statusText: String
    let isRefreshing: Bool
}

enum MenuBarContentViewState {
    case loading(String)
    case empty(title: String, message: String)
    case list([CrashReportRowViewState])
}

struct MenuBarBuildFilterViewState {
    let title: String
    let message: String
    let appIDText: String
    let currentFilterSummary: String
    let resolvedBuildSummary: String
    let helperText: String
    let placeholder: String
    let primaryActionTitle: String
    let clearActionTitle: String
    let isInputEnabled: Bool
    let canClearFilter: Bool

    static func initial(configuration: CrashMonitorConfiguration) -> MenuBarBuildFilterViewState {
        let normalizedConfiguration = configuration.normalized()

        return MenuBarBuildFilterViewState(
            title: "Build Filter",
            message: "Limit the crash feed to a single build version.",
            appIDText: normalizedConfiguration.sanitizedAppID.isEmpty
                ? "App ID not configured yet"
                : normalizedConfiguration.sanitizedAppID,
            currentFilterSummary: normalizedConfiguration.sanitizedBuildVersion.isEmpty
                ? "Showing crash submissions for all builds."
                : "Filtering crash submissions for build \(normalizedConfiguration.sanitizedBuildVersion).",
            resolvedBuildSummary: normalizedConfiguration.resolvedBuildSummary,
            helperText: "Enter a build version such as 1012470. Crash Monitor resolves the build ID first, then requests crashes filtered to that build.",
            placeholder: CrashMonitorConstants.buildVersionPlaceholder,
            primaryActionTitle: "Apply Filter",
            clearActionTitle: "Show All Builds",
            isInputEnabled: !normalizedConfiguration.sanitizedAppID.isEmpty,
            canClearFilter: !normalizedConfiguration.sanitizedBuildVersion.isEmpty
        )
    }
}

struct CrashReportRowViewState: Identifiable, Hashable {
    let id: String
    let email: String
    let createdDateText: String
    let deviceModel: String
    let osVersion: String
    let comment: String?
    /// True when this crash arrived since the last time the popover was opened.
    let isNew: Bool
    /// ISO-style key used to group rows by calendar day, e.g. "2024-04-12".
    let dayKey: String
    /// Human-readable label shown in the date separator, e.g. "Today", "Yesterday", "Apr 12".
    let dayLabel: String

    init(report: CrashReport, isNew: Bool = false) {
        id = report.id
        email = report.email
        createdDateText = Self.createdDateText(from: report.createdDate)
        deviceModel = report.deviceModel
        osVersion = report.osVersion
        comment = report.comment
        self.isNew = isNew
        dayKey  = Self.dayKey(from: report.createdDate)
        dayLabel = Self.dayLabel(from: report.createdDate)
    }

    private static func createdDateText(from date: Date?) -> String {
        guard let date else { return "Unknown date" }
        return AppStoreConnectDateFormatter.display.string(from: date)
    }

    private static func dayKey(from date: Date?) -> String {
        guard let date else { return "unknown" }
        return ISO8601DateFormatter.dayKey.string(from: date)
    }

    private static func dayLabel(from date: Date?) -> String {
        guard let date else { return "Unknown date" }
        let cal = Calendar.current
        if cal.isDateInToday(date)     { return "Today" }
        if cal.isDateInYesterday(date) { return "Yesterday" }
        return date.formatted(.dateTime.month(.abbreviated).day())
    }
}

private extension ISO8601DateFormatter {
    static let dayKey: ISO8601DateFormatter = {
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withFullDate, .withDashSeparatorInDate]
        f.timeZone = .current
        return f
    }()
}

struct BannerViewState {
    enum Style {
        case warning
        case error
    }

    let title: String
    let message: String
    let style: Style
}

struct MenuBarFooterViewState {
    let resolvedBuildSummary: String
}
