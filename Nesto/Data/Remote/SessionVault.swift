//
//  SessionVault.swift
//  Nesto
//

import Foundation
import Security

// MARK: - SessionVaultProtocol

/// Sunucu oturumunun saklandığı yer. Testlerde bellek içi bir sürüm kullanılır.
protocol SessionVaultProtocol: AnyObject {
    func load() -> RemoteSession?
    func save(_ session: RemoteSession)
    func clear()
}

// MARK: - KeychainSessionVault

/// Oturumu iOS Anahtar Zinciri'nde saklar; iCloud yedeğine ya da başka bir cihaza taşınmaz.
final class KeychainSessionVault: SessionVaultProtocol {

    // MARK: - Properties

    private let query: [String: Any] = [
        kSecClass as String: kSecClassGenericPassword,
        kSecAttrService as String: "com.nesto.ios.remote-session",
        kSecAttrAccount as String: "current"
    ]

    // MARK: - SessionVaultProtocol

    func load() -> RemoteSession? {
        var item = query
        item[kSecReturnData as String] = true
        item[kSecMatchLimit as String] = kSecMatchLimitOne
        var result: AnyObject?
        guard SecItemCopyMatching(item as CFDictionary, &result) == errSecSuccess, let data = result as? Data else { return nil }
        return try? JSONDecoder().decode(RemoteSession.self, from: data)
    }

    /// Yazılamazsa oturum yalnızca uygulama açık olduğu sürece geçerli kalır.
    func save(_ session: RemoteSession) {
        guard let data = try? JSONEncoder().encode(session) else { return }
        clear()
        var item = query
        item[kSecValueData as String] = data
        item[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        SecItemAdd(item as CFDictionary, nil)
    }

    func clear() {
        SecItemDelete(query as CFDictionary)
    }
}
