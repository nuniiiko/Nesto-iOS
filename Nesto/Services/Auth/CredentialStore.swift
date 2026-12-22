//
//  CredentialStore.swift
//  Nesto
//

import Foundation
import Security

// MARK: - CredentialStoreProtocol

/// Şifre özetlerinin saklandığı yer. Testlerde bellek içi bir sürüm kullanılır.
protocol CredentialStoreProtocol: AnyObject {
    func save(_ hash: PasswordHash, for accountId: String) throws
    func load(for accountId: String) throws -> PasswordHash?
    func delete(for accountId: String) throws
}

// MARK: - KeychainCredentialStore

/// Şifre özetini iOS Anahtar Zinciri'nde saklar.
///
/// `WhenUnlockedThisDeviceOnly`: özet yalnızca cihaz kilidi açıkken okunabilir, iCloud
/// yedeğine ya da başka bir cihaza taşınmaz.
final class KeychainCredentialStore: CredentialStoreProtocol {

    // MARK: - Properties

    private let service: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    // MARK: - Init

    init(service: String = "com.nesto.ios.credentials") {
        self.service = service
    }

    // MARK: - CredentialStoreProtocol

    func save(_ hash: PasswordHash, for accountId: String) throws {
        let data = try encoder.encode(hash)
        try? delete(for: accountId)
        var item = query(for: accountId)
        item[kSecValueData as String] = data
        item[kSecAttrAccessible as String] = kSecAttrAccessibleWhenUnlockedThisDeviceOnly
        guard SecItemAdd(item as CFDictionary, nil) == errSecSuccess else {
            throw AuthError.storageFailed
        }
    }

    func load(for accountId: String) throws -> PasswordHash? {
        var item = query(for: accountId)
        item[kSecReturnData as String] = true
        item[kSecMatchLimit as String] = kSecMatchLimitOne

        var result: AnyObject?
        let status = SecItemCopyMatching(item as CFDictionary, &result)
        if status == errSecItemNotFound { return nil }
        guard status == errSecSuccess, let data = result as? Data else { throw AuthError.storageFailed }
        return try decoder.decode(PasswordHash.self, from: data)
    }

    func delete(for accountId: String) throws {
        let status = SecItemDelete(query(for: accountId) as CFDictionary)
        guard status == errSecSuccess || status == errSecItemNotFound else { throw AuthError.storageFailed }
    }

    // MARK: - Helpers

    private func query(for accountId: String) -> [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: accountId
        ]
    }
}
