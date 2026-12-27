import Foundation

/// Credentials being verified live only in the sign-in task. Never fall back to an
/// older Keychain entry when an editor has supplied credentials for a different draft.
public enum ProbeCredentials: Sendable {
    case manualToken(id: UUID, provider: ProviderKind, token: String)
    case webSession(id: UUID, provider: ProviderKind, payload: WebSessionPayload)

    @TaskLocal public static var draft: ProbeCredentials?

    static func manualToken(for profile: AccountProfile) -> String? {
        guard profile.provider != .claude, case .manualToken(let key) = profile.authSource else { return nil }
        if let draft {
            guard case .manualToken(profile.id, profile.provider, let token) = draft else { return nil }
            return bearer(token)
        }
        guard profile.hasBoundCredential else { return nil }
        return bearer(KeychainHelper.readSecret(service: KeychainHelper.shadowTrackerService, account: key))
    }

    static func webSession(for profile: AccountProfile) async -> WebSessionPayload? {
        guard profile.provider != .claude, case .webSession(let key) = profile.authSource else { return nil }
        if let draft {
            guard case .webSession(profile.id, profile.provider, let payload) = draft,
                  payload.provider == nil || payload.provider == profile.provider else { return nil }
            return payload
        }
        guard profile.hasBoundCredential, let payload = WebSessionPayload.load(keychainAccount: key),
              payload.provider == profile.provider else { return nil }
        return await OAuthManager.refreshIfNeeded(provider: profile.provider, payload: payload, keychainAccount: key)
    }

    /// Older versions offered a file picker for single-session formats. Match
    /// any explicit selection rather than silently using the only entry.
    static func matches(_ key: String, identifiers: String?...) -> Bool {
        key.isEmpty || identifiers.contains { identifier in
            guard let identifier else { return false }
            return identifier == key || (key.contains("@") && key.caseInsensitiveCompare(identifier) == .orderedSame)
        }
    }

    /// Never send an entire credential file or cookie header as a bearer token.
    static func bearer(_ value: String?) -> String? {
        guard let token = value?.trimmingCharacters(in: .whitespacesAndNewlines), !token.isEmpty,
              token.rangeOfCharacter(from: .whitespacesAndNewlines.union(.controlCharacters)) == nil,
              !token.drop(while: { $0 != "=" }).contains(where: { $0 != "=" }),
              !token.contains(where: { "{}[]\";".contains($0) }) else { return nil }
        return token
    }
}
