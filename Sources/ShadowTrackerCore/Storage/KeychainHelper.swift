import Foundation
import Security
import LocalAuthentication

/// Lightweight, thread-safe wrapper around macOS Keychain Services.
public enum KeychainHelper {
    public static let shadowTrackerService = "com.shadowfetch.shadowtracker.tokens"

    private static let mutationLock = NSLock()

    /// Keep OSStatus handling and account scoping in the same path for tests and Keychain.
    struct Writes: Sendable {
        let update: @Sendable ([String: Any], [String: Any]) -> OSStatus
        let add: @Sendable ([String: Any]) -> OSStatus
        let loadSession: @Sendable (String) -> WebSessionPayload?

        static let system = Writes(
            update: { SecItemUpdate($0 as CFDictionary, $1 as CFDictionary) },
            add: { SecItemAdd($0 as CFDictionary, nil) },
            loadSession: { WebSessionPayload.load(keychainAccount: $0) }
        )
    }

    /// Discovery asks only whether a matching item exists. Do not request its data
    /// or trigger a Keychain prompt before the user chooses to import the account.
    public static func containsSecret(service: String, account: String? = nil) -> Bool {
        let context = LAContext()
        context.interactionNotAllowed = true
        var query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecUseAuthenticationContext as String: context,
            kSecMatchLimit as String: kSecMatchLimitOne,
        ]
        if let account, !account.isEmpty {
            query[kSecAttrAccount as String] = account
        }
        return SecItemCopyMatching(query as CFDictionary, nil) == errSecSuccess
    }

    /// Read a UTF-8 string secret from macOS Keychain.
    public static func readSecret(service: String, account: String? = nil) -> String? {
        var query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne,
        ]
        if let account, !account.isEmpty {
            query[kSecAttrAccount as String] = account
        }

        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        guard status == errSecSuccess, let data = result as? Data else {
            return nil
        }
        return String(data: data, encoding: .utf8)
    }

    /// Save or update a token under ShadowTracker's own Keychain service.
    @discardableResult
    public static func saveToken(_ token: String, forAccountKey accountKey: String) -> Bool {
        saveToken(token, forAccountKey: accountKey, using: .system)
    }

    static func saveToken(_ token: String, forAccountKey accountKey: String, using writes: Writes) -> Bool {
        guard !accountKey.isEmpty, !token.isEmpty, let data = token.data(using: .utf8) else { return false }
        mutationLock.lock()
        defer { mutationLock.unlock() }

        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: shadowTrackerService,
            kSecAttrAccount as String: accountKey,
        ]

        let attributes: [String: Any] = [
            kSecValueData as String: data,
            kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly,
        ]

        switch writes.update(query, attributes) {
        case errSecSuccess: return true
        case errSecItemNotFound:
            let addQuery = query.merging(attributes) { _, attribute in attribute }
            return writes.add(addQuery) == errSecSuccess
        default: return false
        }
    }

    /// A refresh can finish after sign-out or replacement. Only update the same
    /// session, under the same key, and never create a new entry during refresh.
    static func updateSession(
        _ json: String, accountKey: String, replacing old: WebSessionPayload, using writes: Writes
    ) -> Bool {
        guard !accountKey.isEmpty, !json.isEmpty else { return false }
        mutationLock.lock()
        defer { mutationLock.unlock() }
        guard !Task.isCancelled, writes.loadSession(accountKey) == old else { return false }
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: shadowTrackerService,
            kSecAttrAccount as String: accountKey,
        ]
        let attributes = [kSecValueData as String: Data(json.utf8)]
        // The Keychain read itself can outlive the request.
        guard !Task.isCancelled else { return false }
        return writes.update(query, attributes) == errSecSuccess
    }

    /// Delete a token stored under ShadowTracker's own Keychain service.
    @discardableResult
    public static func deleteToken(forAccountKey accountKey: String) -> Bool {
        guard !accountKey.isEmpty else { return false }
        mutationLock.lock()
        defer { mutationLock.unlock() }
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: shadowTrackerService,
            kSecAttrAccount as String: accountKey,
        ]
        let status = SecItemDelete(query as CFDictionary)
        return status == errSecSuccess || status == errSecItemNotFound
    }
}
