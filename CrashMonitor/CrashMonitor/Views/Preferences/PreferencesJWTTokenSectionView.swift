import SwiftUI

struct PreferencesJWTTokenSectionView: View {
    let state: PreferencesCredentialsViewState
    let onEditCredentials: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            PreferencesLabeledRow(label: "Status", value: state.statusText)

            PreferencesRowDivider()

            PreferencesLabeledRow(label: "Key ID", value: state.keyIDText, selectable: true)

            PreferencesRowDivider()

            PreferencesLabeledRow(label: "Issuer ID", value: state.issuerIDText, selectable: true)

            PreferencesRowDivider()

            privateKeyPathRow

            PreferencesRowDivider()

            HStack(alignment: .top) {
                PreferencesPrimaryButton(title: state.actionTitle, action: onEditCredentials)

                Spacer()

                Text(state.storageFootnote)
                    .font(.system(size: 11, weight: .regular, design: .rounded))
                    .foregroundStyle(PreferencesPalette.secondaryText)
                    .multilineTextAlignment(.trailing)
                    .textSelection(.enabled)
                    .frame(maxWidth: 220, alignment: .trailing)
            }
        }
    }
}

// MARK: - Subviews

private extension PreferencesJWTTokenSectionView {
    var privateKeyPathRow: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Private Key (.p8)")
                .font(.system(size: 11, weight: .semibold, design: .rounded))
                .foregroundStyle(PreferencesPalette.secondaryText)

            Text(state.privateKeyPath)
                .font(.system(size: 12, weight: .regular, design: .rounded))
                .foregroundStyle(PreferencesPalette.primaryText)
                .textSelection(.enabled)
                .lineLimit(3)
        }
    }
}
