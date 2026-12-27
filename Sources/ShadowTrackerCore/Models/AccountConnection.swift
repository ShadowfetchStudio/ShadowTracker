import Foundation

/// Verifies a proposed connection in memory before changing the saved profile or Keychain.
@MainActor
public struct AccountConnection {
    public struct Failure: LocalizedError {
        let message: String
        public var errorDescription: String? { message }
        init(_ message: String) { self.message = message }
    }

    // The test seam keeps verification, cancellation and disk failure tests away from Keychain.
    struct Storage {
        var write: (String, String) async -> Bool
        var remove: (String) -> Bool
    }

    private let engine: UsageMonitorEngine
    private let storage: Storage

    public init(engine: UsageMonitorEngine) {
        self.init(engine: engine, storage: Storage(
            write: { secret, key in
                await Task.detached {
                    KeychainHelper.saveToken(secret, forAccountKey: key)
                }.value
            },
            remove: { KeychainHelper.deleteToken(forAccountKey: $0) }
        ))
    }

    init(engine: UsageMonitorEngine, storage: Storage) {
        self.engine = engine
        self.storage = storage
    }

    public func save(
        _ proposed: AccountProfile,
        replacing original: AccountProfile?,
        credential: ProbeCredentials? = nil
    ) async throws -> AccountProfile {
        var profile = proposed
        var pending: (key: String, secret: String)?

        func checkCurrent() throws {
            try Task.checkCancellation()
            guard !engine.isDemoMode else { throw Failure("Exit the preview to connect an account.") }
            let current = engine.profiles.first { $0.id == proposed.id }
            guard current?.matchesEditor(original) ?? (original == nil),
                  original == nil || original?.provider == proposed.provider else {
                throw Failure("This account changed while you were editing. Reopen it and try again.")
            }
        }

        try checkCurrent()
        if proposed.provider == .claude {
            let message = "Choose a local Claude Code status-line folder."
            guard credential == nil else { throw Failure(message) }
            switch proposed.authSource {
            case .autoDetect, .customDirectory: break
            default: throw Failure(message)
            }
        }
        // A new key protects the previous session if storing the replacement profile fails.
        switch credential {
        case .webSession(proposed.id, proposed.provider, let payload):
            guard payload.provider == proposed.provider,
                  ProbeCredentials.bearer(payload.accessToken) != nil, let secret = payload.encoded() else {
                throw Failure("Sign-in did not return a usable session. Try again.")
            }
            let key = "websession-\(proposed.provider.rawValue)-\(UUID().uuidString)"
            profile.authSource = .webSession(keychainAccount: key)
            profile.accountIdentifier = payload.email
            pending = (key, secret)
        case .manualToken(proposed.id, proposed.provider, let token):
            guard let secret = ProbeCredentials.bearer(token) else { throw Failure("Enter a valid access token.") }
            let key = "account-\(proposed.provider.rawValue)-\(UUID().uuidString)"
            profile.authSource = .manualToken(keychainAccount: key)
            profile.accountIdentifier = nil
            pending = (key, secret)
        case nil:
            if proposed.authSource != original?.authSource {
                switch proposed.authSource {
                case .webSession: throw Failure("Continue in your browser to connect this account.")
                case .manualToken: throw Failure("Enter an access token to connect this account.")
                default: break
                }
            }
        default:
            throw Failure("Sign in again for the selected account.")
        }

        var snapshot: UsageSnapshot?
        if profile.authSource != original?.authSource {
            let result = await ProbeCredentials.$draft.withValue(credential) {
                await engine.verifyDraft(profile)
            }
            try checkCurrent()
            guard result.isVerified, result.snapshot.state == .ok,
                  result.snapshot.provider == profile.provider, result.snapshot.accountID == profile.id,
                  !result.snapshot.windows.isEmpty || result.snapshot.credits != nil else {
                throw Failure(result.snapshot.state.statusMessage ?? "No usage data was returned. Check the account and try again.")
            }
            if let email = result.snapshot.accountEmail, !email.isEmpty {
                profile.accountIdentifier = email
            }
            if let expected = original?.accountIdentifier, expected.contains("@"),
               let actual = profile.accountIdentifier, actual.contains("@"),
               expected.caseInsensitiveCompare(actual) != .orderedSame {
                throw Failure("This sign-in belongs to another account. Choose the original account or add a separate one.")
            }
            snapshot = result.snapshot
        }

        let stage = try pending.map { try engine.stageCredential($0.key) }
        if let pending, let stage, !(await storage.write(pending.secret, pending.key)) {
            engine.finishCredential(stage)
            throw Failure("Keychain couldn’t save the connection. Unlock your keychain and try again.")
        }
        do {
            try checkCurrent()
            let saved = original == nil
                ? engine.addProfile(profile, verifiedSnapshot: snapshot)
                : engine.updateProfile(profile, verifiedSnapshot: snapshot)
            guard saved else {
                throw Failure(engine.persistenceError ?? "Couldn’t save the account. Check storage and try again.")
            }
            if let stage { engine.finishCredential(stage) }
            return engine.profiles.first { $0.id == profile.id } ?? profile
        } catch {
            if let stage { engine.finishCredential(stage, rollback: storage.remove) }
            throw error
        }
    }
}
