import CryptoKit
import Foundation

enum AppStoreConnectJWTTokenProviderError: Error, LocalizedError {
    case unreadableScript(URL)
    case missingScriptValue(String)
    case unreadablePrivateKey(URL)
    case invalidPrivateKey
    case invalidHeader
    case invalidPayload
    case signingFailed

    var errorDescription: String? {
        switch self {
        case let .unreadableScript(url):
            return "Unable to read the JWT script at \(url.path)."
        case let .missingScriptValue(name):
            return "The JWT script is missing \(name)."
        case let .unreadablePrivateKey(url):
            return "Unable to read the App Store Connect private key at \(url.path)."
        case .invalidPrivateKey:
            return "The App Store Connect private key is invalid."
        case .invalidHeader:
            return "Unable to encode the JWT header."
        case .invalidPayload:
            return "Unable to encode the JWT payload."
        case .signingFailed:
            return "Unable to sign the App Store Connect JWT."
        }
    }
}

struct AppStoreConnectJWTScriptConfiguration: Equatable {
    let keyID: String
    let issuerID: String
    let privateKeyURL: URL

    static func load(from scriptURL: URL) throws -> AppStoreConnectJWTScriptConfiguration {
        guard
            let script = try? String(contentsOf: scriptURL, encoding: .utf8)
        else {
            throw AppStoreConnectJWTTokenProviderError.unreadableScript(scriptURL)
        }

        return try parse(scriptContents: script)
    }

    static func parse(scriptContents: String) throws -> AppStoreConnectJWTScriptConfiguration {
        AppStoreConnectJWTScriptConfiguration(
            keyID: try scriptValue(named: "KEY_ID", in: scriptContents),
            issuerID: try scriptValue(named: "ISSUER_ID", in: scriptContents),
            privateKeyURL: URL(fileURLWithPath: try scriptValue(named: "P8", in: scriptContents))
        )
    }

    private static func scriptValue(named name: String, in scriptContents: String) throws -> String {
        let pattern = #"(?m)^\s*\#(name)\s*=\s*["']([^"']+)["']\s*$"#
        let expression = try NSRegularExpression(pattern: pattern)
        let fullRange = NSRange(scriptContents.startIndex..<scriptContents.endIndex, in: scriptContents)

        guard
            let match = expression.firstMatch(in: scriptContents, range: fullRange),
            let capturedRange = Range(match.range(at: 1), in: scriptContents)
        else {
            throw AppStoreConnectJWTTokenProviderError.missingScriptValue(name)
        }

        return String(scriptContents[capturedRange])
    }
}

final class AppStoreConnectJWTTokenProvider {
    private let configuration: AppStoreConnectJWTScriptConfiguration
    private let privateKeyPEMProvider: () throws -> String

    init(
        configuration: AppStoreConnectJWTScriptConfiguration,
        privateKeyPEMProvider: @escaping () throws -> String
    ) {
        self.configuration = configuration
        self.privateKeyPEMProvider = privateKeyPEMProvider
    }

    convenience init(configuration: AppStoreConnectJWTScriptConfiguration) {
        self.init(configuration: configuration) {
            guard
                let pem = try? String(contentsOf: configuration.privateKeyURL, encoding: .utf8)
            else {
                throw AppStoreConnectJWTTokenProviderError.unreadablePrivateKey(configuration.privateKeyURL)
            }

            return pem
        }
    }

    func token() throws -> String {
        let header = try Self.base64URLEncodedJSON([
            "alg": "ES256",
            "kid": configuration.keyID,
            "typ": "JWT",
        ])
        let now = Int(Date().timeIntervalSince1970)
        let payload = try Self.base64URLEncodedJSON([
            "iss": configuration.issuerID,
            "iat": now,
            "exp": now + CrashMonitorConstants.jwtExpirationSeconds,
            "aud": "appstoreconnect-v1",
        ])
        let signingInput = "\(header).\(payload)"

        let privateKeyPEM = try privateKeyPEMProvider()
        guard let privateKey = try? P256.Signing.PrivateKey(pemRepresentation: privateKeyPEM) else {
            throw AppStoreConnectJWTTokenProviderError.invalidPrivateKey
        }

        guard let signature = try? privateKey.signature(for: Data(signingInput.utf8)) else {
            throw AppStoreConnectJWTTokenProviderError.signingFailed
        }

        return "\(signingInput).\(Self.base64URLEncoded(signature.rawRepresentation))"
    }

    private static func base64URLEncodedJSON(_ object: [String: Any]) throws -> String {
        guard let data = try? JSONSerialization.data(withJSONObject: object, options: [.sortedKeys]) else {
            let hasHeaderFields = object["alg"] != nil
            throw hasHeaderFields
                ? AppStoreConnectJWTTokenProviderError.invalidHeader
                : AppStoreConnectJWTTokenProviderError.invalidPayload
        }

        return base64URLEncoded(data)
    }

    private static func base64URLEncoded(_ data: Data) -> String {
        data.base64EncodedString()
            .replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")
    }
}
