import SwiftUI

struct OnboardingFormCardView: View {
    @Binding var appIDDraft: String
    @Binding var keyIDDraft: String
    @Binding var issuerIDDraft: String

    let privateKeyPath: String
    let state: OnboardingViewState
    let onChoosePrivateKey: () -> Void
    let onContinue: () -> Void

    // MARK: - Design tokens

    private let cardBackground = LinearGradient(
        colors: [
            Color(red: 0.08, green: 0.10, blue: 0.16),
            Color(red: 0.11, green: 0.12, blue: 0.20),
        ],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    private let panelBackground = Color(red: 0.13, green: 0.15, blue: 0.22)
    private let primaryText     = Color(red: 0.96, green: 0.97, blue: 0.99)
    private let secondaryText   = Color(red: 0.65, green: 0.69, blue: 0.76)
    private let accentColor     = Color(red: 0.93, green: 0.66, blue: 0.39)

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            fieldsSection
            storageNote
        }
        .padding(18)
        .background(cardShape.fill(cardBackground))
        .overlay(cardShape.stroke(Color.white.opacity(0.08), lineWidth: 1))
        .shadow(color: Color.black.opacity(0.22), radius: 20, x: 0, y: 12)
    }
}

// MARK: - Subviews

private extension OnboardingFormCardView {
    var cardShape: RoundedRectangle {
        RoundedRectangle(cornerRadius: 22, style: .continuous)
    }

    var fieldsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            labeledField(title: "Default App ID", prompt: "4827319056",                           text: $appIDDraft)
            labeledField(title: "Key ID",          prompt: "A1B2C3D4E5",                          text: $keyIDDraft)
            labeledField(title: "Issuer ID",       prompt: "11111111-2222-3333-4444-555555555555", text: $issuerIDDraft)
            privateKeySection
        }
    }

    var privateKeySection: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Private Key (.p8)")
                .font(.system(size: 12, weight: .semibold, design: .rounded))
                .foregroundStyle(secondaryText)

            privateKeyPathDisplay

            HStack(spacing: 10) {
                Button(state.privateKeyButtonTitle, action: onChoosePrivateKey)
                    .buttonStyle(.bordered)
                    .tint(accentColor)
                    .controlSize(.small)

                Text(state.privateKeyFootnote)
                    .font(.system(size: 11.5, weight: .medium, design: .rounded))
                    .foregroundStyle(secondaryText)
                    .lineLimit(1)
                    .truncationMode(.tail)
            }
        }
    }

    var privateKeyPathDisplay: some View {
        let hasPath = !privateKeyPath.isEmpty
        return Text(hasPath ? privateKeyPath : "No private key selected")
            .font(.system(size: 12, weight: .medium, design: .rounded))
            .foregroundStyle(hasPath ? AnyShapeStyle(primaryText) : AnyShapeStyle(secondaryText))
            .textSelection(.enabled)
            .lineLimit(1)
            .truncationMode(.middle)
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(panelShape.fill(panelBackground))
            .overlay(panelShape.stroke(Color.white.opacity(0.08), lineWidth: 1))
    }

    var storageNote: some View {
        Text(state.storageFootnote)
            .font(.system(size: 11, weight: .medium, design: .rounded))
            .foregroundStyle(secondaryText.opacity(0.7))
            .fixedSize(horizontal: false, vertical: true)
    }
}

// MARK: - Helpers

private extension OnboardingFormCardView {
    var panelShape: RoundedRectangle { RoundedRectangle(cornerRadius: 10, style: .continuous) }

    func labeledField(title: String, prompt: String, text: Binding<String>) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(title)
                .font(.system(size: 12, weight: .semibold, design: .rounded))
                .foregroundStyle(secondaryText)

            TextField(prompt, text: text)
                .textFieldStyle(.plain)
                .foregroundStyle(primaryText)
                .font(.system(size: 13, design: .rounded))
                .padding(.horizontal, 10)
                .padding(.vertical, 8)
                .background(panelShape.fill(panelBackground))
                .overlay(panelShape.stroke(Color.white.opacity(0.08), lineWidth: 1))
                .disabled(state.isSaving)
        }
    }
}
