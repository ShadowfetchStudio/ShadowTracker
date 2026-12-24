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

        public var errorDescription: String? {
            switch self {
            case .bindFailed(let detail): return "Could not start local OAuth callback listener: \(detail)"
            case .invalidState: return "OAuth state mismatch. Please try signing in again."
            case .authorizationDenied(let reason): return "Sign-in was denied: \(reason)"
            case .missingCode: return "OAuth callback did not include an authorization code."
            case .cancelled: return "Sign-in was cancelled."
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
    private var isFinished = false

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
        params.allowLocalEndpointReuse = true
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
                    if resumed.trySet(), let boundPort = listener.port?.rawValue {
                        cont.resume(returning: boundPort)
                    }
                case .failed(let error):
                    if resumed.trySet() {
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
            listener.start(queue: server.queue)
        }

        server.port = actualPort
        return server
    }

    private func installConnectionHandler() {
        listener.newConnectionHandler = { [weak self] connection in
            self?.handleConnection(connection)
        }
    }

    public func waitForCode() async throws -> String {
        try await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { cont in
                lock.lock()
                if isFinished {
                    lock.unlock()
                    cont.resume(throwing: CallbackError.cancelled)
                    return
                }
                self.continuation = cont
                lock.unlock()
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
        guard !isFinished else {
            lock.unlock()
            return
        }
        isFinished = true
        let cont = continuation
        continuation = nil
        lock.unlock()

        listener.cancel()
        cont?.resume(with: result)
    }

    private func handleConnection(_ connection: NWConnection) {
        connection.start(queue: queue)
        connection.receive(minimumIncompleteLength: 1, maximumLength: 16_384) { [weak self] data, _, _, _ in
            guard let self else {
                connection.cancel()
                return
            }
            guard let data, let requestText = String(data: data, encoding: .utf8),
                  let firstLine = requestText.components(separatedBy: "\r\n").first else {
                connection.cancel()
                return
            }

            let parts = firstLine.split(separator: " ")
            guard parts.count >= 2 else {
                connection.cancel()
                return
            }

            let target = String(parts[1])
            guard let components = URLComponents(string: "http://localhost\(target)") else {
                connection.cancel()
                return
            }

            if components.path != self.callbackPath {
                self.sendHTTP(connection, status: "404 Not Found", body: "Not found")
                return
            }

            let queryItems = components.queryItems ?? []
            let queryMap = Dictionary(uniqueKeysWithValues: queryItems.compactMap { item in
                item.value.map { (item.name, $0) }
            })

            if let errorMsg = queryMap["error_description"] ?? queryMap["error"] {
                self.sendHTML(
                    connection,
                    title: "Sign-In Cancelled",
                    heading: "ShadowTracker could not complete sign-in",
                    detail: errorMsg
                )
                self.finish(with: .failure(CallbackError.authorizationDenied(errorMsg)))
                return
            }

            guard queryMap["state"] == self.expectedState else {
                self.sendHTML(
                    connection,
                    title: "Invalid Request",
                    heading: "Sign-in state mismatch",
                    detail: "Please return to ShadowTracker and try signing in again."
                )
                self.finish(with: .failure(CallbackError.invalidState))
                return
            }

            guard let code = queryMap["code"], !code.isEmpty else {
                self.sendHTML(
                    connection,
                    title: "Missing Code",
                    heading: "No authorization code received",
                    detail: "Please return to ShadowTracker and try again."
                )
                self.finish(with: .failure(CallbackError.missingCode))
                return
            }

            self.sendHTML(
                connection,
                title: "Signed In",
                heading: "Signed in to ShadowTracker",
                detail: "Your account is being verified. You can close this browser tab."
            )
            self.finish(with: .success(code))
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
        let header = "HTTP/1.1 \(status)\r\nContent-Type: \(contentType)\r\nContent-Length: \(bodyData.count)\r\nConnection: close\r\n\r\n"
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
