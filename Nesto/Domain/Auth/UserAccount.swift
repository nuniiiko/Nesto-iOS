//
//  UserAccount.swift
//  Nesto
//

import Foundation

// MARK: - AuthProvider

/// Hesabın nasıl oluşturulduğu.
nonisolated enum AuthProvider: String, CaseIterable {
    case password
    case apple

    var title: String {
        switch self {
        case .password: return "E-posta ve şifre"
        case .apple: return "Apple ile giriş"
        }
    }
}

// MARK: - UserAccount

/// Oturum açmış kullanıcının hesabı.
///
/// Şifre bu modelde yoktur: şifrenin özeti yalnızca Anahtar Zinciri'nde tutulur.
nonisolated struct UserAccount: Identifiable, Hashable {
    let id: String
    var firstName: String
    var lastName: String
    /// Apple, kullanıcı e-postasını gizlerse boş olabilir.
    var email: String
    let provider: AuthProvider
    let createdAt: Date
    /// Kullanıcının onayladığı aydınlatma metni sürümü ve tarihi (KVKK).
    let privacyNoticeVersion: String
    let privacyNoticeAcceptedAt: Date
    /// Hesabın yetkisi. Yeni hesaplar kullanıcı olarak açılır.
    var role: AccountRole = .user

    var fullName: String {
        [firstName, lastName].filter { !$0.isEmpty }.joined(separator: " ")
    }
}

// MARK: - AppleCredential

/// Apple ile girişten dönen bilgiler.
///
/// Ad ve e-posta Apple tarafından yalnızca ilk girişte verilir; sonraki girişlerde `nil` gelir.
nonisolated struct AppleCredential: Hashable {
    let userId: String
    let email: String?
    let givenName: String?
    let familyName: String?
}
