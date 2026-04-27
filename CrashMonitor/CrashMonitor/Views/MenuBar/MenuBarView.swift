import AppKit
import SwiftUI

struct MenuBarView: View {
    @Environment(MenuBarViewModel.self) private var viewModel
    @Environment(\.openSettings) private var openSettings

    var body: some View {
        @Bindable var vm = viewModel

        VStack(alignment: .leading, spacing: 14) {
            header
            errorBanner
            tabPicker(selection: $vm.selectedTab)
            activeTab(buildVersionDraft: $vm.buildVersionDraft)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            footer
        }
        .padding(16)
        .frame(width: 480, height: 620)
        .background(Color(red: 0.06, green: 0.08, blue: 0.12))
        .preferredColorScheme(.dark)
        .background(windowKeyObserver)
    }
}

// MARK: - Subviews

private extension MenuBarView {
    var header: some View {
        MenuBarHeaderView(
            state: viewModel.viewState.header,
            onRefresh: viewModel.refresh
        )
    }

    @ViewBuilder
    var errorBanner: some View {
        if let banner = viewModel.viewState.errorBanner {
            MenuBarBannerView(state: banner)
        }
    }

    func tabPicker(selection: Binding<MenuBarTab>) -> some View {
        MenuBarTabPickerView(
            selection: selection,
            state: viewModel.viewState.tabs
        )
    }

    @ViewBuilder
    func activeTab(buildVersionDraft: Binding<String>) -> some View {
        switch viewModel.selectedTab {
        case .crashFeed:
            MenuBarContentSectionView(
                state: viewModel.viewState.content,
                downloadingCrashLogID: viewModel.downloadingCrashLogID,
                popoverSessionID: viewModel.popoverSessionID,
                onDownloadCrashLog: viewModel.downloadCrashLog
            )
        case .buildFilter:
            MenuBarBuildFilterView(
                buildVersionDraft: buildVersionDraft,
                state: viewModel.viewState.buildFilter,
                onApply: viewModel.applyBuildFilter,
                onClear: viewModel.clearBuildFilter
            )
        }
    }

    var footer: some View {
        MenuBarFooterView(
            state: viewModel.viewState.footer,
            onOpenPreferences: openPreferences
        )
    }

    var windowKeyObserver: some View {
        MenuBarWindowKeyObserver(
            onWindowDidBecomeKey: viewModel.markCrashesAsSeen,
            onWindowDidResignKey: viewModel.markPopoverClosed
        )
    }
}

// MARK: - Actions

private extension MenuBarView {
    func openPreferences() {
        openSettings()
        // openSettings() creates/restores the window but doesn't guarantee
        // it appears above full-screen apps or windows that own the front.
        // orderFrontRegardless() bypasses normal app-activation ordering
        // and forces the window to the very top of the window stack.
        DispatchQueue.main.async {
            NSApp.activate(ignoringOtherApps: true)
            NSApp.windows
                .first { $0.title == "Settings" || $0.title == "Preferences" }?
                .orderFrontRegardless()
        }
    }
}

// MARK: - Window Key Observer

private struct MenuBarWindowKeyObserver: NSViewRepresentable {
    let onWindowDidBecomeKey: () -> Void
    let onWindowDidResignKey: () -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(
            onWindowDidBecomeKey: onWindowDidBecomeKey,
            onWindowDidResignKey: onWindowDidResignKey
        )
    }

    func makeNSView(context: Context) -> ObserverView {
        let view = ObserverView()
        view.coordinator = context.coordinator
        return view
    }

    func updateNSView(_ nsView: ObserverView, context: Context) {
        nsView.coordinator = context.coordinator
        context.coordinator.attach(to: nsView.window)
    }

    final class Coordinator {
        private let onWindowDidBecomeKey: () -> Void
        private let onWindowDidResignKey: () -> Void
        private weak var observedWindow: NSWindow?
        private var didBecomeKeyObserver: NSObjectProtocol?
        private var didResignKeyObserver: NSObjectProtocol?

        init(
            onWindowDidBecomeKey: @escaping () -> Void,
            onWindowDidResignKey: @escaping () -> Void
        ) {
            self.onWindowDidBecomeKey = onWindowDidBecomeKey
            self.onWindowDidResignKey = onWindowDidResignKey
        }

        func attach(to window: NSWindow?) {
            guard observedWindow !== window else { return }
            detach()
            observedWindow = window

            guard let window else { return }
            didBecomeKeyObserver = NotificationCenter.default.addObserver(
                forName: NSWindow.didBecomeKeyNotification,
                object: window,
                queue: .main
            ) { [weak self] _ in
                self?.onWindowDidBecomeKey()
            }
            didResignKeyObserver = NotificationCenter.default.addObserver(
                forName: NSWindow.didResignKeyNotification,
                object: window,
                queue: .main
            ) { [weak self] _ in
                self?.onWindowDidResignKey()
            }

            if window.isKeyWindow {
                onWindowDidBecomeKey()
            }
        }

        func detach() {
            if let didBecomeKeyObserver {
                NotificationCenter.default.removeObserver(didBecomeKeyObserver)
                self.didBecomeKeyObserver = nil
            }
            if let didResignKeyObserver {
                NotificationCenter.default.removeObserver(didResignKeyObserver)
                self.didResignKeyObserver = nil
            }
            observedWindow = nil
        }

        deinit {
            detach()
        }
    }

    final class ObserverView: NSView {
        var coordinator: Coordinator?

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            coordinator?.attach(to: window)
        }
    }
}
