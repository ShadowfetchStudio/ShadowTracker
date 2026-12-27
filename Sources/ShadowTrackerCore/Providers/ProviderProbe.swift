import Foundation
import Darwin

public protocol ProviderProbe: Sendable {
    var kind: ProviderKind { get }
    func fetchUsage(for profile: AccountProfile) async -> UsageSnapshot
}

/// A missing reset is allowed on some windows. A supplied reset that cannot be
/// decoded must not turn a time-limited allowance into one with no expiry.
struct WindowReset {
    let date: Date?

    init?(_ fields: Any?..., after seconds: Any? = nil, now: Date? = nil) {
        for field in fields {
            if let parsed = ProbeUtilities.parseEpochOrISO(field) {
                date = parsed
                return
            }
        }
        if let now, let delay = ProbeUtilities.doubleValue(seconds), delay >= 0,
           delay <= 253_402_300_799 - now.timeIntervalSince1970 {
            date = now.addingTimeInterval(delay)
            return
        }
        guard seconds == nil, fields.allSatisfy({ $0 == nil }) else { return nil }
        date = nil
    }

    init?(iso8601 value: Any?) {
        date = ProbeUtilities.parseISO8601(value as? String)
        guard value == nil || date != nil else { return nil }
    }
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

    // ISO8601DateFormatter can accept trailing garbage and normalize a nonexistent day.
    private static func timestampFormatter(_ format: String) -> DateFormatter {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(secondsFromGMT: 0)
        formatter.dateFormat = format
        formatter.isLenient = false
        return formatter
    }
    private static let fractional = timestampFormatter("yyyy-MM-dd'T'HH:mm:ss.SSSXXXXX")
    private static let standard = timestampFormatter("yyyy-MM-dd'T'HH:mm:ssXXXXX")

    public static func parseISO8601(_ string: String?) -> Date? {
        guard let string, !string.isEmpty else { return nil }
        return (string.contains(".") ? fractional : standard).date(from: string)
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

    /// Bound CLI runtime. Cleanup may take up to another 350 ms for an unresponsive child.
    public static func runProcess(
        executablePath: String,
        arguments: [String],
        environmentOverrides: [String: String] = [:],
        timeoutSeconds: TimeInterval = 12
    ) async -> (exitCode: Int32, stdout: String, stderr: String)? {
        try? await processResult(executablePath: executablePath, arguments: arguments,
                                 environmentOverrides: environmentOverrides, timeoutSeconds: timeoutSeconds).get()
    }

    enum ProcessFailure: Error {
        case launch, timedOut, cancelled, read, outputLimit
    }

    typealias ProcessResult = Result<(exitCode: Int32, stdout: String, stderr: String), ProcessFailure>

    static func processResult(
        executablePath: String, arguments: [String], environmentOverrides: [String: String],
        timeoutSeconds: TimeInterval
    ) async -> ProcessResult {
        guard !Task.isCancelled else { return .failure(.cancelled) }
        guard timeoutSeconds.isFinite, timeoutSeconds > 0 else { return .failure(.timedOut) }
        let cancellation = DispatchSemaphore(value: 0)
        return await withTaskCancellationHandler {
            await withCheckedContinuation { continuation in
                DispatchQueue.global(qos: .utility).async {
                    // Do not forward other providers’ API keys or the caller’s active CLI profile.
                    var env = ProcessInfo.processInfo.environment.filter {
                        ["HOME", "PATH", "USER", "LOGNAME", "TMPDIR", "LANG", "LC_ALL"].contains($0.key)
                    }
                    let paths = "/opt/homebrew/bin:/usr/local/bin:\(NSHomeDirectory())/.local/bin"
                    env["PATH"] = paths + ":" + (env["PATH"] ?? "/usr/bin:/bin")
                    for (key, value) in environmentOverrides { env[key] = expandPath(value) }
                    let result = run(executablePath, arguments: arguments, environment: env,
                                     deadline: .now() + timeoutSeconds, cancellation: cancellation)
                    continuation.resume(returning: result)
                }
            }
        } onCancel: {
            cancellation.signal()
        }
    }

    // Own reaping of this one child. Process reaps asynchronously, so checking
    // isRunning and then signalling its old PID could race PID reuse.
    private static func launch(
        _ path: String, arguments: [String], environment: [String: String], pipes: [Pipe]
    ) -> pid_t? {
        defer { for pipe in pipes { try? pipe.fileHandleForWriting.close() } }
        var actions: posix_spawn_file_actions_t?
        guard posix_spawn_file_actions_init(&actions) == 0 else { return nil }
        defer { posix_spawn_file_actions_destroy(&actions) }
        var attributes: posix_spawnattr_t?
        guard posix_spawnattr_init(&attributes) == 0 else { return nil }
        defer { posix_spawnattr_destroy(&attributes) }
        // Dispatch workers can block TERM. Give the child its own unblocked
        // mask and default termination behavior without altering the app.
        var mask = sigset_t()
        var defaults = sigset_t()
        sigemptyset(&mask)
        sigemptyset(&defaults)
        sigaddset(&defaults, SIGTERM)
        let flags = POSIX_SPAWN_CLOEXEC_DEFAULT | POSIX_SPAWN_SETSIGMASK | POSIX_SPAWN_SETSIGDEF
        guard posix_spawnattr_setflags(&attributes, Int16(flags)) == 0,
              posix_spawnattr_setsigmask(&attributes, &mask) == 0,
              posix_spawnattr_setsigdefault(&attributes, &defaults) == 0,
              posix_spawn_file_actions_addopen(&actions, STDIN_FILENO, "/dev/null", O_RDONLY, 0) == 0,
              posix_spawn_file_actions_adddup2(&actions, pipes[0].fileHandleForWriting.fileDescriptor, STDOUT_FILENO) == 0,
              posix_spawn_file_actions_adddup2(&actions, pipes[1].fileHandleForWriting.fileDescriptor, STDERR_FILENO) == 0
        else { return nil }

        let args = [path] + arguments
        let env = environment.map { "\($0.key)=\($0.value)" }
        guard !(args + env).contains(where: { $0.utf8.contains(0) }) else { return nil }
        let argv = args.map { strdup($0) } + [nil]
        let envp = env.map { strdup($0) } + [nil]
        defer { for string in argv + envp { free(string) } }
        var pid: pid_t = 0
        guard !argv.dropLast().contains(nil), !envp.dropLast().contains(nil),
              posix_spawn(&pid, path, &actions, &attributes, argv, envp) == 0, pid > 1 else { return nil }
        return pid
    }

    private static func finish(_ pid: pid_t) {
        func stillRunning() -> Bool {
            // A zero result means our direct child is alive. A positive result
            // reaps it. Never signal after reaping or after loss of ownership.
            var result: pid_t
            repeat { result = waitpid(pid, nil, WNOHANG) } while result == -1 && errno == EINTR
            return result == 0
        }
        for (signal, grace) in [(SIGTERM, 100), (SIGKILL, 250)] {
            guard stillRunning() else { return }
            _ = kill(pid, signal)
            let end = DispatchTime.now() + .milliseconds(grace)
            while DispatchTime.now() < end {
                guard stillRunning() else { return }
                usleep(5_000)
            }
        }
        // Reap a kernel-delayed exit without blocking the caller or a worker.
        let reaper = DispatchSource.makeTimerSource(queue: .global(qos: .utility))
        reaper.schedule(deadline: .now(), repeating: .seconds(1))
        reaper.setEventHandler {
            let result = waitpid(pid, nil, WNOHANG)
            if result == pid || (result == -1 && errno != EINTR) { reaper.cancel() }
        }
        reaper.activate()
    }

    /// Drain both pipes while the CLI runs. Waiting for exit first can block on
    /// a full pipe, and waiting for EOF can hang if a child keeps the pipe open.
    private static func run(
        _ path: String, arguments: [String], environment: [String: String],
        deadline: DispatchTime, cancellation: DispatchSemaphore
    ) -> ProcessResult {
        guard cancellation.wait(timeout: .now()) == .timedOut else { return .failure(.cancelled) }
        let pipes = [Pipe(), Pipe()]
        defer { for pipe in pipes { try? pipe.fileHandleForReading.close() } }
        let fds = pipes.map { $0.fileHandleForReading.fileDescriptor }
        for fd in fds {
            guard fcntl(fd, F_SETFL, O_NONBLOCK) == 0 else { return .failure(.launch) }
        }
        guard let pid = launch(path, arguments: arguments, environment: environment, pipes: pipes) else {
            return .failure(.launch)
        }
        defer { finish(pid) }

        var output = [Data(), Data()]
        var buffer = [UInt8](repeating: 0, count: 65_536)
        while DispatchTime.now() < deadline {
            var info = siginfo_t()
            // Keep the PID reserved until finish() reaps it, including on error.
            guard waitid(P_PID, id_t(pid), &info, WEXITED | WNOHANG | WNOWAIT) == 0 else {
                if errno == EINTR { continue }
                return .failure(.read)
            }
            var received = false
            for (index, fd) in fds.enumerated() {
                let count = read(fd, &buffer, buffer.count)
                if count > 0 {
                    guard output[index].count + count <= 1_048_576 else { return .failure(.outputLimit) }
                    output[index].append(contentsOf: buffer.prefix(count))
                    received = true
                } else if count < 0 && errno != EAGAIN && errno != EINTR {
                    return .failure(.read)
                }
            }
            if info.si_pid == pid && !received {
                return .success((info.si_status, String(decoding: output[0], as: UTF8.self),
                                String(decoding: output[1], as: UTF8.self)))
            }
            let wait = received ? DispatchTime.now() : min(deadline, .now() + .milliseconds(20))
            guard cancellation.wait(timeout: wait) == .timedOut else { return .failure(.cancelled) }
        }
        return .failure(.timedOut)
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
