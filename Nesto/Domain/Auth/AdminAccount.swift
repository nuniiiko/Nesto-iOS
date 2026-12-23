//
//  AdminAccount.swift
//  Nesto
//

import Foundation

// MARK: - AdminAccount

/// Uygulamanın tek yöneticisi.
///
/// Yönetici hesabı kodda tanımlıdır ve her açılışta hazırlanır. Kayıt ekranından ya da
/// başka bir yoldan yeni yönetici açılamaz; kayıt olan herkes kullanıcıdır.
///
/// Şifrenin kendisi kodda yoktur, yalnızca PBKDF2 özeti vardır: uygulama dosyasını inceleyen
/// biri şifreyi bulamaz. Şifre ekip için README'deki "Yönetici hesabı" bölümündedir.
nonisolated enum AdminAccount {

    static let id = "nesto-yonetici"
    static let email = "yonetici@nesto.app"
    static let firstName = "Nesto"
    static let lastName = "Yönetici"

    /// Kayıt sırasında kullanılan yöntemle (600.000 tur, 16 baytlık rastgele tuz) üretilmiş özet.
    static let passwordHash = PasswordHash(
        salt: Data(base64Encoded: "aDbMWszh0xuNy86A0lnYFw==")!,
        hash: Data(base64Encoded: "t7R5vZt4HbnHblZR6zInSennbO2iHlRoKIn5a5Untjs=")!,
        iterations: PasswordHasher.recommendedIterations
    )

    static func account(createdAt: Date) -> UserAccount {
        UserAccount(
            id: id,
            firstName: firstName,
            lastName: lastName,
            email: email,
            provider: .password,
            createdAt: createdAt,
            privacyNoticeVersion: PrivacyNotice.version,
            privacyNoticeAcceptedAt: createdAt,
            role: .admin
        )
    }
}
