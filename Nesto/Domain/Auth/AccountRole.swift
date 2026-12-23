//
//  AccountRole.swift
//  Nesto
//

import Foundation

/// Hesabın yetkisi.
///
/// - `user`: masa ayırtan kullanıcı (varsayılan).
/// - `owner`: işletme sahibi; kendisine atanan mekânların rezervasyonlarını görür.
/// - `admin`: yönetici; mekân (firma) ekler ve mekânlara sahip atar.
///
/// Tek yönetici kodda tanımlı hesaptır (`AdminAccount`); kayıt olan herkes kullanıcıdır. Supabase'e geçildiğinde
/// rol, veritabanındaki kullanıcı tablosundan gelir; ekranlar değişmez.
nonisolated enum AccountRole: String, CaseIterable {
    case user
    case owner
    case admin

    var title: String {
        switch self {
        case .user: return "Kullanıcı"
        case .owner: return "İşletme sahibi"
        case .admin: return "Yönetici"
        }
    }

    /// Cümle içinde kullanılan küçük harfli ad ("Bu bir işletme sahibi hesabı").
    var noun: String {
        switch self {
        case .user: return "kullanıcı"
        case .owner: return "işletme sahibi"
        case .admin: return "yönetici"
        }
    }

    /// Giriş ekranındaki seçim. Her hesap yalnızca kendi rolünün girişinden girer.
    var portalTitle: String {
        switch self {
        case .user: return "Kullanıcı"
        case .owner: return "İşletme"
        case .admin: return "Yönetici"
        }
    }
}
