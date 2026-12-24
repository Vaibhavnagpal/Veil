import Foundation
import Security

/// Minimal Keychain wrapper for storing API keys securely.
///
/// Keys live in the login keychain as generic-password items, so they
/// are not written to disk in plaintext (unlike UserDefaults) and never
/// end up in a committed file.
enum KeychainStore {

    private static let service = "com.vaibhavnagpal.Veil"

    static func set(_ value: String, for account: String) {
        let base: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]
        // Replace any existing item.
        SecItemDelete(base as CFDictionary)
        guard !value.isEmpty else { return }

        var add = base
        add[kSecValueData as String] = Data(value.utf8)
        SecItemAdd(add as CFDictionary, nil)
    }

    static func get(_ account: String) -> String {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        var item: CFTypeRef?
        guard SecItemCopyMatching(query as CFDictionary, &item) == errSecSuccess,
              let data = item as? Data,
              let str = String(data: data, encoding: .utf8)
        else { return "" }
        return str
    }
}
