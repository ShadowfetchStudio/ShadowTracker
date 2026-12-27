import Foundation
import Network

/// Lightweight local HTTP callback server on 127.0.0.1 for OAuth 2.0 PKCE redirects.
/// Opens either a fixed port (e.g. 1455 for Codex) or an ephemeral OS-assigned port (e.g. Claude),
/// captures `?code=...&state=...`, verifies `state`, and serves a clean confirmation page.
public final class LoopbackCallbackServer: @unchecked Sendable {
    public enum CallbackError: LocalizedError, Sendable {
        case bindFailed(String)
        case invalidState
        case authorizationDenied(String)
        case missingCode
        case cancelled
        case timedOut

        public var errorDescription: String? {
            switch self {
            case .bindFailed(let detail): return "Could not start local OAuth callback listener: \(detail)"
            case .invalidState: return "OAuth state mismatch. Please try signing in again."
            case .authorizationDenied(let reason): return "Sign-in was denied: \(reason)"
            case .missingCode: return "OAuth callback did not include an authorization code."
            case .cancelled: return "Sign-in was cancelled."
            case .timedOut: return "Browser sign-in timed out. Try signing in again."
            }
        }
    }

    private let listener: NWListener
    private let queue = DispatchQueue(label: "com.shadowfetch.shadowtracker.oauth.loopback")
    private let expectedState: String
    private let callbackPath: String
    public private(set) var port: UInt16
    public var redirectURI: String { "http://localhost:\(port)\(callbackPath)" }

    private var continuation: CheckedContinuation<String, Error>?
    private let lock = NSLock()
    private var result: Result<String, Error>?
    private var hasWaiter = false

    private init(listener: NWListener, port: UInt16, expectedState: String, callbackPath: String) {
        self.listener = listener
        self.port = port
        self.expectedState = expectedState
        self.callbackPath = callbackPath
    }

    public static func start(
        expectedState: String,
        preferredPort: UInt16? = nil,
        path: String = "/callback"
    ) async throws -> LoopbackCallbackServer {
        let params = NWParameters.tcp
        params.requiredInterfaceType = .loopback
        params.acceptLocalOnly = true

        let listener: NWListener
        do {
            if let preferredPort, let nwPort = NWEndpoint.Port(rawValue: preferredPort) {
                listener = try NWListener(using: params, on: nwPort)
            } else {
                listener = try NWListener(using: params)
            }
        } catch {
            throw CallbackError.bindFailed(error.localizedDescription)
        }

        let server = LoopbackCallbackServer(
            listener: listener,
            port: preferredPort ?? 0,
            expectedState: expectedState,
            callbackPath: path
        )
        server.installConnectionHandler()

        let actualPort: UInt16 = try await withCheckedThrowingContinuation { cont in
            let resumed = LockedFlag()
            listener.stateUpdateHandler = { state in
                switch state {
                case .ready:
                    guard resumed.trySet() else { return }
                    if let port = listener.port?.rawValue {
                        cont.resume(returning: port)
                    } else {
                        cont.resume(throwing: CallbackError.bindFailed("No port available."))
                    }
                case .waiting(let error), .failed(let error):
                    if resumed.trySet() {
                        listener.cancel()
                        cont.resume(throwing: CallbackError.bindFailed(error.localizedDescription))
                    }
                case .cancelled:
                    if resumed.trySet() {
                        cont.resume(throwing: CallbackError.cancelled)
                    }
                default:
                    break
                }
            }
            server.queue.asyncAfter(deadline: .now() + 5) {
                if resumed.trySet() {
                    listener.cancel()
                    cont.resume(throwing: CallbackError.bindFailed("Timed out."))
                }
            }
            listener.start(queue: server.queue)
        }

        listener.stateUpdateHandler = nil
        if Task.isCancelled {
            server.cancel()
            throw CancellationError()
        }
        server.port = actualPort
        return server
    }

    private func installConnectionHandler() {
        listener.newConnectionHandler = { [weak self] connection in
            self?.handleConnection(connection)
        }
    }

    deinit { listener.cancel() }

    public func waitForCode(timeout: TimeInterval = 300) async throws -> String {
        try await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { cont in
                lock.lock()
                guard !hasWaiter else {
                    lock.unlock()
                    cont.resume(throwing: CallbackError.cancelled)
                    return
                }
                hasWaiter = true
                // A browser with a remembered login can return before the UI calls wait.
                if let result {
                    lock.unlock()
                    cont.resume(with: result)
                    return
                }
                continuation = cont
                lock.unlock()
                queue.asyncAfter(deadline: .now() + min(max(timeout, 0), 3600)) { [weak self] in
                    self?.finish(with: .failure(CallbackError.timedOut))
                }
            }
        } onCancel: {
            self.cancel()
        }
    }

    public func cancel() {
        finish(with: .failure(CallbackError.cancelled))
    }

    private func finish(with result: Result<String, Error>) {
        lock.lock()
        guard self.result == nil else {
            lock.unlock()
            return
        }
        self.result = result
        let cont = continuation
        continuation = nil
        lock.unlock()
        listener.cancel()
        cont?.resume(with: result)
    }

    private func handleConnection(_ connection: NWConnection) {
        connection.start(queue: queue)
        queue.asyncAfter(deadline: .now() + 5) { [weak connection] in connection?.cancel() }
        receiveRequestLine(connection, prefix: Data())
    }

    private func receiveRequestLine(_ connection: NWConnection, prefix: Data) {
        let limit = 16_384
        connection.receive(minimumIncompleteLength: 1, maximumLength: limit - prefix.count) {
            [weak self] data, _, complete, error in
            guard let self, let data, !data.isEmpty, error == nil else {
                connection.cancel()
                return
            }
            let request = prefix + data
            guard let end = request.range(of: Data([13, 10])) else {
                if request.count < limit && !complete {
                    self.receiveRequestLine(connection, prefix: request)
                } else {
                    self.sendHTTP(connection, status: "400 Bad Request", body: "Invalid request.")
                }
                return
            }
            let line = String(decoding: request[..<end.lowerBound], as: UTF8.self)
            self.respond(to: line, on: connection)
        }
    }

    private func respond(to line: String, on connection: NWConnection) {
        let parts = line.split(separator: " ")
        guard parts.count == 3, parts[0] == "GET",
              let url = URLComponents(string: String(parts[1])), url.scheme == nil,
              url.host == nil, url.path == callbackPath else {
            sendHTTP(connection, status: "404 Not Found", body: "Not found.")
            return
        }
        let items = url.queryItems ?? []
        func values(_ key: String) -> [URLQueryItem] { items.filter { $0.name == key } }
        let states = values("state"), codes = values("code"), errors = values("error")
        // Ignore unrelated tabs and malformed requests without ending a legitimate login.
        guard states.count == 1, states.first?.value == expectedState,
              codes.count + errors.count == 1 else {
            sendHTTP(connection, status: "400 Bad Request", body: "Invalid sign-in request. Return to ShadowTracker.")
            return
        }
        if let error = errors.first?.value, !error.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            sendHTML(connection, title: "Sign-In Cancelled", heading: "Sign-in was not approved",
                     detail: "Return to ShadowTracker to try again.")
            finish(with: .failure(CallbackError.authorizationDenied("Authorization was not granted.")))
        } else if let code = codes.first?.value, !code.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            sendHTML(connection, title: "Return to ShadowTracker", heading: "Approval received",
                     detail: "Return to ShadowTracker to check account verification. You can close this tab.")
            finish(with: .success(code))
        } else {
            sendHTTP(connection, status: "400 Bad Request", body: "Missing code. Return to ShadowTracker.")
        }
    }

    private func sendHTML(_ connection: NWConnection, title: String, heading: String, detail: String) {
        let html = """
        <!doctype html>
        <html lang="en"><head><meta charset="utf-8"><title>\(title)</title>
        <style>
        body{font-family:-apple-system,BlinkMacSystemFont,"SF Pro Display",sans-serif;background:#0d0f14;color:#f5f5f7;display:flex;align-items:center;justify-content:center;min-height:100vh;margin:0}
        .card{background:#181b23;border:1px solid rgba(255,255,255,.1);border-radius:18px;padding:32px 36px;max-width:420px;text-align:center;box-shadow:0 20px 60px rgba(0,0,0,.45)}
        h1{font-size:20px;font-weight:600;margin:0 0 10px}
        p{font-size:14px;color:#a1a1a6;margin:0;line-height:1.5}
        </style></head><body><div class="card"><h1>\(heading)</h1><p>\(detail)</p></div></body></html>
        """
        sendHTTP(connection, status: "200 OK", contentType: "text/html; charset=utf-8", body: html)
    }

    private func sendHTTP(_ connection: NWConnection, status: String, contentType: String = "text/plain", body: String) {
        let bodyData = Data(body.utf8)
        let header = "HTTP/1.1 \(status)\r\nContent-Type: \(contentType)\r\nContent-Length: \(bodyData.count)\r\nCache-Control: no-store\r\nReferrer-Policy: no-referrer\r\nContent-Security-Policy: default-src 'none'; style-src 'unsafe-inline'; frame-ancestors 'none'\r\nConnection: close\r\n\r\n"
        var response = Data(header.utf8)
        response.append(bodyData)
        connection.send(content: response, completion: .contentProcessed { _ in
            connection.cancel()
        })
    }
}

private final class LockedFlag: @unchecked Sendable {
    private let lock = NSLock()
    private var flag = false

    func trySet() -> Bool {
        lock.lock()
        defer { lock.unlock() }
        if flag { return false }
        flag = true
        return true
    }
}
