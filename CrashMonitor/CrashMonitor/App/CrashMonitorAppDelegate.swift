import AppKit
import Foundation

final class CrashMonitorAppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_: Notification) {
        guard !ProcessInfo.processInfo.isRunningUnitTests else { return }

        let coordinator = CrashMonitorAppCompositionRoot.shared.coordinator
        if coordinator.launchesInForegroundSetupMode {
            NSApp.setActivationPolicy(.regular)
        } else {
            NSApp.setActivationPolicy(.accessory)
        }

        coordinator.handleApplicationLaunch()
    }

    func applicationShouldHandleReopen(_: NSApplication, hasVisibleWindows: Bool) -> Bool {
        guard !hasVisibleWindows else { return false }

        CrashMonitorAppCompositionRoot.shared.coordinator.handleApplicationReopen()
        return true
    }
    
    func applicationShouldTerminateAfterLastWindowClosed(_: NSApplication) -> Bool {
        // This is a menu bar app — it lives in the status bar, not in windows.
        // Returning true here terminates the process the moment the onboarding
        // or preferences window closes, before the status item is ever shown.
        false
    }
}

private extension ProcessInfo {
    var isRunningUnitTests: Bool {
        environment["XCTestConfigurationFilePath"] != nil
    }
}
