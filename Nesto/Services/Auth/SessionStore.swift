//
//  SessionStore.swift
//  Nesto
//

import Foundation

/// Oturum açmış hesabın kimliğini tutar.
///
/// Repository'ler kayıtları bu kimliğe göre süzer; böylece aynı cihazdaki iki hesap
/// birbirinin rezervasyonunu görmez. Kimlik uygulama yeniden açıldığında hatırlanır.
final class SessionStore {

    // MARK: - Properties

    private(set) var accountId: String?

    private let defaults: UserDefaults
    private let key = "nesto.session.accountId"

    // MARK: - Init

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        self.accountId = defaults.string(forKey: key)
    }

    // MARK: - Session

    func begin(accountId: String) {
        defaults.set(accountId, forKey: key)
        self.accountId = accountId
    }

    func end() {
        defaults.removeObject(forKey: key)
        accountId = nil
    }
}
