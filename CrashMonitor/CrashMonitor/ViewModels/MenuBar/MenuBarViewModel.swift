import Observation

@MainActor
@Observable
final class MenuBarViewModel {
    // MARK: - Action

    enum Action: Sendable {
        case refreshRequested
        case buildFilterApplyRequested(buildVersion: String)
        case buildFilterClearRequested
        case downloadCrashLogRequested(submissionID: String)
        case crashesMarkedAsSeen
    }

    // MARK: - Published State

    var selectedTab: MenuBarTab
    var buildVersionDraft: String
    var viewState: MenuBarViewState
    var downloadingCrashLogID: String?
    /// Number of new crash reports the user has not yet seen in the popover.
    /// Drives the red badge on the menu bar icon.
    var unseenCrashCount: Int = 0
    /// IDs of crashes that arrived since the popover was last opened.
    /// Used to show the "new" badge on individual tiles.
    var newCrashIDs: Set<String> = []

    // MARK: - Action Stream

    let actions: AsyncStream<Action>
    private let actionContinuation: AsyncStream<Action>.Continuation

    // MARK: - Unseen Count Stream

    /// Emits the current unseen crash count every time it changes.
    /// Consumed by the menu bar label view via `.task` to reliably drive badge updates,
    /// bypassing @Observable's unreliable invalidation in MenuBarExtra label contexts.
    let unseenCountUpdates: AsyncStream<Int>
    private let unseenCountContinuation: AsyncStream<Int>.Continuation

    // MARK: - Init

    init(configuration: CrashMonitorConfiguration, viewState: MenuBarViewState) {
        selectedTab = .crashFeed
        buildVersionDraft = configuration.buildVersion
        self.viewState = viewState

        var actionCont: AsyncStream<Action>.Continuation!
        actions = AsyncStream { actionCont = $0 }
        actionContinuation = actionCont

        var unseenCont: AsyncStream<Int>.Continuation!
        unseenCountUpdates = AsyncStream(bufferingPolicy: .bufferingNewest(1)) { unseenCont = $0 }
        unseenCountContinuation = unseenCont
        unseenCountContinuation.yield(unseenCrashCount)
    }

    // MARK: - State Updates

    func render(_ viewState: MenuBarViewState) {
        self.viewState = viewState
    }

    func syncDrafts(with configuration: CrashMonitorConfiguration) {
        buildVersionDraft = configuration.buildVersion
    }

    // MARK: - User Intents

    func refresh() {
        actionContinuation.yield(.refreshRequested)
    }

    func applyBuildFilter() {
        actionContinuation.yield(.buildFilterApplyRequested(buildVersion: buildVersionDraft))
    }

    func clearBuildFilter() {
        buildVersionDraft = ""
        actionContinuation.yield(.buildFilterClearRequested)
    }

    func downloadCrashLog(submissionID: String) {
        actionContinuation.yield(.downloadCrashLogRequested(submissionID: submissionID))
    }

    // MARK: - Unread Badge

    /// Called by the coordinator when a poll finds new crashes the user hasn't opened yet.
    func addUnseenCrashes(_ crashes: [CrashReport]) {
        guard !crashes.isEmpty else { return }
        unseenCrashCount += crashes.count
        crashes.forEach { newCrashIDs.insert($0.id) }
        unseenCountContinuation.yield(unseenCrashCount)
    }

    /// Increments every time the popover becomes key.
    /// Views observe this to reset their local expanded state on each open.
    var popoverSessionID: Int = 0

    /// IDs that were displayed as "new" during the last popover session.
    /// On the next open, only these specific IDs are removed from newCrashIDs —
    /// any IDs added by polls after the last open are preserved.
    private var crashIDsToExpireOnNextOpen: Set<String> = []
    private var hasMarkedCurrentPopoverSessionAsSeen = false

    /// Called when the popover opens.
    /// - Expires only the tile badges the user already saw last session.
    /// - Clears the menu-bar red dot immediately.
    /// - Any crashes that arrived since the last open keep their badge.
    func markCrashesAsSeen() {
        guard !hasMarkedCurrentPopoverSessionAsSeen else { return }
        hasMarkedCurrentPopoverSessionAsSeen = true
        popoverSessionID += 1

        // Remove only the IDs that were visible during the previous session.
        // Crashes that arrived between sessions remain in newCrashIDs and stay badged.
        if !crashIDsToExpireOnNextOpen.isEmpty {
            newCrashIDs.subtract(crashIDsToExpireOnNextOpen)
            crashIDsToExpireOnNextOpen = []
            actionContinuation.yield(.crashesMarkedAsSeen)
        }

        // Clear the menu-bar red dot.
        guard unseenCrashCount > 0 else { return }
        unseenCrashCount = 0
        unseenCountContinuation.yield(0)
        // Snapshot which IDs are being shown this session — expire them on the next open.
        crashIDsToExpireOnNextOpen = newCrashIDs
    }

    func markPopoverClosed() {
        hasMarkedCurrentPopoverSessionAsSeen = false
    }
}
