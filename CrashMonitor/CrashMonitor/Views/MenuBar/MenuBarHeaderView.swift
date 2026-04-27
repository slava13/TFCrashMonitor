import AppKit
import SwiftUI

struct MenuBarHeaderView: View {
    let state: MenuBarHeaderViewState
    let onRefresh: () -> Void

    // MARK: - Palette
    private let accentOrange  = Color(red: 0.93, green: 0.66, blue: 0.39)
    private let primaryText   = Color(red: 0.96, green: 0.97, blue: 0.99)
    private let secondaryText = Color(red: 0.60, green: 0.65, blue: 0.74)

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top) {
                titleSection
                Spacer()
                refreshButton
            }
            statusRow
        }
    }
}

// MARK: - Subviews

private extension MenuBarHeaderView {
    var titleSection: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(state.title)
                .font(.system(size: 16, weight: .semibold, design: .rounded))
                .foregroundStyle(primaryText)

            Text(state.configurationSummary)
                .font(.system(size: 12, weight: .regular, design: .rounded))
                .foregroundStyle(secondaryText)
        }
    }

    var refreshButton: some View {
        Button(action: onRefresh) {
            refreshButtonLabel
        }
        .buttonStyle(NavyIconButtonStyle(accentOrange: accentOrange, secondaryText: secondaryText))
        .help("Refresh crash reports")
    }

    @ViewBuilder
    var refreshButtonLabel: some View {
        if state.isRefreshing {
            ProgressView()
                .controlSize(.small)
                .tint(secondaryText)
        } else {
            Image(systemName: "arrow.clockwise")
                .font(.system(size: 13, weight: .semibold))
        }
    }

    var statusRow: some View {
        HStack(spacing: 6) {
            MenuBarStatusPill(text: state.dataSourceLabel, accentOrange: accentOrange)
            MenuBarStatusPill(text: state.crashCountSummary, accentOrange: accentOrange)
            Spacer()
            Text(state.statusText)
                .font(.system(size: 11, weight: .regular, design: .rounded))
                .foregroundStyle(secondaryText)
        }
    }
}

// MARK: - Status Pill

private struct MenuBarStatusPill: View {
    let text: String
    let accentOrange: Color

    var body: some View {
        Text(text)
            .font(.system(size: 11, weight: .medium, design: .rounded))
            .foregroundStyle(accentOrange)
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(
                Capsule(style: .continuous)
                    .fill(accentOrange.opacity(0.12))
                    .overlay(
                        Capsule(style: .continuous)
                            .stroke(accentOrange.opacity(0.20), lineWidth: 1)
                    )
            )
    }
}

// MARK: - Icon Button Style

private struct NavyIconButtonStyle: ButtonStyle {
    let accentOrange: Color
    let secondaryText: Color

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundStyle(configuration.isPressed ? accentOrange : secondaryText)
            .frame(width: 30, height: 30)
            .background(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(Color.white.opacity(configuration.isPressed ? 0.10 : 0.06))
                    .overlay(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .stroke(Color.white.opacity(0.08), lineWidth: 1)
                    )
            )
            .animation(.easeInOut(duration: 0.12), value: configuration.isPressed)
    }
}
