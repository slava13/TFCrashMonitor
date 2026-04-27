import Foundation

enum Base64ObfuscatedValueCoder {
    private static let prefix = "base64:"

    static func encode(_ value: String) -> String {
        prefix + Data(value.utf8).base64EncodedString()
    }

    static func decode(_ storedValue: String?) -> String? {
        guard let storedValue else { return nil }

        guard storedValue.hasPrefix(prefix) else {
            // Backward compatibility for older plain-text defaults.
            return storedValue
        }

        let encodedValue = String(storedValue.dropFirst(prefix.count))
        guard
            let data = Data(base64Encoded: encodedValue),
            let decodedValue = String(data: data, encoding: .utf8)
        else {
            return nil
        }

        return decodedValue
    }
}
