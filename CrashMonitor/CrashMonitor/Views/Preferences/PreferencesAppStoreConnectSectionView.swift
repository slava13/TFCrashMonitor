import SwiftUI

struct PreferencesAppStoreConnectSectionView: View {
    @Binding var appIDDraft: String
    @Binding var buildVersionDraft: String

    let state: PreferencesAppStoreConnectViewState
    let onApply: () -> Void
    let onRefresh: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            fieldRow(
                label: "App ID",
                placeholder: "4827319056",
                text: $appIDDraft
            )

            PreferencesRowDivider()

            fieldRow(
                label: "Build filter",
                placeholder: "Leave empty for all builds",
                text: $buildVersionDraft
            )

            Text(state.helperText)
                .font(.system(size: 11, weight: .regular, design: .rounded))
                .foregroundStyle(PreferencesPalette.secondaryText)
                .padding(.top, 2)

            PreferencesRowDivider()

            actionRow
        }
    }
}

// MARK: - Subviews

private extension PreferencesAppStoreConnectSectionView {
    func fieldRow(label: String, placeholder: String, text: Binding<String>) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label)
                .font(.system(size: 11, weight: .semibold, design: .rounded))
                .foregroundStyle(PreferencesPalette.secondaryText)

            PreferencesDarkTextField(placeholder: placeholder, text: text)
        }
    }

    var actionRow: some View {
        HStack(alignment: .center, spacing: 10) {
            PreferencesPrimaryButton(title: "Apply", action: onApply)
            PreferencesSecondaryButton(title: "Refresh Now", action: onRefresh)

            Spacer()

            Text(state.resolvedBuildSummary)
                .font(.system(size: 11, weight: .regular, design: .rounded))
                .foregroundStyle(PreferencesPalette.secondaryText)
                .multilineTextAlignment(.trailing)
                .lineLimit(2)
        }
    }
}
