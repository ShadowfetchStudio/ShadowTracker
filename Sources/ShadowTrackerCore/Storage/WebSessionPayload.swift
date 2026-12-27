import Foundation

/// Per-account browser session. Older entries predate provider binding.
public struct WebSessionPayload: Codable, Sendable, Equatable {
    public var provider: ProviderKind?
    public var accessToken: String?
    public var refreshToken: String?
    public var expiresAt: Date?
    public var cookieHeader: String?
    public var email: String?
    public var organizationID: String?
    public var planName: String?
    public var signedInAt: Date

    public init(
        accessToken: String? = nil,
        refreshToken: String? = nil,
        expiresAt: Date? = nil,
        cookieHeader: String? = nil,
        email: String? = nil,
        organizationID: String? = nil,
        planName: String? = nil,
        signedInAt: Date = Date(),
        provider: ProviderKind? = nil
    ) {
        self.accessToken = accessToken
        self.refreshToken = refreshToken
        self.expiresAt = expiresAt
        self.cookieHeader = cookieHeader
        self.email = email
        self.organizationID = organizationID
        self.planName = planName
        self.signedInAt = signedInAt
        self.provider = provider
    }

    public static func keychainAccount(for profileID: UUID) -> String {
        "websession-\(profileID.uuidString)"
    }

    @discardableResult
    public func save(for profileID: UUID) -> Bool {
        save(keychainAccount: Self.keychainAccount(for: profileID))
    }

    @discardableResult
    public func save(keychainAccount: String) -> Bool {
        guard let json = encoded() else { return false }
        return KeychainHelper.saveToken(json, forAccountKey: keychainAccount)
    }

    func encoded() -> String? {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        guard let data = try? encoder.encode(self) else { return nil }
        return String(data: data, encoding: .utf8)
    }

    public static func load(keychainAccount: String) -> WebSessionPayload? {
        guard !keychainAccount.isEmpty, let raw = KeychainHelper.readSecret(
            service: KeychainHelper.shadowTrackerService,
            account: keychainAccount
        ), let data = raw.data(using: .utf8) else {
            return nil
        }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return try? decoder.decode(WebSessionPayload.self, from: data)
    }
}

/// Result returned when verifying an account's credentials or sign-in state.
public struct AccountVerificationResult: Sendable {
    public let isVerified: Bool
    public let email: String?
    public let planName: String?
    public let summary: String
    public let snapshot: UsageSnapshot

    public init(
        isVerified: Bool,
        email: String?,
        planName: String?,
        summary: String,
        snapshot: UsageSnapshot
    ) {
        self.isVerified = isVerified
        self.email = email
        self.planName = planName
        self.summary = summary
        self.snapshot = snapshot
    }
}
