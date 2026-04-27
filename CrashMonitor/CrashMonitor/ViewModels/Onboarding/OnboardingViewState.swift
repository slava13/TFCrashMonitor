import Foundation

enum OnboardingPresentationMode {
    case firstLaunch
    case editing
}

enum OnboardingStep: Equatable {
    case welcome
    case credentials
    case launching
}

struct OnboardingViewState {
    let title: String
    let subtitle: String
    let featureCards: [OnboardingFeatureCardViewState]
    let primaryButtonTitle: String
    let privateKeyButtonTitle: String
    let privateKeyFootnote: String
    let storageFootnote: String
    let errorMessage: String?
    let isSaving: Bool
}

struct OnboardingFeatureCardViewState: Identifiable, Hashable {
    let id: String
    let title: String
    let message: String
    let symbolName: String
}
