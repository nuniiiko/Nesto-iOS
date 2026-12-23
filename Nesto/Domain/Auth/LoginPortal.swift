//
//  LoginPortal.swift
//  Nesto
//

import Foundation

/// Giriş ekranındaki kapı seçimi. Her hesap yalnızca kendi rolünün kapısından girer.
///
/// Rolden ayrı bir tiptir: rol hesabın yetkisidir, kapı ise ekranda ne gösterileceğini belirler.
nonisolated enum LoginPortal: String, CaseIterable, Identifiable {
    case user
    case owner
    case admin

    var id: String { rawValue }

    init(role: AccountRole) {
        switch role {
        case .user: self = .user
        case .owner: self = .owner
        case .admin: self = .admin
        }
    }

    var title: String {
        switch self {
        case .user: return "Kullanıcı"
        case .owner: return "İşletme"
        case .admin: return "Yönetici"
        }
    }

    /// Seçimin altındaki açıklama; kullanıcı girişinde gerek yoktur.
    var hint: String? {
        switch self {
        case .user: return nil
        case .owner: return "Yöneticinin bir firmaya sahip olarak atadığı hesaplar buradan girer. Hesabın yoksa önce Kullanıcı bölümünden kayıt ol."
        case .admin: return "Yalnızca Nesto yöneticisi içindir."
        }
    }

    /// Kayıt ve Apple ile giriş yeni hesap açabilir; yeni hesap her zaman kullanıcıdır.
    var allowsNewAccounts: Bool { self == .user }
}
