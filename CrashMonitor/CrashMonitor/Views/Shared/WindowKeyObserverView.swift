import AppKit
import SwiftUI

struct WindowKeyObserverView: NSViewRepresentable {
    let onWindowBecameKey: @MainActor () -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(onWindowBecameKey: onWindowBecameKey)
    }

    func makeNSView(context: Context) -> NSView {
        let view = NSView(frame: .zero)
        context.coordinator.attach(to: view)
        return view
    }

    func updateNSView(_ nsView: NSView, context: Context) {
        context.coordinator.attach(to: nsView)
    }
}

extension WindowKeyObserverView {
    final class Coordinator {
        private let onWindowBecameKey: @MainActor () -> Void
        private weak var observedWindow: NSWindow?
        private var keyObserver: NSObjectProtocol?

        init(onWindowBecameKey: @escaping @MainActor () -> Void) {
            self.onWindowBecameKey = onWindowBecameKey
        }

        deinit {
            if let keyObserver {
                NotificationCenter.default.removeObserver(keyObserver)
            }
        }

        func attach(to view: NSView) {
            DispatchQueue.main.async { [weak self, weak view] in
                guard let self, let view, let window = view.window else { return }
                guard observedWindow !== window else { return }

                if let keyObserver {
                    NotificationCenter.default.removeObserver(keyObserver)
                    self.keyObserver = nil
                }

                observedWindow = window
                keyObserver = NotificationCenter.default.addObserver(
                    forName: NSWindow.didBecomeKeyNotification,
                    object: window,
                    queue: .main
                ) { [weak self] _ in
                    guard let self else { return }
                    Task { @MainActor in
                        self.onWindowBecameKey()
                    }
                }

                if window.isKeyWindow {
                    Task { @MainActor in
                        self.onWindowBecameKey()
                    }
                }
            }
        }
    }
}
