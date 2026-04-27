import SwiftUI

struct PreferencesView: View {
    @Environment(PreferencesViewModel.self) private var viewModel

    var body: some View {
        @Bindable var vm = viewModel
        let state = viewModel.viewState

        ZStack(alignment: .top) {
            ScrollView(.vertical, showsIndicators: false) {
                Spacer(minLength: 10)
                VStack(alignment: .leading, spacing: 20) {
                    PreferencesSectionCard(title: "App Store Connect") {
                        PreferencesAppStoreConnectSectionView(
                            appIDDraft: $vm.appIDDraft,
                            buildVersionDraft: $vm.buildVersionDraft,
                            state: state.appStoreConnect,
                            onApply: viewModel.applyConfiguration,
                            onRefresh: viewModel.refreshNow
                        )
                    }

                    PreferencesSectionCard(title: "Polling") {
                        PreferencesPollingSectionView(
                            state: state.polling,
                            selectedInterval: pollingIntervalBinding
                        )
                    }

                    PreferencesSectionCard(title: "Notifications") {
                        PreferencesNotificationsSectionView(
                            state: state.notifications,
                            isEnabled: notificationsEnabledBinding,
                            onRequestPermission: viewModel.requestNotificationPermission,
                            onSendTestNotification: viewModel.sendTestNotification
                        )
                    }

                    PreferencesSectionCard(title: "Credentials") {
                        PreferencesJWTTokenSectionView(
                            state: state.credentials,
                            onEditCredentials: viewModel.editCredentials
                        )
                    }
                }
                .padding(.top, 36)
                .padding(.horizontal, 24)
                .padding(.bottom, 24)
            }
            .ignoresSafeArea(edges: .top)

            // Gradient fade — content dissolves into the title bar as it scrolls up
            // rather than being cut off by a hard edge
            LinearGradient(
                stops: [
                    .init(color: PreferencesPalette.background, location: 0.0),
                    .init(color: PreferencesPalette.background, location: 0.4),
                    .init(color: PreferencesPalette.background.opacity(0), location: 1.0),
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .frame(height: 60)
            .ignoresSafeArea(edges: .top)
            .allowsHitTesting(false)
        }
        .background(PreferencesPalette.background)
        .background(WindowStyleConfigurator())
        .preferredColorScheme(.dark)
        .frame(width: 520)
    }
}

// MARK: - Window Style Configurator

/// Configures the underlying NSWindow for a seamless transparent title bar:
/// - fullSizeContentView: extends the SwiftUI content view under the title bar
/// - titlebarAppearsTransparent: title bar blends into the window background
/// - titlebarSeparatorStyle .none: removes the hairline divider
private struct WindowStyleConfigurator: NSViewRepresentable {
    func makeNSView(context: Context) -> NSView {
        let view = NSView()
        DispatchQueue.main.async {
            Self.configure(view.window)
        }
        return view
    }

    func updateNSView(_ nsView: NSView, context: Context) {
        // Defer to next runloop turn so we don't mutate window style
        // mid-layout, which conflicts with the Settings scene lifecycle.
        // Skip if already configured to avoid redundant work.
        guard let window = nsView.window,
              !window.titlebarAppearsTransparent else { return }
        DispatchQueue.main.async {
            Self.configure(window)
        }
    }

    private static func configure(_ window: NSWindow?) {
        guard let window else { return }
        window.styleMask.insert(.fullSizeContentView)
        window.titlebarAppearsTransparent = true
        window.titlebarSeparatorStyle = .none
    }
}

// MARK: - Bindings

private extension PreferencesView {
    /// Bridges the polling interval picker to the ViewModel action.
    var pollingIntervalBinding: Binding<Int> {
        Binding(
            get: { viewModel.viewState.polling.selectedInterval },
            set: { viewModel.selectPollingInterval($0) }
        )
    }

    /// Bridges the notifications toggle to the ViewModel action.
    var notificationsEnabledBinding: Binding<Bool> {
        Binding(
            get: { viewModel.viewState.notifications.isEnabled },
            set: { viewModel.updateNotificationsEnabled($0) }
        )
    }
}
