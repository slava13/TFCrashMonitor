//
//  CrashMonitorApp.swift
//  CrashMonitor
//
//  Created by Iaroslav on 25/03/2026.
//

import AppKit
import SwiftUI

@main
struct CrashMonitorApp: App {
    @NSApplicationDelegateAdaptor(CrashMonitorAppDelegate.self) private var appDelegate

    private let compositionRoot = CrashMonitorAppCompositionRoot.shared

    var body: some Scene {
        MenuBarExtra {
            MenuBarView()
                .environment(compositionRoot.menuBarViewModel)
        } label: {
            CrashMonitorMenuBarLabel()
                .environment(compositionRoot.menuBarViewModel)
        }
        .menuBarExtraStyle(.window)

        Settings {
            PreferencesView()
                .environment(compositionRoot.preferencesViewModel)
        }
    }
}

// MARK: - Menu Bar Icon

/// Shows the app icon with a red dot badge when there are unread crash reports.
///
/// Uses a `@State` var driven by `viewModel.unseenCountUpdates` (an `AsyncStream<Int>`)
/// rather than `@Observable` property access. `MenuBarExtra` label views sit in a special
/// rendering context where `@Observable`'s automatic invalidation is unreliable;
/// consuming an explicit stream via `.task` is guaranteed to trigger `@State` updates.
private struct CrashMonitorMenuBarLabel: View {
    @Environment(MenuBarViewModel.self) private var viewModel
    @State private var unseenCount: Int = 0

    var body: some View {
        Image(nsImage: unseenCount > 0 ? MenuBarIconImageFactory.unreadImage : MenuBarIconImageFactory.normalImage)
        .task {
            unseenCount = viewModel.unseenCrashCount
            for await count in viewModel.unseenCountUpdates {
                unseenCount = count
            }
        }
    }
}

private enum MenuBarIconImageFactory {
    private static let size = NSSize(width: 18, height: 18)
    private static let symbolRect = NSRect(x: 0, y: 0, width: 18, height: 18)
    private static let badgeRect = NSRect(x: 11, y: 11, width: 6, height: 6)

    static let normalImage = makeBaseImage()
    static let unreadImage = makeUnreadImage()

    private static let symbolImage: NSImage = {
        let image = NSImage(
            systemSymbolName: "waveform.path.ecg.rectangle",
            accessibilityDescription: "Crash Monitor"
        )?.withSymbolConfiguration(.init(pointSize: 15, weight: .regular)) ?? NSImage()
        image.isTemplate = true
        return image
    }()

    private static func makeBaseImage() -> NSImage {
        let image = NSImage(size: size)
        image.lockFocus()
        defer { image.unlockFocus() }

        symbolImage.draw(in: symbolRect, from: .zero, operation: .sourceOver, fraction: 1)
        if let context = NSGraphicsContext.current?.cgContext {
            context.setBlendMode(.sourceIn)
            context.setFillColor(NSColor.white.cgColor)
            context.fill(symbolRect)
            context.setBlendMode(.normal)
        }
        image.isTemplate = false
        return image
    }

    private static func makeUnreadImage() -> NSImage {
        let image = makeBaseImage().copy() as? NSImage ?? NSImage(size: size)
        image.lockFocus()
        defer { image.unlockFocus() }

        let badgePath = NSBezierPath(ovalIn: badgeRect)
        NSColor.systemRed.setFill()
        badgePath.fill()

        NSColor(calibratedWhite: 0.08, alpha: 0.35).setStroke()
        badgePath.lineWidth = 0.5
        badgePath.stroke()
        image.isTemplate = false
        return image
    }
}
