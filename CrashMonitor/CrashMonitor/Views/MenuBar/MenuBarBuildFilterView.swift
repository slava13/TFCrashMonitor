import SwiftUI

struct MenuBarBuildFilterView: View {
    @Binding var buildVersionDraft: String

    let state: MenuBarBuildFilterViewState
    let onApply: () -> Void
    let onClear: () -> Void

    // MARK: - Palette
    private let accentOrange  = Color(red: 0.93, green: 0.66, blue: 0.39)
    private let primaryText   = Color(red: 0.96, green: 0.97, blue: 0.99)
    private let secondaryText = Color(red: 0.60, green: 0.65, blue: 0.74)
    private let surfaceCard   = Color(red: 0.10, green: 0.13, blue: 0.20)

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            headerSection
            configurationCard
            resolutionCard
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}

// MARK: - Subviews

private extension MenuBarBuildFilterView {
    var headerSection: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(state.title)
                .font(.system(size: 15, weight: .semibold, design: .rounded))
                .foregroundStyle(primaryText)

            Text(state.message)
                .font(.system(size: 12, weight: .regular, design: .rounded))
                .foregroundStyle(secondaryText)
        }
    }

    var configurationCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            MenuBarBuildFilterInfoRow(
                title: "App ID",
                value: state.appIDText,
                primaryText: primaryText,
                secondaryText: secondaryText
            )
            MenuBarBuildFilterInfoRow(
                title: "Current Scope",
                value: state.currentFilterSummary,
                primaryText: primaryText,
                secondaryText: secondaryText
            )
            versionTextField
            helperText
            actionButtons
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(surfaceCard)
                .overlay(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .stroke(Color.white.opacity(0.07), lineWidth: 1)
                )
        )
    }

    var versionTextField: some View {
        TextField(state.placeholder, text: $buildVersionDraft)
            .font(.system(size: 13, design: .rounded))
            .textFieldStyle(.plain)
            .foregroundStyle(primaryText)
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .background(
                RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .fill(Color.white.opacity(0.05))
                    .overlay(
                        RoundedRectangle(cornerRadius: 9, style: .continuous)
                            .stroke(Color.white.opacity(0.10), lineWidth: 1)
                    )
            )
            .disabled(!state.isInputEnabled)
    }

    var helperText: some View {
        Text(state.helperText)
            .font(.system(size: 11, weight: .regular, design: .rounded))
            .foregroundStyle(secondaryText)
    }

    var actionButtons: some View {
        HStack(spacing: 8) {
            Button(action: onApply) {
                Text(state.primaryActionTitle)
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                    .foregroundStyle(accentOrange)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    .frame(maxWidth: .infinity)
                    .background(
                        RoundedRectangle(cornerRadius: 9, style: .continuous)
                            .fill(accentOrange.opacity(0.13))
                            .overlay(
                                RoundedRectangle(cornerRadius: 9, style: .continuous)
                                    .stroke(accentOrange.opacity(0.25), lineWidth: 1)
                            )
                    )
            }
            .buttonStyle(.plain)
            .disabled(!state.isInputEnabled)

            Button(action: onClear) {
                Text(state.clearActionTitle)
                    .font(.system(size: 13, weight: .medium, design: .rounded))
                    .foregroundStyle(secondaryText)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    .frame(maxWidth: .infinity)
                    .background(
                        RoundedRectangle(cornerRadius: 9, style: .continuous)
                            .fill(Color.white.opacity(0.05))
                            .overlay(
                                RoundedRectangle(cornerRadius: 9, style: .continuous)
                                    .stroke(Color.white.opacity(0.08), lineWidth: 1)
                            )
                    )
            }
            .buttonStyle(.plain)
            .disabled(!state.isInputEnabled || !state.canClearFilter)
        }
    }

    var resolutionCard: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Resolution")
                .font(.system(size: 11, weight: .semibold, design: .rounded))
                .foregroundStyle(secondaryText)

            Text(state.resolvedBuildSummary)
                .font(.system(size: 12, weight: .regular, design: .rounded))
                .foregroundStyle(primaryText.opacity(0.75))
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(surfaceCard)
                .overlay(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .stroke(Color.white.opacity(0.07), lineWidth: 1)
                )
        )
    }
}

// MARK: - Info Row

private struct MenuBarBuildFilterInfoRow: View {
    let title: String
    let value: String
    let primaryText: Color
    let secondaryText: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title)
                .font(.system(size: 11, weight: .semibold, design: .rounded))
                .foregroundStyle(secondaryText)

            Text(value)
                .font(.system(size: 13, weight: .regular, design: .rounded))
                .foregroundStyle(primaryText)
        }
    }
}
