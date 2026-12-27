import Foundation
import Darwin

public protocol ProviderProbe: Sendable {
    var kind: ProviderKind { get }
    func fetchUsage(for profile: AccountProfile) async -> UsageSnapshot
}

/// Shared utilities for provider HTTP requests, ISO-8601 parsing, JWT inspection, and CLI subprocess execution.
public enum ProbeUtilities {
    // Offline tests scope an in-memory transport to a single task and its child probes.
    @TaskLocal static var scopedSession: URLSession?
    public static var session: URLSession { scopedSession ?? providerSession }

    private static let providerSession: URLSession = {
        let config = URLSessionConfiguration.ephemeral
        config.timeoutIntervalForRequest = 15
        config.timeoutIntervalForResource = 20
        config.waitsForConnectivity = false
        config.httpShouldSetCookies = false
        config.httpCookieStorage = nil
        config.urlCredentialStorage = nil
        config.urlCache = nil
        return URLSession(configuration: config, delegate: NoRedirects(), delegateQueue: nil)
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
        if let number = doubleValue(value) {
            let seconds = number > 10_000_000_000 ? number / 1000.0 : number
            guard (0...253_402_300_799).contains(seconds) else { return nil }
            return Date(timeIntervalSince1970: seconds)
        }
        return parseISO8601(value as? String)
    }

    public static func doubleValue(_ value: Any?) -> Double? {
        if let number = value as? NSNumber, CFGetTypeID(number) != CFBooleanGetTypeID() {
            let d = number.doubleValue
            return d.isFinite ? d : nil
        }
        if let s = value as? String, let d = Double(s), d.isFinite { return d }
        if let dict = value as? [String: Any], let inner = dict["val"] {
            return doubleValue(inner)
        }
        return nil
    }

    // Reject impossible provider values before QuotaWindow clamps for display.
    static func percentage(_ raw: Any?) -> Double? {
        guard let value = doubleValue(raw), (0...100).contains(value) else { return nil }
        return value
    }

    static func percentage(used: Any?, limit: Any?) -> Double? {
        guard let amount = doubleValue(used), let cap = doubleValue(limit),
              cap > 0, amount >= 0, amount <= cap else { return nil }
        return amount / cap * 100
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
            guard expanded.hasPrefix("/"), FileManager.default.isExecutableFile(atPath: expanded) else { return nil }
            return expanded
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
        guard !Task.isCancelled, timeoutSeconds.isFinite, timeoutSeconds > 0 else { return nil }
        let cancellation = DispatchSemaphore(value: 0)
        return await withTaskCancellationHandler {
            await withCheckedContinuation { continuation in
                DispatchQueue.global(qos: .utility).async {
                    let process = Process()
                    process.executableURL = URL(fileURLWithPath: executablePath)
                    process.arguments = arguments
                    process.standardInput = FileHandle.nullDevice
                    // Do not forward other providers’ API keys or the caller’s active CLI profile.
                    var env = ProcessInfo.processInfo.environment.filter {
                        ["HOME", "PATH", "USER", "LOGNAME", "TMPDIR", "LANG", "LC_ALL"].contains($0.key)
                    }
                    let paths = "/opt/homebrew/bin:/usr/local/bin:\(NSHomeDirectory())/.local/bin"
                    env["PATH"] = paths + ":" + (env["PATH"] ?? "/usr/bin:/bin")
                    for (key, value) in environmentOverrides { env[key] = expandPath(value) }
                    process.environment = env

                    let result = run(process, deadline: .now() + timeoutSeconds, cancellation: cancellation)
                    continuation.resume(returning: result)
                }
            }
        } onCancel: {
            cancellation.signal()
        }
    }

    /// Drain both pipes while the CLI runs. Waiting for exit first can block on
    /// a full pipe, and waiting for EOF can hang if a child keeps the pipe open.
    private static func run(
        _ process: Process, deadline: DispatchTime, cancellation: DispatchSemaphore
    ) -> (Int32, String, String)? {
        let pipes = [Pipe(), Pipe()]
        process.standardOutput = pipes[0]
        process.standardError = pipes[1]
        let fds = pipes.map { $0.fileHandleForReading.fileDescriptor }
        for fd in fds {
            guard fcntl(fd, F_SETFL, O_NONBLOCK) == 0 else { return nil }
        }
        guard cancellation.wait(timeout: .now()) == .timedOut else { return nil }
        do { try process.run() } catch { return nil }
        defer {
            if process.isRunning { process.terminate() }
        }

        var output = [Data(), Data()]
        var buffer = [UInt8](repeating: 0, count: 65_536)
        while DispatchTime.now() < deadline {
            let running = process.isRunning
            var received = false
            for (index, fd) in fds.enumerated() {
                let count = read(fd, &buffer, buffer.count)
                if count > 0 {
                    guard output[index].count + count <= 1_048_576 else { return nil }
                    output[index].append(contentsOf: buffer.prefix(count))
                    received = true
                } else if count < 0 && errno != EAGAIN && errno != EINTR {
                    return nil
                }
            }
            if !running && !received {
                return (process.terminationStatus, String(decoding: output[0], as: UTF8.self),
                        String(decoding: output[1], as: UTF8.self))
            }
            let wait = received ? DispatchTime.now() : min(deadline, .now() + .milliseconds(20))
            guard cancellation.wait(timeout: wait) == .timedOut else { return nil }
        }
        return nil
    }
}

/// Provider requests carry bearer tokens, session cookies or refresh credentials.
/// A redirect is not a usage response. Do not replay these requests elsewhere.
private final class NoRedirects: NSObject, URLSessionTaskDelegate {
    func urlSession(
        _ session: URLSession, task: URLSessionTask,
        willPerformHTTPRedirection response: HTTPURLResponse, newRequest request: URLRequest,
        completionHandler: @escaping (URLRequest?) -> Void
    ) {
        completionHandler(nil)
    }
}
