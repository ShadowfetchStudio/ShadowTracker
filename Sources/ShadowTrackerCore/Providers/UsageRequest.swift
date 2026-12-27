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
            let http = response as? HTTPURLResponse
            if let deadline = retryDeadline(for: http) {
                return rateLimited(profile: profile, source: source, until: deadline, unavailable: http?.statusCode == 503)
            } else if let failure = failure(for: http?.statusCode, provider: profile.provider) {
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

    /// Retry-After accepts a delay in seconds or an HTTP date. An invalid or missing
    /// header still warrants a pause. Never put raw response text in the snapshot.
    static func retryDeadline(for response: HTTPURLResponse?, now: Date = Date()) -> Date? {
        guard let response, [429, 503].contains(response.statusCode) else { return nil }
        let value = response.value(forHTTPHeaderField: "Retry-After")?.trimmingCharacters(in: .whitespaces) ?? ""
        if response.statusCode == 503 && value.isEmpty { return nil }
        if !value.isEmpty, value.utf8.allSatisfy({ (48...57).contains($0) }),
           let seconds = TimeInterval(value), seconds <= 253_402_300_799 - now.timeIntervalSince1970 {
            // The snapshot store encodes dates to whole seconds. Don't round down on relaunch.
            return Date(timeIntervalSince1970: ceil(now.timeIntervalSince1970 + seconds))
        }
        if !value.isEmpty, value.utf8.count <= 64 {
            let formatter = DateFormatter()
            formatter.locale = Locale(identifier: "en_US_POSIX")
            formatter.timeZone = TimeZone(secondsFromGMT: 0)
            formatter.dateFormat = "EEE, dd MMM yyyy HH:mm:ss 'GMT'"
            if let date = formatter.date(from: value) { return max(now, date) }
        }
        return Date(timeIntervalSince1970: ceil(now.timeIntervalSince1970 + 120))
    }

    static func waiting(profile: AccountProfile, until deadline: Date) -> UsageSnapshot {
        let time = deadline.formatted(date: .abbreviated, time: .standard)
        var snapshot = UsageSnapshot(accountID: profile.id, provider: profile.provider,
                                     state: .error(message: "Checks paused. Try again after \(time)."),
                                     sourceLabel: "Waiting")
        snapshot.retryAfter = deadline
        return snapshot
    }

    static func rateLimited(profile: AccountProfile, source: String, until deadline: Date,
                            unavailable: Bool = false) -> UsageSnapshot {
        let time = deadline.formatted(date: .abbreviated, time: .standard)
        let reason = unavailable ? "is temporarily unavailable" : "is limiting requests"
        let message = "\(profile.provider.displayName) \(reason). Try again after \(time)."
        var snapshot = UsageSnapshot(accountID: profile.id, provider: profile.provider,
                                     state: .error(message: message), sourceLabel: source)
        snapshot.retryAfter = deadline
        return snapshot
    }

    private static func failure(for status: Int?, provider: ProviderKind) -> AccountHealthState? {
        switch status ?? 0 {
        case 200...299:
            return nil
        case 401:
            return .authRequired(message: "\(provider.displayName) did not accept this session. Sign in again or update the account credentials.")
        case 403:
            return .authRequired(message: "\(provider.displayName) denied access to usage. Check the account and its permissions.")
        default:
            return .error(message: "\(provider.displayName) usage is unavailable. Try refreshing later.")
        }
    }

    static func checkingIdentity(_ snapshot: UsageSnapshot, for profile: AccountProfile) -> UsageSnapshot {
        // Other providers may use an arbitrary display handle. Only Cockpit also
        // binds a credential-file selector, which must survive cache restoration.
        let wrongEmail: Bool
        if let expected = profile.accountIdentifier, expected.contains("@"),
           let actual = snapshot.accountEmail, actual.contains("@") {
            wrongEmail = expected.caseInsensitiveCompare(actual) != .orderedSame
        } else {
            wrongEmail = false
        }
        guard wrongEmail || !AntigravityProbe.matchesSelector(snapshot, for: profile) else { return snapshot }
        return UsageSnapshot(
            accountID: profile.id, provider: profile.provider,
            state: .authRequired(message: "These credentials belong to a different account. Check the account or add a separate one."),
            sourceLabel: snapshot.sourceLabel
        )
    }
}
