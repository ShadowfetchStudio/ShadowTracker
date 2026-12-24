import Foundation

public protocol ProviderProbe: Sendable {
    var kind: ProviderKind { get }
    func fetchUsage(for profile: AccountProfile) async -> UsageSnapshot
}

/// Shared utilities for provider HTTP requests, ISO-8601 parsing, JWT inspection, and CLI subprocess execution.
public enum ProbeUtilities {
    public static let session: URLSession = {
        let config = URLSessionConfiguration.ephemeral
        config.timeoutIntervalForRequest = 15
        config.timeoutIntervalForResource = 20
        config.waitsForConnectivity = false
        return URLSession(configuration: config)
    }()

    public static func expandPath(_ path: String) -> String {
        if path.hasPrefix("~/") {
            return NSHomeDirectory() + String(path.dropFirst(1))
        }
        return path
    }

    public static func parseISO8601(_ string: String?) -> Date? {
        guard let string, !string.isEmpty else { return nil }
        let fractional = ISO8601DateFormatter()
        fractional.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        if let date = fractional.date(from: string) {
            return date
        }
        let standard = ISO8601DateFormatter()
        standard.formatOptions = [.withInternetDateTime]
        return standard.date(from: string)
    }

    public static func parseEpochOrISO(_ value: Any?) -> Date? {
        if let number = value as? Double {
            return number > 10_000_000_000 ? Date(timeIntervalSince1970: number / 1000.0) : Date(timeIntervalSince1970: number)
        }
        if let number = value as? Int {
            let d = Double(number)
            return d > 10_000_000_000 ? Date(timeIntervalSince1970: d / 1000.0) : Date(timeIntervalSince1970: d)
        }
        if let string = value as? String {
            return parseISO8601(string)
        }
        return nil
    }

    public static func doubleValue(_ value: Any?) -> Double? {
        if let d = value as? Double { return d }
        if let i = value as? Int { return Double(i) }
        if let s = value as? String { return Double(s) }
        if let dict = value as? [String: Any], let inner = dict["val"] {
            return doubleValue(inner)
        }
        return nil
    }

    /// Decode the payload segment of a JWT without verifying signature (for display email/plan hints only).
    public static func decodeJWTPayload(_ token: String) -> [String: Any]? {
        let parts = token.split(separator: ".")
        guard parts.count >= 2 else { return nil }
        var base64 = String(parts[1])
            .replacingOccurrences(of: "-", with: "+")
            .replacingOccurrences(of: "_", with: "/")
        let remainder = base64.count % 4
        if remainder != 0 {
            base64 += String(repeating: "=", count: 4 - remainder)
        }
        guard let data = Data(base64Encoded: base64),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            return nil
        }
        return json
    }

    /// Resolve a CLI binary across common macOS paths.
    public static func findExecutable(named name: String, customPath: String? = nil) -> String? {
        if let customPath, !customPath.isEmpty {
            let expanded = expandPath(customPath)
            if FileManager.default.isExecutableFile(atPath: expanded) {
                return expanded
            }
        }
        let home = NSHomeDirectory()
        let candidates = [
            "/opt/homebrew/bin/\(name)",
            "/usr/local/bin/\(name)",
            "\(home)/.local/bin/\(name)",
            "\(home)/.npm-global/bin/\(name)",
            "\(home)/.cargo/bin/\(name)",
            "/usr/bin/\(name)",
        ]
        for path in candidates where FileManager.default.isExecutableFile(atPath: path) {
            return path
        }
        return nil
    }

    /// Run a short-lived CLI command asynchronously with a strict timeout.
    public static func runProcess(
        executablePath: String,
        arguments: [String],
        environmentOverrides: [String: String] = [:],
        timeoutSeconds: TimeInterval = 12
    ) async -> (exitCode: Int32, stdout: String, stderr: String)? {
        await withCheckedContinuation { continuation in
            DispatchQueue.global(qos: .utility).async {
                let process = Process()
                process.executableURL = URL(fileURLWithPath: executablePath)
                process.arguments = arguments

                var env = ProcessInfo.processInfo.environment
                let extraPaths = "/opt/homebrew/bin:/usr/local/bin:\(NSHomeDirectory())/.local/bin"
                env["PATH"] = extraPaths + ":" + (env["PATH"] ?? "/usr/bin:/bin")
                for (k, v) in environmentOverrides {
                    env[k] = expandPath(v)
                }
                process.environment = env

                let outPipe = Pipe()
                let errPipe = Pipe()
                process.standardOutput = outPipe
                process.standardError = errPipe

                do {
                    try process.run()
                } catch {
                    continuation.resume(returning: nil)
                    return
                }

                let deadline = DispatchTime.now() + timeoutSeconds
                let group = DispatchGroup()
                group.enter()
                process.terminationHandler = { _ in group.leave() }

                if group.wait(timeout: deadline) == .timedOut {
                    process.terminate()
                    continuation.resume(returning: nil)
                    return
                }

                let outData = outPipe.fileHandleForReading.readDataToEndOfFile()
                let errData = errPipe.fileHandleForReading.readDataToEndOfFile()
                let stdout = String(data: outData, encoding: .utf8) ?? ""
                let stderr = String(data: errData, encoding: .utf8) ?? ""
                continuation.resume(returning: (process.terminationStatus, stdout, stderr))
            }
        }
    }
}
