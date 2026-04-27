import Observation

@MainActor
@Observable
final class OnboardingViewModel {
    // MARK: - Action

    enum Action: Sendable {
        case choosePrivateKeyRequested
        case completeOnboarding(appID: String, keyID: String, issuerID: String, privateKeyPath: String)
    }

    // MARK: - Published State

    var appIDDraft: String
    var keyIDDraft: String
    var issuerIDDraft: String
    var privateKeyPathDraft: String
    var viewState: OnboardingViewState
    var currentStep: OnboardingStep = .welcome

    // MARK: - Action Stream

    let actions: AsyncStream<Action>
    private let actionContinuation: AsyncStream<Action>.Continuation

    // MARK: - Init

    init(
        appIDDraft: String = "",
        keyIDDraft: String = "",
        issuerIDDraft: String = "",
        privateKeyPathDraft: String = "",
        viewState: OnboardingViewState
    ) {
        self.appIDDraft = appIDDraft
        self.keyIDDraft = keyIDDraft
        self.issuerIDDraft = issuerIDDraft
        self.privateKeyPathDraft = privateKeyPathDraft
        self.viewState = viewState

        var continuation: AsyncStream<Action>.Continuation!
        actions = AsyncStream { continuation = $0 }
        actionContinuation = continuation
    }

    // MARK: - State Updates

    func render(_ viewState: OnboardingViewState) {
        self.viewState = viewState
    }

    func applyDrafts(appID: String, credentials: AppStoreConnectCredentials?) {
        appIDDraft = appID
        keyIDDraft = credentials?.keyID ?? ""
        issuerIDDraft = credentials?.issuerID ?? ""
        privateKeyPathDraft = credentials?.privateKeyPath ?? ""
    }

    // MARK: - User Intents

    func goToCredentials() {
        currentStep = .credentials
    }

    func goToWelcome() {
        currentStep = .welcome
    }

    func choosePrivateKey() {
        actionContinuation.yield(.choosePrivateKeyRequested)
    }

    func completeOnboarding() {
        actionContinuation.yield(.completeOnboarding(
            appID: appIDDraft,
            keyID: keyIDDraft,
            issuerID: issuerIDDraft,
            privateKeyPath: privateKeyPathDraft
        ))
    }
}
