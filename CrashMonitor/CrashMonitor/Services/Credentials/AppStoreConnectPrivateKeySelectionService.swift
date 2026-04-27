import AppKit
import Foundation
import UniformTypeIdentifiers

@MainActor
protocol AppStoreConnectPrivateKeySelecting {
    func choosePrivateKeyPath() -> String?
}

@MainActor
final class AppStoreConnectPrivateKeySelectionService: AppStoreConnectPrivateKeySelecting {
    func choosePrivateKeyPath() -> String? {
        let panel = NSOpenPanel()
        panel.message = "Select the App Store Connect private key (.p8) used to sign JWT tokens."
        panel.prompt = "Use Private Key"
        panel.canChooseDirectories = false
        panel.canChooseFiles = true
        panel.allowsMultipleSelection = false
        panel.allowedContentTypes = Self.allowedContentTypes

        NSApp.activate(ignoringOtherApps: true)

        guard panel.runModal() == .OK, let selectedURL = panel.url else {
            return nil
        }

        return selectedURL.path
    }

    private static let allowedContentTypes: [UTType] = [
        UTType(filenameExtension: "p8") ?? .data,
        .data,
    ]
}
