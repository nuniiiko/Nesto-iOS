//
//  AccountRecord.swift
//  Nesto
//

import Foundation
import SwiftData

/// Hesabın cihazdaki kalıcı kaydı (SwiftData). Şifre burada değil, Anahtar Zinciri'ndedir.
@Model
final class AccountRecord {

    // MARK: - Properties

    @Attribute(.unique) var id: String
    var firstName: String
    var lastName: String
    /// Küçük harfe çevrilmiş e-posta; aramalar bu alanla yapılır.
    var email: String
    var providerRaw: String
    /// Apple'ın verdiği, uygulamaya özel kalıcı kullanıcı kimliği.
    var appleUserId: String?
    var createdAt: Date
    var privacyNoticeVersion: String
    var privacyNoticeAcceptedAt: Date
    /// Sonradan eklendi; varsayılan değeri sayesinde eski kayıtlar hafif geçişle "kullanıcı" olarak açılır.
    var roleRaw: String = AccountRole.user.rawValue

    // MARK: - Init

    init(account: UserAccount, appleUserId: String? = nil) {
        id = account.id
        firstName = account.firstName
        lastName = account.lastName
        email = account.email
        providerRaw = account.provider.rawValue
        self.appleUserId = appleUserId
        createdAt = account.createdAt
        privacyNoticeVersion = account.privacyNoticeVersion
        privacyNoticeAcceptedAt = account.privacyNoticeAcceptedAt
        roleRaw = account.role.rawValue
    }

    // MARK: - Role

    var role: AccountRole {
        get { AccountRole(rawValue: roleRaw) ?? .user }
        set { roleRaw = newValue.rawValue }
    }

    // MARK: - Mapping

    var account: UserAccount {
        UserAccount(
            id: id,
            firstName: firstName,
            lastName: lastName,
            email: email,
            provider: AuthProvider(rawValue: providerRaw) ?? .password,
            createdAt: createdAt,
            privacyNoticeVersion: privacyNoticeVersion,
            privacyNoticeAcceptedAt: privacyNoticeAcceptedAt,
            role: role
        )
    }
}
