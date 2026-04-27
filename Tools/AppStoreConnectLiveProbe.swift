import CryptoKit
import Dispatch
import Foundation

enum ProbeError: Error, LocalizedError {
    case timeout
    case invalidResponse

    var errorDescription: String? {
        switch self {
        case .timeout:
            return "Timed out waiting for App Store Connect."
        case .invalidResponse:
            return "App Store Connect did not return an HTTP response."
        }
    }
}

func base64URLEncoded(_ data: Data) -> String {
    data.base64EncodedString()
        .replacingOccurrences(of: "+", with: "-")
        .replacingOccurrences(of: "/", with: "_")
        .replacingOccurrences(of: "=", with: "")
}

func makeToken(keyID: String, issuerID: String, privateKeyURL: URL) throws -> String {
    let privateKeyPEM = try String(contentsOf: privateKeyURL, encoding: .utf8)

    let header = try JSONSerialization.data(
        withJSONObject: ["alg": "ES256", "kid": keyID, "typ": "JWT"],
        options: [.sortedKeys]
    )
    let now = Int(Date().timeIntervalSince1970)
    let payload = try JSONSerialization.data(
        withJSONObject: [
            "iss": issuerID,
            "iat": now,
            "exp": now + 600,
            "aud": "appstoreconnect-v1",
        ],
        options: [.sortedKeys]
    )
    let signingInput = "\(base64URLEncoded(header)).\(base64URLEncoded(payload))"
    let privateKey = try P256.Signing.PrivateKey(pemRepresentation: privateKeyPEM)
    let signature = try privateKey.signature(for: Data(signingInput.utf8))
    return "\(signingInput).\(base64URLEncoded(signature.rawRepresentation))"
}

func fetch(url: URL, token: String) throws -> (HTTPURLResponse, Data) {
    let semaphore = DispatchSemaphore(value: 0)
    var capturedData = Data()
    var capturedResponse: URLResponse?
    var capturedError: Error?

    var request = URLRequest(url: url)
    request.httpMethod = "GET"
    request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
    request.setValue("application/json", forHTTPHeaderField: "Accept")

    URLSession.shared.dataTask(with: request) { data, response, error in
        capturedData = data ?? Data()
        capturedResponse = response
        capturedError = error
        semaphore.signal()
    }.resume()

    guard semaphore.wait(timeout: .now() + 30) == .success else {
        throw ProbeError.timeout
    }

    if let capturedError {
        throw capturedError
    }

    guard let httpResponse = capturedResponse as? HTTPURLResponse else {
        throw ProbeError.invalidResponse
    }

    return (httpResponse, capturedData)
}

func printSummary(for data: Data) {
    guard
        let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
        let rows = object["data"] as? [[String: Any]]
    else {
        if let body = String(data: data, encoding: .utf8) {
            print(body)
        } else {
            print("<non-utf8 response body of \(data.count) bytes>")
        }
        return
    }

    print("CRASH_COUNT=\(rows.count)")

    for row in rows {
        let attributes = row["attributes"] as? [String: Any] ?? [:]
        let email = attributes["email"] as? String ?? "-"
        let createdDate = attributes["createdDate"] as? String ?? "-"
        let deviceModel = attributes["deviceModel"] as? String ?? "-"
        let osVersion = attributes["osVersion"] as? String ?? "-"
        print("ROW|\(createdDate)|\(email)|\(deviceModel)|\(osVersion)")
    }

    if
        let meta = object["meta"] as? [String: Any],
        let paging = meta["paging"] as? [String: Any],
        let total = paging["total"]
    {
        print("TOTAL=\(total)")
    }
}

let apiURL = URL(string: "https://api.appstoreconnect.apple.com/v1/apps/4827319056/betaFeedbackCrashSubmissions?limit=10")!
let keyID = "A1B2C3D4E5"
let issuerID = "11111111-2222-3333-4444-555555555555"
let privateKeyURL = URL(fileURLWithPath: "/path/to/AuthKey_A1B2C3D4E5.p8")
let token = try makeToken(keyID: keyID, issuerID: issuerID, privateKeyURL: privateKeyURL)
let (response, data) = try fetch(url: apiURL, token: token)

print("HTTP_STATUS=\(response.statusCode)")
printSummary(for: data)
