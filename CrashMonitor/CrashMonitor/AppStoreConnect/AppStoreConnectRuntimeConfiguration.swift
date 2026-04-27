import Foundation

enum AppStoreConnectRuntimeConfiguration {
    // TODO: Move credentials to Keychain. Currently base64-obfuscated in UserDefaults for local development only.
    static let credentialsStorageFootnote = "Credentials are currently base64-obfuscated in UserDefaults for local development only. Follow-up: move them to Keychain."
}
