import Foundation

/// The server response can contain account secrets. Persist a short recovery
/// instruction only, and distinguish a rejected credential from a network failure.
enum UsageRequest {
    static func fetch(
        _ request: URLRequest,
        profile: AccountProfile,
        source: String,
        parse: (Data) -> UsageSnapshot?
    ) async -> UsageSnapshot {
        let state: AccountHealthState
        do {
            let (data, response) = try await ProbeUtilities.session.data(for: request)
            if let failure = failure(for: (response as? HTTPURLResponse)?.statusCode, provider: profile.provider) {
                state = failure
            } else if let snapshot = parse(data) {
                return checkingIdentity(snapshot, for: profile)
            } else {
                state = .error(message: "No readable usage data came back from \(profile.provider.displayName). Try refreshing later.")
            }
        } catch {
            state = .error(message: "Couldn’t reach \(profile.provider.displayName). Check your connection and refresh.")
        }
        return UsageSnapshot(accountID: profile.id, provider: profile.provider, state: state, sourceLabel: source)
    }

    static func failure(for status: Int?, provider: ProviderKind) -> AccountHealthState? {
        switch status ?? 0 {
        case 200...299:
            return nil
        case 401:
            return .authRequired(message: "\(provider.displayName) did not accept this session. Sign in again or update the account credentials.")
        case 403:
            return .authRequired(message: "\(provider.displayName) denied access to usage. Check the account and its permissions.")
        case 429:
            return .error(message: "\(provider.displayName) is limiting requests. Wait a few minutes before refreshing.")
        default:
            return .error(message: "\(provider.displayName) usage is unavailable. Try refreshing later.")
        }
    }

    static func checkingIdentity(_ snapshot: UsageSnapshot, for profile: AccountProfile) -> UsageSnapshot {
        // An optional display handle is not necessarily an email. Only compare two emails.
        guard let expected = profile.accountIdentifier, expected.contains("@"),
              let actual = snapshot.accountEmail, actual.contains("@"),
              expected.caseInsensitiveCompare(actual) != .orderedSame else { return snapshot }
        return UsageSnapshot(
            accountID: profile.id, provider: profile.provider,
            state: .authRequired(message: "These credentials belong to a different account. Check the email or add a separate account."),
            sourceLabel: snapshot.sourceLabel
        )
    }
}
