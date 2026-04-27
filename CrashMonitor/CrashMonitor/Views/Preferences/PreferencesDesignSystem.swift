import SwiftUI

// MARK: - Shared Palette

enum PreferencesPalette {
    static let background    = Color(red: 0.06, green: 0.08, blue: 0.12)
    static let surfaceCard   = Color(red: 0.10, green: 0.13, blue: 0.20)
    static let surfaceInput  = Color(red: 0.08, green: 0.10, blue: 0.16)
    static let accentOrange  = Color(red: 0.93, green: 0.66, blue: 0.39)
    static let primaryText   = Color(red: 0.96, green: 0.97, blue: 0.99)
    static let secondaryText = Color(red: 0.60, green: 0.65, blue: 0.74)
    static let border        = Color.white.opacity(0.07)
    static let inputBorder   = Color.white.opacity(0.10)
}

// MARK: - Section Card

struct PreferencesSectionCard<Content: View>: View {
    let title: String
    @ViewBuilder let content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title.uppercased())
                .font(.system(size: 11, weight: .semibold, design: .rounded))
                .foregroundStyle(PreferencesPalette.accentOrange)
                .tracking(0.5)

            VStack(alignment: .leading, spacing: 0) {
                content()
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(PreferencesPalette.surfaceCard)
                    .overlay(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .stroke(PreferencesPalette.border, lineWidth: 1)
                    )
            )
        }
    }
}

// MARK: - Row Divider

struct PreferencesRowDivider: View {
    var body: some View {
        Divider()
            .overlay(PreferencesPalette.border)
            .padding(.vertical, 10)
    }
}

// MARK: - Labeled Row

struct PreferencesLabeledRow: View {
    let label: String
    let value: String
    var selectable: Bool = false

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Text(label)
                .font(.system(size: 12, weight: .medium, design: .rounded))
                .foregroundStyle(PreferencesPalette.secondaryText)
                .frame(width: 88, alignment: .leading)

            if selectable {
                Text(value)
                    .font(.system(size: 13, weight: .regular, design: .rounded))
                    .foregroundStyle(PreferencesPalette.primaryText)
                    .textSelection(.enabled)
                    .frame(maxWidth: .infinity, alignment: .leading)
            } else {
                Text(value)
                    .font(.system(size: 13, weight: .regular, design: .rounded))
                    .foregroundStyle(PreferencesPalette.primaryText)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }
}

// MARK: - Dark Text Field

struct PreferencesDarkTextField: View {
    let placeholder: String
    @Binding var text: String

    var body: some View {
        TextField(placeholder, text: $text)
            .font(.system(size: 13, design: .rounded))
            .textFieldStyle(.plain)
            .foregroundStyle(PreferencesPalette.primaryText)
            .padding(.horizontal, 10)
            .padding(.vertical, 9)
            .background(
                RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .fill(PreferencesPalette.surfaceInput)
                    .overlay(
                        RoundedRectangle(cornerRadius: 9, style: .continuous)
                            .stroke(PreferencesPalette.inputBorder, lineWidth: 1)
                    )
            )
    }
}

// MARK: - Primary Button

struct PreferencesPrimaryButton: View {
    let title: String
    let action: () -> Void
    var disabled: Bool = false

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 13, weight: .semibold, design: .rounded))
                .foregroundStyle(disabled ? PreferencesPalette.secondaryText : PreferencesPalette.accentOrange)
                .padding(.horizontal, 18)
                .padding(.vertical, 8)
                .background(
                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                        .fill(PreferencesPalette.accentOrange.opacity(disabled ? 0.06 : 0.13))
                        .overlay(
                            RoundedRectangle(cornerRadius: 9, style: .continuous)
                                .stroke(PreferencesPalette.accentOrange.opacity(disabled ? 0.10 : 0.25), lineWidth: 1)
                        )
                )
        }
        .buttonStyle(.plain)
        .disabled(disabled)
    }
}

// MARK: - Secondary Button

struct PreferencesSecondaryButton: View {
    let title: String
    let action: () -> Void
    var disabled: Bool = false

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 13, weight: .medium, design: .rounded))
                .foregroundStyle(disabled ? PreferencesPalette.secondaryText.opacity(0.5) : PreferencesPalette.secondaryText)
                .padding(.horizontal, 18)
                .padding(.vertical, 8)
                .background(
                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                        .fill(Color.white.opacity(disabled ? 0.02 : 0.05))
                        .overlay(
                            RoundedRectangle(cornerRadius: 9, style: .continuous)
                                .stroke(Color.white.opacity(disabled ? 0.04 : 0.08), lineWidth: 1)
                        )
                )
        }
        .buttonStyle(.plain)
        .disabled(disabled)
    }
}
