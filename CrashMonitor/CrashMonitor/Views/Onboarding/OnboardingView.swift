import SwiftUI

struct OnboardingView: View {
    @Environment(OnboardingViewModel.self) private var viewModel

    var body: some View {
        @Bindable var vm = viewModel

        ZStack {
            // ── Background (drawn once, no per-frame cost) ─────────────
            backgroundBase
            backgroundOverlay
            glows

            // ── Step content ───────────────────────────────────────────
            ZStack {
                if viewModel.currentStep == .welcome {
                    OnboardingWelcomeView(
                        state: viewModel.viewState,
                        onNext: viewModel.goToCredentials
                    )
                    .transition(slideTransition(insertion: .leading, removal: .leading))

                } else if viewModel.currentStep == .credentials {
                    OnboardingCredentialsStepView(
                        appIDDraft: $vm.appIDDraft,
                        keyIDDraft: $vm.keyIDDraft,
                        issuerIDDraft: $vm.issuerIDDraft,
                        privateKeyPath: viewModel.privateKeyPathDraft,
                        state: viewModel.viewState,
                        onChoosePrivateKey: viewModel.choosePrivateKey,
                        onContinue: viewModel.completeOnboarding,
                        onBack: viewModel.goToWelcome
                    )
                    .transition(slideTransition(insertion: .trailing, removal: .trailing))

                } else if viewModel.currentStep == .launching {
                    OnboardingLaunchAnimationView()
                        .transition(.opacity.combined(with: .scale(scale: 1.03)))
                }
            }
            .animation(.spring(response: 0.48, dampingFraction: 0.86), value: viewModel.currentStep)

            // ── Step dots (welcome + credentials only) ─────────────────
            if viewModel.currentStep != .launching {
                stepDots
            }
        }
        .frame(minWidth: 760, minHeight: 560)
        .preferredColorScheme(.dark)
    }
}

// MARK: - Background

private extension OnboardingView {
    var backgroundBase: some View {
        LinearGradient(
            colors: [
                Color(red: 0.06, green: 0.08, blue: 0.12),
                Color(red: 0.09, green: 0.11, blue: 0.19),
                Color(red: 0.05, green: 0.09, blue: 0.14),
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
        .ignoresSafeArea()
    }

    var backgroundOverlay: some View {
        Rectangle()
            .fill(
                LinearGradient(
                    colors: [
                        Color.white.opacity(0.025),
                        Color.clear,
                        Color.black.opacity(0.20),
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
            .ignoresSafeArea()
    }

    /// Both glows rendered in a single compositor layer — cheaper than two
    /// separate blurred views that each trigger their own offscreen pass.
    var glows: some View {
        ZStack {
            Circle()
                .fill(Color(red: 0.86, green: 0.47, blue: 0.2).opacity(0.22))
                .frame(width: 280, height: 280)
                .blur(radius: 44)
                .offset(x: -260, y: -180)

            Circle()
                .fill(Color(red: 0.24, green: 0.76, blue: 0.82).opacity(0.16))
                .frame(width: 260, height: 260)
                .blur(radius: 44)
                .offset(x: 260, y: 180)
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
    }
}

// MARK: - Step dots

private extension OnboardingView {
    var stepDots: some View {
        VStack {
            Spacer()
            HStack(spacing: 7) {
                dot(active: viewModel.currentStep == .welcome)
                dot(active: viewModel.currentStep == .credentials)
            }
            .padding(.bottom, 20)
        }
    }

    func dot(active: Bool) -> some View {
        Capsule(style: .continuous)
            .fill(active
                  ? Color(red: 0.93, green: 0.66, blue: 0.39)
                  : Color.white.opacity(0.16))
            .frame(width: active ? 18 : 7, height: 7)
            .animation(.spring(response: 0.38, dampingFraction: 0.78), value: viewModel.currentStep)
    }
}

// MARK: - Transition helper

private extension OnboardingView {
    func slideTransition(insertion: Edge, removal: Edge) -> AnyTransition {
        .asymmetric(
            insertion: .opacity.combined(with: .move(edge: insertion)),
            removal:   .opacity.combined(with: .move(edge: removal))
        )
    }
}

// MARK: - Credentials step wrapper

private struct OnboardingCredentialsStepView: View {
    @Binding var appIDDraft: String
    @Binding var keyIDDraft: String
    @Binding var issuerIDDraft: String

    let privateKeyPath: String
    let state: OnboardingViewState
    let onChoosePrivateKey: () -> Void
    let onContinue: () -> Void
    let onBack: () -> Void

    @State private var appeared = false

    private let primaryText   = Color(red: 0.96, green: 0.97, blue: 0.99)
    private let secondaryText = Color(red: 0.65, green: 0.69, blue: 0.77)
    private let accentOrange  = Color(red: 0.93, green: 0.66, blue: 0.39)

    /// Computed live from bindings so the button reacts as the user types —
    /// without waiting for the coordinator to push a new viewState.
    private var canSubmit: Bool {
        !appIDDraft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !keyIDDraft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !issuerIDDraft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !privateKeyPath.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !state.isSaving
    }

    var body: some View {
        VStack(spacing: 0) {

            // ── Back button ────────────────────────────────────────────
            HStack {
                Button(action: onBack) {
                    HStack(spacing: 5) {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 12, weight: .semibold))
                        Text("Back")
                            .font(.system(size: 13, weight: .semibold, design: .rounded))
                    }
                    .foregroundStyle(secondaryText)
                }
                .buttonStyle(.plain)
                Spacer()
            }
            .padding(.top, 20)
            .padding(.horizontal, 28)
            .opacity(appeared ? 1 : 0)

            // ── Step header ────────────────────────────────────────────
            VStack(spacing: 5) {
                Text("App Store Connect Setup")
                    .font(.system(size: 22, weight: .bold, design: .rounded))
                    .foregroundStyle(primaryText)

                Text("Enter your App Store Connect API credentials to start monitoring.")
                    .font(.system(size: 13, weight: .medium, design: .rounded))
                    .foregroundStyle(secondaryText)
                    .multilineTextAlignment(.center)
            }
            .padding(.top, 14)
            .opacity(appeared ? 1 : 0)
            .offset(y: appeared ? 0 : 8)

            // ── Form card (header + submit row handled externally) ─────
            OnboardingFormCardView(
                appIDDraft: $appIDDraft,
                keyIDDraft: $keyIDDraft,
                issuerIDDraft: $issuerIDDraft,
                privateKeyPath: privateKeyPath,
                state: state,
                onChoosePrivateKey: onChoosePrivateKey,
                onContinue: onContinue
            )
            .padding(.top, 12)
            .padding(.horizontal, 44)
            .opacity(appeared ? 1 : 0)
            .offset(y: appeared ? 0 : 12)

            // ── Error banner (sits between card and button) ────────────
            if let errorMessage = state.errorMessage {
                Text(errorMessage)
                    .font(.system(size: 12, weight: .semibold, design: .rounded))
                    .foregroundStyle(Color(red: 1, green: 0.85, blue: 0.83))
                    .padding(.horizontal, 44)
                    .padding(.top, 8)
                    .opacity(appeared ? 1 : 0)
            }

            Spacer(minLength: 24)

            // ── Finish Setup button, anchored like "Get Started" ─────────
            finishButton
                .opacity(appeared ? 1 : 0)

            // Reserve room for step dots
            Spacer(minLength: 52)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .onAppear {
            withAnimation(.easeOut(duration: 0.32).delay(0.06)) {
                appeared = true
            }
        }
    }

    private var finishButton: some View {
        Button(action: onContinue) {
            HStack(spacing: 7) {
                if state.isSaving {
                    ProgressView()
                        .controlSize(.small)
                        .tint(Color(red: 0.08, green: 0.08, blue: 0.12))
                } else {
                    Text(state.primaryButtonTitle)
                        .font(.system(size: 14, weight: .semibold, design: .rounded))
                    Image(systemName: "checkmark")
                        .font(.system(size: 12, weight: .semibold))
                }
            }
            .foregroundStyle(Color(red: 0.08, green: 0.08, blue: 0.12))
            .padding(.horizontal, 22)
            .padding(.vertical, 10)
            .background(
                Capsule(style: .continuous)
                    .fill(accentOrange.opacity(canSubmit ? 1 : 0.45))
            )
            .shadow(color: accentOrange.opacity(canSubmit ? 0.35 : 0), radius: 10, x: 0, y: 4)
        }
        .buttonStyle(.plain)
        .fixedSize()
        .disabled(!canSubmit)
        .animation(.easeOut(duration: 0.18), value: canSubmit)
    }
}
