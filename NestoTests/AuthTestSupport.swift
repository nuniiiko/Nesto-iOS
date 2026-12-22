//
//  AuthTestSupport.swift
//  NestoTests
//

import Combine
import Foundation
@testable import Nesto

/// Kimlik testlerinin ortak kurulumu: bellek içi depo, sahte Anahtar Zinciri ve ayarlanabilir saat.
enum TestAuth {

    /// Her test kendi `UserDefaults` alanını kullanır; testler birbirinin oturumunu görmez.
    static func session(accountId: String? = nil) -> SessionStore {
        let store = SessionStore(defaults: UserDefaults(suiteName: "nesto.tests.\(UUID().uuidString)")!)
        if let accountId {
            store.begin(accountId: accountId)
        }
        return store
    }

    static func validForm(email: String = "ayse@ornek.com", password: String = "Masa2026!") -> SignUpForm {
        SignUpForm(
            firstName: "Ayşe",
            lastName: "Yılmaz",
            email: email,
            password: password,
            passwordConfirmation: password,
            acceptsPrivacyNotice: true
        )
    }
}

// MARK: - InMemoryCredentialStore

final class InMemoryCredentialStore: CredentialStoreProtocol {
    private(set) var hashes: [String: PasswordHash] = [:]

    func save(_ hash: PasswordHash, for accountId: String) throws { hashes[accountId] = hash }
    func load(for accountId: String) throws -> PasswordHash? { hashes[accountId] }
    func delete(for accountId: String) throws { hashes[accountId] = nil }
}

// MARK: - FakeAppleIDState

final class FakeAppleIDState: AppleIDStateChecking {
    var revokedUserIds: Set<String> = []

    func isRevoked(userId: String) async -> Bool { revokedUserIds.contains(userId) }
}

// MARK: - SpyReminderScheduler

final class SpyReminderScheduler: ReminderSchedulerProtocol {
    private(set) var cancelledIds: [String] = []

    func authorization() async -> ReminderAuthorization { .allowed }
    func requestAuthorizationIfNeeded() async -> Bool { true }
    func scheduleReminders(for details: ReservationDetails, now: Date) async -> Bool { true }
    func cancelReminders(for reservationId: String) { cancelledIds.append(reservationId) }
}

// MARK: - TestNow

/// Kilit süresini beklemeden denemek için ileri alınabilen saat.
final class TestNow {
    var date = TestClock.date(10)
}
