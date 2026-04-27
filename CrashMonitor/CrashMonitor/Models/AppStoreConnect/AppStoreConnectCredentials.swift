import Foundation

struct AppStoreConnectCredentials: Equatable {
    var keyID: String
    var issuerID: String
    var privateKeyPath: String

    var privateKeyURL: URL {
        URL(fileURLWithPath: privateKeyPath)
    }

    var isComplete: Bool {
        let normalizedCredentials = normalized()
        return !normalizedCredentials.keyID.isEmpty &&
            !normalizedCredentials.issuerID.isEmpty &&
            !normalizedCredentials.privateKeyPath.isEmpty
    }

    func normalized() -> AppStoreConnectCredentials {
        AppStoreConnectCredentials(
            keyID: keyID.trimmingCharacters(in: .whitespacesAndNewlines),
            issuerID: issuerID.trimmingCharacters(in: .whitespacesAndNewlines),
            privateKeyPath: privateKeyPath.trimmingCharacters(in: .whitespacesAndNewlines)
        )
    }
}
