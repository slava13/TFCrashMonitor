import Foundation

enum CrashLogFormatter {
    /// Cleans up the raw `logText` from the App Store Connect API and returns it
    /// ready to write as a `.crash` file. Apple already delivers a fully structured
    /// Apple crash report — we just normalise line endings and trim trailing whitespace.
    static func format(_ logText: String, submissionID: String) -> String {
        // Normalise Windows-style line endings
        let normalised = logText.replacingOccurrences(of: "\r\n", with: "\n")

        // Trim trailing whitespace / blank lines, keep a single trailing newline
        return normalised.trimmingCharacters(in: .whitespacesAndNewlines) + "\n"
    }
}
