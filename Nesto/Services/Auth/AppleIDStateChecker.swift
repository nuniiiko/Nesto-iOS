//
//  AppleIDStateChecker.swift
//  Nesto
//

import AuthenticationServices
import Foundation

// MARK: - AppleIDStateChecking

/// Kullanıcı Ayarlar'dan "Apple ile Giriş" iznini geri aldıysa oturum kapatılmalıdır.
protocol AppleIDStateChecking: AnyObject {
    func isRevoked(userId: String) async -> Bool
}

// MARK: - AppleIDStateChecker

final class AppleIDStateChecker: AppleIDStateChecking {

    func isRevoked(userId: String) async -> Bool {
        // Ağ ya da simülatör kaynaklı hatalarda oturum kapatılmaz; yalnızca açık iptal dikkate alınır.
        let state = try? await ASAuthorizationAppleIDProvider().credentialState(forUserID: userId)
        return state == .revoked
    }
}
