import SwiftUI
import AppKit

struct MenuBarFooterView: View {
    let state: MenuBarFooterViewState
    let onOpenPreferences: () -> Void

    private let accentOrange  = Color(red: 0.93, green: 0.66, blue: 0.39)
    private let secondaryText = Color(red: 0.60, green: 0.65, blue: 0.74)

    var body: some View {
        HStack(alignment: .center, spacing: 8) {
            Text(state.resolvedBuildSummary)
                .font(.system(size: 11, weight: .regular, design: .rounded))
                .foregroundStyle(secondaryText)
                .lineLimit(2)
                .multilineTextAlignment(.leading)

            Spacer()

            settingsMenu
        }
    }

    private var settingsMenu: some View {
        Menu {
            Button(action: onOpenPreferences) {
                Label("Preferences…", systemImage: "slider.horizontal.3")
            }

            Divider()

            Button(role: .destructive) {
                NSApplication.shared.terminate(nil)
            } label: {
                Label("Quit CrashMonitor", systemImage: "power")
            }
        } label: {
            Image(systemName: "gearshape")
                .font(.system(size: 13, weight: .semibold))
        }
        .menuStyle(.borderlessButton)
        .menuIndicator(.hidden)
        .fixedSize()
        .buttonStyle(FooterGearButtonStyle(accentOrange: accentOrange, secondaryText: secondaryText))
        .help("Settings")
    }
}

// MARK: - Button Style

private struct FooterGearButtonStyle: ButtonStyle {
    let accentOrange: Color
    let secondaryText: Color

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundStyle(configuration.isPressed ? accentOrange : secondaryText)
            .frame(width: 28, height: 28)
            .background(
                RoundedRectangle(cornerRadius: 7, style: .continuous)
                    .fill(Color.white.opacity(configuration.isPressed ? 0.10 : 0.05))
                    .overlay(
                        RoundedRectangle(cornerRadius: 7, style: .continuous)
                            .stroke(Color.white.opacity(0.08), lineWidth: 1)
                    )
            )
            .animation(.easeInOut(duration: 0.12), value: configuration.isPressed)
    }
}
