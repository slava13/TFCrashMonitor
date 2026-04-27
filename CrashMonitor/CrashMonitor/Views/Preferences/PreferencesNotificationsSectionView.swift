import SwiftUI

struct PreferencesNotificationsSectionView: View {
    let state: PreferencesNotificationsViewState
    let isEnabled: Binding<Bool>
    let onRequestPermission: () -> Void
    let onSendTestNotification: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            // Toggle row
            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    Text("Crash notifications")
                        .font(.system(size: 13, weight: .medium, design: .rounded))
                        .foregroundStyle(PreferencesPalette.primaryText)

                    Text("Send notifications for newly detected crash reports")
                        .font(.system(size: 11, weight: .regular, design: .rounded))
                        .foregroundStyle(PreferencesPalette.secondaryText)
                }

                Spacer()

                Toggle("", isOn: isEnabled)
                    .toggleStyle(.switch)
                    .tint(PreferencesPalette.accentOrange)
                    .labelsHidden()
            }

            PreferencesRowDivider()

            // Permission row
            PreferencesLabeledRow(
                label: "Permission",
                value: state.permissionSummary
            )

            PreferencesRowDivider()

            // Action buttons
            HStack(spacing: 10) {
                PreferencesSecondaryButton(
                    title: "Request Permission",
                    action: onRequestPermission
                )

                PreferencesSecondaryButton(
                    title: "Send Test",
                    action: onSendTestNotification
                )
            }
        }
    }
}
