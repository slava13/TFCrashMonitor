import SwiftUI

struct OnboardingWelcomeView: View {
    let state: OnboardingViewState
    let onNext: () -> Void

    @State private var appeared = false

    // MARK: - Design tokens

    private let accentOrange  = Color(red: 0.93, green: 0.66, blue: 0.39)
    private let primaryText   = Color(red: 0.96, green: 0.97, blue: 0.99)
    private let secondaryText = Color(red: 0.66, green: 0.70, blue: 0.78)

    var body: some View {
        VStack(spacing: 0) {
            Spacer(minLength: 24)
            iconSection
            Spacer(minLength: 16)
            titleSection
            Spacer(minLength: 24)
            featureCards
            Spacer(minLength: 24)
            nextButton
            // Reserve space for step dots (28px dots area + breathing room)
            Spacer(minLength: 52)
        }
        .padding(.horizontal, 72)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .onAppear {
            // Single animation pass — smoother, less resource-intensive
            withAnimation(.easeOut(duration: 0.38).delay(0.04)) {
                appeared = true
            }
        }
    }
}

// MARK: - Sections

private extension OnboardingWelcomeView {

    var iconSection: some View {
        VStack(spacing: 12) {
            Image(nsImage: NSApp.applicationIconImage)
                .resizable()
                .scaledToFit()
                .frame(width: 80, height: 80)
                .scaleEffect(appeared ? 1 : 0.82)
                .opacity(appeared ? 1 : 0)

            Text("ALWAYS-ON APP STORE CONNECT MONITOR")
                .font(.system(size: 10, weight: .bold, design: .rounded))
                .tracking(1.4)
                .foregroundStyle(accentOrange)
                .opacity(appeared ? 1 : 0)
        }
    }

    var titleSection: some View {
        VStack(spacing: 8) {
            Text(state.title)
                .font(.system(size: 28, weight: .bold, design: .rounded))
                .foregroundStyle(primaryText)
                .multilineTextAlignment(.center)

            Text(state.subtitle)
                .font(.system(size: 14, weight: .medium, design: .rounded))
                .foregroundStyle(secondaryText)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: 500)
        }
        .opacity(appeared ? 1 : 0)
        .offset(y: appeared ? 0 : 8)
    }

    var featureCards: some View {
        HStack(alignment: .top, spacing: 12) {
            ForEach(state.featureCards) { card in
                CompactFeatureCard(state: card)
            }
        }
        .opacity(appeared ? 1 : 0)
        .offset(y: appeared ? 0 : 10)
    }

    var nextButton: some View {
        Button(action: onNext) {
            HStack(spacing: 7) {
                Text("Get Started")
                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                Image(systemName: "arrow.right")
                    .font(.system(size: 12, weight: .semibold))
            }
            .foregroundStyle(Color(red: 0.08, green: 0.08, blue: 0.12))
            .padding(.horizontal, 22)
            .padding(.vertical, 10)
            .background(
                Capsule(style: .continuous)
                    .fill(accentOrange)
            )
            .shadow(color: accentOrange.opacity(0.35), radius: 10, x: 0, y: 4)
        }
        .buttonStyle(.plain)
        .fixedSize()   // ← prevents the button from stretching full-width
        .opacity(appeared ? 1 : 0)
        .offset(y: appeared ? 0 : 6)
    }
}

// MARK: - Compact Feature Card

private struct CompactFeatureCard: View {
    let state: OnboardingFeatureCardViewState

    private let accentOrange  = Color(red: 0.95, green: 0.72, blue: 0.47)
    private let secondaryText = Color(red: 0.66, green: 0.70, blue: 0.78)
    private let primaryText   = Color(red: 0.95, green: 0.96, blue: 0.98)

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Image(systemName: state.symbolName)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(accentOrange)
                .frame(width: 30, height: 30)
                .background(
                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                        .fill(accentOrange.opacity(0.12))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                        .stroke(Color.white.opacity(0.07), lineWidth: 1)
                )

            VStack(alignment: .leading, spacing: 4) {
                Text(state.title)
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                    .foregroundStyle(primaryText)

                Text(state.message)
                    .font(.system(size: 11.5, weight: .medium, design: .rounded))
                    .foregroundStyle(secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
                    .lineLimit(3)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(Color(red: 0.09, green: 0.12, blue: 0.18).opacity(0.75))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(Color.white.opacity(0.07), lineWidth: 1)
        )
    }
}
