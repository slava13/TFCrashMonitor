import AppKit
import Foundation
import UniformTypeIdentifiers

@MainActor
protocol JWTTokenFileServicing {
    var isConfigured: Bool { get }
    func resolvedPath() throws -> String?
    func chooseTokenFile() throws -> String?
    func clearTokenFile()
    func revealTokenFileInFinder() throws
}

@MainActor
final class JWTTokenFileService: JWTTokenFileServicing {
    private let store: JWTTokenFileBookmarkStore

    init(store: JWTTokenFileBookmarkStore) {
        self.store = store
    }

    convenience init() {
        self.init(store: JWTTokenFileBookmarkStore())
    }

    var isConfigured: Bool {
        store.isConfigured
    }

    func resolvedPath() throws -> String? {
        try store.resolveUsableURL()?.path
    }

    func chooseTokenFile() throws -> String? {
        let panel = NSOpenPanel()
        panel.message = "Select the JWT token file that should be used for live App Store Connect requests."
        panel.prompt = "Use Token"
        panel.canChooseDirectories = false
        panel.canChooseFiles = true
        panel.allowsMultipleSelection = false
        panel.allowedContentTypes = Self.allowedTokenTypes

        NSApp.activate(ignoringOtherApps: true)

        guard panel.runModal() == .OK, let selectedURL = panel.url else {
            return nil
        }

        try store.saveSelectedURL(selectedURL)
        return try resolvedPath()
    }

    func clearTokenFile() {
        store.clear()
    }

    func revealTokenFileInFinder() throws {
        guard let tokenURL = try store.resolveUsableURL() else { return }
        NSWorkspace.shared.activateFileViewerSelecting([tokenURL])
    }

    private static let allowedTokenTypes: [UTType] = [
        UTType(filenameExtension: "jwt") ?? .data,
        UTType(filenameExtension: "p8") ?? .data,
        .data,
        .text
    ]
}
