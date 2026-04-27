import Foundation

@MainActor
struct OnboardingViewStateFactory {
    func make(
        mode: OnboardingPresentationMode,
        appID: String,
        keyID: String,
        issuerID: String,
        privateKeyPath: String,
        errorMessage: String?,
        isSaving: Bool
    ) -> OnboardingViewState {
        let normalizedPrivateKeyPath = privateKeyPath.trimmingCharacters(in: .whitespacesAndNewlines)
        let isFirstLaunch = mode == .firstLaunch

        return OnboardingViewState(
            title: isFirstLaunch ? "Welcome to Crash Monitor" : "Update App Store Connect Credentials",
            subtitle: isFirstLaunch
                ? "Connect your App Store Connect account once, then let the menu bar app poll for new beta crash reports and notify you when something changes."
                : "Refresh the stored credentials used for live App Store Connect monitoring.",
            featureCards: [
                OnboardingFeatureCardViewState(
                    id: "feed",
                    title: "Live Crash Feed",
                    message: "Pull the latest beta crash submissions for your configured app and build.",
                    symbolName: "waveform.path.ecg.rectangle"
                ),
                OnboardingFeatureCardViewState(
                    id: "builds",
                    title: "Build-Aware Monitoring",
                    message: "Resolve build IDs automatically and keep a reusable pointer to the current build.",
                    symbolName: "shippingbox"
                ),
                OnboardingFeatureCardViewState(
                    id: "alerts",
                    title: "Desktop Alerts",
                    message: "Send local notifications when newly discovered crash reports appear.",
                    symbolName: "bell.badge"
                ),
            ],
            primaryButtonTitle: isFirstLaunch ? "Finish Setup" : "Save Credentials",
            privateKeyButtonTitle: normalizedPrivateKeyPath.isEmpty ? "Select Private Key..." : "Change Private Key...",
            privateKeyFootnote: "Choose the `.p8` private key issued by App Store Connect.",
            storageFootnote: AppStoreConnectRuntimeConfiguration.credentialsStorageFootnote,
            errorMessage: errorMessage,
            isSaving: isSaving
        )
    }
}
