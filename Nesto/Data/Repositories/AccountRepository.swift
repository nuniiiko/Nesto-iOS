//
//  AccountRepository.swift
//  Nesto
//

import Foundation
import SwiftData

// MARK: - AccountRepositoryProtocol

/// Hesapların saklandığı yer. Şifre kuralları ve oturum mantığı burada değil, `AuthService`'tedir.
protocol AccountRepositoryProtocol: AnyObject {
    func account(id: String) throws -> UserAccount?
    func account(email: String) throws -> UserAccount?
    func account(appleUserId: String) throws -> UserAccount?
    func appleUserId(of accountId: String) throws -> String?

    func insert(_ account: UserAccount, appleUserId: String?) throws
    func linkAppleUserId(_ appleUserId: String, to accountId: String) throws
    func updateName(firstName: String, lastName: String, of accountId: String) throws -> UserAccount

    /// Hesaba ait, henüz başlamamış ya da sürmekte olan rezervasyonların kimlikleri (hatırlatıcılar için).
    func activeReservationIds(of accountId: String) throws -> [String]
    /// Hesabın yaklaşan ya da süren rezervasyonu var mı? Durumlar o anki kurala göre hesaplanır.
    func hasActiveReservations(_ accountId: String, now: Date) throws -> Bool
    /// Hesabı, rezervasyonlarını ve tercihlerini kalıcı olarak siler (KVKK: silme hakkı).
    func deleteAccount(_ accountId: String) throws
    func setRole(_ role: AccountRole, of accountId: String) throws
    /// Kodda tanımlı yönetici hesabını oluşturur ya da rolünü düzeltir. Başka hiçbir hesap yönetici kalmaz.
    @discardableResult
    func ensureAdmin(_ admin: UserAccount) throws -> UserAccount
}

// MARK: - SwiftDataAccountRepository

final class SwiftDataAccountRepository: AccountRepositoryProtocol {

    // MARK: - Properties

    private let context: ModelContext

    // MARK: - Init

    init(context: ModelContext) {
        self.context = context
    }

    // MARK: - Read

    func account(id: String) throws -> UserAccount? {
        try record(where: #Predicate { $0.id == id })?.account
    }

    func account(email: String) throws -> UserAccount? {
        let normalized = CredentialValidator.normalizedEmail(email)
        guard !normalized.isEmpty else { return nil }
        return try record(where: #Predicate { $0.email == normalized })?.account
    }

    func account(appleUserId: String) throws -> UserAccount? {
        try record(where: #Predicate { $0.appleUserId == appleUserId })?.account
    }

    func appleUserId(of accountId: String) throws -> String? {
        try record(where: #Predicate { $0.id == accountId })?.appleUserId
    }

    // MARK: - Write

    /// Cihazda açılan ilk hesap, güncellemeden önce kaydedilmiş (sahibi olmayan) verileri devralır.
    /// Yönetici hesabı sayılmaz: her açılışta hazırlandığı için hep "ilk" olurdu.
    func insert(_ account: UserAccount, appleUserId: String?) throws {
        let adminEmail = AdminAccount.email
        let isFirstAccount = try context.fetchCount(FetchDescriptor<AccountRecord>(predicate: #Predicate { $0.email != adminEmail })) == 0
        let record = AccountRecord(account: account, appleUserId: appleUserId)
        context.insert(record)

        if isFirstAccount {
            try claimUnownedData(for: account.id)
        }
        if try profileRecord(of: account.id) == nil {
            context.insert(ProfileRecord(accountId: account.id, preferredFeatures: []))
        }
        try context.save()
    }

    func linkAppleUserId(_ appleUserId: String, to accountId: String) throws {
        try requireRecord(accountId).appleUserId = appleUserId
        try context.save()
    }

    func updateName(firstName: String, lastName: String, of accountId: String) throws -> UserAccount {
        let record = try requireRecord(accountId)
        record.firstName = firstName
        record.lastName = lastName
        try context.save()
        return record.account
    }

    func activeReservationIds(of accountId: String) throws -> [String] {
        try reservations(of: accountId).filter(\.status.blocksTable).map(\.id)
    }

    func hasActiveReservations(_ accountId: String, now: Date) throws -> Bool {
        try reservations(of: accountId).contains {
            ReservationRules.resolvedStatus(of: $0.reservation, now: now).blocksTable
        }
    }

    func setRole(_ role: AccountRole, of accountId: String) throws {
        try requireRecord(accountId).role = role
        try context.save()
    }

    func ensureAdmin(_ admin: UserAccount) throws -> UserAccount {
        let email = admin.email
        let record: AccountRecord
        if let existing = try self.record(where: #Predicate { $0.email == email }) {
            record = existing
        } else {
            record = AccountRecord(account: admin, appleUserId: nil)
            context.insert(record)
            context.insert(ProfileRecord(accountId: admin.id, preferredFeatures: []))
        }
        record.role = .admin

        // Önceki sürümde yönetici olmuş hesaplar geri alınır; mekân sahibiyse işletme sahibi olur.
        let owners = Set(try context.fetch(FetchDescriptor<VenueRecord>()).compactMap(\.ownerAccountId))
        // Mekânı kalmamış işletme sahipleri de kullanıcıya döner; yoksa boş bir panelde kalırlardı.
        for other in try context.fetch(FetchDescriptor<AccountRecord>()) where other.id != record.id && other.role != .user {
            other.role = owners.contains(other.id) ? .owner : .user
        }
        try context.save()
        return record.account
    }

    func deleteAccount(_ accountId: String) throws {
        try reservations(of: accountId).forEach(context.delete)
        try profileRecord(of: accountId).map(context.delete)
        context.delete(try requireRecord(accountId))
        try context.save()
    }

    // MARK: - Helpers

    private func claimUnownedData(for accountId: String) throws {
        try reservations(of: "").forEach { $0.ownerId = accountId }
        try profileRecord(of: "")?.accountId = accountId
    }

    private func record(where predicate: Predicate<AccountRecord>) throws -> AccountRecord? {
        var descriptor = FetchDescriptor(predicate: predicate)
        descriptor.fetchLimit = 1
        return try context.fetch(descriptor).first
    }

    private func requireRecord(_ accountId: String) throws -> AccountRecord {
        guard let record = try record(where: #Predicate { $0.id == accountId }) else {
            throw AuthError.notSignedIn
        }
        return record
    }

    private func reservations(of ownerId: String) throws -> [ReservationRecord] {
        try context.fetch(FetchDescriptor<ReservationRecord>(predicate: #Predicate { $0.ownerId == ownerId }))
    }

    private func profileRecord(of accountId: String) throws -> ProfileRecord? {
        var descriptor = FetchDescriptor<ProfileRecord>(predicate: #Predicate { $0.accountId == accountId })
        descriptor.fetchLimit = 1
        return try context.fetch(descriptor).first
    }
}
