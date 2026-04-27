import AppKit
import Foundation
import SwiftUI

/// Manages the onboarding window lifecycle, input validation, and credential persistence.
///
/// Extracted from `CrashMonitorAppCoordinator` to satisfy the Single Responsibility Principle:
/// the main coordinator orchestrates the overall app, while this coordinator owns the
/// onboarding-specific presentation and validation logic.
@MainActor
final class OnboardingFlowCoordinator: NSObject {

    // MARK: - Completion

    /// Called when onboarding finishes successfully with a validated configuration and credentials.
    var onCompleted: ((CrashMonitorConfiguration, AppStoreConnectCredentials) -> Void)?

    /// Called when the onboarding window is dismissed without completing.
    var onDismissed: (() -> Void)?

    // MARK: - Dependencies

    private let viewModel: OnboardingViewModel
    private let credentialsRepository: AppStoreConnectCredentialsRepository
    private let privateKeySelectionService: AppStoreConnectPrivateKeySelecting
    private let notificationManager: CrashNotificationManaging
    private let viewStateFactory: OnboardingViewStateFactory
    private let fileExistenceChecker: FileExistenceChecking

    // MARK: - State

    private(set) var mode: OnboardingPresentationMode
    private var errorMessage: String?
    private var isSaving = false
    private var window: NSWindow?
    private var actionObservationTask: Task<Void, Never>?
    /// Set to `true` immediately before a programmatic `dismiss()` so that
    /// `windowWillClose` can tell the difference between our own close and
    /// the user clicking the red × button.
    private var isDismissingProgrammatically = false

    // MARK: - Init

    init(
        viewModel: OnboardingViewModel,
        credentialsRepository: AppStoreConnectCredentialsRepository,
        privateKeySelectionService: AppStoreConnectPrivateKeySelecting,
        notificationManager: CrashNotificationManaging,
        viewStateFactory: OnboardingViewStateFactory,
        fileExistenceChecker: FileExistenceChecking? = nil,
        initialMode: OnboardingPresentationMode = .firstLaunch
    ) {
        self.viewModel = viewModel
        self.credentialsRepository = credentialsRepository
        self.privateKeySelectionService = privateKeySelectionService
        self.notificationManager = notificationManager
        self.viewStateFactory = viewStateFactory
        self.fileExistenceChecker = fileExistenceChecker ?? DefaultFileExistenceChecker()
        self.mode = initialMode
        super.init()

        observeActions()
    }

    deinit {
        actionObservationTask?.cancel()
    }

    // MARK: - Presentation

    func present(mode: OnboardingPresentationMode, appID: String) {
        self.mode = mode
        errorMessage = nil

        // Editing mode skips the welcome screen and lands on credentials directly.
        viewModel.currentStep = mode == .editing ? .credentials : .welcome

        viewModel.applyDrafts(appID: appID, credentials: credentialsRepository.load())
        renderViewState()

        let isNewWindow = window == nil
        if window == nil {
            window = makeWindow()
        }

        if isNewWindow {
            window?.alphaValue = 0
        }

        NSApp.activate(ignoringOtherApps: true)
        window?.makeKeyAndOrderFront(nil)

        guard isNewWindow else { return }

        // Let SwiftUI finish the first layout pass while the window is hidden,
        // then center and reveal it so launch does not show a visible jump.
        DispatchQueue.main.async { [weak self] in
            guard let window = self?.window else { return }
            window.center()
            window.alphaValue = 1
        }
    }

    func dismiss() {
        isDismissingProgrammatically = true
        window?.orderOut(nil)
        window?.close()   // windowWillClose fires synchronously here
        window = nil
        isDismissingProgrammatically = false
    }

    func renderViewState() {
        viewModel.render(
            viewStateFactory.make(
                mode: mode,
                appID: viewModel.appIDDraft,
                keyID: viewModel.keyIDDraft,
                issuerID: viewModel.issuerIDDraft,
                privateKeyPath: viewModel.privateKeyPathDraft,
                errorMessage: errorMessage,
                isSaving: isSaving
            )
        )
    }

    // MARK: - Action Observation

    private func observeActions() {
        actionObservationTask = Task { [weak self] in
            guard let self else { return }
            for await action in viewModel.actions {
                guard !Task.isCancelled else { break }
                self.handle(action)
            }
        }
    }

    private func handle(_ action: OnboardingViewModel.Action) {
        switch action {
        case .choosePrivateKeyRequested:
            choosePrivateKey()
        case let .completeOnboarding(appID, keyID, issuerID, privateKeyPath):
            completeOnboarding(appID: appID, keyID: keyID, issuerID: issuerID, privateKeyPath: privateKeyPath)
        }
    }

    // MARK: - Private Key Selection

    private func choosePrivateKey() {
        guard let path = privateKeySelectionService.choosePrivateKeyPath() else { return }
        viewModel.privateKeyPathDraft = path
        errorMessage = nil
        renderViewState()
    }

    // MARK: - Completion Validation

    private func completeOnboarding(appID: String, keyID: String, issuerID: String, privateKeyPath: String) {
        let normalizedAppID = appID.trimmingCharacters(in: .whitespacesAndNewlines)
        let credentials = AppStoreConnectCredentials(
            keyID: keyID,
            issuerID: issuerID,
            privateKeyPath: privateKeyPath
        ).normalized()

        guard !normalizedAppID.isEmpty else {
            errorMessage = "Default App ID is required."
            renderViewState()
            return
        }

        guard credentials.isComplete else {
            errorMessage = "Key ID, Issuer ID, and private key path are all required."
            renderViewState()
            return
        }

        guard fileExistenceChecker.fileExists(atPath: credentials.privateKeyPath) else {
            errorMessage = "The selected private key file no longer exists."
            renderViewState()
            return
        }

        isSaving = true
        errorMessage = nil
        renderViewState()

        let shouldRequestNotificationPermission = mode == .firstLaunch
        credentialsRepository.save(credentials)

        var updatedConfiguration = CrashMonitorConfiguration.default
        updatedConfiguration.appID = normalizedAppID
        updatedConfiguration.resolvedBuildID = nil
        updatedConfiguration = updatedConfiguration.normalized()

        let config = updatedConfiguration
        let creds  = credentials

        Task { @MainActor [weak self] in
            guard let self else { return }

            var completedConfiguration = config
            if shouldRequestNotificationPermission {
                let notificationsAuthorized = await notificationManager.requestAuthorizationIfNeeded()
                completedConfiguration.notificationsEnabled = notificationsAuthorized
            }

            mode = .editing
            isSaving = false
            renderViewState()

            // Show the launch animation, then dismiss after it plays.
            viewModel.currentStep = .launching

            try? await Task.sleep(nanoseconds: 2_400_000_000)
            // Start the menu bar app BEFORE closing the window so there is
            // always an active UI element — closing first leaves the app
            // briefly with no windows and no status item, which causes
            // macOS to terminate the process.
            onCompleted?(completedConfiguration, creds)
            dismiss()
        }
    }

    // MARK: - Window Factory

    private func makeWindow() -> NSWindow {
        let nsWindow = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 960, height: 640),
            styleMask: [.titled, .closable, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )
        nsWindow.contentViewController = NSHostingController(
            rootView: OnboardingView()
                .environment(viewModel)
        )
        nsWindow.title = "Crash Monitor Setup"
        nsWindow.titleVisibility = .hidden
        nsWindow.titlebarAppearsTransparent = true
        nsWindow.isMovableByWindowBackground = true
        nsWindow.isReleasedWhenClosed = false
        nsWindow.isRestorable = false
        nsWindow.delegate = self
        return nsWindow
    }
}

// MARK: - NSWindowDelegate

extension OnboardingFlowCoordinator: NSWindowDelegate {
    func windowWillClose(_: Notification) {
        window = nil

        guard !isDismissingProgrammatically else {
            // Closed by our own dismiss() call (e.g. after the launch animation).
            // Just notify the app coordinator — do NOT terminate.
            onDismissed?()
            return
        }

        // User clicked the red × button.
        // In editing mode the app is already running — treat it as a normal dismiss.
        // In first-launch mode there is nothing else to show, so quit cleanly.
        if mode == .firstLaunch {
            NSApp.terminate(nil)
        } else {
            onDismissed?()
        }
    }
}

// MARK: - File Existence Checking Protocol

/// Abstraction over `FileManager.fileExists(atPath:)` for testability.
protocol FileExistenceChecking: Sendable {
    func fileExists(atPath path: String) -> Bool
}

struct DefaultFileExistenceChecker: FileExistenceChecking {
    func fileExists(atPath path: String) -> Bool {
        FileManager.default.fileExists(atPath: path)
    }
}
